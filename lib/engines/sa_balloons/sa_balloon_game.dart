import 'dart:async';
import 'dart:math' as math;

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
import '../common/skin_tint.dart';
import '../content/engine_content.dart';
import '../paint/paint_voice.dart' show PaintLetter;
import '../seen_clip/seen_stage_paint.dart' show SeenStagePaint;
import 'sa_balloon_voice.dart';
import 'sa_balloon_world.dart';
import 'sa_balloons.dart';

/// Moments that will carry sound once the recordings exist. The game emits
/// them through [SaBalloonGame.onAudioCue]; nothing is played today.
enum SaBalloonCue {
  /// Thaloub floats in over the rooftops.
  entrance,

  /// He shows the green سَ: "find the س!" (round 1).
  instruction,

  /// The balloon swarm rises.
  swarmIn,

  /// A balloon pops (every pop).
  balloonPop,

  /// A hidden target is uncovered.
  targetRevealed,

  /// A target is caught (zooms to the centre).
  targetCaught,

  /// The caught target lands in its slot.
  slotFilled,

  /// Idle hint: a hidden target glints and Thaloub points.
  hint,

  /// All targets of the round found; balloons fly away.
  roundComplete,

  /// "Say it" window (mic ring), round 1: سَ; round 2: سمكة.
  sayIt,

  /// Flight to the next rooftop.
  transition,

  /// The word round is introduced (سمكة).
  wordIntro,

  /// Fireworks and cheering.
  celebration,

  /// The game is over; returning to the path.
  complete,
}

enum BalloonPhase {
  idle,
  flyIn,
  intro,
  play,
  catching,
  roundClear,
  sayIt,
  transition,
  finale,
  done,
}

typedef SaBalloonCallback = void Function();

/// Path step 4 — Letter س balloon game, "Lantern Rooftops at Dusk".
///
/// Structure follows the reference: a flying entrance, the target is shown,
/// a swarm of balloons hides it, the child pops balloons to uncover it, each
/// find zooms into a progress pill; then "say it", a flight to the next
/// rooftop, the word round (سمكة), and a celebration.
class SaBalloonGame extends FlameGame with TapCallbacks {
  /// The home button needs a second tap (PDF p5: no accidental exit).
  final ExitGuard exitGuard = ExitGuard();

  SaBalloonGame({
    ContentPack? pack,
    this.onComplete,
    this.onHome,
    this.onAudioCue,
    this.reduceMotion = false,
    this.resume,
    this.onCheckpoint,
    this.events,
  }) : _content = BalloonContent.bind(pack);

  /// The loaded Pop & Catch activity (lantern-rooftop skin).
  final BalloonBound _content;
  ContentActivity get activity => _content.activity;
  String get engineId => EngineIds.popCatch;
  String get skin => activity.skin;
  String get contentVersion => activity.contentVersion;

  /// Rounds from the loaded pack. The shipped pack is the original journey.
  List<(TargetKind, int)> get rounds => _content.rounds;

  /// The original journey's rounds, used to accept checkpoints saved by it.
  static List<(TargetKind, int)> get kRounds => BalloonContent.bind(null).rounds;

  /// Decoy letters hidden in each round (PDF p10 G01, p25
  /// `distractorPolicy: introduced_only`). FTH-01: two رَ tokens, since رَ
  /// was introduced in step 1 and مَ is not introduced until step 5.
  List<List<PaintLetter>> get decoys => _content.decoys;

  /// Whether round [r] is the (dormant) سمكة word round. VOCAB-01 removed it
  /// from the shipped pack and the pack validator refuses it.
  bool _wordRound(int r) => rounds[r].$1 == TargetKind.samaka;

  /// Attempts and learning events (PDF G01 events p10, §11.1 p28). Catching
  /// the letter is training, never reading evidence (§11.4).
  final LearningEventSink? events;

  /// The prompt for the next target of the current round.
  String get _pid => 'sa_balloons.r$round.t$found';

  /// A saved position to continue from (SAVE-01). Ignored unless it is a
  /// valid Step 4 checkpoint ([acceptsCheckpoint]).
  final GameCheckpoint? resume;

  /// Receives a checkpoint at every safe point (a round starts, a target is
  /// caught, the round is complete, the flight to the next roof, the
  /// finale).
  final CheckpointSink? onCheckpoint;

  final SaBalloonCallback? onComplete;
  final SaBalloonCallback? onHome;
  final bool reduceMotion;

  /// Audio hook: connect recordings here later.
  void Function(SaBalloonCue cue)? onAudioCue;

  /// Simulator verification only (`--dart-define=SA_BALLOON_AUTOPLAY=1`):
  /// taps balloons through the same [tapAt] path a finger uses.
  static bool get autoplay => const String.fromEnvironment('SA_BALLOON_AUTOPLAY') == '1';

  /// Auto-tapping (the define above, or tests).
  bool autoTaps = autoplay;

  static const double kWorldU = 1.85;

  static const double flyInDur = 4.2;
  static const double transitionDur = 3.4;
  /// Idle hint (PDF p8: after 4–6 s without action).
  static const double hintAfter = 5;

  /// Hint after this many decoy taps in a row (PDF p8, p25 `hintAfterWrong`).
  static const int hintAfterWrong = 2;
  /// Repeat-after-me: the pause (after Thaloub's line ends) that the child
  /// gets to say it; the mic ring fills over it.
  static const double sayPause = 3.2;

  /// A revealed target waits for the child's tap; after this long Thaloub
  /// points at it (silently).
  static const double revealNudge = 3;

  final ThaloubActorComponent thaloob = ThaloubActorComponent(worldU: kWorldU, groundY: SaBalloonWorld.terraceFloor)
    // Thaloub's hops, landings and cheers (balloon pops keep their own).
    ..enableFoley();
  final BalloonFx fx = BalloonFx();
  final List<Balloon> balloons = <Balloon>[];
  final List<BalloonTarget> targets = <BalloonTarget>[];
  final math.Random _rnd = math.Random(3);

  @visibleForTesting
  final List<SaBalloonCue> cueLog = <SaBalloonCue>[];

  BalloonPhase phase = BalloonPhase.idle;
  double t = 0, phaseT = 0;
  int round = 0;
  bool started = false, finishing = false;

  /// Caught count this round.
  int found = 0;

  /// The music bed level this frame asked for (1, or ducked under speech).
  @visibleForTesting
  double musicLevel = 1;
  @visibleForTesting
  int pops = 0;

  double worldWidth = 1280, worldHeight = 720;
  Vector2 logicalCanvas = Vector2(1280, 720);
  EdgeInsets safeInsets = EdgeInsets.zero;

  /// Camera travel over the city.
  double scroll = 0;

  // Catch animation.
  int _catchIdx = -1;
  Offset _catchFrom = Offset.zero;
  double _sinceProgress = 0;
  double _lastFlyX = 0, _lastFlyY = 0;
  double _autoT = 0;
  double _lookT = 0;
  bool _swarmed = false, _introShown = false;
  double _fireT = 0;
  bool _goodbye = false;

  double _swarmAt = -1, _pauseT = -1;
  int _hints = 0, _wrongStreak = 0, _decoyTaps = 0;
  bool _nudged = false;

  // ---- voice (one line at a time, queued in order, never cut off)
  final List<SaVoice> _voiceQueue = <SaVoice>[];
  final Set<SaVoice> _voiceRequested = <SaVoice>{};
  final Set<SaVoice> voiceFinished = <SaVoice>{};
  SaVoice? voiceNow;
  int _voiceSeq = 0;

  @visibleForTesting
  final List<SaVoice> voiceLog = <SaVoice>[];

  bool get voiceBusy => voiceNow != null;
  bool get voiceIdle => voiceNow == null && _voiceQueue.isEmpty;

  /// Asks Thaloub to say [v]. Lines play one at a time in request order;
  /// a line already playing or waiting is not added again, and one-time
  /// lines are never repeated.
  void say(SaVoice v) {
    if (v.once && _voiceRequested.contains(v)) {
      return;
    }
    if (voiceNow == v || _voiceQueue.contains(v)) {
      return;
    }
    _voiceRequested.add(v);
    _voiceQueue.add(v);
    _pumpVoice();
  }

  bool spoke(SaVoice v) => voiceFinished.contains(v);

  void _pumpVoice() {
    if (voiceNow != null || _voiceQueue.isEmpty) {
      return;
    }
    final SaVoice v = _voiceQueue.removeAt(0);
    voiceNow = v;
    voiceLog.add(v);
    final int token = ++_voiceSeq;
    final Stopwatch sw = Stopwatch()..start();
    debugPrint('[SaBalloon] voice start ${v.file} (game ${t.toStringAsFixed(2)}s, phase ${phase.name})');
    unawaited(() async {
      try {
        await AudioManager.instance.playIntroVoice(v.path, fallback: v.duration);
      } catch (_) {
        // Completion still advances below.
      }
      debugPrint('[SaBalloon] voice end   ${v.file} after ${(sw.elapsedMilliseconds / 1000).toStringAsFixed(2)}s (file ${(v.ms / 1000).toStringAsFixed(2)}s)');
      if (token != _voiceSeq) {
        return;
      }
      voiceNow = null;
      voiceFinished.add(v);
      _pumpVoice();
    }());
  }

  /// Stops the voice and drops anything queued.
  void _stopVoice() {
    _voiceSeq++;
    _voiceQueue.clear();
    voiceNow = null;
    AudioManager.instance.cancelIntroVoice();
  }

  /// Leaving the game (home, done, dispose): voice, music and pops stop.
  void cancelForExit() {
    _stopVoice();
    AudioManager.instance.stopRunnerAudio();
    AudioManager.instance.stopBalloonPops();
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
      // Backgrounded: the voice stops, the music waits.
      _stopVoice();
      unawaited(AudioManager.instance.pauseRunnerMusic());
    } else if (state == AppLifecycleState.resumed) {
      unawaited(AudioManager.instance.resumeRunnerMusic());
    } else if (state == AppLifecycleState.detached) {
      cancelForExit();
    }
  }

  /// Balloon bunch: 0 = held in his paw, 1 = tied to the post.
  double bunchTied = 0;
  bool _tie = false;

  @override
  Color backgroundColor() => const Color(0xFF2B2363);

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
    await world.add(_BackLayer(this)..priority = -30);
    await world.add(SkinTintLayer(activity.skinTint, () => Size(worldWidth, worldHeight))..priority = -25);
    await world.add(_PlayLayer(this)..priority = -20);
    await world.add(_FrontLayer(this)..priority = -10);
    await world.add(thaloob..priority = 0);
    await world.add(_HudLayer(this)..priority = 20);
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
  }

  EdgeInsets get safeWorld {
    final double z = camera.viewfinder.zoom;
    if (z <= 0) {
      return EdgeInsets.zero;
    }
    return EdgeInsets.only(left: safeInsets.left / z, right: safeInsets.right / z, top: safeInsets.top / z, bottom: safeInsets.bottom / z);
  }

  double get hudBtnRadius {
    final double z = camera.viewfinder.zoom;
    return z <= 0 ? 31 : (24 / z).clamp(31.0, 48.0);
  }

  double get _k => thaloob.k;

  // ------------------------------------------------------------ layout

  double get perchX => safeWorld.left + 190;
  Rect get playRect => Rect.fromLTRB(perchX + 190, 150, worldWidth - 70 - safeWorld.right, 520);

  /// Terrace k's left edge on screen.
  double terraceX(int k) => k * rooftopGap - scroll - 20;

  /// Distance between rooftops (a little more than a screen, so the next
  /// one is not in view until the flight).
  double get rooftopGap => worldWidth + 120;
  Offset get postTop => Offset(terraceX(round) + 330 + safeWorld.left * .5, 548);
  Offset get pillCentre => Offset(worldWidth / 2, 70);
  Offset get stageCentre => Offset(playRect.center.dx, 330);

  /// Where round [r]'s targets sit, then its decoys. Up to five target
  /// spots and three decoy spots, spaced so tokens do not overlap on a 4:3
  /// tablet either.
  List<Offset> _anchorsFor(int r) {
    final Rect p = playRect;
    Offset at(double x, double y) => Offset(p.left + p.width * x, p.top + p.height * y);
    if (_wordRound(r)) {
      return <Offset>[at(.55, .5)];
    }
    const List<(double, double)> targetSpots = <(double, double)>[(.18, .62), (.52, .3), (.84, .66), (.34, .9), (.7, .1)];
    const List<(double, double)> decoySpots = <(double, double)>[(.3, .18), (.62, .84), (.88, .18)];
    return <Offset>[
      for (int i = 0; i < rounds[r].$2; i++) at(targetSpots[i].$1, targetSpots[i].$2),
      for (int i = 0; i < decoys[r].length; i++) at(decoySpots[i].$1, decoySpots[i].$2),
    ];
  }

  // ------------------------------------------------------------ cues

  void _cue(SaBalloonCue c) {
    cueLog.add(c);
    onAudioCue?.call(c);
  }

  void _setPhase(BalloonPhase p) {
    phase = p;
    phaseT = 0;
  }

  // ------------------------------------------------------------ start

  void start() {
    if (started) {
      return;
    }
    started = true;
    events?.event('game_start', <String, Object?>{'resume': resume?.nextRound});
    finishing = false;
    t = 0;
    round = 0;
    found = 0;
    pops = 0;
    cueLog.clear();
    voiceLog.clear();
    voiceFinished.clear();
    _voiceRequested.clear();
    _voiceQueue.clear();
    voiceNow = null;
    _hints = 0;
    _wrongStreak = 0;
    _decoyTaps = 0;
    balloons.clear();
    targets.clear();
    fx.clear();
    scroll = -worldWidth * .8;
    bunchTied = 0;
    _tie = false;
    final FoxActor a = thaloob.actor;
    a.reset();
    thaloob.fx.clear();
    thaloob.place(-170, view: 'front');
    thaloob.homeWorldX = perchX;
    a.ground = 300 / _k;
    thaloob.shadow = false;
    _lastFlyX = -170;
    _lastFlyY = 300;
    // Same looping bed as Thaloub Run, under the whole game.
    unawaited(AudioManager.instance.startRunnerMusic());
    final _SaResume? res = resume == null ? null : _SaResume.parse(resume!);
    if (res != null) {
      _restore(res);
      return;
    }
    thaloob.play('balloonFly');
    _setPhase(BalloonPhase.flyIn);
    _cue(SaBalloonCue.entrance);
    say(SaVoice.entrance);
  }

  // ------------------------------------------------------------ checkpoints

  /// Format of Step 4 checkpoints. v2 (Stage 6, VOCAB-01): the round list
  /// comes from the pack and the سمكة round is gone; v1 checkpoints (two
  /// rounds: سَ then سمكة, 2 = finale) are migrated by [_SaResume.parse].
  static const int checkpointVersion = 2;

  /// Whether [c] is a Step 4 checkpoint this version can restore.
  static bool acceptsCheckpoint(GameCheckpoint c) => _SaResume.parse(c) != null;

  /// A checkpoint saved before VOCAB-01 (v1) in today's format, or null.
  static GameCheckpoint? migrateV1(GameCheckpoint c) => _SaResume.migrateV1(c);

  /// Restore point used by the last [start] (tests), or null.
  @visibleForTesting
  String? restoredAt;

  /// The checkpoint for round [next] (0–1; 2 = the finale): `play` with the
  /// targets [found] so far, or `say` = the round is complete and the
  /// "say it" pause follows.
  @visibleForTesting
  GameCheckpoint snapshot({int? next, String stage = 'play'}) {
    final int n = next ?? round;
    final int f = n == round && n < rounds.length ? found : 0;
    return GameCheckpoint(
      stateVersion: checkpointVersion,
      nextRound: n,
      roundsCompleted: stage == 'say' ? n + 1 : n,
      state: <String, Object?>{'stage': stage, 'found': f, 'pops': pops, 'hints': _hints},
    );
  }

  void _checkpoint({int? next, String stage = 'play'}) {
    final GameCheckpoint c = snapshot(next: next, stage: stage);
    debugPrint('[SaBalloon] checkpoint ${c.nextRound} ${c.state}');
    onCheckpoint?.call(c);
  }

  /// Rebuilds the rooftops as they were: Thaloub landed on the right roof,
  /// the camera over it, the caught targets in the pill; then the round
  /// (its remaining targets), the "say it" pause, or the finale. The
  /// opening flight is not replayed.
  void _restore(_SaResume res) {
    final int r = math.min(res.next, rounds.length - 1);
    round = r;
    scroll = rooftopGap * r;
    pops = res.pops;
    _hints = res.hints;
    _land();
    bunchTied = 1;
    restoredAt = '${res.next}:${res.stage}:${res.found}';
    debugPrint('[SaBalloon] restored $restoredAt');
    if (res.next >= rounds.length) {
      found = rounds[r].$2;
      _setPhase(BalloonPhase.finale);
      _cue(SaBalloonCue.celebration);
      say(SaVoice.goodbye);
      thaloob.actor.mood = 'attentive';
      thaloob.play('celebrate');
      _goodbye = false;
      fx.confetti(Offset(worldWidth / 2, -20), 70);
      return;
    }
    if (res.stage == 'say') {
      found = rounds[r].$2;
      _setPhase(BalloonPhase.sayIt);
      _cue(SaBalloonCue.sayIt);
      _pauseT = -1;
      thaloob.mark('letter', stageCentre);
      say(_wordRound(r) ? SaVoice.sayItSamaka : SaVoice.sayItSeen);
      thaloob.play('explain');
      return;
    }
    _beginRoundIntro();
    found = res.found;
    for (int i = 0; i < found; i++) {
      targets[i].caught = true;
    }
    if (found > 0) {
      _checkpoint();
    }
  }

  // ------------------------------------------------------------ rounds

  void _beginRoundIntro() {
    _setPhase(BalloonPhase.intro);
    found = 0;
    _introShown = false;
    _swarmed = false;
    _swarmAt = -1;
    _nudged = false;
    _sinceProgress = 0;
    targets.clear();
    final List<Offset> anchors = _anchorsFor(round);
    final int real = _wordRound(round) ? 1 : rounds[round].$2;
    for (int i = 0; i < anchors.length; i++) {
      // The round's targets first (indices 0…count−1), then its decoys.
      targets.add(BalloonTarget(anchor: anchors[i], kind: rounds[round].$1, phase: i * 2.1, decoy: i < real ? null : decoys[round][i - real]));
    }
    // Only the first target is shown; the rest wait below the rooftops.
    for (int i = 0; i < targets.length; i++) {
      targets[i].pos = Offset(anchors[i].dx, worldHeight + 220);
    }
    _checkpoint();
  }

  void _spawnSwarm() {
    _swarmed = true;
    _cue(SaBalloonCue.swarmIn);
    final Rect p = playRect;
    // Free balloons: a jittered grid over the whole play area, surging up
    // from behind the rooftops into it.
    const double gap = 96;
    final int cols = math.max(4, (p.width / gap).floor());
    final int rows = math.max(3, ((p.height + 60) / (gap * .9)).floor());
    int i = 0;
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (reduceMotion && (r + c).isOdd) {
          continue;
        }
        final Offset home = Offset(
          p.left + (c + .5 + (r.isOdd ? .4 : 0) - .2) * p.width / cols + (_rnd.nextDouble() - .5) * 30,
          p.top - 30 + (r + .5) * (p.height + 60) / rows + (_rnd.nextDouble() - .5) * 30,
        );
        _spawnFree(home, i++, delay: r * 120 + _rnd.nextDouble() * 220);
      }
    }
    // Cover balloons over each target (they arrive with the swarm).
    final List<Offset> offs = rounds[round].$1 == TargetKind.seen
        ? const <Offset>[Offset(-24, -16), Offset(26, -10), Offset(0, 26)]
        : const <Offset>[Offset(-38, -44), Offset(38, -40), Offset(-34, 40), Offset(36, 44)];
    for (int ti = 0; ti < targets.length; ti++) {
      // A target already caught (restored round) needs no covers.
      if (targets[ti].caught) {
        continue;
      }
      for (int j = 0; j < offs.length; j++) {
        final Balloon b = Balloon(
          pos: targets[ti].pos + offs[j] + Offset(0, 300 + j * 40),
          r: rounds[round].$1 == TargetKind.seen ? 46 : 52,
          color: kBalloonColors[(ti * 2 + j + 1) % kBalloonColors.length],
          phase: _rnd.nextDouble() * 6.28,
          coverOf: ti,
          coverOffset: offs[j],
        )..z = 1.5 + _rnd.nextDouble();
        balloons.add(b);
      }
    }
    balloons.sort((Balloon a, Balloon b) => a.z.compareTo(b.z));
  }

  void _spawnFree(Offset home, int i, {double delay = 0}) {
    final Balloon b = Balloon(
      pos: Offset(home.dx + (_rnd.nextDouble() - .5) * 40, worldHeight + 70 + delay),
      r: 41 + _rnd.nextDouble() * 9,
      color: kBalloonColors[(i * 7 + _rnd.nextInt(3)) % kBalloonColors.length],
      phase: _rnd.nextDouble() * 6.28,
    )
      ..home = home
      ..z = _rnd.nextDouble();
    b.vel = Offset(0, -560 - _rnd.nextDouble() * 160);
    balloons.add(b);
  }

  /// Popped swarm balloons are sometimes replaced from below.
  final List<(double, Offset)> _refill = <(double, Offset)>[];

  int _coversLeft(int ti) => balloons.where((Balloon b) => b.coverOf == ti).length;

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

  /// One tap at world point [w] (fingers and autoplay both come here).
  void tapAt(Offset w) {
    // Repeat-after-me: once the child has had a moment, a tap on the big
    // letter / word or the mic moves on.
    if (phase == BalloonPhase.sayIt && _pauseT >= 1.2) {
      if ((w - stageCentre).distance < 170 || (w - (stageCentre + const Offset(0, 190))).distance < 80) {
        _pauseT = sayPause;
      }
      return;
    }
    if (phase != BalloonPhase.play) {
      return;
    }
    _lookAt(w);
    // An uncovered target always wins the tap.
    for (int i = 0; i < targets.length; i++) {
      final BalloonTarget tg = targets[i];
      if (tg.revealed && !tg.caught && !tg.dismissed && tg.hit(w)) {
        _catch(i);
        return;
      }
    }
    // Front-most balloon under the finger pops.
    for (int i = balloons.length - 1; i >= 0; i--) {
      final Balloon b = balloons[i];
      if (b.hit(w)) {
        _pop(i);
        return;
      }
    }
    // A target you can see can be caught directly.
    for (int i = 0; i < targets.length; i++) {
      final BalloonTarget tg = targets[i];
      if (!tg.caught && !tg.dismissed && tg.hit(w)) {
        _catch(i);
        return;
      }
    }
  }

  void _pop(int i) {
    final Balloon b = balloons.removeAt(i);
    pops++;
    if (b.home != null && _rnd.nextDouble() < .5) {
      _refill.add((t + 2.5, b.home!));
    }
    _cue(SaBalloonCue.balloonPop);
    unawaited(AudioManager.instance.playBalloonPop());
    fx.pop(b.pos, b.color, b.r);
    // Neighbours get pushed by the burst.
    for (final Balloon o in balloons) {
      final Offset d = o.pos - b.pos;
      final double dist = d.distance;
      if (dist < 170 && dist > 1) {
        o.vel += d / dist * 240 * (1 - dist / 170);
        o.squashV += 3 * (1 - dist / 170);
      }
    }
    final int ti = b.coverOf;
    final FoxActor a = thaloob.actor;
    if (ti < 0) {
      // Not where the letter is: no "success" sound, just Thaloub's face:
      // he follows it, tilts his head, and after a few he points the way.
      _wrongStreak++;
      events?.event('distractor_hit', <String, Object?>{'prompt': _pid, 'kind': 'empty_balloon'});
      a.kick('headR', _wrongStreak.isEven ? 70 : -70);
      a.kick('headY', 18);
      if (_wrongStreak >= 4 && voiceIdle && a.name == 'attentive') {
        _wrongStreak = 0;
        thaloob.play('balloonPoint');
      }
    } else {
      _wrongStreak = 0;
      a.kick('headY', -30);
      a.kick('earBendL', -120);
      a.kick('earBendR', -120);
    }
    if (ti >= 0 && _coversLeft(ti) == 0 && !targets[ti].revealed && targets[ti].isDecoy) {
      // A decoy letter is uncovered: no sparkle, no "found it".
      targets[ti].revealed = true;
      targets[ti].revealT = t;
    } else if (ti >= 0 && _coversLeft(ti) == 0 && !targets[ti].revealed) {
      final BalloonTarget tg = targets[ti];
      tg.revealed = true;
      tg.revealT = t;
      fx.sparkle(tg.pos, 10, color: const Color(0xFFB9FFE6));
      fx.ring(tg.pos, 50, 140, AppColors.letterSin);
      _cue(SaBalloonCue.targetRevealed);
      _nudged = false;
      // He spots it with the child: eyes wide, ears up.
      if (a.name == 'attentive') {
        final Offset sp = tg.pos / _k;
        a.look = () => sp;
        _lookT = 1.2;
        a.kick('headY', -40);
        a.kick('earBendL', -200);
        a.kick('earBendR', -200);
      }
    }
  }

  void _catch(int i) {
    final BalloonTarget tg = targets[i];
    if (tg.caught || tg.dismissed) {
      return;
    }
    if (tg.isDecoy) {
      _decoyTap(i);
      return;
    }
    _decoyTaps = 0;
    // Catching سَ is the right answer; a decoy letter is the wrong one.
    events?.attempt(_pid, choice: 'target', correct: true);
    events?.event('target_hit', <String, Object?>{'prompt': _pid, 'kind': rounds[round].$1.name});
    tg.caught = true;
    _catchIdx = i;
    _catchFrom = tg.pos;
    _sinceProgress = 0;
    // Its covers (if any were left) float away.
    for (final Balloon b in balloons) {
      if (b.coverOf == i) {
        b.coverOf = -1;
        b.vel += const Offset(0, -260);
      }
    }
    fx.sparkle(tg.pos, 14);
    fx.ring(tg.pos, 40, 160, AppColors.letterSin);
    _cue(SaBalloonCue.targetCaught);
    final FoxActor a = thaloob.actor;
    a.mood = 'attentive';
    if (_wordRound(round)) {
      say(SaVoice.catchSamaka);
      thaloob.play('balloonWow');
    } else {
      say(<SaVoice>[SaVoice.catchSeen1, SaVoice.catchSeen2, SaVoice.catchSeen3][found.clamp(0, 2)]);
      thaloob.play(<String>['yes', 'clap', 'balloonCheer'][found.clamp(0, 2)]);
    }
    _setPhase(BalloonPhase.catching);
  }

  /// A decoy letter was tapped: a funny, non-rewarding reaction (PDF p10:
  /// no X, no right/wrong screen). It wobbles and floats away; Thaloub
  /// shakes his head. After [hintAfterWrong] such taps the hint shows.
  void _decoyTap(int i) {
    final BalloonTarget tg = targets[i];
    tg.dismissed = true;
    tg.dismissT = t;
    tg.revealed = true;
    events?.attempt(_pid, choice: tg.decoy!.name, correct: false);
    events?.event('distractor_hit', <String, Object?>{'prompt': _pid, 'kind': 'letter', 'letter': tg.decoy!.name});
    for (final Balloon b in balloons) {
      if (b.coverOf == i) {
        b.coverOf = -1;
        b.vel += const Offset(0, -200);
      }
    }
    fx.sparkle(tg.pos, 6, color: const Color(0xFFFFFFFF));
    final FoxActor a = thaloob.actor;
    a.kick('headR', 90);
    a.kick('headY', 24);
    Future<void>.delayed(const Duration(milliseconds: 180), () => a.kick('headR', -90));
    _decoyTaps++;
    if (_decoyTaps >= hintAfterWrong) {
      _decoyTaps = 0;
      _sinceProgress = 0;
      _hint();
    }
  }

  void _lookAt(Offset w) {
    final FoxActor a = thaloob.actor;
    if (a.name == 'attentive') {
      final Offset s = w / _k;
      a.look = () => s;
      _lookT = .7;
    }
  }

  // ------------------------------------------------------------ update

  @override
  void update(double dt) {
    super.update(dt);
    if (!started) {
      return;
    }
    dt = dt.clamp(0.0, 0.05);
    t += dt;
    phaseT += dt;
    if (!finishing || phase == BalloonPhase.finale) {
      _direct(dt);
    }
    if (phase != BalloonPhase.catching) {
      _stepBalloons(dt);
    }
    for (final BalloonTarget tg in targets) {
      tg.glint = math.max(0, tg.glint - dt * .9);
    }
    fx.update(dt);

    // Bunch: tie / untie.
    bunchTied = (bunchTied + (_tie ? dt : -dt) / .45).clamp(0.0, 1.0);

    if (_lookT > 0) {
      _lookT -= dt;
      if (_lookT <= 0 && thaloob.actor.name == 'attentive') {
        thaloob.actor.look = null;
      }
    }
    final Offset tgt = _currentTargetPoint();
    thaloob.mark('target', tgt);
    thaloob.mark('swarm', playRect.center / _k);
    thaloob.speaking = voiceBusy;
    // The music bed ducks while Thaloub speaks (PDF p27).
    musicLevel = voiceBusy ? AudioManager.musicDuckedUnderSpeech : 1;
    AudioManager.instance.setRunnerMusicVolume(musicLevel);
    thaloob.advance(dt);
  }

  Offset _currentTargetPoint() {
    for (final BalloonTarget tg in targets) {
      if (!tg.caught && !tg.isDecoy) {
        return tg.pos;
      }
    }
    return stageCentre;
  }

  void _stepBalloons(double dt) {
    final Rect p = playRect;
    final bool away = phase == BalloonPhase.roundClear || phase == BalloonPhase.sayIt || phase == BalloonPhase.transition || phase == BalloonPhase.finale;
    // Targets drift gently around their anchors (or rise into place).
    for (int i = 0; i < targets.length; i++) {
      final BalloonTarget tg = targets[i];
      if (tg.caught) {
        continue;
      }
      if (tg.dismissed) {
        if (t - tg.dismissT > .6) {
          tg.pos += Offset(math.sin(t * 3 + tg.phase) * 40 * dt, -220 * dt);
        }
        continue;
      }
      final Offset goal = tg.anchor + Offset(math.sin(t * .5 + tg.phase) * 16, math.sin(t * .7 + tg.phase) * 10);
      final bool showNow = i == 0 && phase == BalloonPhase.intro && _introShown;
      if (phase == BalloonPhase.intro && !showNow && !_swarmed) {
        continue;
      }
      final Offset aim = showNow && !_swarmed ? stageCentre : goal;
      tg.pos += (aim - tg.pos) * (1 - math.exp(-dt * (showNow ? 2.2 : 2.6)));
      if (tg.revealed && !tg.caught && !tg.isDecoy && !_nudged && t - tg.revealT > revealNudge && phase == BalloonPhase.play && voiceIdle) {
        // Found but not yet tapped: Thaloub points at it.
        _nudged = true;
        tg.glint = 1;
        thaloob.actor.mood = 'attentive';
        thaloob.play('balloonPoint');
      }
    }
    for (final Balloon b in balloons) {
      Offset want;
      if (away) {
        want = Offset(math.sin(t + b.phase) * 30, -420 - b.r * 2);
      } else if (b.isCover) {
        final BalloonTarget tg = targets[b.coverOf];
        final Offset goal = tg.pos + b.coverOffset + Offset(math.sin(t * 1.3 + b.phase) * 3, math.sin(t * 1.1 + b.phase) * 4);
        want = (goal - b.pos) * 4;
      } else if (b.home != null) {
        final Offset goal = b.home! + Offset(math.sin(t * .6 + b.phase) * 10, math.sin(t * .9 + b.phase) * 8);
        final Offset d = goal - b.pos;
        want = Offset(d.dx * 1.4, (d.dy * 2.2).clamp(-620.0, 200.0));
      } else {
        want = Offset(math.sin(t * .7 + b.phase) * 14, -b.rise);
        // Stay over the play area.
        if (b.pos.dx < p.left - 40) {
          want += Offset((p.left - 40 - b.pos.dx) * 2, 0);
        }
        if (b.pos.dx > p.right + 30) {
          want += Offset((p.right + 30 - b.pos.dx) * 2, 0);
        }
      }
      final double resp = away ? 1.2 : (b.isCover ? 5 : (b.home != null ? 1.6 : 2.2));
      b.vel += (want - b.vel) * (1 - math.exp(-dt * resp));
    }
    // Soft separation between free balloons.
    if (!away) {
      for (int i = 0; i < balloons.length; i++) {
        final Balloon a = balloons[i];
        if (a.isCover) {
          continue;
        }
        for (int j = i + 1; j < balloons.length; j++) {
          final Balloon b = balloons[j];
          if (b.isCover) {
            continue;
          }
          final Offset d = b.pos - a.pos;
          final double dist = d.distance;
          final double min = (a.r + b.r) * .9;
          if (dist < min && dist > .5) {
            final Offset push = d / dist * (min - dist) * 1.6;
            a.vel -= push * dt * 6;
            b.vel += push * dt * 6;
          }
        }
      }
    }
    for (final Balloon b in balloons) {
      b.pos += b.vel * dt;
      b.squashV += (-140 * b.squash - 7 * b.squashV) * dt;
      b.squash += b.squashV * dt;
      b.tilt += ((b.vel.dx * .0025).clamp(-.35, .35) - b.tilt) * (1 - math.exp(-dt * 4));
      // Free balloons that float off the top come back from below.
      if (!away && !b.isCover && b.pos.dy < -b.r * 2.5) {
        b.pos = Offset(p.left + _rnd.nextDouble() * p.width, worldHeight + b.r * 2 + _rnd.nextDouble() * 80);
        b.vel = const Offset(0, -60);
      }
    }
    if (away) {
      balloons.removeWhere((Balloon b) => b.pos.dy < -b.r * 3);
    }
  }

  // ------------------------------------------------------------ director

  void _direct(double dt) {
    final FoxActor a = thaloob.actor;
    switch (phase) {
      case BalloonPhase.idle:
      case BalloonPhase.done:
        return;
      case BalloonPhase.flyIn:
        final double u = (phaseT / flyInDur).clamp(0.0, 1.0);
        scroll = -worldWidth * .8 * (1 - _easeOut(u));
        final double x = -170 + (perchX + 170) * _easeOut(math.min(1, u * 1.08));
        final double y = 300 + (SaBalloonWorld.terraceFloor - 300) * _easeInOut(u) + math.sin(u * math.pi * 3) * 24 * (1 - u);
        _fly(x, y, dt);
        if (u >= 1) {
          _land();
          _beginRoundIntro();
        }
      case BalloonPhase.intro:
        if (!_introShown && phaseT >= 1.4) {
          // The target rises; he points at it while he names it.
          _introShown = true;
          targets[0].pos = Offset(stageCentre.dx, worldHeight + 120);
          _cue(_wordRound(round) ? SaBalloonCue.wordIntro : SaBalloonCue.instruction);
          say(_wordRound(round) ? SaVoice.wordIntro : SaVoice.findSeen);
          a.mood = 'attentive';
          thaloob.play('balloonPoint');
          fx.sparkle(Offset(stageCentre.dx, 420), 10, color: const Color(0xFFB9FFE6));
        }
        // The swarm comes when he has finished naming it.
        final SaVoice introLine = _wordRound(round) ? SaVoice.wordIntro : SaVoice.findSeen;
        if (_introShown && !_swarmed && phaseT >= 2.8 && (spoke(introLine) || phaseT >= 9)) {
          _spawnSwarm();
          _swarmAt = phaseT;
          say(_wordRound(round) ? SaVoice.popForSamaka : SaVoice.popForSeen);
          a.mood = 'attentive';
          thaloob.play('balloonPoint', 'swarm');
        }
        // Taps work as soon as the balloons have arrived (he may still be
        // explaining: the child is free to start).
        if (_swarmed && phaseT - _swarmAt >= 1.8) {
          _setPhase(BalloonPhase.play);
          events?.prompt(_pid, item: rounds[round].$1.name);
          _sinceProgress = 0;
        }
      case BalloonPhase.play:
        while (_refill.isNotEmpty && _refill.first.$1 <= t) {
          final (double, Offset) r = _refill.removeAt(0);
          _spawnFree(r.$2, _rnd.nextInt(6));
          balloons.sort((Balloon a, Balloon b) => a.z.compareTo(b.z));
        }
        // The idle clock only runs while Thaloub is quiet.
        if (voiceIdle) {
          _sinceProgress += dt;
        }
        if (_sinceProgress >= hintAfter) {
          _sinceProgress = 0;
          _hint();
        }
        if (autoTaps) {
          _autoTap(dt);
        }
      case BalloonPhase.catching:
        if (phaseT >= catchDur) {
          found++;
          _cue(SaBalloonCue.slotFilled);
          fx.sparkle(slotCentre(found - 1), 8);
          _catchIdx = -1;
          if (found >= rounds[round].$2) {
            _checkpoint(stage: 'say');
            _setPhase(BalloonPhase.roundClear);
            _cue(SaBalloonCue.roundComplete);
            events?.event('round_complete', <String, Object?>{'round': round});
            say(_wordRound(round) ? SaVoice.round2Complete : SaVoice.round1Complete);
            a.mood = 'attentive';
            thaloob.play('celebrate');
            _refill.clear();
            for (final Balloon b in balloons) {
              b.coverOf = -1;
              b.home = null;
            }
          } else {
            _checkpoint();
            _setPhase(BalloonPhase.play);
          events?.prompt(_pid, item: rounds[round].$1.name);
          }
        }
      case BalloonPhase.roundClear:
        final SaVoice done = _wordRound(round) ? SaVoice.round2Complete : SaVoice.round1Complete;
        if ((spoke(done) && voiceIdle && !a.busy && phaseT >= 1.2) || phaseT >= 10) {
          _setPhase(BalloonPhase.sayIt);
          _cue(SaBalloonCue.sayIt);
          _pauseT = -1;
          thaloob.mark('letter', stageCentre);
          // He says it (gesturing to it), then listens.
          say(_wordRound(round) ? SaVoice.sayItSamaka : SaVoice.sayItSeen);
          thaloob.play('explain');
        }
      case BalloonPhase.sayIt:
        final SaVoice line = _wordRound(round) ? SaVoice.sayItSamaka : SaVoice.sayItSeen;
        if (_pauseT < 0 && ((spoke(line) && voiceIdle) || phaseT >= 8)) {
          // The child's turn: a real pause, Thaloub listening.
          _pauseT = 0;
          thaloob.play('earListen');
        } else if (_pauseT >= 0) {
          _pauseT += dt;
        }
        if (_pauseT >= sayPause) {
          _pauseT = -1;
          if (round + 1 < rounds.length) {
            _checkpoint(next: round + 1);
            _setPhase(BalloonPhase.transition);
            _cue(SaBalloonCue.transition);
            say(SaVoice.transition);
            _tie = false;
            a.mood = 'balloonFly';
            thaloob.play('balloonFly');
            thaloob.shadow = false;
            _lastFlyX = perchX;
            _lastFlyY = SaBalloonWorld.terraceFloor;
          } else {
            _checkpoint(next: rounds.length);
            _setPhase(BalloonPhase.finale);
            _cue(SaBalloonCue.celebration);
            say(SaVoice.goodbye);
            a.mood = 'attentive';
            thaloob.play('celebrate');
            _goodbye = false;
            fx.confetti(Offset(worldWidth / 2, -20), 70);
          }
        }
      case BalloonPhase.transition:
        final double u = (phaseT / transitionDur).clamp(0.0, 1.0);
        if (phaseT < .45) {
          // Unties the bunch and takes off.
          return;
        }
        final double v = ((phaseT - .45) / (transitionDur - .45)).clamp(0.0, 1.0);
        scroll = rooftopGap * round + rooftopGap * _easeInOut(v);
        final double lift = math.sin(v * math.pi) * 150;
        _fly(perchX, SaBalloonWorld.terraceFloor - lift, dt);
        if (u >= 1) {
          round++;
          scroll = rooftopGap * round;
          _land();
          _beginRoundIntro();
        }
      case BalloonPhase.finale:
        _fireT -= dt;
        if (_fireT <= 0 && phaseT < 3.6) {
          _fireT = .42;
          final Rect p = playRect;
          fx.firework(Offset(p.left + _rnd.nextDouble() * p.width, 120 + _rnd.nextDouble() * 220));
        }
        if (!_goodbye && phaseT > 2.6 && !a.busy) {
          _goodbye = true;
          thaloob.play('goodbye');
        }
        if (((spoke(SaVoice.goodbye) && voiceIdle && phaseT >= 4) || phaseT >= 12) && !finishing) {
          finishing = true;
          _setPhase(BalloonPhase.done);
          events?.event('game_complete', <String, Object?>{'round': round});
          _cue(SaBalloonCue.complete);
          Future<void>.delayed(const Duration(milliseconds: 600), () => onComplete?.call());
        }
    }
  }

  static const double catchDur = 1.5;

  void _fly(double x, double y, double dt) {
    final FoxActor a = thaloob.actor;
    a.x = x / _k;
    a.ground = y / _k;
    if (dt > 0) {
      a.marks['flyV'] = Offset((x - _lastFlyX) / dt, (y - _lastFlyY) / dt);
    }
    _lastFlyX = x;
    _lastFlyY = y;
  }

  void _land() {
    final FoxActor a = thaloob.actor;
    a.x = perchX / _k;
    a.ground = SaBalloonWorld.terraceFloor / _k;
    a.marks['flyV'] = Offset.zero;
    thaloob.homeWorldX = perchX;
    thaloob.shadow = true;
    a.kick('squash', -3);
    a.kick('hipY', 160);
    a.kick('earBendL', 300);
    a.kick('earBendR', 300);
    thaloob.fx.dust(a.x, a.ground, 1);
    a.mood = 'attentive';
    thaloob.play('hello');
    _tie = true;
  }

  void _hint() {
    for (int i = 0; i < targets.length; i++) {
      final BalloonTarget tg = targets[i];
      if (tg.caught || tg.isDecoy) {
        continue;
      }
      tg.glint = 1;
      for (final Balloon b in balloons) {
        if (b.coverOf == i) {
          b.squashV += 4;
        }
      }
      fx.sparkle(tg.pos + const Offset(0, -40), 6, color: const Color(0xFFB9FFE6));
      thaloob.actor.mood = 'attentive';
      thaloob.play('balloonPoint');
      _cue(SaBalloonCue.hint);
      if (_wordRound(round)) {
        say(SaVoice.hintSamaka);
      } else {
        say(_hints.isEven ? SaVoice.hintSeen1 : SaVoice.hintSeen2);
      }
      _hints++;
      events?.hint(_pid);
      return;
    }
  }

  void _autoTap(double dt) {
    _autoT -= dt;
    if (_autoT > 0) {
      return;
    }
    _autoT = .7;
    // Plays like a hesitant child: holds back at moments where a real child
    // gets stuck, so each kind of hint gets heard (07 then 08 in round 1, 14
    // in round 2), and some taps miss.
    final bool hesitate = (round == 0 && found == 0 && _hints == 0 && _decoyTaps == 0) ||
        (round == 0 && found == 2 && _hints == 1) ||
        (round == 1 && _hints == 2);
    if (hesitate && targets.every((BalloonTarget tg) => tg.caught || tg.isDecoy || !tg.revealed)) {
      return;
    }
    debugPrint('[SaBalloon] autoplay tap (round $round, found $found, hints $_hints, hesitate $hesitate)');
    for (int i = 0; i < targets.length; i++) {
      if (targets[i].caught || targets[i].isDecoy) {
        continue;
      }
      if (targets[i].revealed) {
        // A child takes a moment to see it, then taps it.
        if (t - targets[i].revealT > .8) {
          tapAt(targets[i].pos);
        }
        return;
      }
      // Mostly the balloons hiding the target; sometimes any balloon.
      final List<Balloon> covers = balloons.where((Balloon b) => b.coverOf == i).toList();
      if (_rnd.nextDouble() < .35 || covers.isEmpty) {
        final List<Balloon> free = balloons.where((Balloon b) => !b.isCover && playRect.inflate(-20).contains(b.pos)).toList();
        if (free.isNotEmpty && covers.isNotEmpty) {
          tapAt(free[_rnd.nextInt(free.length)].pos);
          return;
        }
      }
      if (covers.isNotEmpty) {
        // The front-most cover, where a finger would land on it.
        covers.sort((Balloon a, Balloon b) => b.z.compareTo(a.z));
        tapAt(covers.first.pos);
      } else {
        tapAt(targets[i].pos);
      }
      return;
    }
  }

  static double _easeOut(double u) => 1 - math.pow(1 - u, 3).toDouble();
  static double _easeInOut(double u) => u < .5 ? 4 * u * u * u : 1 - math.pow(-2 * u + 2, 3).toDouble() / 2;

  // ------------------------------------------------------------ HUD geometry

  int get slotCount => rounds[round].$2;

  Offset slotCentre(int i) {
    const double gap = 74;
    final double w = (slotCount - 1) * gap;
    return pillCentre + Offset(-w / 2 + (slotCount - 1 - i) * gap, 0);
  }

  void syncSafeInsets(BuildContext context) {
    safeInsets = MediaQuery.paddingOf(context);
  }

  /// Paints the whole frame in layer order (frame grabs without mounting).
  @visibleForTesting
  void paintStage(Canvas canvas) {
    _BackLayer(this).render(canvas);
    _PlayLayer(this).render(canvas);
    _FrontLayer(this).render(canvas);
    thaloob.render(canvas);
    _HudLayer(this).render(canvas);
  }
}

// ------------------------------------------------------------ layers

class _BackLayer extends Component {
  _BackLayer(this.g);
  final SaBalloonGame g;

  @override
  void render(Canvas canvas) {
    final Size s = Size(g.worldWidth, g.worldHeight);
    SaBalloonWorld.sky(canvas, s, g.t);
    SaBalloonWorld.far(canvas, s, g.scroll);
    SaBalloonWorld.mid(canvas, s, g.scroll, g.t);
  }
}

class _PlayLayer extends Component {
  _PlayLayer(this.g);
  final SaBalloonGame g;

  @override
  void render(Canvas canvas) {
    for (int i = 0; i < g.targets.length; i++) {
      final BalloonTarget tg = g.targets[i];
      if (tg.caught) {
        continue;
      }
      final double glow = math.max(tg.glint, tg.revealed ? 1.0 : 0.0) + (g.phase == BalloonPhase.intro ? .7 : 0);
      // Uncovered and waiting for the child's tap: a gentle "tap me" pulse.
      final double pulse = tg.revealed ? 1 + .09 * math.sin((g.t - tg.revealT) * 7).abs() : 1;
      BalloonPaint.target(canvas, tg, g.t, glow: glow.clamp(0.0, 1.0), scale: pulse);
    }
    for (final Balloon b in g.balloons) {
      BalloonPaint.balloon(canvas, b);
    }
    g.fx.render(canvas);
  }
}

class _FrontLayer extends Component {
  _FrontLayer(this.g);
  final SaBalloonGame g;

  @override
  void render(Canvas canvas) {
    final Size s = Size(g.worldWidth, g.worldHeight);
    SaBalloonWorld.near(canvas, s, g.scroll);
    final double tw = 400 + g.safeWorld.left;
    for (int k = -1; k <= g.rounds.length; k++) {
      final double x = g.terraceX(k);
      if (x > s.width || x + tw < 0) {
        continue;
      }
      SaBalloonWorld.terrace(canvas, s, x, g.t, width: tw);
      // Tie post.
      final double px = x + 330 + g.safeWorld.left * .5;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(px - 6, 548, px + 6, SaBalloonWorld.terraceFloor + 4), const Radius.circular(4)), Paint()..color = const Color(0xFF8A5A3B));
      canvas.drawCircle(Offset(px, 548), 9, Paint()..color = const Color(0xFFB7784F));
      SaBalloonWorld.lanterns(canvas, x + 20, x + tw + 40, 150, g.t + k);
    }
    _bunch(canvas);
  }

  /// His three balloons: in his paw while flying, tied to the post after.
  void _bunch(Canvas canvas) {
    final FoxActor a = g.thaloob.actor;
    final Map<String, Offset> tips = a.views[a.view]!.handTips;
    final Offset hand = tips.containsKey('L')
        ? a.toStage(tips['L']!.dx, tips['L']!.dy) * g.thaloob.k
        : a.headPoint(150, -40) * g.thaloob.k;
    final Offset anchor = Offset.lerp(hand, g.postTop, balloonSmooth(0, 1, g.bunchTied))!;
    const List<Offset> offs = <Offset>[Offset(-58, -168), Offset(8, -214), Offset(66, -160)];
    for (int i = 0; i < 3; i++) {
      final Offset bp = anchor + offs[i] + Offset(math.sin(g.t * 1.4 + i * 2) * 6, math.sin(g.t * 1.9 + i) * 5);
      final Path s = Path()..moveTo(anchor.dx, anchor.dy);
      s.quadraticBezierTo((anchor.dx + bp.dx) / 2 + math.sin(g.t * 2 + i) * 8, (anchor.dy + bp.dy) / 2, bp.dx, bp.dy + 56);
      canvas.drawPath(
        s,
        Paint()
          ..color = const Color(0xFFFFF4E6).withValues(alpha: .85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      BalloonPaint.balloon(
        canvas,
        Balloon(pos: bp, r: 42, color: kBalloonColors[(i * 2) % kBalloonColors.length], phase: i.toDouble())..tilt = math.sin(g.t * 1.3 + i) * .08,
      );
    }
  }
}

class _HudLayer extends Component {
  _HudLayer(this.g);
  final SaBalloonGame g;

  @override
  void render(Canvas canvas) {
    final double w = g.worldWidth, h = g.worldHeight;
    final bool playing = (g.phase.index >= BalloonPhase.play.index && g.phase.index <= BalloonPhase.sayIt.index) ||
        (g.phase == BalloonPhase.intro && g._swarmed);
    final TargetKind kind = g.rounds[g.round].$1;

    // Catch: dim, the find in a big circle, then into its slot.
    if (g.phase == BalloonPhase.catching && g._catchIdx >= 0) {
      final double u = g.phaseT;
      final double dimK = u < .35 ? u / .35 : (u > 1.05 ? 1 - ((u - 1.05) / .45).clamp(0.0, 1.0) : 1);
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = const Color(0xFF130B2E).withValues(alpha: .5 * dimK));
      Offset p;
      double sc;
      double disc;
      if (u < .35) {
        final double e = SaBalloonGame._easeOut(u / .35);
        p = Offset.lerp(g._catchFrom, Offset(w / 2, h * .46), e)!;
        sc = 1 + 1.5 * e;
        disc = e;
      } else if (u < 1.05) {
        p = Offset(w / 2, h * .46);
        sc = 2.5 + math.sin((u - .35) * 9) * .06 * (1 - (u - .35) / .7);
        disc = 1;
      } else {
        final double e = SaBalloonGame._easeInOut(((u - 1.05) / .45).clamp(0.0, 1.0));
        p = Offset.lerp(Offset(w / 2, h * .46), g.slotCentre(g.found), e)!;
        sc = 2.5 + (.5 - 2.5) * e;
        disc = 1 - e;
      }
      if (disc > .01) {
        canvas.drawCircle(Offset(w / 2, h * .46), 170 * disc, Paint()..color = const Color(0xFF6FE3C2).withValues(alpha: .9 * disc));
        canvas.drawCircle(
          Offset(w / 2, h * .46),
          170 * disc,
          Paint()
            ..color = const Color(0xFFFFFFFF).withValues(alpha: .8 * disc)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6,
        );
        // Orbiting stars.
        for (int i = 0; i < 6; i++) {
          final double a = g.t * 1.4 + i * math.pi / 3;
          canvas.drawCircle(Offset(w / 2, h * .46) + Offset(math.cos(a), math.sin(a)) * 170 * disc, 7, Paint()..color = const Color(0xFFFFE27A).withValues(alpha: disc));
        }
      }
      if (kind == TargetKind.seen) {
        BalloonPaint.seenToken(canvas, p, scale: sc, glow: .6);
      } else {
        BalloonPaint.samakaCard(canvas, p, scale: sc * .7, glow: .6, t: g.t);
      }
    }

    // Progress pill.
    if (playing || g.phase == BalloonPhase.catching) {
      final int n = g.slotCount;
      final double pw = 74.0 * n + 30;
      final RRect pill = RRect.fromRectAndRadius(Rect.fromCenter(center: g.pillCentre, width: pw, height: 84), const Radius.circular(42));
      canvas.drawRRect(pill.shift(const Offset(0, 5)), Paint()..color = const Color(0xFF130B2E).withValues(alpha: .35));
      canvas.drawRRect(pill, Paint()..color = const Color(0xFF3B2A72).withValues(alpha: .92));
      canvas.drawRRect(
        pill,
        Paint()
          ..color = const Color(0xFFFFFFFF).withValues(alpha: .85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
      for (int i = 0; i < n; i++) {
        final Offset c = g.slotCentre(i);
        if (i < g.found) {
          if (kind == TargetKind.seen) {
            BalloonPaint.seenToken(canvas, c, scale: .6);
          } else {
            BalloonPaint.samakaCard(canvas, c, scale: .42, t: g.t);
          }
        } else {
          canvas.drawCircle(
            c,
            28,
            Paint()
              ..color = const Color(0xFFFFFFFF).withValues(alpha: .35)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
        }
      }
    }

    // Say it: the round's finds together, and the listening ring.
    if (g.phase == BalloonPhase.sayIt) {
      final double k = (g.phaseT / .4).clamp(0.0, 1.0);
      final Offset c = g.stageCentre;
      if (kind == TargetKind.seen) {
        BalloonPaint.seenToken(canvas, c, scale: 2.2 * SaBalloonGame._easeOut(k), glow: .8);
      } else {
        BalloonPaint.samakaCard(canvas, c, scale: 1.5 * SaBalloonGame._easeOut(k), glow: .8, t: g.t);
      }
      final double fill = g._pauseT < 0 ? 0 : (g._pauseT / SaBalloonGame.sayPause).clamp(0.0, 1.0);
      SeenStagePaint.mic(canvas, c + const Offset(0, 190), k, fill, fill >= 1);
    }

    // Home.
    final EdgeInsets inset = g.safeWorld;
    final double r = g.hudBtnRadius;
    final Offset hc = Offset(inset.left + r + 13, inset.top + r + 13);
    g.exitGuard.paint(canvas, hc, r);
    canvas.drawCircle(hc, r, Paint()..color = const Color(0xFF3B2A72));
    canvas.drawCircle(
      hc,
      r,
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: .7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    final Path home = Path()
      ..moveTo(hc.dx, hc.dy - r * .35)
      ..lineTo(hc.dx - r * .38, hc.dy - r * .05)
      ..lineTo(hc.dx - r * .38, hc.dy + r * .35)
      ..lineTo(hc.dx + r * .38, hc.dy + r * .35)
      ..lineTo(hc.dx + r * .38, hc.dy - r * .05)
      ..close();
    canvas.drawPath(
      home,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeJoin = StrokeJoin.round,
    );
  }
}

/// A validated Step 4 checkpoint.
class _SaResume {
  const _SaResume({required this.next, required this.stage, required this.found, required this.pops, required this.hints});

  final int next, found, pops, hints;
  final String stage;

  /// Null unless [c] is a complete, consistent Step 4 checkpoint.
  static _SaResume? parse(GameCheckpoint c) {
    if (c.stateVersion == 1) {
      final GameCheckpoint? up = migrateV1(c);
      return up == null ? null : parse(up);
    }
    final int n = SaBalloonGame.kRounds.length;
    if (c.stateVersion != SaBalloonGame.checkpointVersion || c.nextRound < 0 || c.nextRound > n) {
      return null;
    }
    final Map<String, Object?> m = c.state;
    final Object? stage = m['stage'];
    final int? found = CheckpointRead.integer(m, 'found', max: 10);
    final int? pops = CheckpointRead.integer(m, 'pops', max: 100000);
    final int? hints = CheckpointRead.integer(m, 'hints', max: 1000);
    if ((stage != 'play' && stage != 'say') || found == null || pops == null || hints == null) {
      return null;
    }
    if (c.nextRound == n) {
      return stage == 'play' && found == 0 ? _SaResume(next: n, stage: 'play', found: 0, pops: pops, hints: hints) : null;
    }
    final int quota = SaBalloonGame.kRounds[c.nextRound].$2;
    // "play": some targets caught, not all; "say": the round is complete.
    if ((stage == 'play' && found >= quota) || (stage == 'say' && found != quota)) {
      return null;
    }
    return _SaResume(next: c.nextRound, stage: stage! as String, found: found, pops: pops, hints: hints);
  }

  /// A v1 checkpoint (saved before VOCAB-01) in today's format, or null.
  ///
  /// v1 had two rounds: 0 = three سَ, 1 = the سمكة card, 2 = the finale.
  /// Round 0 is unchanged. Anything at or after round 1 means the سَ round
  /// and its "say it" were already done, which today is the finale: the
  /// child keeps their progress and never sees the removed word round.
  static GameCheckpoint? migrateV1(GameCheckpoint c) {
    if (c.stateVersion != 1 || c.nextRound < 0 || c.nextRound > 2) {
      return null;
    }
    final Map<String, Object?> m = c.state;
    final int? pops = CheckpointRead.integer(m, 'pops', max: 100000);
    final int? hints = CheckpointRead.integer(m, 'hints', max: 1000);
    final int? found = CheckpointRead.integer(m, 'found', max: 10);
    if (pops == null || hints == null || found == null || (m['stage'] != 'play' && m['stage'] != 'say')) {
      return null;
    }
    if (c.nextRound == 0) {
      return GameCheckpoint(stateVersion: SaBalloonGame.checkpointVersion, nextRound: 0, roundsCompleted: c.roundsCompleted, state: m);
    }
    final int n = SaBalloonGame.kRounds.length;
    return GameCheckpoint(
      stateVersion: SaBalloonGame.checkpointVersion,
      nextRound: n,
      roundsCompleted: n,
      state: <String, Object?>{'stage': 'play', 'found': 0, 'pops': pops, 'hints': hints},
    );
  }
}

