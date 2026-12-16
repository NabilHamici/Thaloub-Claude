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
import '../../core/audio/audio_manager.dart';
import '../../data/content_pack/content_pack.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../common/design_camera.dart';
import '../common/exit_guard.dart';
import '../common/hand_guide.dart';
import '../common/skin_tint.dart';
import '../common/voice_line_director.dart';
import '../content/engine_content.dart';
import '../paint/paint_voice.dart';
import '../sa_balloons/sa_balloons.dart' show BalloonFx;
import 'trail_art.dart';
import 'trail_sfx.dart';
import 'trail_valley.dart';
import 'trail_voice.dart';
import 'trail_voice_mouth.dart';

enum TrailPhase {
  idle,

  // —— Intro ——
  /// Thaloub walks into the grey meadow and notices the colours are asleep.
  arrive,

  /// "If we read the word… the colours wake up!" — the word appears.
  explain,

  /// He reads it himself: paw under the word, right to left, each sound.
  demo,

  /// "Your turn!"
  yourTurn,

  // —— Game ——
  round,

  /// Between round 4 and 5: he hops up the stones to the summit.
  climb,

  /// The independent reading (PDF p14 Game 4 "Independent pass", p28
  /// cold read): «رَسَمَ» alone on a clean background, «دَوْرُكَ الآن», no
  /// sound, no hint, no guide, no meaning picture. Before round 5, whose
  /// painting shows the word's meaning. An adult may score it (screen).
  readAlone,

  // —— Finale ——
  painted,
  celebrate,
  bye,
  done,
}

/// The kind of each of the five rounds.
enum TrailRoundKind {
  /// Slide (or tap the letters in order) and hear every sound; numbered
  /// guides and an arrow.
  listen,

  /// The same, quickly, so the sounds join into the word.
  faster,

  /// No guides: read it alone.
  alone,

  /// Three word cards made of the same three sounds: find رَسَمَ (slide a
  /// card to hear it, tap it to choose).
  find,

  /// The word on the great canvas: reading it paints the picture.
  canvas,
}

/// A word card of round 4.
class TrailCard {
  TrailCard(this.letters, this.home, {this.word = const <PaintLetter>[PaintLetter.ra, PaintLetter.sa, PaintLetter.ma]});
  final List<PaintLetter> letters;
  Offset home;
  double alpha = 1, wobble = 0, glow = 0, lift = 0;
  bool gone = false;
  final List<double> lit = <double>[0, 0, 0];
  /// The activity's word (the pack word).
  final List<PaintLetter> word;
  bool get isWord => letters.length == word.length && <int>[for (int i = 0; i < word.length; i++) i].every((int i) => letters[i] == word[i]);
}

/// Path step 9 — «مَسارُ الصَّوتِ وَالقِراءَة»: the last step. Slide a finger
/// along رَسَمَ from right to left, hear رَ … سَ … مَ, faster until the
/// sounds join, then read the word alone, find it among others, and read it
/// on the great canvas — which paints itself. Every reading wakes part of
/// the grey world back to colour.
class TrailGame extends FlameGame with TapCallbacks, DragCallbacks {
  /// The home button needs a second tap (PDF p5: no accidental exit).
  final ExitGuard exitGuard = ExitGuard();

  TrailGame({ContentPack? pack, this.onComplete, this.onHome, this.reduceMotion = false, this.resume, this.onCheckpoint, this.events})
      : _content = TrailContent.bind(pack);

  final TrailBound _content;
  ContentActivity get activity => _content.activity;
  String get engineId => EngineIds.soundTrail;
  String get skin => activity.skin;
  String get contentVersion => activity.contentVersion;

  /// The word this pack is teaching, and the three cards built from it.
  List<PaintLetter> get wordLetters => _content.word;

  /// The reading item id of the word (pack word, e.g. `rasama`).
  String get itemId => _content.itemId;
  List<List<PaintLetter>> get packCards => _content.cards;
  String audioPath(PaintLetter letter) {
    final String? path = activity.audio[letter.name];
    if (path == null) {
      throw ContentPackException('trail has no audio for ${letter.name}');
    }
    return path;
  }

  /// A saved position to continue from (SAVE-01). Ignored if it is not a
  /// valid Step 9 checkpoint ([acceptsCheckpoint]).
  final GameCheckpoint? resume;

  /// Receives a checkpoint at every safe point (a round starts, a card is
  /// removed, the last reading is done).
  final CheckpointSink? onCheckpoint;

  /// Attempts and learning events (PDF G06 events p13, §11.1 p28). Every
  /// reading here is training, never reading evidence (p13, §11.4).
  final LearningEventSink? events;

  /// The current round's prompt id.
  String get _pid => 'trail.r$round';

  final void Function()? onComplete;
  final void Function()? onHome;
  final bool reduceMotion;

  static bool get autoplay => const String.fromEnvironment('TRAIL_AUTOPLAY') == '1';
  bool autoPlay = autoplay;

  static const double kWorldU = 1.85;
  /// Idle hint (PDF p8: after 4–6 s without action; never in a cold probe).
  static const double hintAfter = 5;
  static const int simplifyAfter = 2;

  /// Round 2: a reading slower than this (first to last sound) asks for a
  /// quicker one (twice at most).
  static const double fastEnough = 1.8;

  static const PaintLetter ra = PaintLetter.ra, sa = PaintLetter.sa, ma = PaintLetter.ma;

  /// The original journey's word and cards. Checkpoints and the existing
  /// tests read these; a game plays [wordLetters] and [packCards].
  static List<PaintLetter> get rasama => TrailContent.bind(null).word;
  static List<List<PaintLetter>> get cardWords => TrailContent.bind(null).cards;

  static const List<TrailRoundKind> rounds = <TrailRoundKind>[TrailRoundKind.listen, TrailRoundKind.faster, TrailRoundKind.alone, TrailRoundKind.find, TrailRoundKind.canvas];

  static const List<String> cheers = <String>['joinTwirl', 'paintFlip', 'joinDance', 'joinCartwheel'];

  /// Voiced span (seconds) of each letter recording, for blending.
  static final Map<PaintLetter, (double, double)> voiced = <PaintLetter, (double, double)>{
    PaintLetter.ra: (.27, .61),
    PaintLetter.sa: (.11, .64),
    PaintLetter.ma: (.27, .53),
  };

  final ThaloubActorComponent thaloob = ThaloubActorComponent(worldU: kWorldU, groundY: 600)
    // Trail hops / landings (valley SFX stay in trail_sfx).
    ..enableFoley();

  /// The painted valley and its animation layers (loaded without blocking).
  final TrailValley valley = TrailValley();
  Future<void> backdropLoaded = Future<void>.value();
  final VoiceLineDirector<VoiceLine> voice = VoiceLineDirector<VoiceLine>(tag: 'Trail');
  final TrailMixer sound = TrailMixer();
  final BalloonFx fx = BalloonFx();

  /// The guiding hand (demonstrates the slide; never an answer).
  final HandGuide guide = HandGuide();

  /// Letters lit by the guiding hand as it passes (display only).
  final List<double> guideLit = <double>[0, 0, 0];
  final math.Random _rnd = math.Random(9);

  TrailPhase phase = TrailPhase.idle;
  double t = 0, phaseT = 0;
  bool started = false, finishing = false;

  double worldWidth = 1280, worldHeight = 720;
  Vector2 logicalCanvas = Vector2(1280, 720);
  EdgeInsets safeInsets = EdgeInsets.zero;
  TrailLayout layout = TrailLayout(1280, 720);

  final List<void Function()> _next = <void Function()>[];
  final List<(double, void Function())> _timers = <(double, void Function())>[];
  void _later(double secs, void Function() f) => _timers.add((t + secs, f));
  int _pendingVoice = 0;

  // —— World ——
  /// Each reading awakens part of the valley: (where, size, start time).
  final List<(Offset, double, double)> reveals = <(Offset, double, double)>[];

  /// The four rune monuments (right to left) and the circle: 0 asleep → 1.
  final List<double> awake = <double>[0, 0, 0, 0];
  double circleAwake = 0, dawn = 0, canvasShow = 0;

  /// Sparks of the sounds flying from the word to the monument they wake:
  /// (monument index or 4 = circle, start time).
  final List<(int, Offset, double)> flows = <(int, Offset, double)>[];
  double wordAlpha = 0, canvasGlow = 0, paintDone = 0, paintTarget = 0, fade = 0;

  // —— Reading ——
  final List<double> lit = <double>[0, 0, 0];
  final List<double> bounce = <double>[0, 0, 0];
  int nextL = 0;
  final List<double> hitAt = <double>[0, 0, 0];
  bool dragging = false, wrongWay = false;
  int _firstHit = -1;
  final List<Offset> trail = <Offset>[];
  int? _cardDrag;
  final List<TrailCard> cards = <TrailCard>[];

  // —— Round state ——
  int round = -1;
  int stars = 0;
  double starPop = 0;
  bool canTap = false, locked = false, _asked = false, roundDone = false;
  double _lockT = 0, idleT = 0, hintT = 0;
  int wrongs = 0, hints = 0, slowTries = 0, _cheer = 0;
  int _finaleStep = 0;
  double _fireT = 0;

  final Set<TrailVoice> _interrupted = <TrailVoice>{};

  @visibleForTesting
  final List<String> beats = <String>[];
  @visibleForTesting
  int replays = 0, totalWrongs = 0, totalHints = 0, readings = 0, blends = 0, letterSounds = 0;

  @override
  Color backgroundColor() => const Color(0xFFB9A4D8);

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
    images.prefix = 'assets/';
    backdropLoaded = Future.wait(<Future<void>>[
      for (final String f in TrailValley.files)
        images.load('games/trail/$f').then((ui.Image i) {
          valley.images[f] = i;
        }),
    ]).catchError((Object e) {
      debugPrint('[Trail] valley not loaded ($e)');
      return <void>[];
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
    layout = TrailLayout(worldWidth, worldHeight, left: s.left, right: s.right);
    if (!started) {
      thaloob.actor.ground = layout.floor / thaloob.k;
    }
    final List<Offset> cp = layout.cards(cards.length);
    for (int i = 0; i < cards.length; i++) {
      cards[i].home = cp[i];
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

  void _beat(String b) {
    beats.add(b);
    debugPrint('[Trail] $b');
  }

  void _setPhase(TrailPhase p) {
    phase = p;
    phaseT = 0;
    _beat(p.name);
  }

  bool heard(TrailVoice v) => voice.spoke(v) || _interrupted.contains(v);

  /// Nothing said, queued, about to be said, or being blended.
  bool get quiet => voice.idle && _pendingVoice == 0 && t >= _blendUntil;
  double _blendUntil = 0;

  TrailRoundKind? get kind => round >= 0 && round < rounds.length ? rounds[round] : null;

  /// The word being read right now (rounds 1–3 and the demo: in the
  /// middle; round 5: on the canvas).
  WordGeom get word {
    if (kind == TrailRoundKind.canvas || phase == TrailPhase.painted || phase == TrailPhase.celebrate || phase == TrailPhase.bye) {
      // Written in light in the middle of the circle.
      return WordGeom(wordLetters, layout.circle + Offset(0, -layout.circleRy * .5), (layout.circleRy * .95).clamp(80.0, 108.0), spread: wordSpread);
    }
    return WordGeom(wordLetters, layout.wordCentre, layout.wordSize, spread: wordSpread);
  }

  bool get guides => kind == TrailRoundKind.listen || kind == TrailRoundKind.faster || phase == TrailPhase.demo;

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
    final double startX = worldWidth - safeWorld.right + 140;
    a.ground = layout.floor / thaloob.k;
    thaloob.place(startX, view: 'side', facingDir: -1);
    thaloob.homeWorldX = layout.thaloubX;
    a.onCue = _onCue;
    a.loco.onPlant = (String foot) => sound.play(TrailSfx.stepGrass, gain: foot == 'L' ? 1.1 : .9);
    sound.bed(TrailSfx.ambMeadow, gain: .7, fade: 2);
    sound.bed(TrailSfx.ambBirds, gain: .6, fade: 3);
    final _TrailResume? res = resume == null ? null : _TrailResume.parse(resume!);
    if (res != null) {
      _restore(res);
      return;
    }
    _marks();
    _setPhase(TrailPhase.arrive);
    voice.say(TrailVoice.arrive);
    thaloob.play('trailArrive');
  }

  // ------------------------------------------------------------ checkpoints

  /// Format of Step 9 checkpoints.
  static const int checkpointVersion = 1;

  /// Whether [c] is a Step 9 checkpoint this version can restore.
  static bool acceptsCheckpoint(GameCheckpoint c) => _TrailResume.parse(c) != null;

  static String _wordKey(List<PaintLetter> w) => w.map((PaintLetter l) => l.name).join('-');

  /// The checkpoint for "resume at [next]" (0–4: that round; 5: the last
  /// reading is done, the canvas paints itself and the finale follows).
  @visibleForTesting
  GameCheckpoint snapshot({int? next}) {
    final int n = next ?? round;
    final bool inFind = n == 3 && cards.length == 3;
    return GameCheckpoint(
      stateVersion: checkpointVersion,
      nextRound: n,
      roundsCompleted: n,
      state: <String, Object?>{
        'stars': stars,
        'readings': readings,
        'total_wrongs': totalWrongs,
        'total_hints': totalHints,
        'replays': replays,
        if (inFind) 'card_order': <String>[for (final TrailCard c in cards) _wordKey(c.letters)],
        if (inFind) 'gone': <int>[for (int i = 0; i < cards.length; i++) if (cards[i].gone) i],
        if (inFind) 'wrongs': wrongs,
      },
    );
  }

  void _checkpoint({int? next}) {
    final GameCheckpoint c = snapshot(next: next);
    _beat('checkpoint:${c.nextRound}');
    onCheckpoint?.call(c);
  }

  /// Rebuilds the valley as it was after [res.next] rounds (monuments awake,
  /// twilight lifted, stars, Thaloub in place, the round's cards) and
  /// continues from there; the opening story is not replayed.
  void _restore(_TrailResume res) {
    final TrailLayout L = layout;
    final int n = res.next;
    stars = res.stars;
    readings = res.readings;
    totalWrongs = res.totalWrongs;
    totalHints = res.totalHints;
    replays = res.replays;
    for (int i = 0; i < math.min(n, 4); i++) {
      awake[i] = 1;
      reveals.add((L.monument(i), L.layer(TrailLayout.monuments[i]).height, -10));
    }
    if (n >= 5) {
      circleAwake = 1;
      reveals.add((L.circle, L.circleRx, -10));
    }
    dawn = (awake.fold(0.0, (double a, double b) => a + b) + circleAwake) / 5;
    // Thaloub stands where that part of the story left him.
    final double x = n >= 4 ? L.circleStand.dx : L.thaloubX;
    thaloob.place(x, view: 'front');
    thaloob.homeWorldX = x;
    if (n >= 4) {
      // The walk to the circle has already happened.
      _climbStep = 1;
    }
    _beat('restored:$n');
    if (n >= 5) {
      round = 4;
      paintTarget = 1;
      _marks();
      _setPhase(TrailPhase.painted);
      sound.play(TrailSfx.complete);
      voice.say(TrailVoice.painted);
      thaloob.play('paintDab');
      return;
    }
    if (n == 4) {
      // Saved at the start of round 5: the independent reading comes first,
      // so the meaning picture never shows before it.
      _beginReadAlone();
      return;
    }
    _startRound(n, order: res.cardOrder);
    if (n == 3 && res.cardOrder != null) {
      for (final int i in res.gone) {
        cards[i].gone = true;
      }
      wrongs = res.wrongs;
    }
    _marks();
  }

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
      for (final TrailVoice v in TrailVoice.values) {
        if (v.once && voice.requested(v) && !voice.spoke(v)) {
          _interrupted.add(v);
        }
      }
      voice.stop();
      sound.pause();
      guide.stop();
      _endStroke(cancel: true);
    } else if (state == AppLifecycleState.resumed) {
      sound.resume();
    } else if (state == AppLifecycleState.detached) {
      cancelForExit();
    }
  }

  // ------------------------------------------------------------ cues

  void _onCue(String c) {
    switch (c) {
      case 'notice':
        _beat('notice');
        voice.say(TrailVoice.faded);
      case 'arrived':
        _beat('arrived');
      case 'r0':
      case 'r1':
      case 'r2':
        _hit(int.parse(c.substring(1)), demo: true);
      case 'read':
        if (phase == TrailPhase.demo) {
          _blendThen(.3, .05, () => voice.say(TrailVoice.word));
          _beat('demoRead');
        }
      case 'hop':
        sound.play(TrailSfx.step, gain: 1.2);
      case 'across':
        _beat('summit');
        _next.add(() {
          thaloob.actor.turn('front');
          _beginReadAlone();
        });
      case 'tada':
        _beat('tada');
        sound.play(TrailSfx.fanfare);
        sound.later(.4, TrailSfx.confetti);
        _fireT = 0;
        _finaleStep = 2;
        voice.say(TrailVoice.champion);
        voice.say(TrailVoice.goodbye);
        _next.add(() => thaloob.play('goodbye'));
      default:
        break;
    }
  }

  // ------------------------------------------------------------ sound

  /// Plays [letters] as one word from the letter recordings: each starts
  /// where the previous one's voice ends (+[gap] s) — the sounds join.
  /// Where the letter's voice starts and ends in its recording (seconds):
  /// the pack's timing markers (PDF p27), measured from the file; the
  /// original hand-tuned table only if a pack has none.
  (double, double) voicedOf(PaintLetter l) {
    final LetterSpec? spec = activity.letters[l.name];
    if (spec != null) {
      return (spec.onsetMs / 1000, spec.offsetMs / 1000);
    }
    return voiced[l]!;
  }

  /// Letter spacing of the word (client, 2026-12-14: «رَسَمَ» spaced out):
  /// two tatweels on a joined pair, two thin spaces after ر.
  static const int wordSpread = 2;

  /// Minimum silence between two letter sounds (client, 2026-12-14: each
  /// sound on its own, not overlapped, not rushed).
  static const double minLetterGap = .3;

  /// Game time when the last queued letter recording has finished.
  double _letterFreeAt = 0;

  /// Game time when the last queued letter's voice ends.
  double _voiceEndAt = -100;

  /// Plays [letters] one after another, starting [at] s from now (or once
  /// any queued letter has finished). Each recording starts only after the
  /// previous one has fully ended, and the voices are at least
  /// [minLetterGap] (or [gap], if longer) apart. Returns when the last voice
  /// ends, in seconds from now.
  double blend(List<PaintLetter> letters, {double gap = .05, double at = 0}) {
    blends++;
    final double g = math.max(gap, minLetterGap);
    double fileFree = math.max(at, _letterFreeAt - t);
    // Relative to now: the previous letter's voice end (if still recent).
    double voiceEnd = _voiceEndAt - t;
    for (final PaintLetter l in letters) {
      final (double s0, double s1) = voicedOf(l);
      final double start = math.max(fileFree, voiceEnd + g - s0);
      sound.file(l.sound.path, secs: math.max(0, start));
      fileFree = start + l.sound.duration.inMilliseconds / 1000;
      voiceEnd = start + s1;
    }
    _letterFreeAt = t + fileFree;
    _voiceEndAt = t + voiceEnd;
    sound.later(voiceEnd + .05, TrailSfx.chord, gain: .8);
    _blendUntil = math.max(_blendUntil, t + voiceEnd + .5);
    _beat('blend:${letters.map((PaintLetter l) => l.name).join()}');
    return voiceEnd;
  }

  /// Blends the word after [delay], then runs [then] once it has ended.
  void _blendThen(double delay, double gap, void Function() then, {double pause = .25}) {
    _pendingVoice++;
    _later(delay, () {
      final double end = blend(wordLetters, gap: gap);
      _later(end + pause, () {
        _pendingVoice--;
        then();
      });
    });
  }

  /// A letter heard as the finger reaches it.
  void _letterSound(PaintLetter l, int i) {
    letterSounds++;
    // Queued behind the previous letter (a quick swipe never stacks them):
    // the file starts once the previous one has ended and the voices are at
    // least [minLetterGap] apart.
    final (double s0, double s1) = voicedOf(l);
    final double begin = math.max(t, math.max(_letterFreeAt, _voiceEndAt + minLetterGap - s0));
    sound.file(audioPath(l), secs: begin - t);
    _letterFreeAt = begin + l.sound.duration.inMilliseconds / 1000;
    _voiceEndAt = begin + s1;
    _blendUntil = math.max(_blendUntil, _letterFreeAt);
    sound.play(<TrailSfx>[TrailSfx.note1, TrailSfx.note2, TrailSfx.note3][i], gain: .7);
  }

  /// The hand demonstrates reading the word: it touches the first letter
  /// on the right, slides left across every letter (each lighting, with a
  /// soft bell, as it passes) and lifts past the last one. [from] starts it
  /// at a later letter ("carry on to the end").
  void guideWord({double secs = 1.6, int repeats = 1, double delay = 0, int from = 0, String tag = ''}) {
    final WordGeom w = word;
    final double y = w.bounds.bottom - w.fs * .04;
    final double x0 = from <= 0 ? w.bounds.right + 14 : w.boxes[from.clamp(0, 2)].right;
    final List<Offset> path = <Offset>[Offset(x0, y), for (int i = math.max(0, from); i < 3; i++) Offset(w.boxes[i].center.dx, y), Offset(w.bounds.left - 14, y)];
    for (int i = 0; i < 3; i++) {
      guideLit[i] = 0;
    }
    guide.show(path, moveSecs: secs, repeats: repeats, delay: delay, tag: tag, onProgress: (double u) {
      final Offset tip = Offset(path.first.dx + (path.last.dx - path.first.dx) * u, y);
      for (int i = 0; i < 3; i++) {
        if (tip.dx <= w.boxes[i].center.dx && guideLit[i] < 1 && (i >= from)) {
          guideLit[i] = 1;
          sound.play(<TrailSfx>[TrailSfx.note1, TrailSfx.note2, TrailSfx.note3][i], gain: .45);
        }
      }
      if (u <= 0) {
        for (int i = 0; i < 3; i++) {
          guideLit[i] = i < from ? 1 : 0;
        }
      }
    });
    _beat('guide:$tag');
  }

  List<TrailCard> get _liveCards => cards.where((TrailCard c) => !c.gone).toList();

  /// The hand slides across a word card (that is how to hear it).
  void guideCard(TrailCard c, {double delay = 0, String tag = ''}) {
    final Size s = layout.cardSize;
    final double y = c.home.dy + s.height * .4;
    guide.show(<Offset>[Offset(c.home.dx + s.width / 2 - 8, y), Offset(c.home.dx - s.width / 2 + 8, y)], moveSecs: 1.2, delay: delay, tag: tag);
    _beat('guide:$tag');
  }

  /// What the word shows lit: the child's progress, or the demonstration.
  List<double> get shownLit => <double>[for (int i = 0; i < 3; i++) math.max(lit[i], guideLit[i])];

  /// Mouth openness for [v] at [secs] into the recording (0 before / after).
  static double mouthAt(TrailVoice v, double secs) {
    final List<double>? env = kTrailMouth[v.file];
    if (env == null || secs < 0) {
      return 0;
    }
    final int i = (secs * 25).floor();
    return i < env.length ? env[i] : 0;
  }

  // ------------------------------------------------------------ input

  Offset _w(Vector2 p) {
    final Vector2 v = camera.globalToLocal(p);
    return Offset(v.x, v.y);
  }

  bool _isHome(Offset w) {
    final EdgeInsets inset = safeWorld;
    final double r = hudBtnRadius;
    return (w - Offset(inset.left + r + 13, inset.top + r + 13)).distance <= r + 8;
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (started && _isHome(_w(event.canvasPosition))) {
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
    if (started && !finishing) {
      tapAt(_w(event.canvasPosition));
    }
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
    if (dragging) {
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
    _endStroke(cancel: true);
  }

  bool get accepting => phase == TrailPhase.round && canTap && !locked && !roundDone;

  /// The child takes over: whatever Thaloub was saying stops.
  int _askTok = 0;

  void _takeOver() {
    _askTok++;
    // The child acts: the demonstration gives way at once.
    guide.stop();
    idleT = 0;
    hintT = 0;
    if (voice.busy) {
      final VoiceLine? v = voice.now;
      if (v is TrailVoice && v.once) {
        _interrupted.add(v);
      }
      voice.stop();
    }
    voice.skipQueued();
  }

  void tapAt(Offset w) {
    if (phase == TrailPhase.readAlone) {
      if ((w - continueButton).distance <= continueR + 10) {
        continueReading();
      }
      return;
    }
    if (phase != TrailPhase.round) {
      return;
    }
    if ((w - layout.replay).distance <= TrailLayout.replayR + 12) {
      replay();
      return;
    }
    if (!accepting) {
      return;
    }
    if (kind == TrailRoundKind.find) {
      final int c = _cardAt(w);
      if (c >= 0) {
        _choose(c);
      }
      return;
    }
    final WordGeom g = word;
    if (!g.band.contains(w)) {
      return;
    }
    final int i = g.letterAtX(w.dx);
    if (i < 0) {
      return;
    }
    _takeOver();
    _beat('tap:$i');
    if (i == nextL) {
      _hit(i);
      if (nextL == 3) {
        _read();
      }
    } else {
      // Out of order: it still says its sound (exploring is fine).
      bounce[i] = 1;
      _letterSound(wordLetters[i], i);
    }
  }

  void replay() {
    if (phase != TrailPhase.round || roundDone || locked) {
      return;
    }
    replays++;
    events?.event('prompt_replayed', <String, Object?>{'prompt': _pid});
    idleT = 0;
    voice.skipQueued();
    _ask(again: true);
    _beat('replay');
  }

  int _cardAt(Offset w) {
    final Size s = layout.cardSize;
    for (int i = 0; i < cards.length; i++) {
      if (!cards[i].gone && Rect.fromCenter(center: cards[i].home, width: s.width, height: s.height).inflate(10).contains(w)) {
        return i;
      }
    }
    return -1;
  }

  void dragStart(Offset w) {
    if (!accepting) {
      return;
    }
    if (kind == TrailRoundKind.find) {
      final int c = _cardAt(w);
      if (c < 0) {
        return;
      }
      _cardDrag = c;
      for (int k = 0; k < 3; k++) {
        cards[c].lit[k] = 0;
      }
    } else if (!word.band.contains(w)) {
      return;
    }
    _takeOver();
    dragging = true;
    wrongWay = false;
    _firstHit = -1;
    trail
      ..clear()
      ..add(w);
    if (kind != TrailRoundKind.find) {
      _resetLetters();
    }
    _beat('stroke');
    if (_cardDrag == null) {
      events?.event('blend_start', <String, Object?>{'prompt': _pid});
    }
    dragMove(w);
  }

  void dragMove(Offset w) {
    if (!dragging) {
      return;
    }
    final Offset prev = trail.isEmpty ? w : trail.last;
    trail.add(w);
    if (trail.length > 24) {
      trail.removeAt(0);
    }
    if (_cardDrag != null) {
      _cardMove(_cardDrag!, prev, w);
      return;
    }
    final WordGeom g = word;
    if (!g.band.inflate(30).contains(w)) {
      return;
    }
    final int i = g.letterAtX(w.dx);
    if (i < 0) {
      return;
    }
    if (_firstHit < 0) {
      _firstHit = i;
    }
    if (_firstHit > 0 && w.dx > prev.dx + .5) {
      // Started on the left and moving right: the wrong way.
      wrongWay = true;
    }
    if (wrongWay) {
      if (bounce[i] < .2) {
        bounce[i] = 1;
      }
      return;
    }
    // Reaching a letter sounds it (and any skipped by a quick swipe).
    while (nextL <= i && nextL < 3) {
      _hit(nextL);
    }
  }

  void _cardMove(int c, Offset prev, Offset w) {
    final TrailCard card = cards[c];
    final Size s = layout.cardSize;
    final WordGeom g = WordGeom(card.letters, card.home + const Offset(0, 4), s.height * .62);
    final int i = g.letterAtX(w.dx);
    if (i < 0 || card.lit[i] > 0) {
      return;
    }
    // Lights as the finger crosses it, right to left. Only the word's own
    // card sounds its letters: another card spells a word FTH-01 does not
    // teach («سَمَرَ», «مَرَسَ»), so it lights silently (D-VOCAB-02).
    for (int k = 0; k <= i; k++) {
      if (card.lit[k] == 0) {
        card.lit[k] = 1;
        if (card.isWord) {
          _letterSound(card.letters[k], k);
        } else {
          sound.play(<TrailSfx>[TrailSfx.note1, TrailSfx.note2, TrailSfx.note3][k], gain: .5);
        }
      }
    }
  }

  void dragEnd() => _endStroke();

  void _endStroke({bool cancel = false}) {
    if (!dragging) {
      return;
    }
    dragging = false;
    final int? c = _cardDrag;
    _cardDrag = null;
    if (cancel || c != null) {
      if (c != null && cards[c].lit.every((double v) => v > 0)) {
        _beat('cardRead:$c');
      }
      return;
    }
    if (!accepting) {
      return;
    }
    if (nextL == 3) {
      _read();
    } else if (wrongWay) {
      _beat('wrongWay');
      events?.attempt(_pid, choice: 'wrong_way', correct: false);
      events?.hint(_pid, kind: 'corrective');
      _resetLetters();
      voice.say(TrailVoice.fromRight);
      // Show the right way: from the first letter on the right, across to
      // the left, each letter lighting as the finger passes.
      guideWord(secs: 1.7, repeats: 2, delay: .3, tag: 'fromRight');
      hintT = 2.4;
      sound.play(TrailSfx.wobble, gain: .7);
      thaloob.play('balloonPoint', 'target');
    } else if (nextL > 0) {
      _beat('incomplete:$nextL');
      events?.attempt(_pid, choice: 'incomplete', correct: false);
      events?.hint(_pid, kind: 'corrective');
      voice.say(TrailVoice.finish);
      // Carry on from where the finger stopped to the end of the word.
      guideWord(secs: 1.2, delay: .3, from: nextL, tag: 'finish');
      sound.play(TrailSfx.hint, gain: .6);
      final int keep = nextL;
      _later(2.6, () {
        if (nextL == keep && !dragging && !roundDone) {
          _resetLetters();
        }
      });
    }
  }

  void _resetLetters() {
    nextL = 0;
    for (int i = 0; i < 3; i++) {
      lit[i] = 0;
    }
  }

  void _hit(int i, {bool demo = false}) {
    if (i >= 3) {
      return;
    }
    if (!demo) {
      events?.event('unit_enter', <String, Object?>{'prompt': _pid, 'unit': i, 'letter': wordLetters[i].name});
      events?.event('unit_audio', <String, Object?>{'unit': i, 'letter': wordLetters[i].name});
    }
    lit[i] = 1;
    bounce[i] = 1;
    hitAt[i] = t;
    nextL = i + 1;
    final Rect b = word.boxes[i];
    fx.sparkle(b.center, 12, color: wordLetters[i].color);
    _letterSound(wordLetters[i], i);
    if (kind == TrailRoundKind.canvas && !demo) {
      // Reading the canvas word paints it, a third per sound.
      paintTarget = (i + 1) / 3 * .9;
      sound.play(TrailSfx.brush, gain: .9);
    }
    _beat('hit:$i');
  }

  /// All three sounds were heard, in order: the word is read.
  void _read() {
    final double pace = hitAt[2] - hitAt[0];
    final TrailRoundKind k = kind!;
    if (k == TrailRoundKind.faster && pace > fastEnough && slowTries < 2) {
      slowTries++;
      _beat('slow:${pace.toStringAsFixed(1)}');
      events?.attempt(_pid, choice: 'slow', correct: false);
      locked = true;
      _lockT = 1.2;
      _blendThen(.4, .35, () {
        voice.say(TrailVoice.faster);
        _resetLetters();
      });
      return;
    }
    readings++;
    roundDone = true;
    canTap = false;
    _beat('read:${pace.toStringAsFixed(1)}');
    events?.attempt(_pid, choice: 'read', correct: true);
    events?.event('blend_complete', <String, Object?>{'prompt': _pid, 'pace_s': double.parse(pace.toStringAsFixed(2))});
    // Hear it read back as one word, then the praise.
    _blendThen(.35, k == TrailRoundKind.listen ? .2 : .04, () {
      voice.say(TrailVoice.word);
      voice.say(round.isEven ? TrailVoice.praise1 : TrailVoice.praise2);
    });
    final String cheer = cheers[_cheer++ % cheers.length];
    if (k != TrailRoundKind.canvas) {
      _next.add(() => thaloob.play(cheer));
    }
    _reveal(round);
  }

  void _choose(int c) {
    final TrailCard card = cards[c];
    _takeOver();
    if (card.isWord) {
      _beat('found:$c');
      events?.attempt(_pid, choice: _wordKey(card.letters), correct: true);
      roundDone = true;
      canTap = false;
      readings++;
      card.glow = 1;
      card.lift = 1;
      for (final TrailCard o in cards) {
        if (o != card) {
          o.gone = true;
        }
      }
      sound.play(TrailSfx.harp);
      _blendThen(.4, .04, () => voice.say(TrailVoice.found));
      _next.add(() => thaloob.play(cheers[_cheer++ % cheers.length]));
      _reveal(round);
    } else {
      wrongs++;
      totalWrongs++;
      _beat('wrongCard:$c');
      events?.attempt(_pid, choice: _wordKey(card.letters), correct: false);
      card.wobble = 1;
      locked = true;
      _lockT = 1.6;
      sound.play(TrailSfx.wobble);
      // D-VOCAB-02 (option b): a wrong card is never read aloud. Its
      // letters spell another word («سَمَرَ», «مَرَسَ»), which FTH-01 does
      // not teach. The wobble, the "not this one" line (same timing) and the
      // retry stay.
      _pendingVoice++;
      _later(1.9, () {
        _pendingVoice--;
        voice.say(TrailVoice.notThis);
      });
      if (wrongs >= simplifyAfter) {
        for (final TrailCard o in cards) {
          if (!o.isWord && !o.gone) {
            o.gone = true;
            _beat('simplified');
            events?.hint(_pid, kind: 'simplify');
            break;
          }
        }
      }
      // The wrong picks (and a removed card) are part of the round's state.
      _checkpoint();
      _next.add(() => thaloob.play('joinOops'));
    }
  }

  /// The reading awakens a monument (rounds 1–4, right to left) or the
  /// circle (round 5): the sounds fly from the word to it as sparks, then
  /// its runes light up from the bottom.
  void _reveal(int r) {
    final TrailLayout L = layout;
    final Offset to = r < 4 ? L.monument(r) : L.circle;
    reveals.add((to, r < 4 ? L.layer(TrailLayout.monuments[r]).height : L.circleRx, t + .8));
    flows.add((r, word.centre, t + .1));
    sound.later(.75, TrailSfx.wash);
    _beat('reveal:$r');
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
    sound.frame(dt, speaking: voice.speaking, hush: phase == TrailPhase.round && canTap && quiet);
    // Lip-sync: Thaloub's jaw follows the loudness of the very recording
    // that is playing, timed from when it really started.
    final VoiceLine? line = voice.now;
    double? mouthNow;
    if (line is TrailVoice && line.recorded) {
      final Duration? el = AudioManager.instance.voiceElapsed(line.path);
      mouthNow = el == null ? 0 : mouthAt(line, el.inMicroseconds / 1e6);
    }
    thaloob.actor.mouth = mouthNow;
    thaloob.speaking = voice.speaking && line is TrailVoice;
    thaloob.advance(dt);
    fx.update(dt);
    guide.update(dt);
    if (!guide.active) {
      for (int i = 0; i < 3; i++) {
        guideLit[i] = math.max(0, guideLit[i] - dt * 2);
      }
    }
  }

  void _marks() {
    final TrailLayout L = layout;
    thaloob.mark('sky', Offset(L.fx(.6), 120));
    thaloob.mark('canvas', kind == TrailRoundKind.canvas ? L.canvas.center : L.monument(math.max(0, math.min(3, round))));
    final WordGeom g = word;
    for (int i = 0; i < 3; i++) {
      thaloob.mark('w$i', Offset(g.boxes[i].center.dx, g.bounds.bottom + 20));
    }
    thaloob.mark('target', kind == TrailRoundKind.find ? (_cardOf(true)?.home ?? L.wordCentre) : g.centre);
    thaloob.mark('region', L.canvas.center);
  }

  TrailCard? _cardOf(bool word) {
    for (final TrailCard c in cards) {
      if (c.isWord == word && !c.gone) {
        return c;
      }
    }
    return null;
  }

  /// How much of the world has its colour back (0 … 1, for tests/logs).
  double get colour => reveals.isEmpty ? 0 : (reveals.length / 5).clamp(0.0, 1.0);

  void _animate(double dt) {
    for (int i = 0; i < 3; i++) {
      bounce[i] = math.max(0, bounce[i] - dt * 2.5);
    }
    starPop = math.max(0, starPop - dt * 2.5);
    hintT = math.max(0, hintT - dt);
    canvasGlow = math.max(0, canvasGlow - dt * .6);
    if (_lockT > 0) {
      _lockT -= dt;
      if (_lockT <= 0) {
        locked = false;
      }
    }
    final bool showWord = (phase.index >= TrailPhase.explain.index && phase.index <= TrailPhase.round.index && kind != TrailRoundKind.find && kind != TrailRoundKind.canvas) || phase == TrailPhase.demo || phase == TrailPhase.readAlone;
    wordAlpha = showWord ? math.min(1, wordAlpha + dt * 2) : math.max(0, wordAlpha - dt * 2);
    for (final TrailCard c in cards) {
      c.wobble = math.max(0, c.wobble - dt * 1.4);
      c.glow = c.isWord && hintT > 0 ? math.sin(t * 7).abs() : math.max(c.isWord && wrongs >= simplifyAfter ? .4 : 0, c.glow - dt);
      c.alpha = c.gone ? math.max(0, c.alpha - dt * 2) : math.min(1, c.alpha + dt * 2);
      c.lift = math.max(0, c.lift - dt * .3);
      for (int k = 0; k < 3; k++) {
        if (_cardDrag == null) {
          c.lit[k] = math.max(0, c.lit[k] - dt * .5);
        }
      }
    }
    if (paintDone < paintTarget) {
      paintDone = math.min(paintTarget, paintDone + dt / 1.2);
    }
    // Monuments awaken after their sparks arrive; the twilight lifts.
    for (int i = 0; i < reveals.length; i++) {
      if (t < reveals[i].$3) {
        continue;
      }
      if (i < 4) {
        final double before = awake[i];
        awake[i] = math.min(1, awake[i] + dt / 1.6);
        if (before == 0) {
          fx.sparkle(layout.monument(i), 26, color: const Color(0xFF8FE3FF), speed: 260);
          fx.ring(layout.monument(i), 20, 170, const Color(0xFFBFF0FF));
          sound.play(TrailSfx.harp, gain: .8);
        }
      } else {
        final double before = circleAwake;
        circleAwake = math.min(1, circleAwake + dt / 1.4);
        if (before == 0) {
          fx.ring(layout.circle, 30, layout.circleRx, const Color(0xFFBFF0FF));
          sound.play(TrailSfx.reveal);
        }
      }
    }
    final double target = (awake.fold(0.0, (double a, double b) => a + b) + circleAwake) / 5;
    dawn += (target - dawn) * (1 - math.exp(-dt * 1.5));
    flows.removeWhere(((int, Offset, double) f) => t - f.$3 > 1.0);
    final bool showCanvas = kind == TrailRoundKind.canvas || phase.index >= TrailPhase.painted.index;
    canvasShow = showCanvas ? math.min(1, canvasShow + dt / 1.2) : math.max(0, canvasShow - dt);
    if (phase == TrailPhase.bye && fade > 0) {
      fade = math.min(1, fade + dt / .8);
    }
  }

  /// Radius of reveal [i] now.
  double revealRadius(int i) {
    final (Offset _, double r, double s) = reveals[i];
    final double u = ((t - s) / 1.8).clamp(0.0, 1.0);
    return r * (1 - math.pow(1 - u, 3)).toDouble();
  }

  // ------------------------------------------------------------ direction

  void _direct(double dt) {
    final FoxActor a = thaloob.actor;
    switch (phase) {
      case TrailPhase.idle:
      case TrailPhase.done:
        return;
      case TrailPhase.arrive:
        if (a.cues.contains('arrived') && heard(TrailVoice.faded) && quiet && !a.busy) {
          _setPhase(TrailPhase.explain);
          canvasGlow = 1;
          sound.play(TrailSfx.sparkle);
          voice.say(TrailVoice.explain);
          thaloob.mark('letter', layout.wordCentre);
          thaloob.play('explain');
        }
      case TrailPhase.explain:
        if (heard(TrailVoice.explain) && quiet && phaseT > 1.2) {
          _setPhase(TrailPhase.demo);
          _resetLetters();
          voice.say(TrailVoice.demo);
        }
      case TrailPhase.demo:
        if (!a.cues.contains('read') && heard(TrailVoice.demo) && quiet && a.name != 'trailRead') {
          thaloob.play('trailRead', .95);
        }
        if (a.cues.contains('read') && heard(TrailVoice.word) && quiet && !a.busy && phaseT > 2) {
          _setPhase(TrailPhase.yourTurn);
          _resetLetters();
          voice.say(TrailVoice.yourTurn);
          guideWord(secs: 1.8, delay: .8, tag: 'yourTurn');
          thaloob.play('yourTurn');
        }
      case TrailPhase.yourTurn:
        if (heard(TrailVoice.yourTurn) && quiet && !a.busy) {
          _startRound(0);
        }
      case TrailPhase.round:
        _directRound(dt);
      case TrailPhase.readAlone:
        if (!observerHold) {
          readAloneT += dt;
        }
        if (autoPlay && readAloneT >= readAloneMin + .5) {
          continueReading();
        }
      case TrailPhase.climb:
        if (_climbStep == 0 && !a.busy && !a.loco.on && phaseT > .5) {
          _climbStep = 1;
          _beat('summit');
          thaloob.actor.turn('front');
          _beginReadAlone();
        }
      case TrailPhase.painted:
        if (paintDone >= 1 && heard(TrailVoice.painted) && quiet && !a.busy && _finaleStep == 0) {
          _finaleStep = 1;
          _setPhase(TrailPhase.celebrate);
          thaloob.play('joinFinale');
        }
      case TrailPhase.celebrate:
        _fireworks(dt);
        if (_finaleStep == 2 && heard(TrailVoice.goodbye) && quiet && !a.busy) {
          _finaleStep = 3;
          _setPhase(TrailPhase.bye);
        }
      case TrailPhase.bye:
        _fireworks(dt);
        if (phaseT > .8) {
          if (fade == 0) {
            fade = .01;
            sound.stopAll();
          }
          if (fade >= 1 && !finishing) {
            finishing = true;
            _setPhase(TrailPhase.done);
            events?.event('game_complete', <String, Object?>{'stars': stars});
            Future<void>.delayed(const Duration(milliseconds: 300), () => onComplete?.call());
          }
        }
    }
  }

  void _fireworks(double dt) {
    if (_finaleStep < 2 || _fireT > 4) {
      return;
    }
    final double before = _fireT;
    _fireT += dt;
    if ((before / .4).floor() != (_fireT / .4).floor()) {
      final List<Color> cols = <Color>[ra.color, sa.color, ma.color, AppColors.letterMagic];
      final Color col = cols[_rnd.nextInt(cols.length)];
      final Offset p = Offset(layout.fx(.15 + _rnd.nextDouble() * .7), 90 + _rnd.nextDouble() * 160);
      fx.ring(p, 10, 130, col);
      fx.sparkle(p, 24, color: col, speed: 330);
      sound.play(TrailSfx.sparkle, gain: .6);
    }
    if ((before / 1.1).floor() != (_fireT / 1.1).floor()) {
      fx.confetti(Offset(layout.fx(.2 + _rnd.nextDouble() * .6), -20), 26);
    }
  }

  // ------------------------------------------------------------ read alone

  /// Seconds of quiet before the child may continue (the reading moment).
  static const double readAloneMin = 3;

  /// Seconds in [TrailPhase.readAlone].
  double readAloneT = 0;

  /// Held by the screen while an adult scores the reading (OBS-01).
  bool observerHold = false;

  /// The continue button under the word (shown after [readAloneMin]).
  Offset get continueButton => layout.wordCentre + const Offset(0, 190);
  static const double continueR = 46;

  bool get canContinueReading => phase == TrailPhase.readAlone && readAloneT >= readAloneMin && !observerHold;

  void _beginReadAlone() {
    guide.stop();
    voice.skipQueued();
    cards.clear();
    round = 3; // the canvas (round 5) is not on screen yet
    _resetLetters();
    hintT = 0;
    idleT = 0;
    readAloneT = 0;
    _setPhase(TrailPhase.readAlone);
    _beat('readAlone');
    _checkpoint(next: 4);
    events?.event('independent_prompt', <String, Object?>{'item': itemId});
    thaloob.actor.mood = 'attentive';
    thaloob.play('earListen');
  }

  /// The child (or the adult, after scoring) moves on to round 5.
  void continueReading() {
    if (!canContinueReading) {
      return;
    }
    _beat('readAloneDone');
    events?.event('independent_done', <String, Object?>{'item': itemId, 'secs': double.parse(readAloneT.toStringAsFixed(1))});
    // Already saved at the start of the reading (next = 4).
    _startRound(4, save: false);
  }

  void _startRound(int r, {List<List<PaintLetter>>? order, bool save = true}) {
    guide.stop();
    round = r;
    wrongs = 0;
    hints = 0;
    idleT = 0;
    hintT = 0;
    slowTries = 0;
    canTap = false;
    locked = false;
    _asked = false;
    roundDone = false;
    _resetLetters();
    _setPhase(TrailPhase.round);
    _beat('round$r:${rounds[r].name}');
    if (rounds[r] == TrailRoundKind.find) {
      _dealCards(order: order);
    } else {
      cards.clear();
    }
    if (save) {
      _checkpoint();
    }
    if (rounds[r] == TrailRoundKind.canvas) {
      canvasGlow = 1;
    } else {
      thaloob.actor.mood = 'attentive';
      thaloob.homeWorldX = layout.thaloubX;
      thaloob.mark('letter', layout.wordCentre);
      thaloob.play('explain');
    }
  }

  bool _sameLetters(List<PaintLetter> a, List<PaintLetter> b) {
    if (a.length != b.length) {
      return false;
    }
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }

  void _dealCards({List<List<PaintLetter>>? order}) {
    if (order == null) {
      order = List<List<PaintLetter>>.of(packCards);
      // The word is never in the middle slot first time (no easy guess by
      // position), and the order is fixed per game for fair replays.
      order.shuffle(_rnd);
      if (_sameLetters(order[1], wordLetters)) {
        final List<PaintLetter> m = order.removeAt(1);
        order.insert(0, m);
      }
    }
    final List<Offset> cp = layout.cards(3);
    cards
      ..clear()
      ..addAll(<TrailCard>[for (int i = 0; i < 3; i++) TrailCard(order[i], cp[i], word: wordLetters)..alpha = 0]);
    sound.play(TrailSfx.whoosh);
  }

  void _ask({bool again = false}) {
    final TrailRoundKind k = kind!;
    final TrailVoice prompt = switch (k) {
      TrailRoundKind.listen => TrailVoice.listenEach,
      TrailRoundKind.faster => TrailVoice.faster,
      TrailRoundKind.alone => TrailVoice.alone,
      TrailRoundKind.find => TrailVoice.findWord,
      TrailRoundKind.canvas => TrailVoice.bigCanvas,
    };
    voice.say(prompt);
    if (!again) {
      events?.prompt(_pid, item: _content.itemId);
      if (k == TrailRoundKind.alone) {
        events?.event('independent_prompt', <String, Object?>{'prompt': _pid});
      }
      switch (k) {
        case TrailRoundKind.listen:
          guideWord(secs: 2.4, delay: .6, tag: 'listenEach');
        case TrailRoundKind.faster:
          guideWord(secs: .9, repeats: 2, delay: .6, tag: 'faster');
        case TrailRoundKind.alone:
          // One brief example, then the child reads with no help at all.
          guideWord(secs: 1.4, delay: .5, tag: 'alone');
        case TrailRoundKind.find:
          if (cards.isNotEmpty) {
            guideCard(cards.first, delay: .6, tag: 'findWord');
          }
        case TrailRoundKind.canvas:
          guideWord(secs: 1.6, delay: .6, tag: 'bigCanvas');
      }
    }
    if (k == TrailRoundKind.find) {
      // The word to find, heard as one word.
      _pendingVoice++;
      final int tok = _askTok;
      _later(prompt.duration.inMilliseconds / 1000 + .3, () {
        _pendingVoice--;
        // Not if the child has already acted meanwhile.
        if (tok == _askTok) {
          blend(wordLetters, gap: .05);
        }
      });
    } else if (again) {
      // Listen again: each sound, slowly.
      for (final PaintLetter l in wordLetters) {
        voice.say(l.sound);
      }
    }
  }

  void _directRound(double dt) {
    final FoxActor a = thaloob.actor;
    if (!_asked && !a.loco.on && (kind != TrailRoundKind.find || cards.every((TrailCard c) => c.alpha > .9))) {
      _asked = true;
      canTap = true;
      _ask();
    }
    // Hint after a quiet spell: a hand shows the way.
    if (canTap && !locked && !roundDone && quiet && !dragging) {
      idleT += dt;
      if (idleT >= hintAfter) {
        idleT = 0;
        hints++;
        totalHints++;
        hintT = 3.6;
        _beat('hint$hints');
        events?.hint(_pid);
        sound.play(TrailSfx.hint);
        voice.say(TrailVoice.hint);
        if (kind == TrailRoundKind.find) {
          // First hint: touch each card to hear it; later: the word itself.
          final TrailCard? w = _cardOf(true);
          if (hints >= 2 && w != null) {
            guide.show(<Offset>[w.home], kind: GuideKind.taps, repeats: 2, tag: 'hint');
          } else {
            guideCard(_liveCards.first, tag: 'hint');
          }
        } else {
          guideWord(secs: 1.6, repeats: 2, tag: 'hint');
        }
        if (kind != TrailRoundKind.canvas) {
          thaloob.play('balloonPoint', 'target');
        }
      }
    }
    if (autoPlay) {
      _autoAct(dt);
    }
    if (roundDone && quiet && !a.busy && !dragging) {
      final double since = _doneT += dt;
      if (since < 1.2) {
        return;
      }
      _doneT = 0;
      stars = round + 1;
      events?.event('round_complete', <String, Object?>{'round': round, 'stars': stars});
      starPop = 1;
      sound.play(TrailSfx.sparkle);
      if (round == 3) {
        // To the summit: the last reading is on the great canvas.
        cards.clear();
        _setPhase(TrailPhase.climb);
        _climbStep = 0;
        // He walks to the rim of the circle (and waves the child over).
        thaloob.homeWorldX = layout.circleStand.dx;
        thaloob.play('hello');
        _beat('climb');
      } else if (round == 4) {
        _checkpoint(next: 5);
        paintTarget = 1;
        _setPhase(TrailPhase.painted);
        sound.play(TrailSfx.complete);
        voice.say(TrailVoice.painted);
        thaloob.play('paintDab');
      } else {
        _startRound(round + 1);
      }
    }
  }

  double _doneT = 0;
  int _climbStep = 0;

  // ------------------------------------------------------------ autopilot

  double _autoT = 0;
  (Offset, Offset, double, double)? _autoSlide;
  int _autoStep = 0;

  /// Simulator verification only, through the same input paths as a
  /// child: round 1 listens again, then taps the letters in order; round 2
  /// first slides too slowly, then quickly; round 3 waits for the hint,
  /// slides the wrong way once, then right; round 4 picks a wrong card once,
  /// then the word; round 5 slides across the canvas.
  void _autoAct(double dt) {
    if (_autoSlide != null) {
      final (Offset a, Offset b, double d, double u) = _autoSlide!;
      final double nu = u + dt / d;
      dragMove(Offset.lerp(a, b, nu.clamp(0.0, 1.0))!);
      if (nu >= 1) {
        _autoSlide = null;
        dragEnd();
      } else {
        _autoSlide = (a, b, d, nu);
      }
      return;
    }
    if (!accepting || !quiet || thaloob.actor.busy) {
      _autoT = 0;
      return;
    }
    _autoT += dt;
    if (_autoT < 1.2) {
      return;
    }
    _autoT = 0;
    final WordGeom g = word;
    void slide(double secs, {bool reverse = false}) {
      final Offset r = Offset(g.bounds.right + 10, g.centre.dy), l = Offset(g.bounds.left - 10, g.centre.dy);
      debugPrint('[Trail] autoplay: slide ${secs}s${reverse ? ' (wrong way)' : ''}');
      dragStart(reverse ? l : r);
      _autoSlide = (reverse ? l : r, reverse ? r : l, secs, 0);
    }

    switch (kind!) {
      case TrailRoundKind.listen:
        if (replays == 0) {
          tapAt(layout.replay);
        } else {
          debugPrint('[Trail] autoplay: tap letter $nextL');
          tapAt(g.boxes[nextL].center);
        }
      case TrailRoundKind.faster:
        slide(slowTries == 0 ? 3.8 : .9);
      case TrailRoundKind.alone:
        if (hints == 0) {
          return;
        }
        slide(1.0, reverse: _autoStep == 0);
        _autoStep++;
      case TrailRoundKind.find:
        final TrailCard? w = wrongs == 0 ? _cardOf(false) : _cardOf(true);
        if (w != null) {
          debugPrint('[Trail] autoplay: tap card ${w.isWord ? 'رَسَمَ' : '(other)'}');
          tapAt(w.home);
        }
      case TrailRoundKind.canvas:
        slide(1.4);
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
  final TrailGame g;

  @override
  void render(Canvas canvas) {
    final TrailLayout L = g.layout;
    // The current monument charges a little with each sound heard.
    final int cur = g.phase == TrailPhase.round && g.round < 4 ? g.round : -1;
    final double charge = g.lit.fold(0.0, (double a, double b) => a + b) / 3;
    g.valley.back(canvas, L, g.t, awake: g.awake, circle: math.max(g.circleAwake, g.kind == TrailRoundKind.canvas ? .25 + .2 * charge : 0), charge: charge, current: cur, dawn: g.dawn);
    // Sparks of the sounds flying to the monument they wake.
    for (final (int r, Offset from, double t0) in g.flows) {
      final double u = ((g.t - t0) / .75).clamp(0.0, 1.0);
      if (u <= 0) {
        continue;
      }
      final Offset to = r < 4 ? L.monument(r) : L.circle;
      for (int k = 0; k < 3; k++) {
        final double v = (u - k * .08).clamp(0.0, 1.0);
        final Offset p = Offset.lerp(from, to, v)! + Offset(0, -math.sin(v * math.pi) * 90 + (k - 1) * 10);
        final Color col = g.wordLetters[k].color;
        canvas.drawCircle(p, 14, Paint()..shader = ui.Gradient.radial(p, 14, <Color>[col.withValues(alpha: .7), col.withValues(alpha: 0)]));
        canvas.drawCircle(p, 4, Paint()..color = const Color(0xFFFFFFFF));
      }
    }
    TrailArt.bigCanvas(canvas, L, g.t, paint: g.paintDone, glow: g.canvasGlow, k: g.canvasShow);
  }
}

class _Front extends Component {
  _Front(this.g);
  final TrailGame g;

  @override
  void render(Canvas canvas) {
    final TrailLayout L = g.layout;
    // The reading word (middle) or the word on the canvas.
    if (g.wordAlpha > 0) {
      TrailArt.word(canvas, g.word, g.t, lit: g.shownLit, bounce: g.bounce, guides: g.guides, alpha: g.wordAlpha);
    }
    if (g.kind == TrailRoundKind.canvas && g.phase == TrailPhase.round) {
      TrailArt.word(canvas, g.word, g.t, lit: g.shownLit, bounce: g.bounce, guides: false, ribbon: 0);
    }
    for (final TrailCard c in g.cards) {
      TrailArt.card(canvas, c.home, L.cardSize, c.letters, g.t, alpha: c.alpha, glow: c.glow, wobble: c.wobble, lift: c.lift * 20, lit: c.lit);
    }
    if (g.dragging) {
      TrailArt.fingerTrail(canvas, g.trail, g.t);
    }
    g.fx.render(canvas);
    g.valley.front(canvas, L, g.t, life: g.dawn, dawn: g.dawn);
  }
}

class _Hud extends Component {
  _Hud(this.g);
  final TrailGame g;

  @override
  void render(Canvas canvas) {
    final TrailLayout L = g.layout;
    if (g.phase.index >= TrailPhase.yourTurn.index && g.phase.index < TrailPhase.bye.index) {
      TrailArt.stars(canvas, L.stars, TrailGame.rounds.length, g.stars, g.t, pop: g.starPop);
    }
    if (g.phase == TrailPhase.round) {
      TrailArt.replay(canvas, L.replay, g.t, playing: g.voice.now is LetterSoundLine, nudge: g.hints > 0 && g.voice.idle ? 1 : 0);
    }
    if (g.phase == TrailPhase.readAlone) {
      _readAlone(canvas, L);
    }
    // The guiding hand (prompts, hints, the right direction).
    g.guide.render(canvas, scale: 1.15);
    if (g.fade > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, L.w, L.h), Paint()..color = Color.fromRGBO(255, 255, 255, g.fade));
    }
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

extension on _Hud {
  /// «دَوْرُكَ الآن!» over the word; after the quiet moment, a big ◀ to go on.
  void _readAlone(Canvas canvas, TrailLayout L) {
    final double k = (g.readAloneT / .4).clamp(0.0, 1.0);
    final TextPainter tp = TextPainter(
      text: const TextSpan(text: 'دَوْرُكَ الآن!', style: TextStyle(fontFamily: 'Cairo', fontSize: 40, fontWeight: FontWeight.w800, color: Color(0xFF2B1A5C))),
      textDirection: TextDirection.rtl,
    )..layout();
    final Offset pc = L.wordCentre + const Offset(0, -112);
    final RRect pill = RRect.fromRectAndRadius(Rect.fromCenter(center: pc, width: tp.width + 56, height: tp.height + 18), const Radius.circular(40));
    canvas.drawRRect(pill, Paint()..color = Color.fromRGBO(255, 255, 255, .92 * k));
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, k));
    tp.paint(canvas, pc - Offset(tp.width / 2, tp.height / 2));
    canvas.restore();
    tp.dispose();
    if (g.readAloneT >= TrailGame.readAloneMin && !g.observerHold) {
      final double p = 1 + .06 * math.sin(g.t * 5);
      final Offset c = g.continueButton;
      canvas.drawCircle(c, TrailGame.continueR * p, Paint()..color = AppColors.letterSin);
      canvas.drawCircle(c, TrailGame.continueR * p, Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4);
      // Pointing left: forward in a right-to-left story.
      final Path arrow = Path()
        ..moveTo(c.dx - 18, c.dy)
        ..lineTo(c.dx + 12, c.dy - 18)
        ..lineTo(c.dx + 12, c.dy + 18)
        ..close();
      canvas.drawPath(arrow, Paint()..color = const Color(0xFFFFFFFF));
    }
  }
}

/// A validated Step 9 checkpoint.
class _TrailResume {
  const _TrailResume({
    required this.next,
    required this.stars,
    required this.readings,
    required this.totalWrongs,
    required this.totalHints,
    required this.replays,
    this.cardOrder,
    this.gone = const <int>[],
    this.wrongs = 0,
  });

  final int next, stars, readings, totalWrongs, totalHints, replays, wrongs;
  final List<List<PaintLetter>>? cardOrder;
  final List<int> gone;

  static final Map<String, List<PaintLetter>> _words = <String, List<PaintLetter>>{
    for (final List<PaintLetter> w in TrailGame.cardWords) TrailGame._wordKey(w): w,
  };

  /// Null unless [c] is a complete, consistent Step 9 checkpoint.
  static _TrailResume? parse(GameCheckpoint c) {
    if (c.stateVersion != TrailGame.checkpointVersion || c.nextRound < 0 || c.nextRound > TrailGame.rounds.length) {
      return null;
    }
    final Map<String, Object?> m = c.state;
    final int? stars = CheckpointRead.integer(m, 'stars', max: TrailGame.rounds.length);
    final int? readings = CheckpointRead.integer(m, 'readings', max: 1000);
    final int? tw = CheckpointRead.integer(m, 'total_wrongs', max: 1000);
    final int? th = CheckpointRead.integer(m, 'total_hints', max: 1000);
    final int? rp = CheckpointRead.integer(m, 'replays', max: 1000);
    // Stars are one per finished round: anything else is inconsistent.
    if (stars == null || stars != c.nextRound || readings == null || tw == null || th == null || rp == null) {
      return null;
    }
    List<List<PaintLetter>>? order;
    List<int> gone = const <int>[];
    int wrongs = 0;
    if (m.containsKey('card_order')) {
      final List<String>? keys = CheckpointRead.strings(m, 'card_order', maxLength: 3);
      final List<int>? g = CheckpointRead.integers(m, 'gone', max: 2, maxLength: 2);
      final int? w = CheckpointRead.integer(m, 'wrongs', max: 1000);
      if (c.nextRound != 3 || keys == null || keys.length != 3 || keys.toSet().length != 3 || keys.any((String k) => !_words.containsKey(k)) || g == null || w == null) {
        return null;
      }
      order = <List<PaintLetter>>[for (final String k in keys) _words[k]!];
      // The word itself can never be the removed card.
      if (g.any((int i) => order![i][0] == TrailGame.ra && order[i][1] == TrailGame.sa)) {
        return null;
      }
      gone = g;
      wrongs = w;
    }
    return _TrailResume(next: c.nextRound, stars: stars, readings: readings, totalWrongs: tw, totalHints: th, replays: rp, cardOrder: order, gone: gone, wrongs: wrongs);
  }
}

