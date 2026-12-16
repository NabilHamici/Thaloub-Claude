import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, BuildContext, EdgeInsets, MediaQuery;

import '../../app/theme/app_colors.dart';
import '../../character/thaloub_actor/thaloub_actor_component.dart';
import '../../core/analytics/learning_events.dart';
import '../../core/arabic/arabic_joining.dart';
import '../../core/audio/audio_manager.dart';
import '../../data/content_pack/content_pack.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../common/design_camera.dart';
import '../common/exit_guard.dart';
import '../common/hand_guide.dart';
import '../common/skin_tint.dart';
import '../common/voice_line_director.dart';
import '../content/engine_content.dart' show packLetter;
import '../engine_registry.dart';
import '../paint/paint_art.dart' show PaintArt;
import '../paint/paint_voice.dart';
import '../sa_balloons/sa_balloons.dart' show BalloonFx;
import 'join_art.dart';
import 'join_pond.dart';
import 'join_sfx.dart';
import 'join_voice.dart';
import 'join_voice_mouth.dart';

enum JoinPhase {
  idle,

  // —— Intro ——
  /// Thaloub races in, tests the old bridge, it collapses into the river.
  arrive,

  /// "Oh! The bridge broke!" — he peeks at the water.
  broken,

  /// He spots the glowing reed pen and pulls it out of the bank.
  qalam,

  /// Two letter stones rise; "letters that hold hands make a bridge".
  explain,

  /// He links سَ → مَ himself: the ink holds, they fuse into a bridge block.
  demoJoin,

  /// He tries رَ → سَ: the ink snaps and he nearly falls in. "رَ doesn't
  /// hold the hand of the letter after it."
  demoTry,

  /// "Your turn!"
  yourTurn,

  // —— Game ——
  round,

  // —— Finale ——
  /// The last word رَسَمَ shines above the river.
  word,

  /// The bridge is whole; he runs across.
  cross,

  /// Far bank: the pen is planted, cartwheels, ink fireworks.
  celebrate,
  bye,
  done,
}

/// One round: the letter stones (right to left, as read) and Thaloub's ask.
class JoinRound {
  const JoinRound(this.letters, this.prompt);
  final List<PaintLetter> letters;
  final JoinVoice prompt;

  /// Can link [k] (stone k → stone k+1) hold? Only رَ can't hold the hand
  /// of the letter after it.
  /// Link k holds when the Unicode joining types connect the pair (PDF
  /// p13, p22): ر, د, ز, و … never hold the letter after them.
  bool holds(int k) => ArabicJoining.connects(letters[k].glyph, letters[k + 1].glyph);

  /// A round with nothing to join: the child tries the link to discover it.
  bool get discovery => !List<int>.generate(letters.length - 1, (int k) => k).any(holds);
}

/// A floating letter stone.
class JoinStone {
  JoinStone(this.letter, this.home, this.delay);
  final PaintLetter letter;
  Offset home;
  final double delay;
  Offset pos = Offset.zero;

  /// rise → idle → (wobble → idle) | sink | gone.
  String state = 'rise';
  double st = 0, alpha = 1, glow = 0, hop = 0;
  bool splashed = false;
}

/// Path step 8 — «جِسْرُ الحُروف»: link letter stones with magic ink. Letters
/// that hold hands (سَ، مَ) fuse into a bridge block; رَ never holds the
/// hand of the letter after it, so its link snaps. Five rounds rebuild the
/// broken bridge; the last makes the word رَسَمَ.
class JoinGame extends FlameGame with TapCallbacks, DragCallbacks {
  /// The home button needs a second tap (PDF p5: no accidental exit).
  final ExitGuard exitGuard = ExitGuard();

  JoinGame({ContentPack? pack, this.onComplete, this.onHome, this.reduceMotion = false, this.resume, this.onCheckpoint, this.events})
      : _content = _bindJoin(pack);

  final _JoinContent _content;
  ContentActivity get activity => _content.activity;
  String get engineId => EngineIds.waslMagic;
  String get skin => activity.skin;
  String get contentVersion => activity.contentVersion;
  List<JoinRound> get rounds => _content.rounds;
  static List<JoinRound> get kRounds => _bindJoin(null).rounds;

  /// A saved position to continue from (SAVE-01). Ignored unless it is a
  /// valid Step 8 checkpoint ([acceptsCheckpoint]).
  final GameCheckpoint? resume;

  /// Receives a checkpoint at every safe point (a round starts, a link holds
  /// or snaps, the word stage begins).
  final CheckpointSink? onCheckpoint;

  /// Attempts and learning events (PDF G05 events p13, §11.1 p28). Building
  /// the word is training, never reading evidence (§11.4).
  final LearningEventSink? events;

  /// Prompt id of link [k] in the current round.
  String _pid(int k) => 'join.r$round.l$k';

  final void Function()? onComplete;
  final void Function()? onHome;
  final bool reduceMotion;

  static bool get autoplay => const String.fromEnvironment('JOIN_AUTOPLAY') == '1';
  bool autoPlay = autoplay;

  static const double kWorldU = 1.85;

  /// Seconds without a touch (Thaloub silent) before he helps.
  /// Idle hint (PDF p8: after 4–6 s without action; never in a cold probe).
  static const double hintAfter = 5;

  /// Snapped links in a round before the impossible link is closed off.
  static const int simplifyAfter = 2;

  static const PaintLetter ra = PaintLetter.ra, sa = PaintLetter.sa, ma = PaintLetter.ma;

  /// Intro demonstration pairs. They teach the join rule (رَ never holds the
  /// next letter) and stay with the engine; the five rounds come from the pack.
  static const JoinRound demoA = JoinRound(<PaintLetter>[sa, ma], JoinVoice.demoJoin);
  static const JoinRound demoB = JoinRound(<PaintLetter>[ra, sa], JoinVoice.demoTry);

  /// Thaloub's celebration for a link that holds, by round.
  static const List<String> cheers = <String>['joinTwirl', 'joinDance', 'aha', 'joinCartwheel', 'joinTwirl'];

  final ThaloubActorComponent thaloob = ThaloubActorComponent(worldU: kWorldU, groundY: 600)
    // Bridge hops / cheers (plank steps stay in join_sfx).
    ..enableFoley();

  /// The painted pond (null until loaded, or if it can't be: the procedural
  /// valley is drawn instead).
  ui.Image? backdrop;

  static const String backdropAsset = 'games/join/join_pond_bg.jpg';

  /// Completes once the painting has loaded (or failed to).
  Future<void> backdropLoaded = Future<void>.value();
  final VoiceLineDirector<VoiceLine> voice = VoiceLineDirector<VoiceLine>(tag: 'Join');
  final JoinMixer sound = JoinMixer();
  final BalloonFx fx = BalloonFx();

  /// The guiding hand (demonstrates the gesture; never an answer).
  final HandGuide guide = HandGuide();
  final math.Random _rnd = math.Random(8);

  JoinPhase phase = JoinPhase.idle;
  double t = 0, phaseT = 0;
  bool started = false, finishing = false;

  double worldWidth = 1280, worldHeight = 720;
  Vector2 logicalCanvas = Vector2(1280, 720);
  EdgeInsets safeInsets = EdgeInsets.zero;
  JoinLayout layout = JoinLayout(1280, 720);

  /// Actions deferred to the next frame (a performance must never be
  /// replaced from inside one of its own cues).
  final List<void Function()> _next = <void Function()>[];

  /// Actions due a little later on the game clock (pauses with the game).
  final List<(double, void Function())> _timers = <(double, void Function())>[];

  void _later(double secs, void Function() f) => _timers.add((t + secs, f));

  // —— Story state ——
  double bridgeFall = -1, bridgeSway = 0;
  int _splashed = 0;
  bool qalamHeld = false, qalamPlanted = false;
  double qalamGlow = 1, qalamWiggle = 0;

  /// How far the stuck pen has been loosened by Thaloub's heaves (0…3): it
  /// inches up out of the rock and shakes harder with each tug.
  int qalamLoose = 0;
  Offset? _plantAt;
  final List<(Offset, double)> _splashes = <(Offset, double)>[];
  int _demoStep = 0;

  /// The built bridge: per segment, its letter groups (null = not built).
  final List<List<List<PaintLetter>>?> deck = List<List<List<PaintLetter>>?>.filled(JoinLayout.segments, null);
  final List<double> deckLand = List<double>.filled(JoinLayout.segments, 0);
  final List<double> deckGlow = List<double>.filled(JoinLayout.segments, 0);
  final List<double> deckBounce = List<double>.filled(JoinLayout.segments, 0);

  /// Each stone surfacing (0 under water → 1 in place).
  final List<double> deckRise = List<double>.filled(JoinLayout.segments, 1);

  /// The magic link from stone i to the one before it, flaring as it lands.
  final List<double> linkGlow = List<double>.filled(JoinLayout.segments, 0);

  /// The old cracked stones still standing when Thaloub arrives (they sink).
  static const List<int> oldStones = <int>[0, 2, 3];

  // —— Current stones and links ——
  JoinRound? current;
  final List<JoinStone> stones = <JoinStone>[];

  /// Per link k (stone k ↔ k+1): 0 untouched, 1 holds, −1 snapped.
  final List<int> link = <int>[];

  /// Per link: fused (0 → 1) once it holds.
  final List<double> fuse = <double>[];

  /// Per link: closed off after repeated snaps (simplified).
  final List<bool> blocked = <bool>[];

  /// The ink being drawn by Thaloub (demo) or the autopilot: link index and
  /// progress; the snap animation.
  int _drawK = -1;
  double _drawT = -1;
  int _strainK = -1;
  double _strainT = -1;
  int _snapK = -1;
  double _snapT = -1;
  final List<(int, double)> _solid = <(int, double)>[];

  /// The child's finger: the stone the ink starts from and where it is.
  int dragFrom = -1;
  Offset dragAt = Offset.zero;
  int? selected;

  /// Pieces flying from the river into the bridge.
  double _flightT = -1;
  int _flightSeg = -1;
  List<List<PaintLetter>> _flightGroups = <List<PaintLetter>>[];
  Rect _flightFrom = Rect.zero;

  // —— Round state ——
  int round = -1;
  int stars = 0;
  double starPop = 0;
  bool canTap = false, locked = false, _asked = false, _roundDone = false, _landed = false;
  double _lockT = 0, idleT = 0, hintT = 0, _afterLand = -1;
  int wrongs = 0, hints = 0;

  // —— Finale ——
  double banner = 0, fade = 0, _fireT = 0;
  int _finaleStep = 0;

  /// Lines cut short by backgrounding: treated as said so the story moves on.
  final Set<JoinVoice> _interrupted = <JoinVoice>{};

  @visibleForTesting
  final List<String> beats = <String>[];
  @visibleForTesting
  int replays = 0, totalWrongs = 0, totalHints = 0, joins = 0, snaps = 0, soundTaps = 0;

  @override
  Color backgroundColor() => const Color(0xFF9FD2FF);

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
    // Not awaited: the game never waits on the decode (the painting shows
    // the moment it is ready, a fraction of a second after opening).
    images.prefix = 'assets/';
    backdropLoaded = images.load(backdropAsset).then((ui.Image i) {
      backdrop = i;
    }).catchError((Object e) {
      debugPrint('[Join] backdrop not loaded ($e): plain pond colour');
    });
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
    layout = JoinLayout(worldWidth, worldHeight, left: s.left, right: s.right);
    if (!started) {
      thaloob.actor.ground = layout.floor / thaloob.k;
    }
    // Stones keep their places if the screen changes size mid-round.
    if (stones.isNotEmpty) {
      final List<Offset> sl = layout.tiles(stones.length);
      for (int i = 0; i < stones.length; i++) {
        stones[i].home = sl[i];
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

  /// Where Thaloub stands during the game (near the edge of his bank).
  double get standX => layout.standX;

  void _beat(String b) {
    beats.add(b);
    debugPrint('[Join] $b');
  }

  void _setPhase(JoinPhase p) {
    phase = p;
    phaseT = 0;
    _beat(p.name);
  }

  bool heard(JoinVoice v) => voice.spoke(v) || _interrupted.contains(v);

  bool get _settled => stones.every((JoinStone s) => s.state != 'rise');

  /// True while a letter sound is playing (the replay button ripples).
  bool get soundPlaying => voice.now is LetterSoundLine;

  // ------------------------------------------------------------ lifecycle

  void start() {
    if (started) {
      return;
    }
    started = true;
    events?.event('wasl_start', <String, Object?>{'resume': resume?.nextRound});
    t = 0;
    voice.reset();
    final FoxActor a = thaloob.actor;
    a.reset();
    thaloob.fx.clear();
    final double startX = worldWidth - safeWorld.right + 140;
    a.ground = layout.floor / thaloob.k;
    thaloob.place(startX, view: 'side', facingDir: -1);
    thaloob.homeWorldX = layout.thaloubX;
    a.onCue = _onCue;
    a.loco.onPlant = (String foot) => sound.play(JoinSfx.step, gain: (foot == 'L' ? 1.1 : .9) * (_onBridge ? 1.3 : .6));
    sound.bed(JoinSfx.ambStream, fade: 2);
    sound.bed(JoinSfx.ambWaterfall, fade: 3);
    sound.bed(JoinSfx.ambBirds, fade: 3);
    final _JoinResume? res = resume == null ? null : _JoinResume.parse(resume!);
    if (res != null) {
      _restore(res);
      return;
    }
    _marks();
    _setPhase(JoinPhase.arrive);
    voice.say(JoinVoice.hurry);
    thaloob.play('joinArrive');
  }

  // ------------------------------------------------------------ checkpoints

  /// Format of Step 8 checkpoints.
  static const int checkpointVersion = 1;

  /// Whether [c] is a Step 8 checkpoint this version can restore.
  static bool acceptsCheckpoint(GameCheckpoint c) => _JoinResume.parse(c) != null;

  /// The checkpoint for the current position: round [round] (0–4) with the
  /// links made so far, or 5 = the five rounds are done and the word stage
  /// (رَسَمَ, then the last flight and the crossing) follows.
  @visibleForTesting
  GameCheckpoint snapshot({int? next}) {
    final int n = next ?? round;
    final bool inRound = n < rounds.length && current != null && round == n;
    // Built segments: 0 (the demo) + one per round that has landed. At the
    // word stage (n = 5) the last segment has not landed yet.
    final int built = math.min(n, rounds.length - 1) + 1;
    return GameCheckpoint(
      stateVersion: checkpointVersion,
      nextRound: n,
      roundsCompleted: n,
      state: <String, Object?>{
        'stars': stars,
        'deck': <List<List<String>>>[
          for (int i = 0; i < built; i++) <List<String>>[for (final List<PaintLetter> g in deck[i] ?? const <List<PaintLetter>>[]) <String>[for (final PaintLetter l in g) l.name]],
        ],
        'joins': joins,
        'snaps': snaps,
        'total_wrongs': totalWrongs,
        'total_hints': totalHints,
        'replays': replays,
        if (inRound) 'links': <int>[for (final int v in link) v == 1 ? 1 : 0],
        if (inRound) 'blocked': <int>[for (final bool b in blocked) b ? 1 : 0],
        if (inRound) 'wrongs': wrongs,
      },
    );
  }

  void _checkpoint({int? next}) {
    final GameCheckpoint c = snapshot(next: next);
    _beat('checkpoint:${c.nextRound}');
    onCheckpoint?.call(c);
  }

  /// Rebuilds the pond as it was: the old bridge already fallen, the pen in
  /// Thaloub's hand, the bridge segments built so far, the stars; then the
  /// round with its links (or the word stage). The opening story is not
  /// replayed.
  void _restore(_JoinResume res) {
    bridgeFall = 99;
    _splashed = oldStones.length;
    qalamHeld = true;
    qalamGlow = .25;
    for (int i = 0; i < res.deck.length; i++) {
      deck[i] = res.deck[i];
      deckRise[i] = 1;
    }
    stars = res.stars;
    joins = res.joins;
    snaps = res.snaps;
    totalWrongs = res.totalWrongs;
    totalHints = res.totalHints;
    replays = res.replays;
    thaloob.place(standX, view: 'front');
    thaloob.homeWorldX = standX;
    _marks();
    _beat('restored:${res.next}');
    if (res.next >= rounds.length) {
      // The word stage: the last stones, رَ on its own and سَمَ joined.
      round = rounds.length - 1;
      _spawn(rounds.last);
      for (int k = 0; k < link.length; k++) {
        if (rounds.last.holds(k)) {
          link[k] = 1;
          fuse[k] = 1;
        }
      }
      _roundDone = true;
      _enterWord(rounds.last);
      return;
    }
    _startRound(res.next);
    if (res.links != null) {
      for (int k = 0; k < link.length; k++) {
        if (res.links![k] == 1) {
          link[k] = 1;
          fuse[k] = 1;
        }
        blocked[k] = res.blocked![k] == 1;
      }
      wrongs = res.wrongs;
      // Save the restored links (the round start above saved none).
      _checkpoint();
    }
  }

  bool get _onBridge => thaloob.worldX < layout.bankR && thaloob.worldX > layout.bankL;

  void cancelForExit() {
    guide.stop();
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
      for (final JoinVoice v in JoinVoice.values) {
        if (v.once && voice.requested(v) && !voice.spoke(v)) {
          _interrupted.add(v);
        }
      }
      voice.stop();
      sound.pause();
      _cancelDrag();
      guide.stop();
    } else if (state == AppLifecycleState.resumed) {
      sound.resume();
    } else if (state == AppLifecycleState.detached) {
      cancelForExit();
    }
  }

  // ------------------------------------------------------------ cues

  void _onCue(String c) {
    switch (c) {
      case 'skid':
        sound.play(JoinSfx.whoosh, gain: .6);
      case 'creak':
        bridgeSway = 1;
        sound.play(JoinSfx.creak);
        _beat('creak');
      case 'collapse':
        bridgeFall = 0;
        bridgeSway = 0;
        sound.play(JoinSfx.creak, gain: 1.2);
        sound.play(JoinSfx.snap, gain: .8);
        _beat('collapse');
      case 'shocked':
        _setPhase(JoinPhase.broken);
        voice.say(JoinVoice.broken);
      case 'grab':
        sound.play(JoinSfx.tap, gain: .6);
      case 'tug':
        qalamWiggle = 1;
        qalamLoose = math.min(3, qalamLoose + 1);
        sound.play(JoinSfx.creak, gain: .5);
      case 'pop':
        qalamHeld = true;
        qalamGlow = 1;
        fx.sparkle(layout.qalam + const Offset(0, -30), 18, color: const Color(0xFFFFE27A));
        fx.ring(layout.qalam + const Offset(0, -20), 16, 140, const Color(0xFFFFE27A));
        sound.play(JoinSfx.tap);
        sound.play(JoinSfx.sparkle);
        _beat('qalamOut');
      case 'raised':
        fx.sparkle(handPoint, 14, color: const Color(0xFFFFF2A8), speed: 260);
        sound.play(JoinSfx.harp, gain: .6);
      case 'inkStart':
        if (stones.length >= 2) {
          _drawK = 0;
          _drawT = 0;
          sound.bed(JoinSfx.ink, fade: .15);
          _beat('demoInk');
        }
      case 'inkEnd':
        sound.stopBed(JoinSfx.ink, fade: .2);
        if (_drawK >= 0) {
          final int k = _drawK;
          _drawK = -1;
          _drawT = -1;
          _resolve(k, demo: true);
        }
      case 'teeter':
        sound.play(JoinSfx.wobble, gain: 1.2);
      case 'safe':
        sound.play(JoinSfx.tap, gain: .4);
        _beat('safe');
        voice.say(JoinVoice.raAlone);
        _next.add(() {
          final JoinStone? r = _stoneOf(ra);
          thaloob.mark('letter', r?.pos ?? layout.tileCentre);
          thaloob.play('explain');
        });
      case 'bounce':
        deckBounce[0] = 7;
        sound.play(JoinSfx.step, gain: 1.4);
        sound.play(JoinSfx.creak, gain: .35);
      case 'back':
        _beat('backHome');
      case 'hop':
        sound.play(JoinSfx.step, gain: 1.4);
        sound.play(JoinSfx.splash, gain: .25);
      case 'across':
        _finaleStep = 0;
        _setPhase(JoinPhase.celebrate);
        _next.add(() => thaloob.play('joinFinale'));
      case 'plant':
        qalamHeld = false;
        qalamPlanted = true;
        _plantAt = Offset(thaloob.worldX + 50 * thaloob.zoom, thaloob.actor.ground * thaloob.k + 2);
        fx.sparkle(_plantAt!, 16, color: const Color(0xFFFFE27A));
        sound.play(JoinSfx.tap);
      case 'tada':
        _beat('tada');
        sound.play(JoinSfx.fanfare);
        sound.later(.4, JoinSfx.confetti);
        _fireT = 0;
        _finaleStep = 1;
        voice.say(JoinVoice.goodbye);
        _next.add(() => thaloob.play('goodbye'));
      default:
        break;
    }
  }

  // ------------------------------------------------------------ input

  Offset _w(Vector2 canvasPos) {
    final Vector2 p = camera.globalToLocal(canvasPos);
    return Offset(p.x, p.y);
  }

  bool _isHome(Offset w) {
    final EdgeInsets inset = safeWorld;
    final double r = hudBtnRadius;
    return (w - Offset(inset.left + r + 13, inset.top + r + 13)).distance <= r + 8;
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!started) {
      return;
    }
    if (_isHome(_w(event.canvasPosition))) {
      // Two taps within 2 s (the first only arms the button).
      if (!exitGuard.tap()) {
        return;
      }
      finishing = true;
      _beat('home');
      cancelForExit();
      onHome?.call();
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (!started || finishing) {
      return;
    }
    tapAt(_w(event.canvasPosition));
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (started && !finishing) {
      dragStart(_w(event.canvasPosition));
    }
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (dragFrom >= 0) {
      dragMove(_w(event.canvasEndPosition));
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    dragEnd();
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    _cancelDrag();
  }

  bool get _accepting => phase == JoinPhase.round && canTap && !locked && !_roundDone;

  /// Feedback lines scheduled but not yet queued.
  int _pendingVoice = 0;

  /// Nothing said, queued or about to be said.
  bool get quiet => voice.idle && _pendingVoice == 0;

  int _stoneAt(Offset w, {double slack = 1.2}) {
    for (int i = 0; i < stones.length; i++) {
      final JoinStone s = stones[i];
      if ((s.state == 'idle' || s.state == 'wobble') && _free(i) && (w - s.pos).distance <= JoinLayout.tileR * slack) {
        return i;
      }
    }
    return -1;
  }

  /// A stone still on its own (not fused into a block on both sides).
  bool _free(int i) {
    final bool left = i < link.length && link[i] == 1;
    final bool right = i > 0 && link[i - 1] == 1;
    return !(left && right);
  }

  /// A touch at world point [w] (also used by tests and the autopilot):
  /// the replay button, or a stone (hear it; tap two neighbours to link).
  void tapAt(Offset w) {
    if (phase != JoinPhase.round) {
      return;
    }
    if ((w - layout.replay).distance <= JoinLayout.replayR + 12) {
      replay();
      return;
    }
    final int i = _stoneAt(w);
    if (i < 0) {
      if (selected != null) {
        selected = null;
      }
      return;
    }
    guide.stop();
    // While a link snaps or the stones fuse, taps wait (they must not cut
    // Thaloub's feedback short).
    if (!_accepting) {
      return;
    }
    idleT = 0;
    final JoinStone s = stones[i];
    s.hop = 1;
    soundTaps++;
    sound.play(JoinSfx.tap, gain: .7);
    voice.skipQueued();
    if (voice.now != s.letter.sound) {
      voice.say(s.letter.sound);
    }
    _beat('tap:$i:${s.letter.name}');
    if (selected == null || selected == i) {
      selected = selected == i ? null : i;
    } else {
      final int a = selected!;
      selected = null;
      _attempt(a, i);
    }
  }

  /// "Listen again": the round's ask, then every stone's sound, right to
  /// left (as often as the child likes).
  void replay() {
    final JoinRound? r = current;
    if (r == null || phase != JoinPhase.round || _roundDone || locked) {
      return;
    }
    replays++;
    events?.event('prompt_replayed', <String, Object?>{'round': round});
    idleT = 0;
    voice.skipQueued();
    voice.say(r.prompt);
    for (final JoinStone s in stones) {
      voice.say(s.letter.sound);
    }
    _beat('replay');
  }

  void dragStart(Offset w) {
    if (!_accepting) {
      return;
    }
    final int i = _stoneAt(w, slack: 1.45);
    if (i < 0) {
      return;
    }
    guide.stop();
    dragFrom = i;
    events?.event('tile_pick', <String, Object?>{'round': round, 'stone': i, 'letter': stones[i].letter.name});
    dragAt = w;
    selected = null;
    idleT = 0;
    stones[i].hop = .6;
    sound.play(JoinSfx.tap, gain: .5);
    sound.bed(JoinSfx.ink, fade: .12);
    _beat('drag:$i');
  }

  void dragMove(Offset w) {
    if (dragFrom >= 0) {
      dragAt = w;
    }
  }

  void dragEnd() {
    if (dragFrom < 0) {
      return;
    }
    final int a = dragFrom;
    dragFrom = -1;
    sound.stopBed(JoinSfx.ink, fade: .15);
    if (!_accepting) {
      return;
    }
    final int b = _stoneAt(dragAt, slack: 1.35);
    events?.event('tile_drop', <String, Object?>{'round': round, 'from': a, 'to': b});
    if (b < 0 || b == a) {
      _beat('retract');
      return;
    }
    _attempt(a, b);
  }

  void _cancelDrag() {
    if (dragFrom >= 0) {
      dragFrom = -1;
      sound.stopBed(JoinSfx.ink, fade: .15);
    }
  }

  /// The child linked stones [a] and [b].
  void _attempt(int a, int b) {
    if ((a - b).abs() != 1) {
      // Only neighbours can hold hands.
      _beat('notNeighbours');
      sound.play(JoinSfx.wobble, gain: .6);
      return;
    }
    final int k = math.min(a, b);
    if (link[k] == 1 || blocked[k]) {
      _beat('ignored:$k');
      return;
    }
    hintT = 0;
    _resolve(k);
  }

  /// Link [k] is drawn: it holds (fuse) or snaps.
  void _resolve(int k, {bool demo = false}) {
    _resolveLink(k, demo: demo);
    // The links made so far are part of the round's state (a finished round
    // is saved when the next one starts).
    if (!demo && phase == JoinPhase.round && !_roundDone) {
      _checkpoint();
    }
  }

  void _resolveLink(int k, {bool demo = false}) {
    final JoinRound r = current!;
    final PaintLetter a = r.letters[k], b = r.letters[k + 1];
    final FoxActor actor = thaloob.actor;
    voice.skipQueued();
    if (r.holds(k)) {
      link[k] = 1;
      joins++;
      _solid.add((k, 0));
      _beat('join:$k:${a.name}${b.name}');
      if (!demo) {
        events?.attempt(_pid(k), choice: 'holds', correct: true);
        events?.event('snap_correct', <String, Object?>{'prompt': _pid(k), 'pair': '${a.name}-${b.name}'});
        events?.event('reshape', <String, Object?>{'prompt': _pid(k), 'joined': '${a.name}${b.name}'});
      }
      sound.play(JoinSfx.joinChime);
      sound.later(.25, JoinSfx.sparkle);
      final Offset m = Offset.lerp(stones[k].pos, stones[k + 1].pos, .5)!;
      fx.sparkle(m, 22, color: const Color(0xFFFFE27A));
      fx.ring(m, 20, 160, a.color);
      if (_complete) {
        _roundDone = true;
        canTap = false;
      }
      // The chime and the fusing block get their own moment; then the pair
      // is heard, then the praise.
      _pendingVoice++;
      final JoinVoice praise = demo ? JoinVoice.demoJoined : (round.isEven ? JoinVoice.joined1 : JoinVoice.joined2);
      _later(1.0, () {
        _pendingVoice--;
        // The joined pair is heard as a pair, even if the letter the child
        // just tapped is still sounding (it used to be dropped as a
        // duplicate, so the child heard «مَ… أَحْسَنْت» without سَ).
        voice.say(a.sound, again: true);
        voice.say(b.sound, again: true);
        voice.say(praise);
      });
      if (!demo) {
        final String cheer = cheers[round.clamp(0, cheers.length - 1)];
        _next.add(() => thaloob.play(cheer));
      }
      actor.faceLayer = 'joy';
      Future<void>.delayed(const Duration(milliseconds: 900), () => actor.faceLayer = null);
    } else {
      link[k] = -1;
      snaps++;
      _beat('snap:$k:${a.name}${b.name}');
      if (!demo) {
        // In the رَ discovery round the try is what was asked: it is right
        // to find that رَ does not hold the next letter.
        events?.attempt(_pid(k), choice: 'snap', correct: r.discovery);
        events?.event(r.discovery ? 'discovery' : 'snap_wrong', <String, Object?>{'prompt': _pid(k), 'pair': '${a.name}-${b.name}'});
      }
      _strainK = k;
      _strainT = 0;
      locked = true;
      _lockT = 1.3;
      sound.play(JoinSfx.ink, gain: .6);
      sound.later(.4, JoinSfx.snap, gain: 1.3);
      sound.later(.75, JoinSfx.splash, gain: .8);
      // رَ says its sound once the snap and the splash have been heard.
      final List<JoinVoice> after = <JoinVoice>[];
      _pendingVoice++;
      _later(1.05, () {
        _pendingVoice--;
        voice.say(a.sound);
        after.forEach(voice.say);
      });
      final JoinStone ras = stones[k];
      thaloob.mark('target', ras.pos);
      if (demo) {
        _next.add(() => thaloob.play('joinTeeter'));
      } else if (r.discovery) {
        _roundDone = true;
        canTap = false;
        after.add(JoinVoice.raDiscovery);
        _next.add(() {
          thaloob.mark('letter', ras.pos);
          thaloob.play('aha');
        });
      } else {
        wrongs++;
        totalWrongs++;
        after.add(JoinVoice.notThese);
        // Gently show the pair that does hold, once the snap has been seen.
        _later(2.2, () {
          if (!_roundDone && dragFrom < 0 && hintLink >= 0) {
            guideLink(hintLink, tag: 'afterSnap');
          }
        });
        if (wrongs >= simplifyAfter) {
          blocked[k] = true;
          _beat('simplified');
          events?.hint(_pid(k), kind: 'simplify');
        }
        _next.add(() => thaloob.play('joinOops'));
      }
    }
  }

  /// Every link that can hold in this round now holds (or, in the
  /// discovery round, the link was tried).
  bool get _complete {
    final JoinRound r = current!;
    if (r.discovery) {
      return link.any((int v) => v != 0);
    }
    for (int k = 0; k < link.length; k++) {
      if (r.holds(k) && link[k] != 1) {
        return false;
      }
    }
    return true;
  }

  /// The link the child should draw next (hint target).
  int get hintLink {
    final JoinRound? r = current;
    if (r == null) {
      return -1;
    }
    for (int k = 0; k < link.length; k++) {
      if ((r.holds(k) || r.discovery) && link[k] != 1 && !blocked[k]) {
        return k;
      }
    }
    return -1;
  }

  /// The hand drags from stone [k] to stone [k]+1, along the bottom of
  /// the stones (below the letters), as a child drags the ink.
  void guideLink(int k, {int repeats = 1, double delay = 0, String tag = ''}) {
    if (k < 0 || k + 1 >= stones.length) {
      return;
    }
    const double r = JoinLayout.tileR;
    final Offset a = stones[k].home + const Offset(-r * .55, r * .62), b = stones[k + 1].home + const Offset(r * .55, r * .62);
    final Offset mid = Offset.lerp(a, b, .5)! + const Offset(0, 18);
    guide.show(<Offset>[a, mid, b], moveSecs: 1.3, repeats: repeats, delay: delay, tag: tag);
    _beat('guide:$tag');
  }

  /// The hand touches each stone in turn, right to left ("touch to hear").
  void guideTaps({double delay = 0, String tag = ''}) {
    guide.show(<Offset>[for (final JoinStone st in stones) st.home + const Offset(0, JoinLayout.tileR * .62)], kind: GuideKind.taps, delay: delay, tag: tag);
    _beat('guide:$tag');
  }

  JoinStone? _stoneOf(PaintLetter l) {
    for (final JoinStone s in stones) {
      if (s.letter == l) {
        return s;
      }
    }
    return null;
  }

  /// Mouth openness for [v] at [secs] into the recording (0 before / after).
  static double mouthAt(JoinVoice v, double secs) {
    final List<double>? env = kJoinMouth[v.file];
    if (env == null || secs < 0) {
      return 0;
    }
    final int i = (secs * 25).floor();
    return i < env.length ? env[i] : 0;
  }

  // ------------------------------------------------------------ geometry

  Offset get handPoint {
    final FoxActor a = thaloob.actor;
    final Map<String, Offset> tips = a.views[a.view]!.handTips;
    final Offset p = tips.containsKey('L') ? thaloob.stageToWorld(a.toStage(tips['L']!.dx, tips['L']!.dy)) : thaloob.stageToWorld(a.headPoint(150, 40));
    // Thaloub is drawn scaled about his feet with depth.
    final Offset feet = Offset(thaloob.worldX, a.ground * thaloob.k);
    return feet + (p - feet) * thaloob.zoom;
  }

  /// The pen points where the ink goes while drawing, else up and out.
  double get qalamAngle {
    if (_drawK >= 0 && _drawK + 1 < stones.length) {
      final Offset e = inkHead(_drawK);
      final Offset d = e - handPoint;
      return math.atan2(d.dy, d.dx);
    }
    return thaloob.actor.dir < 0 ? math.pi + .9 : -.9;
  }

  /// Hands of link [k]: stone k's left hand, stone k+1's right hand.
  (Offset, Offset) linkEnds(int k) => (JoinArt.knob(stones[k].pos, -1), JoinArt.knob(stones[k + 1].pos, 1));

  /// Head of the ink Thaloub is drawing.
  Offset inkHead(int k) {
    final (Offset a, Offset b) = linkEnds(k);
    return Offset.lerp(a, b, _drawGrow)!;
  }

  double get _drawGrow => _drawT < 0 ? 0 : (_drawT / 1.3).clamp(0.0, 1.0);

  /// Centre of the stones of link group containing stone [i].
  Offset groupCentre(int i) {
    int a = i, b = i;
    while (a > 0 && link[a - 1] == 1) {
      a--;
    }
    while (b < link.length && link[b] == 1) {
      b++;
    }
    Offset s = Offset.zero;
    for (int j = a; j <= b; j++) {
      s += stones[j].home;
    }
    return s / (b - a + 1).toDouble();
  }

  /// The groups of the current stones (runs that hold hands).
  List<List<PaintLetter>> get groups {
    final List<List<PaintLetter>> out = <List<PaintLetter>>[];
    for (int i = 0; i < stones.length; i++) {
      if (i > 0 && link[i - 1] == 1) {
        out.last.add(stones[i].letter);
      } else {
        out.add(<PaintLetter>[stones[i].letter]);
      }
    }
    return out;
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
    if (_timers.isNotEmpty) {
      final List<(double, void Function())> due = _timers.where(((double, void Function()) e) => e.$1 <= t).toList();
      _timers.removeWhere(((double, void Function()) e) => e.$1 <= t);
      for (final (double, void Function()) e in due) {
        e.$2();
      }
    }
    if (!finishing) {
      _direct(dt);
    }
    _animate(dt);
    _marks();
    final bool listening = phase == JoinPhase.round && canTap && quiet;
    sound.frame(dt, speaking: voice.speaking, hush: listening);
    final VoiceLine? line = voice.now;
    double? mouthNow;
    if (line is JoinVoice && line.recorded) {
      final Duration? el = AudioManager.instance.voiceElapsed(line.path);
      mouthNow = el == null ? 0 : mouthAt(line, el.inMicroseconds / 1e6);
    }
    thaloob.actor.mouth = mouthNow;
    thaloob.zoom = layout.zoomAt(thaloob.worldX);
    thaloob.speaking = voice.speaking && line is JoinVoice;
    thaloob.advance(dt);
    fx.update(dt);
    guide.update(dt);
  }

  void _marks() {
    final JoinLayout L = layout;
    thaloob.mark('edge', Offset(L.edgeX, L.floor));
    thaloob.mark('river', L.waterAt(1));
    // The handle; it rises as the heaves loosen the pen.
    thaloob.mark('qalam', L.qalam + Offset(0, -40 - 7.0 * qalamLoose));
    thaloob.mark('far', L.far);
    thaloob.mark('plank', L.slot(0));
    for (int i = 0; i < JoinLayout.segments; i++) {
      thaloob.mark('slab$i', L.slot(i));
    }
    if (stones.length >= 2 && _drawK >= 0) {
      final (Offset a, Offset b) = linkEnds(_drawK);
      thaloob.mark('linkA', a);
      thaloob.mark('linkB', b);
    } else if (stones.length >= 2) {
      final (Offset a, Offset b) = linkEnds(0);
      thaloob.mark('linkA', a);
      thaloob.mark('linkB', b);
    }
    final int h = hintLink;
    if (h >= 0 && h + 1 < stones.length) {
      thaloob.mark('target', Offset.lerp(stones[h].pos, stones[h + 1].pos, .5)!);
    }
  }

  void _animate(double dt) {
    final JoinLayout L = layout;
    // The old cracked stones sinking into the pond, one after another.
    if (bridgeFall >= 0) {
      bridgeFall += dt;
      while (_splashed < oldStones.length && bridgeFall - _splashed * .22 >= .05) {
        final int i = oldStones[_splashed];
        _splashes.add((L.waterAt(i), 0));
        sound.play(JoinSfx.splash, gain: .5 + _rnd.nextDouble() * .3);
        _splashed++;
      }
    }
    bridgeSway = math.max(0, bridgeSway - dt * .6);
    for (int i = _splashes.length - 1; i >= 0; i--) {
      final (Offset p, double u) = _splashes[i];
      final double nu = u + dt / .8;
      if (nu >= 1) {
        _splashes.removeAt(i);
      } else {
        _splashes[i] = (p, nu);
      }
    }
    qalamWiggle = math.max(0, qalamWiggle - dt * 1.6);
    if (!qalamHeld && !qalamPlanted) {
      qalamGlow = .6 + .4 * math.sin(t * 3).abs();
    } else {
      qalamGlow = math.max(.25, qalamGlow - dt);
    }
    starPop = math.max(0, starPop - dt * 2.5);
    if (_lockT > 0) {
      _lockT -= dt;
      if (_lockT <= 0) {
        locked = false;
      }
    }
    // Thaloub's own ink line.
    if (_drawT >= 0) {
      _drawT += dt;
    }
    // A link straining, then snapping.
    if (_strainT >= 0) {
      _strainT += dt;
      if (_strainT >= .4) {
        _snapK = _strainK;
        _snapT = 0;
        _strainT = -1;
        final (Offset a, Offset b) = linkEnds(_snapK);
        final Offset m = Offset.lerp(a, b, .5)!;
        fx.sparkle(m, 14, color: JoinArt.inkHi, speed: 200);
        stones[_snapK]
          ..state = 'wobble'
          ..st = 0;
        _splashes.add((Offset(m.dx, L.water + 4), -.4));
      }
    }
    if (_snapT >= 0) {
      _snapT += dt;
      if (_snapT >= .7) {
        _snapT = -1;
        _snapK = -1;
      }
    }
    // Links that hold: glow, then the stones slide together and fuse.
    for (int i = _solid.length - 1; i >= 0; i--) {
      final (int k, double u) = _solid[i];
      final double nu = u + dt;
      _solid[i] = (k, nu);
      if (nu > .45 && k < fuse.length) {
        final double before = fuse[k];
        fuse[k] = math.min(1, fuse[k] + dt / .6);
        if (before < .6 && fuse[k] >= .6) {
          final Offset c = groupCentre(k);
          fx.sparkle(c, 20, color: const Color(0xFFFFE27A), speed: 300);
          fx.ring(c, 30, 200, const Color(0xFFFFF2B0));
          sound.play(JoinSfx.harp, gain: 1.1);
        }
      }
      if (nu > 1.2) {
        _solid.removeAt(i);
      }
    }
    // Stones.
    for (int i = 0; i < stones.length; i++) {
      final JoinStone s = stones[i];
      s.st += dt;
      s.hop = math.max(0, s.hop - dt * 3);
      final double bob = math.sin(t * 1.6 + i * 1.9) * 6;
      // Pulled toward its group while fusing.
      final double f = _fuseOf(i);
      final Offset home = f > 0 ? Offset.lerp(s.home, _fusedHome(i), Curves2.easeInOut(f))! : s.home;
      final double lift = -math.sin(s.hop * math.pi) * 22;
      switch (s.state) {
        case 'rise':
          final double u = ((s.st - s.delay) / 1.0).clamp(0.0, 1.0);
          final double e = 1 - math.pow(1 - u, 3).toDouble();
          s.pos = Offset.lerp(L.riseFrom(s.home), s.home, e)! + Offset(0, -math.sin(u * math.pi) * 40);
          s.alpha = (u * 2.5).clamp(0.0, 1.0);
          if (u > 0 && !s.splashed) {
            s.splashed = true;
            _splashes.add((Offset(s.home.dx, L.water + 4), 0));
          }
          if (u >= 1) {
            s
              ..state = 'idle'
              ..st = 0
              ..glow = 0;
          }
        case 'idle':
          s.pos = home + Offset(0, bob + lift);
        case 'wobble':
          final double k = math.max(0, 1 - s.st / .9);
          s.pos = home + Offset(math.sin(s.st * 30) * 12 * k, bob);
          if (s.st >= .9) {
            s
              ..state = 'idle'
              ..st = 0;
          }
        case 'sink':
          final double u = (s.st / .9).clamp(0.0, 1.0);
          s.pos = Offset.lerp(s.home, L.riseFrom(s.home), u * u)!;
          s.alpha = 1 - u;
          if (u >= 1) {
            s.state = 'gone';
          }
        case 'gone':
          s.alpha = 0;
      }
      final bool singing = voice.now == s.letter.sound && phase != JoinPhase.arrive;
      final bool pair = i == hintLink || i == hintLink + 1;
      final bool hinting = hintT > 0 && pair;
      // Once the impossible link is closed off, the pair that can hold
      // glows softly.
      final bool only = phase == JoinPhase.round && wrongs >= simplifyAfter && pair && !_roundDone;
      s.glow = singing ? 1 : (hinting ? math.sin(t * 7).abs() : (only ? .45 + math.sin(t * 4) * .25 : math.max(0, s.glow - dt * 2)));
      if (singing && s.state == 'idle') {
        s.pos = s.pos + Offset(0, -math.sin(t * 10).abs() * 10);
      }
    }
    hintT = math.max(0, hintT - dt);
    // Pieces flying into the bridge.
    if (_flightT >= 0) {
      _flightT += dt / .95;
      if (_flightT >= 1) {
        _flightT = -1;
        final int seg = _flightSeg;
        deck[seg] = _flightGroups;
        // It plunges in… and surfaces as a stepping stone.
        deckRise[seg] = 0;
        deckLand[seg] = 1;
        final Offset w = L.waterAt(seg);
        _splashes.add((w, 0));
        fx.ring(w, 10, L.slabW(seg) * .9, const Color(0xFFBFF6FF));
        sound.play(JoinSfx.splash, gain: .9);
        sound.later(.45, JoinSfx.harp, gain: .7);
        sound.later(.55, JoinSfx.sparkle, gain: .8);
        _beat('built:$seg');
        _landed = true;
        if (seg > 0) {
          stars = seg;
          starPop = 1;
        }
      }
    }
    for (int i = 0; i < JoinLayout.segments; i++) {
      if (deck[i] != null && deckRise[i] < 1) {
        final double before = deckRise[i];
        deckRise[i] = math.min(1, deckRise[i] + dt / .9);
        if (before < .55 && deckRise[i] >= .55) {
          // Surfaced: magic links it to the stone before it.
          final Offset c = L.slot(i);
          fx.sparkle(c, 22, color: const Color(0xFFFFE27A), speed: 260);
          fx.ring(c, 14, L.slabW(i) * .8, const Color(0xFFFFF2B0));
          linkGlow[i] = 1;
          deckBounce[i] = -6;
          sound.play(JoinSfx.step, gain: 1.4);
        }
      }
      linkGlow[i] = math.max(0, linkGlow[i] - dt * .5);
      deckLand[i] = math.max(0, deckLand[i] - dt * 2);
      deckGlow[i] = math.max(0, deckGlow[i] - dt * .7);
      deckBounce[i] *= math.exp(-dt * 6);
    }
    // While he runs across, the block under him dips.
    if (phase == JoinPhase.cross) {
      for (int i = 0; i < JoinLayout.segments; i++) {
        final Rect r = L.segment(i);
        if (thaloob.worldX >= r.left && thaloob.worldX < r.right && !thaloob.actor.airborne) {
          deckBounce[i] = math.max(deckBounce[i], 4);
        }
      }
    }
    if (phase == JoinPhase.word && _finaleStep == 0) {
      banner = math.min(1, banner + dt / .7);
    } else if (banner > 0) {
      banner = math.max(0, banner - dt / .5);
    }
    if (phase == JoinPhase.bye && fade > 0) {
      fade = math.min(1, fade + dt / .8);
    }
  }

  double _fuseOf(int i) {
    double f = 0;
    if (i < fuse.length) {
      f = math.max(f, fuse[i]);
    }
    if (i > 0 && i - 1 < fuse.length) {
      f = math.max(f, fuse[i - 1]);
    }
    return f;
  }

  /// Where stone [i] sits inside its fused group (letters touching).
  Offset _fusedHome(int i) {
    int a = i, b = i;
    while (a > 0 && link[a - 1] == 1) {
      a--;
    }
    while (b < link.length && link[b] == 1) {
      b++;
    }
    final Offset c = groupCentre(i);
    const double gap = JoinLayout.tileR * 1.05;
    return c + Offset(((b - a) / 2 - (i - a)) * gap, 0);
  }

  /// A fused group's display (letters, centre, appear 0 → 1), for drawing.
  List<(List<PaintLetter>, Offset, double)> get fusedGroups {
    final List<(List<PaintLetter>, Offset, double)> out = <(List<PaintLetter>, Offset, double)>[];
    int i = 0;
    while (i < stones.length) {
      int b = i;
      while (b < link.length && link[b] == 1) {
        b++;
      }
      if (b > i) {
        double f = 1;
        for (int k = i; k < b; k++) {
          f = math.min(f, fuse[k]);
        }
        if (f > .6 && stones[i].state != 'gone') {
          final Offset c = groupCentre(i);
          final double bob = math.sin(t * 1.6 + i * 1.9) * 6;
          out.add((<PaintLetter>[for (int j = i; j <= b; j++) stones[j].letter], c + Offset(0, bob), ((f - .6) / .4).clamp(0.0, 1.0)));
        }
      }
      i = b + 1;
    }
    return out;
  }

  /// Is stone [i] hidden inside a fused block?
  double stoneFade(int i) {
    final double f = _fuseOf(i);
    return f <= .6 ? 1 : 1 - ((f - .6) / .4).clamp(0.0, 1.0);
  }

  // ------------------------------------------------------------ direction

  void _spawn(JoinRound r) {
    current = r;
    final List<Offset> sl = layout.tiles(r.letters.length);
    stones
      ..clear()
      ..addAll(<JoinStone>[for (int i = 0; i < r.letters.length; i++) JoinStone(r.letters[i], sl[i], i * .2)..pos = layout.riseFrom(sl[i])]);
    link
      ..clear()
      ..addAll(List<int>.filled(r.letters.length - 1, 0));
    fuse
      ..clear()
      ..addAll(List<double>.filled(r.letters.length - 1, 0));
    blocked
      ..clear()
      ..addAll(List<bool>.filled(r.letters.length - 1, false));
    _solid.clear();
    _landed = false;
    selected = null;
    sound.play(JoinSfx.splash, gain: .6);
    sound.later(.3, JoinSfx.sparkle, gain: .6);
  }

  void _sinkStones() {
    for (final JoinStone s in stones) {
      if (s.state != 'gone') {
        s
          ..state = 'sink'
          ..st = 0;
      }
    }
    sound.play(JoinSfx.splash, gain: .5);
  }

  /// The stones (fused or not) fly into bridge segment [seg].
  void _fly(int seg) {
    _flightGroups = groups;
    _flightSeg = seg;
    _flightT = 0;
    final double w = (stones.first.pos.dx - stones.last.pos.dx).abs() + JoinLayout.tileR * 2.4;
    _flightFrom = Rect.fromCenter(center: layout.tileCentre, width: w, height: JoinLayout.tileR * 1.9);
    for (final JoinStone s in stones) {
      s.state = 'gone';
    }
    sound.play(JoinSfx.whoosh);
    _beat('fly:$seg');
  }

  void _direct(double dt) {
    final FoxActor a = thaloob.actor;
    final JoinLayout L = layout;
    switch (phase) {
      case JoinPhase.idle:
      case JoinPhase.done:
      case JoinPhase.arrive:
        return;
      case JoinPhase.broken:
        if (a.cues.contains('arrived') && heard(JoinVoice.broken) && voice.idle && phaseT > .6) {
          _setPhase(JoinPhase.qalam);
          fx.ring(L.qalam + const Offset(0, -40), 20, 160, const Color(0xFFFFE27A));
          sound.play(JoinSfx.sparkle);
          voice.say(JoinVoice.qalam);
          thaloob.homeWorldX = L.pullX;
          thaloob.play('joinPull');
        }
      case JoinPhase.qalam:
        if (qalamHeld && !a.busy && heard(JoinVoice.qalam) && voice.idle) {
          _setPhase(JoinPhase.explain);
          thaloob.homeWorldX = standX;
          _spawn(demoA);
          voice.say(JoinVoice.explain);
          thaloob.mark('letter', L.tileCentre);
          thaloob.play('explain');
        }
      case JoinPhase.explain:
        if (_settled && heard(JoinVoice.explain) && voice.idle && phaseT > 1) {
          _setPhase(JoinPhase.demoJoin);
          _demoStep = 0;
          voice.say(JoinVoice.demoJoin);
          voice.say(sa.sound);
          voice.say(ma.sound);
        }
      case JoinPhase.demoJoin:
        _directDemoJoin();
      case JoinPhase.demoTry:
        _directDemoTry();
      case JoinPhase.yourTurn:
        if (!voice.requested(JoinVoice.yourTurn) && !a.busy && phaseT > .3) {
          voice.say(JoinVoice.yourTurn);
          thaloob.play('yourTurn');
        }
        if (heard(JoinVoice.yourTurn) && voice.idle && !a.busy) {
          _startRound(0);
        }
      case JoinPhase.round:
        _directRound(dt);
      case JoinPhase.word:
        if (_finaleStep == 0 && heard(JoinVoice.rasama) && voice.idle && phaseT > 1) {
          _finaleStep = 1;
          _fly(rounds.length);
        }
        if (_finaleStep == 1 && _landed && _flightT < 0 && deckRise[JoinLayout.segments - 1] >= 1) {
          _finaleStep = 2;
          _setPhase(JoinPhase.cross);
          // The whole bridge shines, block by block, right to left.
          for (int i = 0; i < JoinLayout.segments; i++) {
            Future<void>.delayed(Duration(milliseconds: 120 * i), () => deckGlow[i] = 1);
          }
          sound.play(JoinSfx.harp);
          sound.later(.5, JoinSfx.sparkle);
          voice.say(JoinVoice.bridge);
          thaloob.play('balloonCheer');
        }
      case JoinPhase.cross:
        if (_finaleStep == 2 && heard(JoinVoice.bridge) && voice.idle && !a.busy) {
          _finaleStep = 3;
          _beat('crossing');
          thaloob.play('joinCross');
        }
      case JoinPhase.celebrate:
        _fireworks(dt);
        if (_finaleStep == 1 && heard(JoinVoice.goodbye) && voice.idle && !a.busy) {
          _finaleStep = 2;
          _setPhase(JoinPhase.bye);
        }
      case JoinPhase.bye:
        _fireworks(dt);
        if (phaseT > .6) {
          if (fade == 0) {
            fade = .01;
            sound.stopAll();
          }
          if (fade >= 1 && !finishing) {
            finishing = true;
            _setPhase(JoinPhase.done);
            events?.event('game_complete', <String, Object?>{'stars': stars});
            Future<void>.delayed(const Duration(milliseconds: 300), () => onComplete?.call());
          }
        }
    }
  }

  void _fireworks(double dt) {
    if (_finaleStep < 1 || _fireT > 3.2) {
      return;
    }
    final double before = _fireT;
    _fireT += dt;
    if ((before / .45).floor() != (_fireT / .45).floor()) {
      final List<Color> cols = <Color>[ra.color, sa.color, ma.color, AppColors.letterMagic];
      final Color col = cols[_rnd.nextInt(cols.length)];
      final Offset p = Offset(layout.x0 + layout.usable * (.2 + _rnd.nextDouble() * .6), 110 + _rnd.nextDouble() * 140);
      fx.ring(p, 10, 120, col);
      fx.sparkle(p, 22, color: col, speed: 320);
      sound.play(JoinSfx.sparkle, gain: .6);
    }
    if ((before / 1.1).floor() != (_fireT / 1.1).floor()) {
      fx.confetti(Offset(layout.x0 + layout.usable * (.15 + _rnd.nextDouble() * .5), -20), 24);
    }
  }

  void _directDemoJoin() {
    final FoxActor a = thaloob.actor;
    // 0: the ask and the two sounds; 1: drawing / fusing; 2: flying in;
    // 3: he hops on to try it.
    if (_demoStep == 0 && heard(JoinVoice.demoJoin) && voice.idle && !a.busy) {
      _demoStep = 1;
      thaloob.play('joinDraw');
    }
    if (_demoStep == 1 && link.isNotEmpty && link[0] == 1 && fuse[0] >= 1 && _solid.isEmpty && heard(JoinVoice.demoJoined) && voice.idle && !a.busy) {
      _demoStep = 2;
      _fly(0);
    }
    if (_demoStep == 2 && _landed && _flightT < 0 && deckRise[0] >= 1) {
      _demoStep = 3;
      thaloob.play('joinHopOn');
    }
    if (_demoStep == 3 && a.cues.contains('back') && !a.busy && voice.idle) {
      _demoStep = 0;
      _setPhase(JoinPhase.demoTry);
      _spawn(demoB);
      voice.say(JoinVoice.demoTry);
      voice.say(ra.sound);
      voice.say(sa.sound);
    }
  }

  void _directDemoTry() {
    final FoxActor a = thaloob.actor;
    // 0: stones rising + the ask; 1: drawing; 2: snapped, teetering, told
    // why; 3: the stones sink away.
    if (_demoStep == 0 && _settled && heard(JoinVoice.demoTry) && voice.idle && !a.busy) {
      _demoStep = 1;
      thaloob.play('joinDraw');
    }
    if (_demoStep == 1 && link.isNotEmpty && link[0] == -1) {
      _demoStep = 2;
    }
    if (_demoStep == 2 && heard(JoinVoice.raAlone) && voice.idle && !a.busy && phaseT > 1) {
      _demoStep = 3;
      _sinkStones();
      thaloob.homeWorldX = standX;
    }
    if (_demoStep == 3 && stones.every((JoinStone s) => s.state == 'gone')) {
      _demoStep = 0;
      stones.clear();
      current = null;
      _setPhase(JoinPhase.yourTurn);
    }
  }

  void _startRound(int r) {
    guide.stop();
    round = r;
    wrongs = 0;
    hints = 0;
    idleT = 0;
    hintT = 0;
    canTap = false;
    locked = false;
    _asked = false;
    _roundDone = false;
    _afterLand = -1;
    _setPhase(JoinPhase.round);
    _beat('round$r:${rounds[r].letters.map((PaintLetter l) => l.name).join('-')}');
    _spawn(rounds[r]);
    _checkpoint();
    thaloob.actor.mood = 'attentive';
    thaloob.homeWorldX = standX;
    thaloob.mark('letter', layout.tileCentre);
    thaloob.play('explain');
  }

  /// The last word: رَسَمَ shines over the river first.
  void _enterWord(JoinRound r) {
    events?.event('word_complete', <String, Object?>{'word': r.letters.map((PaintLetter l) => l.name).join('-')});
    _setPhase(JoinPhase.word);
    _finaleStep = 0;
    sound.play(JoinSfx.harp);
    for (final PaintLetter l in r.letters) {
      voice.say(l.sound);
    }
    voice.say(JoinVoice.rasama);
    thaloob.play('balloonWow');
  }

  void _directRound(double dt) {
    final FoxActor a = thaloob.actor;
    final JoinRound r = current!;
    // Ask once the stones are up: the ask, then each stone says its sound.
    if (!_asked && _settled) {
      _asked = true;
      canTap = true;
      voice.say(r.prompt);
      for (int k = 0; k < r.letters.length - 1; k++) {
        events?.prompt(_pid(k), item: '${r.letters[k].name}-${r.letters[k + 1].name}');
      }
      // Show what the voice asks: drag the ink from one stone to the next
      // (rounds 1–3), or touch each stone to hear it (rounds 4–5: showing
      // a link there would give the answer away).
      if (r.letters.length == 2) {
        guideLink(0, delay: .4, tag: r.prompt.name);
      } else {
        guideTaps(delay: .4, tag: r.prompt.name);
      }
      for (final PaintLetter l in r.letters) {
        voice.say(l.sound);
      }
    }
    // Hint after a quiet spell.
    if (canTap && !locked && !_roundDone && quiet && dragFrom < 0 && _strainT < 0 && _snapT < 0) {
      idleT += dt;
      if (idleT >= hintAfter) {
        idleT = 0;
        hints++;
        totalHints++;
        hintT = 3.4;
        _beat('hint$hints');
        events?.hint(_pid(hintLink >= 0 ? hintLink : 0));
        sound.play(JoinSfx.hint);
        voice.say(JoinVoice.hint);
        if (hintLink >= 0) {
          guideLink(hintLink, repeats: 2, tag: 'hint');
        }
        thaloob.play('balloonPoint', 'target');
      }
    }
    if (autoPlay) {
      _autoAct(dt);
    }
    // Round over: everything fused / snapped and quiet → fly into the
    // bridge; after it lands, the next round (or the final word).
    if (_roundDone && !_landed && _flightT < 0 && _solid.isEmpty && _snapT < 0 && _strainT < 0 && quiet && !a.busy) {
      if (round == rounds.length - 1 && phase == JoinPhase.round) {
        _checkpoint(next: rounds.length);
        _enterWord(r);
        return;
      }
      events?.event('round_complete', <String, Object?>{'round': round});
      _fly(round + 1);
    }
    if (_landed && _flightT < 0 && deckRise[round + 1] >= 1) {
      if (_afterLand < 0) {
        _afterLand = 0;
      }
      _afterLand += dt;
      if (_afterLand > .7 && quiet && !a.busy) {
        _startRound(round + 1);
      }
    }
  }

  // ------------------------------------------------------------ autopilot

  double _autoT = 0;
  (int, int, double)? _autoDrag;
  int _autoTapStep = 0;

  /// Simulator verification only, through the same input paths as a child:
  /// round 1 listens again first, then drags the link; round 2 links by
  /// tapping two stones; round 3 waits for the hint, then tries the link;
  /// round 4 tries the impossible link twice (it closes off) and then the
  /// right one; round 5 tries it once and then the right one.
  void _autoAct(double dt) {
    if (_autoDrag != null) {
      final (int a, int b, double u) = _autoDrag!;
      final double nu = u + dt / .8;
      if (a >= stones.length || b >= stones.length) {
        _autoDrag = null;
        dragEnd();
        return;
      }
      dragMove(Offset.lerp(stones[a].pos, stones[b].pos, Curves2.easeInOut(nu.clamp(0.0, 1.0)))!);
      if (nu >= 1) {
        _autoDrag = null;
        dragEnd();
      } else {
        _autoDrag = (a, b, nu);
      }
      return;
    }
    if (!_accepting || !quiet || thaloob.actor.busy) {
      _autoT = 0;
      return;
    }
    _autoT += dt;
    if (_autoT < 1.2) {
      return;
    }
    _autoT = 0;
    void drag(int a, int b) {
      debugPrint('[Join] autoplay: drag $a → $b');
      dragStart(stones[a].pos);
      _autoDrag = (a, b, 0);
    }

    switch (round) {
      case 0:
        if (replays == 0) {
          debugPrint('[Join] autoplay: listen again');
          tapAt(layout.replay);
        } else {
          drag(0, 1);
        }
      case 1:
        debugPrint('[Join] autoplay: tap stone $_autoTapStep');
        tapAt(stones[_autoTapStep].pos);
        _autoTapStep = (_autoTapStep + 1) % 2;
      case 2:
        if (hints > 0) {
          drag(0, 1);
        }
      case 3:
        wrongs < simplifyAfter ? drag(1, 2) : drag(0, 1);
      case 4:
        wrongs < 1 ? drag(0, 1) : drag(1, 2);
    }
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
  final JoinGame g;

  @override
  void render(Canvas canvas) {
    final JoinLayout L = g.layout;
    final ui.Image? bg = g.backdrop;
    if (bg != null) {
      // The painted pond, "cover"-fitted (same transform as the layout).
      canvas.drawImageRect(
          bg,
          Rect.fromLTWH(0, 0, bg.width.toDouble(), bg.height.toDouble()),
          Rect.fromLTWH(L.ox, L.oy, JoinLayout.imgW * L.s, JoinLayout.imgH * L.s),
          Paint()..filterQuality = FilterQuality.medium);
      JoinPond.ambient(canvas, L, g.t);
    } else {
      // Fallback only (the painting is a bundled asset).
      canvas.drawRect(Rect.fromLTWH(0, 0, L.w, L.h), Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, L.h), const <Color>[Color(0xFF2E5A5E), Color(0xFF2B8C94)]));
    }
    int built = 0;
    while (built < JoinLayout.segments && g.deck[built] != null) {
      built++;
    }
    // Far to near, so nearer stones overlap the ones behind.
    for (int i = JoinLayout.segments - 1; i >= 0; i--) {
      final List<List<PaintLetter>>? d = g.deck[i];
      if (d != null) {
        JoinArt.deck(canvas, L.segment(i), d, g.t, glow: math.max(g.deckGlow[i], g.deckLand[i] * .8), bounce: g.deckBounce[i], rise: Curves2.easeOutBack(g.deckRise[i]));
      } else if (g.bridgeFall >= 0 || !JoinGame.oldStones.contains(i)) {
        // A slot waiting for its stone (the next one shines).
        if (g.phase.index >= JoinPhase.qalam.index) {
          JoinArt.marker(canvas, L, i, g.t, next: i == built && g.phase.index >= JoinPhase.yourTurn.index);
        }
      }
      // The old cracked stones (only before they sink).
      final int oi = JoinGame.oldStones.indexOf(i);
      if (oi >= 0 && d == null) {
        final double sink = g.bridgeFall < 0 ? 0 : ((g.bridgeFall - oi * .22) / .7).clamp(0.0, 1.0);
        if (sink < 1) {
          final double wob = g.bridgeFall < 0 ? math.sin(g.t * 20 + i) * 1.5 * g.bridgeSway : 0;
          JoinArt.slab(canvas, L.segment(i), g.t, rise: 1 - sink, crack: true, tilt: (i.isEven ? .05 : -.07) + sink * (i.isEven ? .3 : -.3), bob: wob);
        }
      }
    }
    // Magic links between the built stones (ink light), flaring as each
    // new stone surfaces; the whole bridge shines when it is complete.
    for (int i = 1; i < built; i++) {
      if (g.deckRise[i] < .55) {
        continue;
      }
      final Offset a = L.slot(i - 1), b = L.slot(i);
      final double flare = g.linkGlow[i];
      final double glow = math.max(flare, g.deckGlow[i]);
      final Path p = Path()
        ..moveTo(a.dx, a.dy)
        ..quadraticBezierTo((a.dx + b.dx) / 2, math.min(a.dy, b.dy) - 26, b.dx, b.dy);
      canvas.drawPath(p, Paint()
        ..color = Color.fromRGBO(255, 236, 150, .25 + .5 * glow)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 + 6 * glow
        ..strokeCap = StrokeCap.round);
      for (int k = 0; k < 3; k++) {
        final double u = (g.t * .8 + k / 3 + i * .2) % 1;
        final Offset q = Offset.lerp(a, b, u)! + Offset(0, -math.sin(u * math.pi) * 26);
        canvas.drawCircle(q, 2.6 + 2 * glow, Paint()..color = const Color.fromRGBO(255, 248, 210, .8));
      }
    }
    for (final (Offset p, double u) in g._splashes) {
      if (u >= 0) {
        JoinArt.splash(canvas, p, u);
      }
    }
    // The reed pen stuck in the bank (wiggling while he tugs).
    if (!g.qalamHeld && !g.qalamPlanted) {
      final double wig = math.sin(g.t * 40) * (.08 + .04 * g.qalamLoose) * g.qalamWiggle;
      JoinArt.qalam(canvas, L.qalam + Offset(0, -7.0 * g.qalamLoose), math.pi / 2 + .3 + wig, g.t, glow: g.qalamGlow, scale: L.zoomAt(L.qalam.dx));
    }
    if (g.qalamPlanted && g._plantAt != null) {
      JoinArt.qalam(canvas, g._plantAt!, math.pi / 2 + .3, g.t, glow: .9, scale: .7);
    }
  }
}

class _Front extends Component {
  _Front(this.g);
  final JoinGame g;

  @override
  void render(Canvas canvas) {
    final JoinLayout L = g.layout;
    final FoxActor a = g.thaloob.actor;
    if (g.qalamHeld && a.spin == 0) {
      final double z = g.thaloob.zoom;
      JoinArt.qalam(canvas, g.handPoint + Offset(math.cos(g.qalamAngle), math.sin(g.qalamAngle)) * 64 * z, g.qalamAngle, g.t, glow: g.qalamGlow, scale: .8 * z);
    }
    // Links that hold (until the stones fuse), the one being drawn, the one
    // straining or snapping, and the child's ink.
    for (final (int k, double u) in g._solid) {
      if (k + 1 < g.stones.length && g.fuse[k] < .7) {
        final (Offset p, Offset q) = g.linkEnds(k);
        JoinArt.inkLink(canvas, p, q, g.t, solid: (u / .3).clamp(0.0, 1.0), alpha: 1 - (g.fuse[k] / .7).clamp(0.0, 1.0));
      }
    }
    if (g._drawK >= 0 && g._drawK + 1 < g.stones.length) {
      final (Offset p, Offset q) = g.linkEnds(g._drawK);
      JoinArt.inkLink(canvas, p, q, g.t, grow: g._drawGrow);
      // The ink stream from the pen to the growing tip.
      if (g.qalamHeld) {
        final Offset tip = g.handPoint + Offset(math.cos(g.qalamAngle), math.sin(g.qalamAngle)) * 64;
        final Offset head = g.inkHead(g._drawK);
        for (int i = 0; i < 7; i++) {
          final double u = ((g.t * 2.2 + i / 7) % 1);
          final Offset d = Offset.lerp(tip, head, u)! + Offset(0, -math.sin(u * math.pi) * 60);
          canvas.drawCircle(d, 5, Paint()..color = Color.fromRGBO(124, 92, 255, .8 * (1 - u * .5)));
        }
      }
    }
    if (g._strainK >= 0 && g._strainT >= 0 && g._strainK + 1 < g.stones.length) {
      final (Offset p, Offset q) = g.linkEnds(g._strainK);
      final double u = (g._strainT / .4).clamp(0.0, 1.0);
      JoinArt.inkLink(canvas, p, q, g.t, strain: u);
    }
    if (g._snapK >= 0 && g._snapT >= 0 && g._snapK + 1 < g.stones.length) {
      final (Offset p, Offset q) = g.linkEnds(g._snapK);
      JoinArt.snapped(canvas, p, q, (g._snapT / .7).clamp(0.0, 1.0), g.t);
    }
    // Stones (hidden as they fuse) and fused blocks.
    for (int i = 0; i < g.stones.length; i++) {
      final JoinStone s = g.stones[i];
      final double al = s.alpha * g.stoneFade(i);
      if (al <= .01) {
        continue;
      }
      final double sq = s.state == 'wobble' ? math.sin(s.st * 30) * .07 * math.max(0, 1 - s.st / .9) : 0;
      final bool canHelp = g.phase == JoinPhase.round && i < g.blocked.length && g.blocked[i];
      JoinArt.stone(canvas, s.pos, s.letter, g.t,
          alpha: al, glow: s.glow, squash: sq, rot: s.state == 'wobble' ? math.sin(s.st * 24) * .12 : math.sin(g.t * 1.1 + i * 2) * .04, selected: g.selected == i, knobPulse: g.hintT > 0 ? 1 : 0);
      if (canHelp) {
        // Closed off: a soft cloud puff over رَ's missing hand.
        canvas.drawCircle(JoinArt.knob(s.pos, -1), 22, Paint()..color = const Color(0xAAFFFFFF));
      }
    }
    for (final (List<PaintLetter> ls, Offset c, double k) in g.fusedGroups) {
      JoinArt.joinedStone(canvas, c, ls, g.t, alpha: k, glow: (1 - k) * .8 + .2);
    }
    if (g.dragFrom >= 0 && g.dragFrom < g.stones.length) {
      final JoinStone s = g.stones[g.dragFrom];
      final int side = g.dragAt.dx < s.pos.dx ? -1 : 1;
      JoinArt.inkLink(canvas, JoinArt.knob(s.pos, side), g.dragAt, g.t);
    }
    // Pieces flying into the bridge.
    if (g._flightT >= 0) {
      final double u = Curves2.easeInOut(g._flightT.clamp(0.0, 1.0));
      final Rect to = L.segment(g._flightSeg);
      final Rect r = Rect.lerp(g._flightFrom, to, u)!.shift(Offset(0, -math.sin(u * math.pi) * 90));
      JoinArt.deck(canvas, r, g._flightGroups, g.t, glow: 1 - u * .5);
    }
    // The final word.
    if (g.banner > 0) {
      JoinArt.banner(canvas, Offset(L.tileCentre.dx, 168), g.rounds.last.letters, g.banner, g.t);
    }
    g.fx.render(canvas);
  }
}

class _Hud extends Component {
  _Hud(this.g);
  final JoinGame g;

  @override
  void render(Canvas canvas) {
    final JoinLayout L = g.layout;
    if (g.phase.index >= JoinPhase.yourTurn.index && g.phase.index < JoinPhase.bye.index) {
      JoinArt.stars(canvas, L.stars, g.rounds.length, g.stars, g.t, pop: g.starPop);
    }
    if (g.phase == JoinPhase.round) {
      PaintArt.replay(canvas, L.replay, g.t, playing: g.soundPlaying, nudge: g.hints > 0 && g.voice.idle ? 1 : 0);
    }
    // The guiding hand (prompts, hints, after a snap).
    g.guide.render(canvas, scale: 1.15);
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

/// A validated Step 8 checkpoint.
class _JoinResume {
  const _JoinResume({
    required this.next,
    required this.stars,
    required this.deck,
    required this.joins,
    required this.snaps,
    required this.totalWrongs,
    required this.totalHints,
    required this.replays,
    this.links,
    this.blocked,
    this.wrongs = 0,
  });

  final int next, stars, joins, snaps, totalWrongs, totalHints, replays, wrongs;
  final List<List<List<PaintLetter>>> deck;
  final List<int>? links, blocked;

  static final Map<String, PaintLetter> _letters = <String, PaintLetter>{for (final PaintLetter l in PaintLetter.values) l.name: l};

  /// Null unless [c] is a complete, consistent Step 8 checkpoint.
  static _JoinResume? parse(GameCheckpoint c) {
    const int nRounds = 5;
    if (c.stateVersion != JoinGame.checkpointVersion || c.nextRound < 0 || c.nextRound > nRounds) {
      return null;
    }
    final Map<String, Object?> m = c.state;
    final int? stars = CheckpointRead.integer(m, 'stars', max: nRounds);
    final int? joins = CheckpointRead.integer(m, 'joins', max: 1000);
    final int? snaps = CheckpointRead.integer(m, 'snaps', max: 1000);
    final int? tw = CheckpointRead.integer(m, 'total_wrongs', max: 1000);
    final int? th = CheckpointRead.integer(m, 'total_hints', max: 1000);
    final int? rp = CheckpointRead.integer(m, 'replays', max: 1000);
    final Object? rawDeck = m['deck'];
    // One star per landed segment after the demo's: at round n that is n;
    // at the word stage (n = 5) the last segment is still to land: 4.
    final int landed = c.nextRound < nRounds ? c.nextRound : nRounds - 1;
    if (stars == null || stars != landed || joins == null || snaps == null || tw == null || th == null || rp == null) {
      return null;
    }
    if (rawDeck is! List || rawDeck.length != landed + 1) {
      return null;
    }
    final List<List<List<PaintLetter>>> deck = <List<List<PaintLetter>>>[];
    for (final Object? seg in rawDeck) {
      if (seg is! List || seg.isEmpty) {
        return null;
      }
      final List<List<PaintLetter>> groups = <List<PaintLetter>>[];
      for (final Object? g in seg) {
        if (g is! List || g.isEmpty || g.any((Object? x) => x is! String || !_letters.containsKey(x))) {
          return null;
        }
        groups.add(<PaintLetter>[for (final Object? x in g) _letters[x]!]);
      }
      deck.add(groups);
    }
    if (!m.containsKey('links')) {
      return _JoinResume(next: c.nextRound, stars: stars, deck: deck, joins: joins, snaps: snaps, totalWrongs: tw, totalHints: th, replays: rp);
    }
    if (c.nextRound >= nRounds) {
      return null;
    }
    final JoinRound r = JoinGame.kRounds[c.nextRound];
    final int n = r.letters.length - 1;
    final List<int>? links = CheckpointRead.integers(m, 'links', max: 1, maxLength: n);
    final List<int>? blocked = CheckpointRead.integers(m, 'blocked', max: 1, maxLength: n);
    final int? wrongs = CheckpointRead.integer(m, 'wrongs', max: 1000);
    if (links == null || blocked == null || wrongs == null || links.length != n || blocked.length != n) {
      return null;
    }
    for (int k = 0; k < n; k++) {
      // A link that cannot hold is never saved as held, and a held link is
      // never closed off.
      if ((links[k] == 1 && !r.holds(k)) || (links[k] == 1 && blocked[k] == 1)) {
        return null;
      }
    }
    return _JoinResume(next: c.nextRound, stars: stars, deck: deck, joins: joins, snaps: snaps, totalWrongs: tw, totalHints: th, replays: rp, links: links, blocked: blocked, wrongs: wrongs);
  }
}

class _JoinContent {
  const _JoinContent(this.activity, this.rounds);
  final ContentActivity activity;
  final List<JoinRound> rounds;
}

_JoinContent _bindJoin(ContentPack? pack) {
  final ContentActivity activity = EngineRegistry.open(pack ?? ContentCatalog.fatha, 'join', engineId: EngineIds.waslMagic);
  return _JoinContent(
    activity,
    <JoinRound>[
      for (final Map<String, Object?> row in activity.rounds)
        JoinRound(
          <PaintLetter>[for (final Object? name in row['letters']! as List) packLetter(activity, name)],
          JoinVoice.values.byName(row['prompt']! as String),
        ),
    ],
  );
}

