import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/animation.dart' show Curves;
import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, BuildContext, EdgeInsets, MediaQuery;

import '../../app/theme/app_colors.dart';
import '../../character/thaloub_actor/thaloub_actor_component.dart';
import '../../core/analytics/learning_events.dart';
import '../../core/audio/audio_manager.dart';
import '../../data/content_pack/content_pack.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../common/design_camera.dart';
import '../common/exit_guard.dart';
import '../common/skin_tint.dart';
import '../common/voice_line_director.dart';
import '../content/engine_content.dart';
import '../sa_balloons/sa_balloons.dart' show BalloonFx;
import 'paint_art.dart';
import 'paint_sfx.dart';
import 'paint_voice.dart';
import 'paint_voice_mouth.dart';

enum PaintPhase {
  idle,

  // —— Intro ——
  /// Thaloub hauls the heavy painting board in on a rope (stalls, slips).
  drag,

  /// Exhausted: plops down, pants, wipes his brow, hops up.
  tired,

  /// "This is my magic board… we paint with sounds!"
  explain,

  /// Three bubbles rise from the pot and each sings its sound: رَ، سَ، مَ.
  meet,

  /// He shows how: asks for سَ, listens, thinks, walks over and taps it.
  demo,

  /// The tapped bubble's paint comet bursts over the board: the picture's
  /// outline appears and a brush lands in his paw.
  magic,

  /// "Now it's your turn!"
  yourTurn,

  // —— Game ——
  round,
  stage,

  // —— Finale ——
  finale,
  alive,
  bye,
  done,
}

/// One letter bubble of a round.
class PaintBubble {
  PaintBubble(this.letter, this.home, this.from, this.delay);
  final PaintLetter letter;
  final Offset home, from;
  final double delay;
  Offset pos = Offset.zero;

  /// rise → idle → (wobble → idle) | fly → popped | gone (faded away).
  String state = 'rise';
  double st = 0, alpha = 1, glow = 0;
  Offset flyFrom = Offset.zero;
}

/// Path step 7 — «لَوْحَةُ ثَعْلوب السِّحْرِيَّة»: hear a fatha sound, touch
/// its letter (رَ / سَ / مَ). Six rounds in three stages; every right answer
/// paints part of Thaloub's picture, which comes alive at the end.
class PaintGame extends FlameGame with TapCallbacks {
  /// The home button needs a second tap (PDF p5: no accidental exit).
  final ExitGuard exitGuard = ExitGuard();

  PaintGame({ContentPack? pack, this.onComplete, this.onHome, this.reduceMotion = false, this.resume, this.onCheckpoint, this.events})
      : _content = PaintContent.bind(pack);

  final PaintBound _content;
  ContentActivity get activity => _content.activity;
  String get engineId => EngineIds.popCatch;
  String get skin => activity.skin;
  String get contentVersion => activity.contentVersion;

  /// The letters this activity teaches, in the pack's order (the intro's
  /// bubbles and the finale). FTH-01: رَ، سَ، مَ.
  late final List<PaintLetter> letterSet = <PaintLetter>[for (final Object? name in activity.raw['introduced']! as List) packLetter(activity, name)];

  /// The letter Thaloub demonstrates: the first round's target (FTH-01: سَ).
  PaintLetter get demoLetter => rounds.first.$1;

  /// Rounds from the loaded pack.
  List<(PaintLetter, List<PaintLetter>)> get rounds => _content.rounds;

  /// The original journey's rounds, used to accept its checkpoints.
  static List<(PaintLetter, List<PaintLetter>)> get kRounds => PaintContent.bind(null).rounds;

  /// A saved position to continue from (SAVE-01). Ignored unless it is a
  /// valid Step 7 checkpoint ([acceptsCheckpoint]).
  final GameCheckpoint? resume;

  /// Receives a checkpoint at every safe point (a round starts, a wrong
  /// bubble, a region finishes painting).
  final CheckpointSink? onCheckpoint;

  /// Attempts and learning events (PDF G01 events p10, §11.1 p28). Popping
  /// the right letter is training, never reading evidence (§11.4).
  final LearningEventSink? events;

  String get _pid => 'paint.r$round';

  final void Function()? onComplete;
  final void Function()? onHome;
  final bool reduceMotion;

  static bool get autoplay => const String.fromEnvironment('PAINT_AUTOPLAY') == '1';
  bool autoPlay = autoplay;

  static const double kWorldU = 1.85;

  /// Seconds without a touch (Thaloub silent) before he helps.
  /// Idle hint (PDF p8: after 4–6 s without action; never in a cold probe).
  static const double hintAfter = 5;

  /// Wrong tries in a round before only the right bubble stays.
  static const int simplifyAfter = 2;

  static int stageOf(int round) => round ~/ 2;

  final ThaloubActorComponent thaloob = ThaloubActorComponent(worldU: kWorldU, groundY: PaintLayout.floor)
    // Studio hops / landings (grass steps stay in paint_sfx).
    ..enableFoley();
  final VoiceLineDirector<VoiceLine> voice = VoiceLineDirector<VoiceLine>(tag: 'Paint');
  final PaintMixer sound = PaintMixer();
  final BalloonFx fx = BalloonFx();
  final math.Random _rnd = math.Random(7);

  PaintPhase phase = PaintPhase.idle;
  double t = 0, phaseT = 0;
  bool started = false, finishing = false;

  double worldWidth = 1280, worldHeight = 720;
  Vector2 logicalCanvas = Vector2(1280, 720);
  EdgeInsets safeInsets = EdgeInsets.zero;
  PaintLayout layout = PaintLayout(1280, 720);

  // —— Story state ——
  /// Where the board's centre is (it arrives on its wheels during the intro).
  double boardCx = 0;
  double wheel = 0, ropeSlack = 0, burst = 0;
  bool boardStuck = false, boardPlaced = false;
  final List<Offset> comet = <Offset>[];
  double _cometT = -1;
  Offset _cometFrom = Offset.zero;
  bool _heardSent = false;

  /// Actions deferred to the next frame (a performance must never be
  /// replaced from inside one of its own cues).
  final List<void Function()> _next = <void Function()>[];

  /// Backflips performed (one per correct answer).
  int flips = 0;
  bool brushHeld = false;
  double brushGlow = 0, potAwake = 0, potPuff = 0, outline = 0, canvasGlow = 0, alive = 0, fade = 0, magic = 0;
  double _zapT = -1;
  Color brushTip = const Color(0xFFFFE27A);
  final Map<PaintRegion, double> painted = <PaintRegion, double>{};
  final List<PaintBubble> bubbles = <PaintBubble>[];
  int introStep = 0;

  // —— Round state ——
  int round = -1;
  int stars = 0;
  double starPop = 0;
  bool canTap = false, locked = false, _listenCued = false, _asked = false;
  double _lockT = 0, idleT = 0, hintT = 0;
  int wrongs = 0, hints = 0;
  int _lastSlot = -1;

  /// The paint blob flying from the brush to the canvas (−1 = none).
  double _blobT = -1;
  Offset _blobFrom = Offset.zero;
  PaintRegion? _painting;
  double _paintT = -1;
  bool _roundDone = false;

  // —— Finale ——
  int _finaleStep = 0;
  double _confT = 0;

  /// Lines cut short by backgrounding: treated as said so the story moves on.
  final Set<PaintVoice> _interrupted = <PaintVoice>{};

  @visibleForTesting
  final List<String> beats = <String>[];
  @visibleForTesting
  int replays = 0, totalWrongs = 0, totalHints = 0;

  /// The slot index the answer got in each round.
  @visibleForTesting
  final List<int> targetSlots = <int>[];

  @override
  Color backgroundColor() => const Color(0xFF8FD3FF);

  // ------------------------------------------------------------ setup

  @override
  Future<void> onLoad() async {
    if (hasLayout) {
      logicalCanvas = canvasSize.clone();
      applyRunnerCamera(this, canvasSize);
    } else {
      applyRunnerCamera(this, logicalCanvas);
    }
    _syncWorld();
    fx.reduce = reduceMotion;
    await world.add(_Back(this)..priority = -20);
    await world.add(SkinTintLayer(activity.skinTint, () => Size(worldWidth, worldHeight))..priority = -19);
    await world.add(thaloob..priority = 0);
    await world.add(_Front(this)..priority = 10);
    await world.add(_Hud(this)..priority = 20);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    logicalCanvas = size.clone();
    applyRunnerCamera(this, size);
    _syncWorld();
  }

  void _syncWorld() {
    final double z = camera.viewfinder.zoom;
    if (z > 0 && logicalCanvas.x > 1 && logicalCanvas.y > 1) {
      worldWidth = logicalCanvas.x / z;
      worldHeight = logicalCanvas.y / z;
    }
    final EdgeInsets s = safeWorld;
    layout = PaintLayout(worldWidth, worldHeight, left: s.left, right: s.right);
    // Bubbles keep their slots if the screen changes size mid-round.
    if (round >= 0 && bubbles.isNotEmpty) {
      final List<Offset> sl = layout.slots(bubbles.length);
      for (int i = 0; i < bubbles.length; i++) {
        bubbles[i] = PaintBubble(bubbles[i].letter, sl[i], bubbles[i].from, 0)
          ..state = bubbles[i].state == 'rise' ? 'idle' : bubbles[i].state
          ..alpha = bubbles[i].alpha
          ..pos = sl[i];
      }
    }
  }

  EdgeInsets get safeWorld {
    final double z = camera.viewfinder.zoom;
    if (z <= 0) {
      return EdgeInsets.zero;
    }
    return EdgeInsets.only(left: safeInsets.left / z, right: safeInsets.right / z, top: safeInsets.top / z, bottom: safeInsets.bottom / z);
  }

  void syncSafeInsets(BuildContext context) {
    final EdgeInsets e = MediaQuery.paddingOf(context);
    if (e != safeInsets) {
      safeInsets = e;
      _syncWorld();
    }
  }

  double get hudBtnRadius {
    final double z = camera.viewfinder.zoom;
    return z <= 0 ? 31 : (24 / z).clamp(31.0, 48.0);
  }

  double get _k => thaloob.k;

  void _beat(String b) {
    beats.add(b);
    debugPrint('[Paint] $b');
  }

  void _setPhase(PaintPhase p) {
    phase = p;
    phaseT = 0;
    _beat(p.name);
  }

  bool heard(PaintVoice v) => voice.spoke(v) || _interrupted.contains(v);

  /// The letter asked in the current round.
  PaintLetter? get target => round >= 0 && round < rounds.length ? rounds[round].$1 : null;

  bool get neutral => round >= 0 && stageOf(round) == 2 && phase == PaintPhase.round;

  /// True while the "listen again" sound is playing.
  bool get soundPlaying => voice.now is LetterSoundLine;

  // ------------------------------------------------------------ lifecycle

  void start() {
    if (started) {
      return;
    }
    started = true;
    events?.event('game_start', <String, Object?>{'resume': resume?.nextRound});
    t = 0;
    voice.reset();
    final FoxActor a = thaloob.actor;
    a.reset();
    thaloob.fx.clear();
    // He comes in from the right, hauling the board behind him.
    final double startX = worldWidth - safeWorld.right + 120;
    thaloob.place(startX, view: 'side', facingDir: -1);
    thaloob.homeWorldX = layout.thaloubX;
    boardCx = startX + ropeLen;
    a.onCue = _onCue;
    a.loco.onPlant = (String foot) => sound.play(PaintSfx.step, gain: foot == 'L' ? 1.1 : .9);
    potAwake = 1;
    magic = 1;
    sound.bed(PaintSfx.ambMeadow, gain: .6, fade: 2);
    sound.bed(PaintSfx.ambMagic, fade: 2);
    sound.bed(PaintSfx.potBubbles, fade: 2);
    final _PaintResume? res = resume == null ? null : _PaintResume.parse(resume!);
    if (res != null && res.next >= rounds.length) {
      // Every region is painted: only the finale was left.
      _restore(res);
      return;
    }
    if (res != null) {
      // Resuming a saved round: Thaloub teaches again first (he hauls the
      // board in, explains, the bubbles sound, he finds سَ himself, «الآنَ
      // دَوْرُك»), then the child continues at the saved round with the
      // same bubbles. The board already shows the regions painted so far.
      _pendingResume = res;
      _restoreTotals(res);
      _beat('resumeAfterIntro:${res.next}');
    }
    _setPhase(PaintPhase.drag);
    thaloob.play('paintDrag');
  }

  /// A saved round that continues after the teaching introduction.
  _PaintResume? _pendingResume;

  /// The saved totals and the regions painted so far.
  void _restoreTotals(_PaintResume res) {
    for (int i = 0; i < math.min(res.next, rounds.length); i++) {
      painted[PaintRegion.values[i]] = 1;
    }
    stars = res.stars;
    flips = res.flips;
    totalWrongs = res.totalWrongs;
    totalHints = res.totalHints;
    replays = res.replays;
    _lastSlot = res.lastSlot;
  }

  /// After the introduction: the saved round, exactly as it was.
  void _continueSavedRound(_PaintResume res) {
    final int n = res.next;
    brushTip = n > 0 ? rounds[math.min(n, rounds.length) - 1].$1.color : demoLetter.color;
    _beat('restored:$n');
    _startRound(n, order: res.order);
    if (res.order != null) {
      wrongs = res.wrongs;
      if (wrongs >= simplifyAfter) {
        for (final PaintBubble o in bubbles) {
          if (o.letter != target) {
            o.state = 'gone';
          }
        }
      }
      // Save the restored arrangement and taps.
      _checkpoint();
    }
  }

  // ------------------------------------------------------------ checkpoints

  /// Format of Step 7 checkpoints.
  static const int checkpointVersion = 1;

  /// Whether [c] is a Step 7 checkpoint this version can restore.
  static bool acceptsCheckpoint(GameCheckpoint c) => _PaintResume.parse(c) != null;

  /// The checkpoint for the current position: round [round] (0–5) with its
  /// bubble arrangement and wrong taps, or [next] = the round after a region
  /// has finished painting (6 = the painting is complete, the finale
  /// follows).
  @visibleForTesting
  GameCheckpoint snapshot({int? next}) {
    final int n = next ?? round;
    final bool inRound = next == null && round >= 0 && bubbles.isNotEmpty;
    return GameCheckpoint(
      stateVersion: checkpointVersion,
      nextRound: n,
      roundsCompleted: n,
      state: <String, Object?>{
        'stars': stars,
        'flips': flips,
        'total_wrongs': totalWrongs,
        'total_hints': totalHints,
        'replays': replays,
        'last_slot': _lastSlot,
        if (inRound) 'order': <String>[for (final PaintBubble b in bubbles) b.letter.name],
        if (inRound) 'wrongs': wrongs,
      },
    );
  }

  void _checkpoint({int? next}) {
    final GameCheckpoint c = snapshot(next: next);
    _beat('checkpoint:${c.nextRound}');
    onCheckpoint?.call(c);
  }

  /// Rebuilds the studio for the finale (every region painted): the board
  /// in place with its outline, the brush in Thaloub's hand, the pot awake.
  /// A saved *round* instead replays the teaching introduction first (see
  /// [start] and [_continueSavedRound]).
  void _restore(_PaintResume res) {
    final PaintLayout L = layout;
    final int n = res.next;
    boardPlaced = true;
    boardCx = L.canvas.center.dx;
    outline = 1;
    brushHeld = true;
    potAwake = 1;
    magic = 1;
    introStep = 2;
    for (int i = 0; i < math.min(n, rounds.length); i++) {
      painted[PaintRegion.values[i]] = 1;
    }
    stars = res.stars;
    flips = res.flips;
    totalWrongs = res.totalWrongs;
    totalHints = res.totalHints;
    replays = res.replays;
    _lastSlot = res.lastSlot;
    brushTip = n > 0 ? rounds[math.min(n, rounds.length) - 1].$1.color : demoLetter.color;
    thaloob.place(L.thaloubX, view: 'front');
    thaloob.homeWorldX = L.thaloubX;
    _beat('restored:$n');
    if (n >= rounds.length) {
      round = rounds.length - 1;
      _setPhase(PaintPhase.finale);
      canvasGlow = 1;
      sound.play(PaintSfx.complete);
      voice.say(PaintVoice.done);
      thaloob.mark('target', L.canvas.center);
      thaloob.play('balloonWow');
      return;
    }
    _startRound(n, order: res.order);
    if (res.order != null) {
      wrongs = res.wrongs;
      if (wrongs >= simplifyAfter) {
        for (final PaintBubble o in bubbles) {
          if (o.letter != target) {
            o.state = 'gone';
          }
        }
      }
      // Save the restored arrangement and taps.
      _checkpoint();
    }
  }

  void cancelForExit() {
    voice.stop();
    sound.dispose();
  }

  @override
  void onRemove() {
    cancelForExit();
    super.onRemove();
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      for (final PaintVoice v in PaintVoice.values) {
        if (v.once && voice.requested(v) && !voice.spoke(v)) {
          _interrupted.add(v);
        }
      }
      voice.stop();
      sound.pause();
    } else if (state == AppLifecycleState.resumed) {
      sound.resume();
    } else if (state == AppLifecycleState.detached) {
      cancelForExit();
    }
  }

  // ------------------------------------------------------------ cues

  void _onCue(String c) {
    switch (c) {
      case 'strain':
        boardStuck = true;
        _beat('strain');
        voice.say(PaintVoice.pull);
      case 'budge':
        boardStuck = false;
        sound.play(PaintSfx.brush, gain: .7);
      case 'slip':
        ropeSlack = 1;
        sound.play(PaintSfx.wrong, gain: 1.2);
        sound.later(.35, PaintSfx.splat, gain: .8);
        _beat('slip');
      case 'placed':
        boardPlaced = true;
        ropeSlack = 1;
        _setPhase(PaintPhase.tired);
        _next.add(() => thaloob.play('paintTired'));
      case 'phew':
        voice.say(PaintVoice.phew);
      case 'wipe':
        final Offset hp = thaloob.actor.headPoint(150, 30) * _k;
        fx.sparkle(hp, 7, color: const Color(0xFF9FE3FF), speed: 180);
        sound.play(PaintSfx.select, gain: .5);
      case 'rested':
        _setPhase(PaintPhase.explain);
        voice.say(PaintVoice.explain);
        _next.add(() {
          thaloob.mark('letter', layout.canvas.center);
          thaloob.play('explain');
        });
      case 'tap':
        _demoTap();
      case 'dab':
        if (_painting != null) {
          _blobT = 0;
          _blobFrom = brushTipPoint;
          sound.play(PaintSfx.fly, gain: .8);
        }
      default:
        break;
    }
  }

  // ------------------------------------------------------------ input

  @override
  void onTapDown(TapDownEvent event) {
    if (!started) {
      return;
    }
    final Vector2 p = camera.globalToLocal(event.canvasPosition);
    final Offset w = Offset(p.x, p.y);
    final EdgeInsets inset = safeWorld;
    final double r = hudBtnRadius;
    if ((w - Offset(inset.left + r + 13, inset.top + r + 13)).distance <= r + 8) {
      // Two taps within 2 s (the first only arms the button).
      if (!exitGuard.tap()) {
        return;
      }
      finishing = true;
      cancelForExit();
      onHome?.call();
      return;
    }
    tapAt(w);
  }

  /// A touch at world point [w] (also used by tests and the autopilot).
  void tapAt(Offset w) {
    if (phase != PaintPhase.round) {
      return;
    }
    if ((w - layout.replay).distance <= PaintLayout.replayR + 12) {
      replay();
      return;
    }
    for (final PaintBubble b in bubbles) {
      if ((b.state == 'idle' || b.state == 'wobble') && (w - b.pos).distance <= PaintLayout.bubbleR * 1.15) {
        choose(b);
        return;
      }
    }
  }

  /// "Listen again": the asked sound, as often as the child likes.
  void replay() {
    final PaintLetter? l = target;
    if (l == null || phase != PaintPhase.round || _roundDone) {
      return;
    }
    replays++;
    events?.event('prompt_replayed', <String, Object?>{'prompt': _pid});
    idleT = 0;
    if (voice.now != l.sound) {
      voice.skipQueued();
      voice.say(l.sound);
    }
    _beat('replay');
  }

  void choose(PaintBubble b) {
    if (!canTap || locked || _roundDone) {
      return;
    }
    idleT = 0;
    hintT = 0;
    sound.play(PaintSfx.select);
    final FoxActor a = thaloob.actor;
    voice.skipQueued();
    if (b.letter == target) {
      _beat('correct:${b.letter.name}');
      events?.attempt(_pid, choice: b.letter.name, correct: true);
      events?.event('target_hit', <String, Object?>{'prompt': _pid, 'letter': b.letter.name});
      _roundDone = true;
      canTap = false;
      b
        ..state = 'fly'
        ..st = 0
        ..flyFrom = b.pos;
      sound.play(PaintSfx.correct);
      for (final PaintBubble o in bubbles) {
        if (o != b && o.state != 'gone') {
          o
            ..state = 'gone'
            ..st = 0;
        }
      }
      a.faceLayer = 'joy';
      Future<void>.delayed(const Duration(milliseconds: 900), () => a.faceLayer = null);
    } else {
      wrongs++;
      totalWrongs++;
      _beat('wrong:${b.letter.name}');
      events?.attempt(_pid, choice: b.letter.name, correct: false);
      events?.event('distractor_hit', <String, Object?>{'prompt': _pid, 'letter': b.letter.name});
      b
        ..state = 'wobble'
        ..st = 0;
      locked = true;
      _lockT = .9;
      sound.play(PaintSfx.wrong);
      // It says its own sound; Thaloub asks for ours again.
      voice.say(b.letter.sound);
      if (wrongs >= simplifyAfter) {
        for (final PaintBubble o in bubbles) {
          if (o.letter != target && o.state != 'gone') {
            o
              ..state = 'gone'
              ..st = 0;
          }
        }
        voice.say(PaintVoice.onlyOne);
        _beat('simplified');
        events?.hint(_pid, kind: 'simplify');
      } else {
        voice.say(PaintVoice.wrong);
      }
      // The wrong taps (and removed bubbles) are part of the round's state.
      _checkpoint();
      // «… نَحْنُ نُريدُ» must be followed by the letter even if the round's
      // own target sound is still playing (it was dropped as a duplicate,
      // leaving the question in silence).
      voice.say(target!.sound, again: true);
      thaloob.mark('target', _targetBubble?.pos ?? layout.bubbleArea.center);
      thaloob.play(wrongs >= simplifyAfter ? 'balloonPoint' : 'paintOops', wrongs >= simplifyAfter ? 'target' : null);
    }
  }

  PaintBubble? get _targetBubble {
    for (final PaintBubble b in bubbles) {
      if (b.letter == target && b.state != 'gone') {
        return b;
      }
    }
    return null;
  }

  /// Mouth openness for [v] at [secs] into the recording (0 before / after).
  static double mouthAt(PaintVoice v, double secs) {
    final List<double>? env = kPaintMouth[v.file];
    if (env == null || secs < 0) {
      return 0;
    }
    final int i = (secs * 25).floor();
    return i < env.length ? env[i] : 0;
  }

  // ------------------------------------------------------------ geometry

  /// Rope length from Thaloub to the board's centre while hauling.
  double get ropeLen => layout.canvas.width / 2 + 190;

  /// Where the bubble the demo taps sits.
  PaintBubble? get _demoBubble {
    for (final PaintBubble b in bubbles) {
      if (b.letter == demoLetter) {
        return b;
      }
    }
    return null;
  }

  void _demoTap() {
    final PaintBubble? b = _demoBubble;
    if (b == null) {
      return;
    }
    _beat('demoTap');
    b.state = 'popped';
    fx.sparkle(b.pos, 22, color: b.letter.color);
    fx.ring(b.pos, 20, 150, b.letter.color);
    sound.play(PaintSfx.select);
    sound.play(PaintSfx.correct);
    for (final PaintBubble o in bubbles) {
      if (o != b) {
        o
          ..state = 'gone'
          ..st = 0;
      }
    }
    _cometFrom = b.pos;
    _cometT = 0;
    comet.clear();
    sound.play(PaintSfx.stage, gain: .9);
    voice.say(PaintVoice.found);
    _setPhase(PaintPhase.magic);
  }

  Offset get handPoint {
    final FoxActor a = thaloob.actor;
    final Map<String, Offset> tips = a.views[a.view]!.handTips;
    return tips.containsKey('L') ? a.toStage(tips['L']!.dx, tips['L']!.dy) * _k : a.headPoint(150, 40) * _k;
  }

  double get brushAngle => thaloob.actor.dir < 0 ? math.pi + .9 : -.9;

  Offset get brushTipPoint => handPoint + Offset(math.cos(brushAngle), math.sin(brushAngle)) * 70;

  Offset regionPoint(PaintRegion g) {
    final Rect r = layout.canvas;
    return Offset(r.left + r.width * g.anchor.dx, r.top + r.height * g.anchor.dy);
  }

  // ------------------------------------------------------------ update

  @override
  void update(double dt) {
    super.update(dt);
    if (!started) {
      return;
    }
    dt = dt.clamp(0.0, .05);
    t += dt;
    phaseT += dt;
    if (_next.isNotEmpty) {
      final List<void Function()> run = List<void Function()>.of(_next);
      _next.clear();
      for (final void Function() f in run) {
        f();
      }
    }
    if (!finishing) {
      _direct(dt);
    }
    _animate(dt);
    _marks();
    final bool listening = phase == PaintPhase.round && canTap && voice.idle;
    sound.frame(dt, speaking: voice.speaking, hush: listening);
    // Lip-sync: Thaloub's jaw follows the loudness of the very recording
    // that is playing, timed from when it really started.
    final VoiceLine? line = voice.now;
    double? mouthNow;
    if (line is PaintVoice && line.recorded) {
      final Duration? el = AudioManager.instance.voiceElapsed(line.path);
      mouthNow = el == null ? 0 : mouthAt(line, el.inMicroseconds / 1e6);
    }
    thaloob.actor.mouth = mouthNow;
    thaloob.speaking = voice.speaking && line is PaintVoice;
    thaloob.advance(dt);
    fx.update(dt);
  }

  void _marks() {
    final PaintLayout L = layout;
    thaloob.mark('canvas', L.canvas.center);
    thaloob.mark('brush', L.brushSpot);
    thaloob.mark('pot', L.pot);
    thaloob.mark('region', _painting != null ? regionPoint(_painting!) : L.canvas.center);
    final PaintBubble? tb = _targetBubble;
    if (tb != null) {
      thaloob.mark('target', tb.pos);
    }
  }

  void _animate(double dt) {
    final PaintLayout L = layout;
    // The board rolls after Thaloub while he hauls it.
    if (!boardPlaced) {
      final double want = thaloob.worldX + ropeLen;
      if (!boardStuck && want < boardCx) {
        final double nx = boardCx + (want - boardCx) * (1 - math.exp(-dt * 5));
        wheel += (nx - boardCx) / 22;
        boardCx = nx;
      }
      ropeSlack = math.max(0, ropeSlack - dt * 1.2);
    } else if ((boardCx - L.canvas.center.dx).abs() > .5) {
      final double nx = boardCx + (L.canvas.center.dx - boardCx) * (1 - math.exp(-dt * 4));
      wheel += (nx - boardCx) / 22;
      boardCx = nx;
    } else {
      boardCx = L.canvas.center.dx;
    }
    // The demo's paint comet, and the board's magic burst.
    if (_cometT >= 0) {
      _cometT += dt;
      final double u = (_cometT / 1.1).clamp(0.0, 1.0);
      final Offset to = L.canvas.center;
      final Offset p = Offset.lerp(_cometFrom, to, u)! + Offset(math.sin(u * math.pi * 3) * 40, -math.sin(u * math.pi) * 220);
      comet.add(p);
      if (comet.length > 18) {
        comet.removeAt(0);
      }
      if (u >= 1) {
        _cometT = -1;
        comet.clear();
        burst = 1;
        canvasGlow = 1;
        brushHeld = true;
        brushTip = demoLetter.color;
        for (final Color col in <Color>[for (final PaintLetter l in letterSet) l.color]) {
          fx.sparkle(to, 16, color: col, speed: 420);
        }
        fx.ring(to, 40, 420, const Color(0xFFFFE27A));
        fx.ring(to, 20, 300, demoLetter.color);
        fx.sparkle(handPoint, 12, color: const Color(0xFFFFF2A8));
        sound.play(PaintSfx.activate);
        sound.play(PaintSfx.splat);
        sound.later(.2, PaintSfx.hint);
        _beat('boardMagic');
      }
    }
    if (burst > 0) {
      burst = math.max(0, burst - dt / 1.8);
      outline = math.min(1, outline + dt / .9);
    }
    brushGlow = brushHeld ? math.max(0, brushGlow - dt) : (brushGlow > 0 ? math.min(1, brushGlow + dt * 2) : 0);
    potPuff = math.max(0, potPuff - dt * 2);
    starPop = math.max(0, starPop - dt * 2.5);
    canvasGlow = math.max(0, canvasGlow - dt * .8);
    if (_lockT > 0) {
      _lockT -= dt;
      if (_lockT <= 0) {
        locked = false;
      }
    }
    // The zap from the brush to the pot, then the pot wakes.
    if (_zapT >= 0) {
      _zapT += dt;
      if (_zapT >= .45 && potAwake == 0) {
        potAwake = .01;
        potPuff = 1;
        fx.sparkle(L.pot + const Offset(0, -20), 16, color: const Color(0xFFFFE27A));
        fx.ring(L.pot, 30, 160, const Color(0xFFFFD24A));
        sound.play(PaintSfx.activate);
        sound.bed(PaintSfx.potBubbles, fade: 1.2);
        sound.bed(PaintSfx.ambMagic, fade: 2);
        _beat('potAwake');
      }
      if (_zapT > 1) {
        _zapT = -1;
      }
    }
    if (potAwake > 0) {
      potAwake = math.min(1, potAwake + dt / .8);
      magic = math.min(1, magic + dt / 1.5);
    }
    // Bubbles.
    for (final PaintBubble b in bubbles) {
      b.st += dt;
      final double bob = math.sin(t * 1.8 + b.home.dx * .0 + b.delay * 7) * 7;
      switch (b.state) {
        case 'rise':
          final double u = ((b.st - b.delay) / .9).clamp(0.0, 1.0);
          final double e = 1 - math.pow(1 - u, 3).toDouble();
          b.pos = Offset.lerp(b.from, b.home, e)! + Offset(0, -math.sin(u * math.pi) * 60);
          b.alpha = (u * 3).clamp(0.0, 1.0);
          if (u >= 1) {
            b
              ..state = 'idle'
              ..st = 0;
          }
        case 'idle':
          b.pos = b.home + Offset(0, bob);
        case 'wobble':
          final double k = math.max(0, 1 - b.st / .9);
          b.pos = b.home + Offset(math.sin(b.st * 30) * 14 * k, bob);
          if (b.st >= .9) {
            b
              ..state = 'idle'
              ..st = 0;
          }
        case 'fly':
          final double u = (b.st / .5).clamp(0.0, 1.0);
          final Offset to = brushTipPoint;
          b.pos = Offset.lerp(b.flyFrom, to, u)! + Offset(0, -math.sin(u * math.pi) * 120);
          if (u >= 1) {
            b.state = 'popped';
            brushTip = b.letter.color;
            fx.sparkle(to, 18, color: b.letter.color);
            fx.ring(to, 20, 120, b.letter.color);
            sound.play(PaintSfx.pop, gain: .8);
            // Hear it once more, then praise, then he paints.
            voice.say(b.letter.sound, again: true);
            voice.say(<PaintVoice>[PaintVoice.good1, PaintVoice.good2, PaintVoice.good3][round % 3]);
            _painting = PaintRegion.values[round];
            thaloob.play('paintDab');
          }
        case 'gone':
          b.alpha = math.max(0, b.alpha - dt * 2.5);
          b.pos = b.pos + Offset(0, -60 * dt);
      }
      final bool hinting = b.letter == target && hintT > 0;
      final bool only = b.letter == target && wrongs >= simplifyAfter && b.state != 'popped';
      b.glow = hinting ? (math.sin(t * 8) * .5 + .5) : (only ? .6 + math.sin(t * 5) * .3 : math.max(0, b.glow - dt * 2));
    }
    hintT = math.max(0, hintT - dt);
    // Paint blob → canvas → region fills.
    if (_blobT >= 0 && _painting != null) {
      _blobT += dt;
      if (_blobT >= .55) {
        _blobT = -1;
        _paintT = 0;
        final Offset at = regionPoint(_painting!);
        fx.sparkle(at, 16, color: _painting!.letter.color);
        fx.ring(at, 16, 110, _painting!.letter.color);
        sound.play(PaintSfx.splat);
        sound.later(.12, PaintSfx.brush);
        canvasGlow = .8;
      }
    }
    if (_paintT >= 0 && _painting != null) {
      _paintT += dt;
      painted[_painting!] = (_paintT / .9).clamp(0.0, 1.0);
      if (_paintT >= .9) {
        _paintT = -1;
        stars = painted.values.where((double v) => v >= 1).length;
        starPop = 1;
        _beat('painted:${_painting!.name}');
        events?.event('round_complete', <String, Object?>{'round': round, 'stars': stars});
        // The region is painted: the next start point is the next round
        // (or the finale), even before the stage interlude.
        _checkpoint(next: round + 1);
        _painting = null;
        // Celebration: a real backflip.
        flips++;
        _beat('flip');
        thaloob.play('paintFlip');
        sound.later(.25, PaintSfx.stage, gain: .6);
      }
    }
    // Intro bubbles fly into the canvas.
    if (phase == PaintPhase.alive || phase == PaintPhase.bye) {
      alive = math.min(1, alive + dt / 1.5);
    }
    if (phase == PaintPhase.bye && fade > 0) {
      fade = math.min(1, fade + dt / .8);
    }
  }

  // ------------------------------------------------------------ direction

  void _direct(double dt) {
    final FoxActor a = thaloob.actor;
    final PaintLayout L = layout;
    switch (phase) {
      case PaintPhase.idle:
      case PaintPhase.done:
      case PaintPhase.drag:
      case PaintPhase.tired:
        return;
      case PaintPhase.explain:
        if (heard(PaintVoice.explain) && voice.idle && !a.busy && phaseT > 1) {
          _setPhase(PaintPhase.meet);
          introStep = 0;
          _spawn(letterSet, shuffle: false);
          voice.say(PaintVoice.meet);
          thaloob.mark('swarm', L.bubbleArea.center);
          thaloob.play('balloonPoint', 'swarm');
        }
      case PaintPhase.meet:
        _directMeet(dt);
      case PaintPhase.demo:
        if (!_heardSent && voice.spoke(demoLetter.sound) && voice.idle) {
          _heardSent = true;
          a.cue('heard');
        }
      case PaintPhase.magic:
        if (burst <= 0 && _cometT < 0 && heard(PaintVoice.found) && voice.idle && !a.busy && phaseT > 1.5) {
          _setPhase(PaintPhase.yourTurn);
          thaloob.homeWorldX = L.thaloubX;
          thaloob.play('hello');
        }
      case PaintPhase.yourTurn:
        final bool home = (thaloob.worldX - L.thaloubX).abs() < 24 && !a.loco.on;
        if (home && !voice.requested(PaintVoice.yourTurn) && !a.busy) {
          voice.say(PaintVoice.yourTurn);
          thaloob.play('yourTurn');
        }
        if (heard(PaintVoice.yourTurn) && voice.idle && !a.busy) {
          final _PaintResume? saved = _pendingResume;
          if (saved != null) {
            _pendingResume = null;
            _continueSavedRound(saved);
          } else {
            _startRound(0);
          }
        }
      case PaintPhase.round:
        _directRound(dt);
      case PaintPhase.stage:
        final PaintVoice v = stageOf(round + 1) == 1 ? PaintVoice.stage2 : PaintVoice.stage3;
        if (heard(v) && voice.idle && !a.busy && phaseT > 1.2) {
          _startRound(round + 1);
        }
      case PaintPhase.finale:
        if (heard(PaintVoice.done) && voice.idle && !a.busy && phaseT > 1.5) {
          _setPhase(PaintPhase.alive);
          sound.play(PaintSfx.reveal);
          voice.say(PaintVoice.alive);
          thaloob.mark('letter', L.canvas.center);
          thaloob.play('discover');
          _finaleStep = 0;
        }
      case PaintPhase.alive:
        _directAlive(dt);
      case PaintPhase.bye:
        _confT -= dt;
        if (_confT <= 0 && phaseT < 2.4) {
          _confT = .5;
          fx.confetti(Offset(L.canvas.center.dx + (_rnd.nextDouble() - .5) * 300, -20), 26);
        }
        if (heard(PaintVoice.goodbye) && voice.idle && !a.busy && phaseT > 2.5) {
          if (fade == 0) {
            fade = .01;
            sound.stopAll();
          }
          if (fade >= 1 && !finishing) {
            finishing = true;
            _setPhase(PaintPhase.done);
            events?.event('game_complete', <String, Object?>{'stars': stars});
            Future<void>.delayed(const Duration(milliseconds: 300), () => onComplete?.call());
          }
        }
    }
  }

  void _directMeet(double dt) {
    // Each bubble sings its sound in turn (رَ، سَ، مَ), glowing and bouncing.
    final List<PaintLetter> order = letterSet;
    if (introStep == 0 && heard(PaintVoice.meet) && bubbles.every((PaintBubble b) => b.state == 'idle')) {
      introStep = 1;
      for (final PaintLetter l in order) {
        voice.say(l.sound);
      }
    }
    for (final PaintBubble b in bubbles) {
      if (voice.now == b.letter.sound) {
        if (b.glow < .9) {
          fx.sparkle(b.pos, 8, color: b.letter.color);
          thaloob.mark('target', b.pos);
        }
        final Offset sp = thaloob.worldToStage(b.pos);
        thaloob.actor.look = () => sp;
        b.glow = 1;
        b.pos = b.home + Offset(0, -math.sin(t * 10).abs() * 16);
      }
    }
    if (introStep == 1 && order.every((PaintLetter l) => voice.spoke(l.sound)) && voice.idle && !thaloob.actor.busy) {
      introStep = 2;
      _beat('soundsHeard');
      _setPhase(PaintPhase.demo);
      final PaintBubble sa = _demoBubble!;
      // He'll walk to just below the سَ bubble and tap it.
      thaloob.homeWorldX = sa.home.dx - 70;
      thaloob.mark('target', sa.pos);
      voice.say(PaintVoice.demo);
      voice.say(demoLetter.sound);
      thaloob.play('paintDemo');
    }
  }

  void _spawn(List<PaintLetter> letters, {bool shuffle = true, List<PaintLetter>? fixed}) {
    final List<Offset> sl = layout.slots(letters.length);
    final List<PaintLetter> order = List<PaintLetter>.of(fixed ?? letters);
    if (fixed != null) {
      shuffle = false;
    }
    if (shuffle) {
      // A fresh arrangement each round; the answer never sits where the last
      // answer sat (so position never gives it away).
      for (int tries = 0; tries < 12; tries++) {
        order.shuffle(_rnd);
        final int ti = order.indexOf(target!);
        if (ti != _lastSlot) {
          _lastSlot = ti;
          break;
        }
      }
    }
    if (shuffle) {
      targetSlots.add(order.indexOf(target!));
    }
    bubbles
      ..clear()
      ..addAll(<PaintBubble>[
        for (int i = 0; i < order.length; i++) PaintBubble(order[i], sl[i], layout.pot + const Offset(0, -10), i * .18)..pos = layout.pot,
      ]);
    potPuff = 1;
    sound.play(PaintSfx.bubblesRise);
  }

  void _startRound(int r, {List<PaintLetter>? order}) {
    round = r;
    wrongs = 0;
    hints = 0;
    idleT = 0;
    hintT = 0;
    canTap = false;
    locked = false;
    _asked = false;
    _listenCued = false;
    _roundDone = false;
    _setPhase(PaintPhase.round);
    _beat('round$r:${target!.name}');
    _spawn(rounds[r].$2, fixed: order);
    _checkpoint();
    final FoxActor a = thaloob.actor;
    a.mood = 'attentive';
    thaloob.mark('letter', layout.bubbleArea.center);
    thaloob.play('explain');
  }

  void _directRound(double dt) {
    final FoxActor a = thaloob.actor;
    // Ask once the bubbles have settled.
    if (!_asked && bubbles.every((PaintBubble b) => b.state != 'rise')) {
      _asked = true;
      events?.prompt(_pid, item: target!.name);
      canTap = true;
      voice.say(<PaintVoice>[PaintVoice.find1, PaintVoice.find2, PaintVoice.find3][round % 3]);
      voice.say(target!.sound, again: true);
    }
    // When the prompt is done: his turn to listen (cups an ear at the child).
    if (_asked && !_listenCued && voice.idle && !_roundDone && !a.busy) {
      _listenCued = true;
      thaloob.mark('letter', layout.replay);
      thaloob.play('earListen');
    }
    // Hint after a quiet spell.
    if (canTap && !locked && !_roundDone && voice.idle) {
      idleT += dt;
      if (idleT >= hintAfter) {
        idleT = 0;
        hints++;
        totalHints++;
        hintT = 3;
        _beat('hint$hints');
        events?.hint(_pid);
        sound.play(PaintSfx.hint);
        voice.say(PaintVoice.hint);
        voice.say(target!.sound);
        thaloob.play('balloonPoint', 'target');
      }
    }
    if (autoPlay) {
      _autoTap();
    }
    // Round over: the region is painted and everyone is quiet.
    if (_roundDone && _painting == null && _paintT < 0 && _blobT < 0 && voice.idle && !a.busy && painted[PaintRegion.values[round]] == 1) {
      bubbles.clear();
      if (round == rounds.length - 1) {
        _setPhase(PaintPhase.finale);
        canvasGlow = 1;
        sound.play(PaintSfx.complete);
        voice.say(PaintVoice.done);
        thaloob.mark('target', layout.canvas.center);
        thaloob.play('balloonWow');
      } else if (stageOf(round + 1) != stageOf(round)) {
        _setPhase(PaintPhase.stage);
        potPuff = 1;
        sound.play(PaintSfx.stage);
        fx.ring(layout.pot, 30, 200, const Color(0xFFFFE27A));
        if (stageOf(round + 1) == 1) {
          voice.say(PaintVoice.stage2);
          thaloob.play('balloonCheer');
        } else {
          voice.say(PaintVoice.stage3);
          thaloob.mark('letter', layout.bubbleArea.center);
          thaloob.play('explain');
        }
      } else {
        _startRound(round + 1);
      }
    }
  }

  void _directAlive(double dt) {
    final FoxActor a = thaloob.actor;
    // 0: the painting wakes; 1: the three letters rise out of it and each
    // sings its sound; 2: fanfare and goodbye.
    if (_finaleStep == 0 && heard(PaintVoice.alive) && voice.idle && alive >= 1) {
      _finaleStep = 1;
      voice.say(PaintVoice.champion);
      for (final PaintLetter l in letterSet) {
        voice.say(l.sound);
      }
      thaloob.play('balloonCheer');
      sound.play(PaintSfx.bubblesRise, gain: .8);
    }
    if (_finaleStep == 1 && voice.idle && heard(PaintVoice.champion) && !a.busy) {
      _finaleStep = 2;
      _setPhase(PaintPhase.bye);
      sound.play(PaintSfx.fanfare);
      sound.later(.25, PaintSfx.pop);
      sound.later(.45, PaintSfx.confetti);
      voice.say(PaintVoice.goodbye);
      thaloob.play('goodbye');
    }
  }

  /// The finale letters rising from the painting (0 hidden … 1 up), and
  /// which one is singing.
  double get finaleLetters => phase == PaintPhase.alive ? (_finaleStep >= 1 ? 1 : 0) : (phase == PaintPhase.bye ? 1 : 0);

  // ------------------------------------------------------------ autopilot

  double _autoT = 0;

  /// Simulator verification only: taps like a child would, through
  /// [tapAt]. Round 1 listens again first; round 2 tries a wrong bubble
  /// once; round 3 waits for the hint; round 5 misses twice (so the choice
  /// simplifies); the rest answer.
  void _autoTap() {
    if (!canTap || locked || _roundDone || !voice.idle) {
      _autoT = 0;
      return;
    }
    _autoT += 1 / 60;
    if (_autoT < 1.2) {
      return;
    }
    final PaintBubble? right = _targetBubble;
    PaintBubble? wrongB;
    for (final PaintBubble b in bubbles) {
      if (b.letter != target && b.state == 'idle') {
        wrongB = b;
      }
    }
    if (round == 0 && replays == 0) {
      debugPrint('[Paint] autoplay: listen again');
      tapAt(layout.replay);
    } else if (round == 1 && wrongs == 0 && wrongB != null) {
      debugPrint('[Paint] autoplay: tap ${wrongB.letter.name} (wrong)');
      tapAt(wrongB.home);
    } else if (round == 2 && hints == 0) {
      return;
    } else if (round == 4 && wrongs < 2 && wrongB != null) {
      debugPrint('[Paint] autoplay: tap ${wrongB.letter.name} (wrong)');
      tapAt(wrongB.home);
    } else if (right != null && right.state == 'idle') {
      debugPrint('[Paint] autoplay: tap ${right.letter.name}');
      tapAt(right.home);
    }
    _autoT = 0;
  }

  @visibleForTesting
  void paintStage(Canvas canvas) {
    _Back(this).render(canvas);
    thaloob.render(canvas);
    _Front(this).render(canvas);
    _Hud(this).render(canvas);
  }
}

class _Back extends Component {
  _Back(this.g);
  final PaintGame g;

  @override
  void render(Canvas canvas) {
    final PaintLayout L = g.layout;
    PaintArt.workshop(canvas, L, g.t);
    // The living painting grows a little toward the middle at the end.
    final double z = Curves.easeOutCubic.transform(g.alive.clamp(0.0, 1.0));
    canvas.save();
    if (z > 0) {
      // Grows a little where it stands (the right side stays free for the
      // singing letters, the top for the stars).
      final Offset c = L.canvas.center + const Offset(0, 40);
      canvas.translate(c.dx, c.dy);
      canvas.scale(1 + .14 * z);
      canvas.translate(-c.dx, -c.dy);
    }
    canvas.translate(g.boardCx - L.canvas.center.dx, 0);
    PaintArt.easel(canvas, L, g.t, outline: g.outline, paint: g.painted, glow: math.max(g.canvasGlow, g.alive * .6), alive: g.alive, wheel: g.wheel, burst: g.burst, wobble: g.boardPlaced ? 0 : .5);
    canvas.restore();
    PaintArt.pot(canvas, L.pot, g.t, awake: g.potAwake, puff: g.potPuff);
    PaintArt.lanterns(canvas, L, g.t);
  }
}

class _Front extends Component {
  _Front(this.g);
  final PaintGame g;

  @override
  void render(Canvas canvas) {
    final PaintLayout L = g.layout;
    final FoxActor a = g.thaloob.actor;
    if (g.brushHeld && a.spin == 0 && !a.airborne) {
      PaintArt.brush(canvas, g.handPoint, g.brushAngle, tip: g.brushTip);
    }
    // The rope while he hauls the board (and slack on the floor after).
    if (g.phase == PaintPhase.drag || (g.phase == PaintPhase.tired && g.phaseT < 1.2)) {
      PaintArt.rope(canvas, g.handPoint, L.handle(g.boardCx), g.ropeSlack + (g.phase == PaintPhase.tired ? 1 : 0));
    }
    if (g.comet.isNotEmpty) {
      PaintArt.comet(canvas, g.comet);
    }
    // The zap from brush to pot.
    if (g._zapT >= 0 && g._zapT < .5) {
      final double u = (g._zapT / .45).clamp(0.0, 1.0);
      final Offset a = g.brushTipPoint, b = L.pot;
      for (int i = 0; i < 8; i++) {
        final double v = (u - i * .06).clamp(0.0, 1.0);
        final Offset p = Offset.lerp(a, b, v)! + Offset(0, -math.sin(v * math.pi) * 120);
        canvas.drawCircle(p, 9 - i.toDouble(), Paint()..color = Color.fromRGBO(255, 232, 140, 1 - i / 9));
      }
    }
    for (final PaintBubble b in g.bubbles) {
      if (b.state == 'popped') {
        continue;
      }
      final double sq = b.state == 'wobble' ? math.sin(b.st * 30) * .08 * math.max(0, 1 - b.st / .9) : 0;
      PaintArt.bubble(canvas, b.pos, b.letter, neutral: g.neutral, alpha: b.alpha, glow: b.glow, squash: sq, rot: b.state == 'wobble' ? math.sin(b.st * 24) * .15 : math.sin(g.t * 1.2 + b.delay * 9) * .05);
    }
    // The paint blob flying to the canvas.
    if (g._blobT >= 0 && g._painting != null) {
      final double u = (g._blobT / .55).clamp(0.0, 1.0);
      final Offset to = g.regionPoint(g._painting!);
      final Offset p = Offset.lerp(g._blobFrom, to, u)! + Offset(0, -math.sin(u * math.pi) * 140);
      PaintArt.blob(canvas, p, g._painting!.letter.color, 1.2 - u * .4);
    }
    // The three letters rising out of the living painting.
    if (g.finaleLetters > 0) {
      final List<PaintLetter> ls = g.letterSet;
      final Rect a = L.bubbleArea;
      final Offset c = Offset(a.center.dx, 330);
      final double gap = math.min(140, a.width / 3);
      for (int i = 0; i < 3; i++) {
        final PaintLetter l = ls[i];
        final bool singing = g.voice.now == l.sound;
        final double hop = singing ? -math.sin(g.t * 10).abs() * 26 : math.sin(g.t * 2 + i) * 6;
        // Right to left, as Arabic reads: رَ … سَ … مَ.
        final Offset p = c + Offset((1 - i) * gap, hop);
        PaintArt.bubble(canvas, p, l, r: singing ? 74 : 62, glow: singing ? 1 : .3);
      }
    }
    g.fx.render(canvas);
    PaintArt.workshopFront(canvas, L, g.t);
  }
}

class _Hud extends Component {
  _Hud(this.g);
  final PaintGame g;

  @override
  void render(Canvas canvas) {
    final PaintLayout L = g.layout;
    if (g.phase.index >= PaintPhase.yourTurn.index) {
      PaintArt.stars(canvas, L.stars, g.stars, g.t, pop: g.starPop);
    }
    if (g.phase == PaintPhase.round) {
      PaintArt.replay(canvas, L.replay, g.t, playing: g.soundPlaying, nudge: g.hints > 0 && g.voice.idle ? 1 : 0);
      final PaintBubble? tb = g._targetBubble;
      if (g.hints >= 2 && g.hintT > 0 && tb != null) {
        PaintArt.hand(canvas, tb.pos + const Offset(0, 40), g.t);
      }
    }
    if (g.fade > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, L.w, L.h), Paint()..color = Color.fromRGBO(255, 255, 255, g.fade));
    }
    // Home.
    final EdgeInsets inset = g.safeWorld;
    final double r = g.hudBtnRadius;
    final Offset hc = Offset(inset.left + r + 13, inset.top + r + 13);
    g.exitGuard.paint(canvas, hc, r);
    canvas.drawCircle(hc, r, Paint()..color = AppColors.letterRaDeep);
    final Path home = Path()
      ..moveTo(hc.dx, hc.dy - r * .35)
      ..lineTo(hc.dx - r * .38, hc.dy - r * .05)
      ..lineTo(hc.dx - r * .38, hc.dy + r * .35)
      ..lineTo(hc.dx + r * .38, hc.dy + r * .35)
      ..lineTo(hc.dx + r * .38, hc.dy - r * .05)
      ..close();
    canvas.drawPath(home, Paint()..color = const Color(0xFFFFFFFF));
  }
}

/// A validated Step 7 checkpoint.
class _PaintResume {
  const _PaintResume({
    required this.next,
    required this.stars,
    required this.flips,
    required this.totalWrongs,
    required this.totalHints,
    required this.replays,
    required this.lastSlot,
    this.order,
    this.wrongs = 0,
  });

  final int next, stars, flips, totalWrongs, totalHints, replays, lastSlot, wrongs;
  final List<PaintLetter>? order;

  static final Map<String, PaintLetter> _letters = <String, PaintLetter>{for (final PaintLetter l in PaintLetter.values) l.name: l};

  /// Null unless [c] is a complete, consistent Step 7 checkpoint.
  static _PaintResume? parse(GameCheckpoint c) {
    final int nRounds = PaintGame.kRounds.length;
    if (c.stateVersion != PaintGame.checkpointVersion || c.nextRound < 0 || c.nextRound > nRounds) {
      return null;
    }
    final Map<String, Object?> m = c.state;
    final int? stars = CheckpointRead.integer(m, 'stars', max: nRounds);
    final int? flips = CheckpointRead.integer(m, 'flips', max: 1000);
    final int? tw = CheckpointRead.integer(m, 'total_wrongs', max: 1000);
    final int? th = CheckpointRead.integer(m, 'total_hints', max: 1000);
    final int? rp = CheckpointRead.integer(m, 'replays', max: 1000);
    final Object? ls = m['last_slot'];
    // One star per painted region, one region per finished round.
    if (stars == null || stars != c.nextRound || flips == null || tw == null || th == null || rp == null || ls is! int || ls < -1 || ls > 2) {
      return null;
    }
    if (!m.containsKey('order')) {
      return _PaintResume(next: c.nextRound, stars: stars, flips: flips, totalWrongs: tw, totalHints: th, replays: rp, lastSlot: ls);
    }
    if (c.nextRound >= nRounds) {
      return null;
    }
    final List<String>? keys = CheckpointRead.strings(m, 'order', maxLength: 3);
    final int? wrongs = CheckpointRead.integer(m, 'wrongs', max: 1000);
    if (keys == null || wrongs == null || keys.any((String k) => !_letters.containsKey(k))) {
      return null;
    }
    final List<PaintLetter> order = <PaintLetter>[for (final String k in keys) _letters[k]!];
    // Exactly this round's bubbles, in any arrangement.
    final List<PaintLetter> want = List<PaintLetter>.of(PaintGame.kRounds[c.nextRound].$2);
    final List<String> a = order.map((PaintLetter l) => l.name).toList()..sort();
    final List<String> b = want.map((PaintLetter l) => l.name).toList()..sort();
    if (a.join() != b.join()) {
      return null;
    }
    return _PaintResume(next: c.nextRound, stars: stars, flips: flips, totalWrongs: tw, totalHints: th, replays: rp, lastSlot: ls, order: order, wrongs: wrongs);
  }
}

