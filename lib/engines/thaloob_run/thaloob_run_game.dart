import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:flutter/widgets.dart'
    show AppLifecycleState, BuildContext, EdgeInsets, MediaQuery;
import '../../character/thaloub_actor/fox_loco.dart';
import '../../character/thaloub_actor/thaloub_actor_component.dart';
import '../../core/analytics/learning_events.dart';
import '../../core/audio/audio_manager.dart';
import '../../data/content_pack/content_pack.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../../features/ra_run/ra_run_config.dart';
import '../common/design_camera.dart';
import '../common/exit_guard.dart';
import '../common/skin_tint.dart';
import '../content/engine_content.dart';
import '../paint/paint_voice.dart' show PaintLetter;
import 'run_world_paint.dart';

typedef RaGameCallback = void Function();

/// ENG-G02 Thaloob Run — Flame port of HTML `runFrame` / CFG / buildLevel.
class ThaloobRunGame extends FlameGame with TapCallbacks {
  /// The home button needs a second tap (PDF p5: no accidental exit).
  final ExitGuard exitGuard = ExitGuard();

  ThaloobRunGame({
    ContentPack? pack,
    this.onComplete,
    this.onHome,
    this.reduceMotion = false,
    this.resume,
    this.onCheckpoint,
    this.events,
  }) : _content = RunContent.bind(pack);

  final RunBound _content;
  ContentActivity get activity => _content.activity;
  String get engineId => EngineIds.thaloobRun;
  String get skin => activity.skin;
  String get contentVersion => activity.contentVersion;

  /// Letter and quota from the loaded pack. The shipped pack is رَ × 3.
  String get targetGlyph => _content.glyph;
  int get quota => _content.quota;

  /// The letter to collect (its glyph, colour and recording).
  PaintLetter get targetLetter => _content.letter;

  /// Other introduced letters on the path (PDF p14 Game 2: «ر / س / م on
  /// the path»; p3 and p25: only letters already introduced). Empty for
  /// FTH-01's step 2, which comes before the س and م intros.
  List<PaintLetter> get distractors => _content.distractors;

  /// Slow-down after collecting a wrong letter (PDF p11, p14: a short
  /// bounce or slow-down of 0.5–1 s, never a game over).
  static const double wrongSlowS = 0.7;

  /// The music bed level this frame asked for (1, or ducked under the
  /// letter recording).
  @visibleForTesting
  double musicLevel = 1;

  /// Wrong letters collected (training; not reading evidence).
  int wrongCollects = 0;
  int _decoyN = 0;

  /// Attempts and learning events (PDF G02 events p11, §11.1 p28). Catching
  /// رَ in the run is training, never reading evidence (§11.4).
  final LearningEventSink? events;

  /// The prompt for the next رَ to catch.
  String get _pid => 'ra_run.catch${collected + 1}';

  /// A saved position to continue from (SAVE-01, RUN-01). Ignored unless it
  /// is a valid Step 2 checkpoint ([acceptsCheckpoint]).
  final GameCheckpoint? resume;

  /// Receives a checkpoint at every catch of a رَ (PDF G02 loop:
  /// … → collect → checkpoint → finish).
  final CheckpointSink? onCheckpoint;

  final RaGameCallback? onComplete;
  final RaGameCallback? onHome;
  final bool reduceMotion;

  /// Thaloub: the same studio rig and actor as the intro. The game physics
  /// (`h`, `vh`, `grounded`) stays the authority; the actor's gait runs at
  /// exactly the scroll speed and its jump poses follow that arc.
  late ThaloubActorComponent thaloob;
  bool _stageReady = false;
  bool started = false;
  bool showHud = true;

  // Game state (HTML `G`)
  double u = 0;
  double spMul = 0;
  String state = 'count'; // count | run | finish | end
  double h = 0;
  double vh = 0;
  bool grounded = true;
  bool hasJumped = false;
  int collected = 0;
  int misses = 0;
  int coins = 0;
  double stumbleT = 0;
  double inv = 0;
  double freeze = 0;
  double? gateW;
  double tt = 0;
  double slow = 0;
  double landT = 0;
  double dust = 0;
  bool inP = false;
  int ribC = 0;
  final List<RaRunObj> objs = <RaRunObj>[];
  final List<({double w, double y, Color c})> rib = <({double w, double y, Color c})>[];
  final List<_Part> parts = <_Part>[];
  final List<RunAmbientP> fireflies = <RunAmbientP>[];
  final List<RunAmbientP> leaves = <RunAmbientP>[];
  final math.Random _rng = math.Random(42);

  String bubble = '';
  double bubbleT = 0;
  String countText = '';
  bool countVisible = false;
  bool dockOn = false;
  bool tapHint = false;
  double sunset = 0;
  final List<bool> slots = <bool>[false, false, false];

  /// HTML `#burst` / `cloudBurst` — elapsed seconds in the 1.9s `bIn` clip.
  /// Negative = inactive.
  double burstT = -1;
  final List<_CatchLeaf> catchLeaves = <_CatchLeaf>[];
  final List<_SlotFly> flies = <_SlotFly>[];

  /// True while freeze slowdown from a letter catch is active.
  bool get isCatching => freeze > 0;

  /// Visible design-space width = logicalCanvasW / zoom (not from a 2nd divide).
  double worldWidth = RaRunConfig.stage.width;

  /// Visible design-space height = logicalCanvasH / zoom.
  double worldHeight = RaRunConfig.stage.height;

  /// Last logical canvas size from [onGameResize] (debug / resize proof).
  Vector2 logicalCanvas = Vector2(
    RaRunConfig.stage.width,
    RaRunConfig.stage.height,
  );

  /// Temporary: magenta 1280×720 + worldWidth line. Keep false in shipping builds.
  static const bool debugViewportProof = false;

  /// Screen safe-area insets in **logical canvas pixels** (from MediaQuery).
  /// World/background ignores these; HUD chrome is inset by `inset / zoom`.
  EdgeInsets safeInsets = EdgeInsets.zero;

  /// Foot-plant sign of `sin(t*10)` — footsteps fire on each zero crossing.
  int _footSign = 0;
  bool _runnerMusicStarted = false;
  bool _runnerAudioPaused = false;

  double get midX => worldWidth * 0.5;

  /// Design fraction of Thaloub's x on the 1280 stage (~0.73 RTL / ~0.27 LTR).
  static final double foxFrac =
      RaRunConfig.foxX / RaRunConfig.stage.width; // 930/1280

  /// Thaloub stays at the same relative place across world widths.
  double get foxX {
    if (RaRunConfig.dir < 0) {
      return worldWidth * foxFrac;
    }
    return worldWidth * (1 - foxFrac);
  }

  double sx(double w) => foxX + RaRunConfig.dir * (w - u);

  /// Safe insets converted to design/world units.
  EdgeInsets get safeWorld {
    final double z = camera.viewfinder.zoom;
    if (z <= 0) {
      return EdgeInsets.zero;
    }
    return EdgeInsets.only(
      left: safeInsets.left / z,
      right: safeInsets.right / z,
      top: safeInsets.top / z,
      bottom: safeInsets.bottom / z,
    );
  }

  /// HUD round-button radius in world units (≥ 48 logical px diameter).
  double get hudBtnRadius {
    final double z = camera.viewfinder.zoom;
    if (z <= 0) {
      return 31;
    }
    return math.max(31, 24 / z);
  }

  /// HUD slot centers for [worldW] (defaults to the 1280 design mid).
  static Offset slotCenter(int idx, [double worldW = 1280]) {
    final double sx0 = worldW * 0.5 - 110.0;
    return Offset(sx0 + idx * 74 + 30, 14 + 33);
  }

  Offset liveSlotCenter(int idx) {
    final Offset base = slotCenter(idx, worldWidth);
    return Offset(base.dx, base.dy + safeWorld.top);
  }

  @override
  Color backgroundColor() =>
      started ? const Color(0xFF86E08E) : const Color(0xFF150C33);

  @override
  Future<void> onLoad() async {
    // Layout may not exist yet (unit tests call onLoad directly).
    // Use canvasSize — logical Flutter size, never physical pixels.
    if (hasLayout) {
      logicalCanvas = canvasSize.clone();
      applyRunnerCamera(this, canvasSize);
    } else {
      logicalCanvas = Vector2(
        RaRunConfig.stage.width,
        RaRunConfig.stage.height,
      );
      applyRunnerCamera(this, logicalCanvas);
    }
    _syncWorldWidth();
    thaloob = ThaloubActorComponent(
      worldU: kRunWorldU,
      groundY: RaRunConfig.groundY + 6,
    );
    // Landing thumps (the runner keeps its own footsteps and letter audio).
    thaloob.enableFoley();
    thaloob.actor.loco.onPlant = (String _) => _planted = true;
    _stageReady = true;
    _syncWorldWidth();
    // MUST be under `world` so viewfinder.zoom applies exactly once.
    // Root-level `add` draws in screen px (1:1) and looks ~2× zoomed-in.
    await world.add(_WorldLayer(this)..priority = -10);
    await world.add(thaloob..priority = 0);
    await world.add(_HudLayer(this)..priority = 20);
  }

  @override
  void onGameResize(Vector2 canvas) {
    super.onGameResize(canvas);
    // `canvas` is already logical (GameWidget size). Do not × devicePixelRatio.
    logicalCanvas = canvas.clone();
    applyRunnerCamera(this, canvas);
    _syncWorldWidth();
  }

  void _syncWorldWidth() {
    final double z = camera.viewfinder.zoom;
    if (z > 0 && logicalCanvas.x > 1 && logicalCanvas.y > 1) {
      // Compute once from logical size / zoom — do not re-divide by zoom.
      worldWidth = logicalCanvas.x / z;
      worldHeight = logicalCanvas.y / z;
    }
    if (debugViewportProof) {
      // ignore: avoid_print
      print(
        '[runner-viewport] screen=${logicalCanvas.x.toStringAsFixed(1)}x'
        '${logicalCanvas.y.toStringAsFixed(1)} '
        'dpr=${devicePixelRatio?.toStringAsFixed(2) ?? "?"} '
        'zoom=${z.toStringAsFixed(4)} '
        'world=${worldWidth.toStringAsFixed(1)}x${worldHeight.toStringAsFixed(1)}',
      );
    }
    if (_stageReady) {
      // Actor bounds follow the playable world, not a fixed 1280×720 box.
      thaloob.size = Vector2(worldWidth, RaRunConfig.stage.height);
      if (!started) {
        // Ghost Thaloob centred on the start overlay.
        thaloob.anchorX = null;
        thaloob.place(midX);
        if (thaloob.performance != 'idle') {
          thaloob.play('idle');
        }
      }
    }
  }

  /// Logical→physical ratio from the host view; null in headless unit tests.
  double? get devicePixelRatio {
    final BuildContext? ctx = buildContext;
    if (ctx == null || !ctx.mounted) {
      return null;
    }
    return MediaQuery.maybeDevicePixelRatioOf(ctx);
  }

  void start() {
    if (started) {
      return;
    }
    started = true;
    events?.event('game_start', <String, Object?>{'resume': resume?.nextRound});
    unawaited(AudioManager.instance.playPack(PackAudio.letsStart));
    _playRun();
    final _RunResume? res = resume == null ? null : _RunResume.parse(resume!);
    if (res != null) {
      _restore(res);
    }
  }

  // ------------------------------------------------------------ checkpoints

  /// Format of Step 2 checkpoints.
  static const int checkpointVersion = 1;

  /// Whether [c] is a Step 2 checkpoint this version can restore.
  static bool acceptsCheckpoint(GameCheckpoint c) => _RunResume.parse(c) != null;

  /// Restore point used by the last [start] (tests), or null.
  @visibleForTesting
  String? restoredAt;

  /// The checkpoint at the current place on the path.
  @visibleForTesting
  GameCheckpoint snapshot() => GameCheckpoint(
        stateVersion: checkpointVersion,
        nextRound: collected,
        roundsCompleted: collected,
        state: <String, Object?>{'u': u.round(), 'collected': collected, 'misses': misses, 'coins': coins},
      );

  void _checkpoint() {
    final GameCheckpoint c = snapshot();
    debugPrint('[ThaloobRun] checkpoint ${c.state}');
    onCheckpoint?.call(c);
  }

  /// Continues the run from a checkpoint: the same level, from the saved
  /// place, with the رَ letters already caught in their slots. Everything
  /// already passed is done; nothing is waiting right on top of Thaloub; if
  /// too few رَ remain ahead to reach the quota, more are placed ahead. The
  /// short countdown runs again (PDF G02: countdown_short → auto_run).
  void _restore(_RunResume res) {
    u = res.u.toDouble();
    collected = res.collected;
    misses = res.misses;
    coins = res.coins;
    ribC = math.min(3, collected);
    for (int i = 0; i < slots.length; i++) {
      slots[i] = i < collected;
    }
    // Passed (or right here): gone. Ahead: as built.
    objs.removeWhere((RaRunObj o) => o.w < u + 400 && o.kind != RaRunObjKind.sign);
    objs.removeWhere((RaRunObj o) => o.kind == RaRunObjKind.sign);
    final int ahead = objs.where((RaRunObj o) => o.kind == RaRunObjKind.orb && !o.done && o.text.isEmpty).length;
    for (int i = collected + ahead; i < quota; i++) {
      _queueOrb();
    }
    if (collected >= quota) {
      gateW = u + 1700;
    }
    restoredAt = '${res.collected}@${res.u}';
    debugPrint('[ThaloobRun] restored $restoredAt');
  }

  /// Stops music, footsteps, and letter FX. Safe from dispose / home / complete.
  void stopRunnerAudio() {
    _runnerMusicStarted = false;
    _runnerAudioPaused = false;
    _footSign = 0;
    AudioManager.instance.stopRunnerAudio();
  }

  void _beginGameplayAudio() {
    if (_runnerMusicStarted) {
      return;
    }
    _runnerMusicStarted = true;
    unawaited(AudioManager.instance.startRunnerMusic());
  }

  /// Test helper: enter the run state and start bed music once (countdown skip).
  @visibleForTesting
  void debugEnterRun() {
    state = 'run';
    bubble = targetGlyph;
    bubbleT = 0;
    _enterRun();
    _beginGameplayAudio();
  }

  /// Test helper: put Thaloub in his running state without touching audio.
  @visibleForTesting
  void debugRunPose() => _enterRun();

  void _syncFootsteps() {
    final bool want = started &&
        state == 'run' &&
        grounded &&
        freeze <= 0 &&
        stumbleT <= 0 &&
        !_runnerAudioPaused &&
        thaloob.actor.view == 'side' &&
        thaloob.actor.loco.on &&
        !thaloob.actor.airborne;
    final bool planted = _planted;
    _planted = false;
    if (!want) {
      if (_footSign != 0) {
        AudioManager.instance.stopRunnerFootsteps();
      }
      _footSign = 0;
      return;
    }
    // One footstep per real foot plant of the gait (feet never slide, so
    // the sound lands on the frame the paw meets the ground).
    if (_footSign != 0 && planted) {
      unawaited(AudioManager.instance.playRunnerFootstep());
    }
    _footSign = 1;
  }

  void _playRun() {
    objs
      ..clear()
      ..addAll(buildRaLevel());
    u = 0;
    spMul = 0;
    state = 'count';
    h = 0;
    vh = 0;
    grounded = true;
    hasJumped = false;
    collected = 0;
    misses = 0;
    coins = 0;
    stumbleT = 0;
    inv = 0;
    freeze = 0;
    gateW = null;
    tt = 0;
    slow = 0;
    landT = 0;
    ribC = 0;
    rib.clear();
    fireflies.clear();
    leaves.clear();
    RunWorldPaint.ensureFireflies(fireflies, _rng, stageW: worldWidth);
    RunWorldPaint.ensureLeaves(leaves, _rng, stageW: worldWidth);
    slots[0] = slots[1] = slots[2] = false;
    burstT = -1;
    catchLeaves.clear();
    flies.clear();
    dockOn = false;
    bubble = '';
    sunset = 0;
    _footSign = 0;
    _runnerMusicStarted = false;
    _runnerAudioPaused = false;
    AudioManager.instance.stopRunnerFootsteps();
    thaloob.actor.reset();
    thaloob.actor.loco.onPlant = (String _) => _planted = true;
    thaloob.fx.clear();
    thaloob.anchorX = null;
    thaloob.place(foxX);
    thaloob.play('idle');
    _victory = false;
    _reactT = 0;
    _stumbling = false;
    _lastVh = 0;
    final List<String> seq = <String>['٣', '٢', '١', 'هَيّا!'];
    for (int i = 0; i < seq.length; i++) {
      Future<void>.delayed(Duration(milliseconds: 300 + i * 750), () {
        if (!isMounted) {
          return;
        }
        countText = seq[i];
        countVisible = true;
        if (i == 3) {
          thaloob.play('hello');
        }
        Future<void>.delayed(const Duration(milliseconds: 650), () {
          if (isMounted) {
            countVisible = false;
          }
        });
      });
    }
    Future<void>.delayed(Duration(milliseconds: 300 + 4 * 750), () {
      if (!isMounted) {
        return;
      }
      _endCountdown();
    });
  }

  /// "هَيّا!": the run begins.
  void _endCountdown() {
    if (state != 'count') {
      return;
    }
    events?.event('run_start', <String, Object?>{'u': u.round(), 'caught': collected});
    if (collected < quota) {
      events?.prompt(_pid, item: 'ra');
    }
    // After a restore with every رَ already caught, the run goes straight on
    // to the finish gate.
    state = collected >= quota ? 'finish' : 'run';
    bubble = targetGlyph;
    bubbleT = 0;
    _enterRun();
    _beginGameplayAudio();
    _emit(foxX, RaRunConfig.groundY, const <Color>[
      Color(0xFFFFE2B8),
      Color(0xFFFFFFFF),
      Color(0xFFFFC93C),
    ], 18, 320);
  }

  /// Tests (no widget mounted, so the countdown's timers stop): end the
  /// countdown the same way the timer does.
  @visibleForTesting
  void debugEndCountdown() => _endCountdown();

  void jump() {
    if (!started || state == 'count' || state == 'end') {
      return;
    }
    if (!grounded || stumbleT > 0) {
      return;
    }
    vh = RaRunConfig.jumpV;
    events?.event('jump', <String, Object?>{'u': u.round()});
    grounded = false;
    hasJumped = true;
    tapHint = false;
    _takeoff();
    // A real cartoon jump (was the placeholder UI blip).
    thaloob.foley?.takeoff();
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!started) {
      return;
    }
    // Canvas pixels → playable world (zoom is not 1 on a logical-pixel canvas).
    final Vector2 p = camera.globalToLocal(event.canvasPosition);
    final EdgeInsets inset = safeWorld;
    final double r = hudBtnRadius;
    final double homeX = inset.left + r + 13;
    final double homeY = inset.top + r + 13;
    final double muteX = homeX + r * 2 + 14;
    // HUD home / mute — notch-safe, min 48 logical-px targets.
    if ((p - Vector2(homeX, homeY)).length <= r + 8) {
      // Two taps within 2 s (the first only arms the button).
      if (!exitGuard.tap()) {
        return;
      }
      onHome?.call();
      return;
    }
    if ((p - Vector2(muteX, homeY)).length <= r + 8) {
      AudioManager.instance.toggle();
      if (!AudioManager.instance.enabled) {
        stopRunnerAudio();
      } else if (state == 'run' || state == 'finish') {
        _runnerMusicStarted = false;
        _beginGameplayAudio();
      }
      return;
    }
    final double dockL = midX - 240;
    final double dockR = midX + 240;
    if (dockOn && p.y > 560 && p.x > dockL && p.x < dockR) {
      onComplete?.call();
      return;
    }
    // Entire screen is the jump gesture area (not a leftover 16:9 box).
    jump();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!started) {
      if (_stageReady) {
        thaloob.advance(math.min(0.05, dt));
      }
      return;
    }
    dt = math.min(0.05, dt);
    if (reduceMotion) {
      dt *= 0.5;
    }
    tt += dt;
    _autoTap();
    if (bubbleT > 0) {
      bubbleT -= dt;
      if (bubbleT <= 0) {
        bubble = '';
      }
    }
    _runFrame(dt);
    // The bed ducks while a caught letter's recording plays (PDF p27).
    musicLevel = isCatching ? AudioManager.musicDuckedUnderSpeech : 1;
    AudioManager.instance.setRunnerMusicVolume(musicLevel);
  }

  void _runFrame(double dt) {
    const double gy = RaRunConfig.groundY;
    final double fxp = foxX;
    double target = (state == 'run' || state == 'finish') ? 1.0 : 0.0;
    if (state == 'end') {
      target = 0;
    }
    if (stumbleT > 0) {
      stumbleT -= dt;
      target = RaRunConfig.stumbleSpeed;
    }
    if (freeze > 0) {
      freeze -= dt;
      target = math.min(target, 0.3);
    }

    RaRunObj? first;
    for (final RaRunObj fo in objs) {
      if (kRaObstacles.containsKey(fo.kind) &&
          !fo.hit &&
          (sx(fo.w) - fxp) * RaRunConfig.dir > 0) {
        first = fo;
        break;
      }
    }
    if (!hasJumped && first != null && state == 'run') {
      final double dd0 = (sx(first.w) - fxp).abs();
      if (dd0 < 520 && slow < 5) {
        slow += dt;
        target = 0.22;
        // (Set every frame while it waits: recorded once, when it appears.)
        if (!tapHint) {
          events?.hint(_pid, kind: 'tap');
        }
        tapHint = true;
      }
    }

    spMul += (target - spMul) * math.min(1, dt * (target == 0 ? 2.2 : 4));
    u += RaRunConfig.speed * spMul * dt;
    if (inv > 0) {
      inv -= dt;
    }

    final double prevH = h;
    if (!grounded) {
      vh -= RaRunConfig.jumpG * dt;
      h += vh * dt;
      final double pt = _platTop();
      if (vh < 0 && pt > 0 && prevH >= pt - 3 && h <= pt) {
        h = pt;
        vh = 0;
        grounded = true;
        landT = 0.3;
      } else if (h <= 0) {
        h = 0;
        vh = 0;
        grounded = true;
        landT = 0.3;
      }
    } else if (h > 0) {
      final double pt2 = _platTop();
      if (!(pt2 > 0 && (h - pt2).abs() < 2)) {
        grounded = false;
        vh = 0;
      }
    }
    if (landT > 0) {
      landT -= dt;
    }

    final bool nowP = u > RaRunConfig.paperW0 && u < RaRunConfig.paperW1;
    if (nowP != inP) {
      inP = nowP;
      unawaited(AudioManager.instance.play(UiSfx.uiGo));
    }
    sunset = ((u - RaRunConfig.paperW1 + 400) / 2200).clamp(0.0, 1.0);

    final double hy = gy + 6 - 105 - h;
    if (state != 'count') {
      if (rib.isEmpty || (u - rib.last.w).abs() >= 5) {
        rib.add((
          w: u,
          y: hy,
          c: RaRunConfig.ribColors[ribC.clamp(0, RaRunConfig.ribColors.length - 1)],
        ));
      }
      while (rib.isNotEmpty &&
          -RaRunConfig.dir * (sx(rib.first.w) - fxp) > 1450) {
        rib.removeAt(0);
      }
    }

    final double cy0 = gy - 100 - h;
    bool queueOrb = false;
    // Snapshot — `_queueOrb` / removeWhere must not mutate during iteration.
    final List<RaRunObj> live = List<RaRunObj>.of(objs);
    for (final RaRunObj o in live) {
      final double x = sx(o.w);
      final RaObstacleHitbox? box = kRaObstacles[o.kind];
      if (box != null) {
        if (o.wob > 0) {
          o.wob -= dt;
        }
        if (!o.hit &&
            inv <= 0 &&
            (x - fxp).abs() < box.hw &&
            h < box.hh) {
          o.hit = true;
          o.wob = 0.6;
          stumbleT = RaRunConfig.stumbleMs / 1000;
          events?.event('obstacle_hit', <String, Object?>{'u': u.round()});
          inv = 1.3;
          vh = 0;
          _onStumble();
          unawaited(AudioManager.instance.play(UiSfx.uiNope));
        }
      } else if (o.kind == RaRunObjKind.coin && !o.done) {
        final double cyb = o.y + math.sin(tt * 4 + o.bob) * 5;
        if (math.sqrt(math.pow(x - fxp, 2) + math.pow(cyb - cy0, 2)) < 72) {
          o.done = true;
          coins++;
          // Gold coins keep the short UI pop — never LetterRA.
          unawaited(AudioManager.instance.play(UiSfx.uiPop));
        }
      } else if (o.kind == RaRunObjKind.orb && !o.done && o.text.isNotEmpty) {
        // A distractor letter: collecting it bounces Thaloub and slows him
        // for a moment; nothing is lost.
        final double by = o.y + math.sin(tt * 3 + o.bob) * 8;
        if (math.sqrt(math.pow(x - fxp, 2) + math.pow(by - cy0, 2)) < 120) {
          o.done = true;
          wrongCollects++;
          events?.attempt(_pid, choice: o.text, correct: false);
          events?.event('collect_wrong', <String, Object?>{'prompt': _pid, 'letter': o.text, 'u': u.round()});
          stumbleT = wrongSlowS;
          vh = math.max(vh, 0);
          _onStumble();
          unawaited(AudioManager.instance.play(UiSfx.uiNope));
          _emit(x, by, const <Color>[Color(0xFFFFFFFF), Color(0xFFB0B0C8)], 10, 160);
        } else if (-RaRunConfig.dir * (x - fxp) > 160) {
          o.done = true;
        }
      } else if (o.kind == RaRunObjKind.orb && !o.done) {
        final double by = o.y + math.sin(tt * 3 + o.bob) * 8;
        if (math.sqrt(math.pow(x - fxp, 2) + math.pow(by - cy0, 2)) < 120) {
          o.done = true;
          final String pid = _pid;
          collected++;
          events?.attempt(pid, choice: targetLetter.name, correct: true);
          events?.event('collect_correct', <String, Object?>{'prompt': pid, 'u': u.round()});
          events?.event('checkpoint', <String, Object?>{'caught': collected, 'u': u.round()});
          if (collected < quota) {
            events?.prompt(_pid, item: 'ra');
          }
          ribC = math.min(3, collected);
          final int slotIdx = collected - 1;
          // Slot fills when slotFly completes (HTML `.fly` → `.full`).
          bubble = targetGlyph;
          bubbleT = 0.9;
          freeze = 1.7;
          inv = math.max(inv, 2);
          AudioManager.instance.stopRunnerFootsteps();
          _footSign = 0;
          if (targetLetter == PaintLetter.ra) {
            unawaited(AudioManager.instance.playRunnerLetterRa());
          } else {
            unawaited(AudioManager.instance.playPack(targetLetter.sound.path));
          }
          _emit(x, by, const <Color>[
            Color(0xFFB38AFF),
            Color(0xFFFFE27A),
            Color(0xFFFFFFFF),
            Color(0xFF7B3FE4),
          ], 24, 280);
          _startLetterCatch(x, by, slotIdx);
          _onCatch();
          if (collected >= quota) {
            state = 'finish';
            gateW = u + 1700;
          }
          _checkpoint();
        } else if (-RaRunConfig.dir * (x - fxp) > 160) {
          o.done = true;
          misses++;
          events?.attempt(_pid, choice: 'missed', correct: false);
          final int pend = objs
              .where(
                (RaRunObj q) => q.kind == RaRunObjKind.orb && !q.done && q.text.isEmpty,
              )
              .length;
          if (collected + pend < quota) {
            queueOrb = true;
          }
        }
      }
    }
    objs.removeWhere(
      (RaRunObj o) =>
          -RaRunConfig.dir * (sx(o.w) - fxp) > 1000 &&
          o.kind != RaRunObjKind.orb,
    );
    if (queueOrb) {
      _queueOrb();
    }

    if (gateW != null) {
      final double gx = sx(gateW!);
      if (state == 'finish' && -RaRunConfig.dir * (gx - fxp) >= 0) {
        _finish();
      }
    }

    for (int i = parts.length - 1; i >= 0; i--) {
      final _Part p = parts[i];
      p.life -= dt;
      if (p.life <= 0) {
        parts.removeAt(i);
        continue;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 500 * dt;
    }

    _updateCatchFx(dt);

    _driveThaloob(dt);
    _syncFootsteps();
  }

  // ------------------------------------------------------------ Thaloub

  /// Simulator verification only (`--dart-define=RA_RUN_AUTOPLAY=1`, off in
  /// every normal build): taps for the player through the same [jump] a
  /// screen tap calls, when the next obstacle or ر is [autoplayLead] world
  /// px ahead (a child's reaction distance). No timing or physics differ.
  static const bool autoplay =
      String.fromEnvironment('RA_RUN_AUTOPLAY') == '1';
  static const double autoplayLead = 150;

  /// The autopilot for this game (the define above, or device checks).
  bool autoPlay = autoplay;

  void _autoTap() {
    if (!autoPlay || !grounded || (state != 'run' && state != 'finish')) {
      return;
    }
    final double fxp = foxX;
    for (final RaRunObj o in objs) {
      final bool target = (kRaObstacles.containsKey(o.kind) && !o.hit) ||
          (o.kind == RaRunObjKind.orb && !o.done && o.text.isEmpty);
      if (!target) {
        continue;
      }
      final double ahead = (sx(o.w) - fxp) * RaRunConfig.dir;
      if (ahead > 0 && ahead <= autoplayLead) {
        jump();
        return;
      }
    }
  }

  /// World units per rig unit in the runner (unchanged from the old puppet).
  static const double kRunWorldU = 1.5;

  bool _planted = false;
  bool _victory = false;
  bool _stumbling = false;
  double _reactT = 0;
  double _lastVh = 0;

  /// The letter Thaloub is reaching for (world), for tests and frame grabs.
  Offset? reachTarget;

  void _enterRun() {
    final FoxActor a = thaloob.actor;
    thaloob.anchorX = foxX;
    a.externalAir = true;
    a.turn('side', RaRunConfig.dir < 0 ? -1 : 1);
    a.loco.setStyle('run');
    a.play('runner');
  }

  /// Push-off: the planted foot drives, the body compresses then stretches
  /// into the rise pose; the leading leg is the one that was in the air.
  void _takeoff() {
    if (!_stageReady) {
      return;
    }
    final FoxActor a = thaloob.actor;
    a.loco.pushReady();
    a
      ..airborne = true
      ..airStyle = kFoxJumps['runleap']
      ..airView = 'side'
      ..airT = 0
      ..flip = 0
      ..spin = 0
      ..vy0 = RaRunConfig.jumpV / kRunWorldU
      ..vy = vh / kRunWorldU;
    a.kick('squash', -1.0);
    a.kick('hipY', 40);
    a.kick('lean', 20);
    a.kick('headY', -38);
    a.kick('earBendL', -240);
    a.kick('earBendR', -240);
    a.kick('tailCurl', 150);
    if (_reactT <= 0) {
      a.loco.noFace = true;
      a.set(a.face('excited', <String, double>{'jaw': .65, 'eyeScale': 1.08}));
    }
    a.fx?.dust(a.x, a.ground, .3);
  }

  void _onStumble() {
    final FoxActor a = thaloob.actor;
    _stumbling = true;
    a.loco.noFace = true;
    a.set(
      a.face('surprised', <String, double>{
        'lean': 16, 'bend': 9, 'headR': -12, 'headY': -2, 'fluff': .25, //
        'tail': 34, 'jaw': .5,
      }),
      1.3,
    );
    a.kick('headY', 60);
    a.kick('earBendL', 300);
    a.kick('earBendR', 300);
    final Offset p = a.headPoint(128, 2);
    a.fx?.bang(p.dx + 20 * a.dir, p.dy - 6);
  }

  void _onCatch() {
    final FoxActor a = thaloob.actor;
    _reactT = 0.75;
    a.loco.noFace = true;
    a.set(a.face('joy', <String, double>{'jaw': .85, 'blush': .7, 'tail': 30, 'tailCurl': 26}), 1.4);
    a.kick('headY', -30);
    a.aimOn = false;
  }

  /// Nearest uncollected ر ahead (or just passing) in world coordinates.
  Offset? _letterAhead() {
    final double fxp = foxX;
    Offset? best;
    double bestD = 1e9;
    for (final RaRunObj o in objs) {
      if (o.kind != RaRunObjKind.orb || o.done) {
        continue;
      }
      final double x = sx(o.w);
      final double ahead = (x - fxp) * RaRunConfig.dir;
      if (ahead > -60 && ahead < 330 && ahead < bestD) {
        bestD = ahead;
        best = Offset(x, o.y + math.sin(tt * 3 + o.bob) * 8);
      }
    }
    return best;
  }

  void _driveThaloob(double dt) {
    final FoxActor a = thaloob.actor;
    if (state == 'count') {
      thaloob.advance(dt);
      return;
    }
    thaloob.anchorX = foxX;
    // Stage px/s of ground passing under him: the gait runs at exactly that
    // speed, so planted feet stay locked to the scrolling ground.
    final double groundV = RaRunConfig.speed * spMul / thaloob.k;
    if (state == 'end') {
      if (!_victory) {
        a.loco.forcedV = RaRunConfig.dir * groundV;
        if (spMul < 0.06 && grounded) {
          _victory = true;
          a.loco.forcedV = null;
          a.loco
            ..v = 0
            ..vT = 0;
          a.externalAir = false;
          a.airborne = false;
          a.air = h / kRunWorldU;
          a.aimOn = false;
          a.mood = 'victory';
          a.play('victory');
        }
      }
      thaloob.advance(dt);
      _lastVh = vh;
      return;
    }
    a.loco.forcedV = RaRunConfig.dir * groundV;

    // Height comes from the game physics.
    final double air = h / kRunWorldU;
    if (!grounded) {
      if (!a.airborne) {
        // Walked off a platform: straight into the fall pose.
        a
          ..airborne = true
          ..airStyle = kFoxJumps['runleap']
          ..airView = 'side'
          ..vy0 = RaRunConfig.jumpV / kRunWorldU;
      }
      a.vy = vh / kRunWorldU;
      a.air = air;
    } else {
      if (a.airborne) {
        a.landExternal(_lastVh / kRunWorldU);
        if (_reactT <= 0 && !_stumbling) {
          a.set(<String, double>{});
          a.loco.noFace = false;
        }
      }
      a.air = air;
    }

    // Reach: as a ر comes into range the front paw goes up for it (running
    // in, then through the jump), so the pickup is a real grab: the paw is
    // on the letter on the frame it is collected.
    final Offset? target = _letterAhead();
    reachTarget = target;
    if (target != null) {
      // The far (forward) arm: it reaches from the front shoulder and is
      // never drawn across his face.
      a.aim('L', thaloob.worldToStage(target));
    } else {
      a.aimOn = false;
    }

    if (_reactT > 0) {
      _reactT -= dt;
      if (_reactT <= 0 && !a.airborne && !_stumbling) {
        a.set(<String, double>{});
        a.loco.noFace = false;
      }
    }
    if (_stumbling && stumbleT <= 0) {
      _stumbling = false;
      if (!a.airborne) {
        a.set(<String, double>{});
        a.loco.noFace = false;
      }
    }
    thaloob.advance(dt);
    _lastVh = vh;
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    if (state == AppLifecycleState.resumed) {
      _runnerAudioPaused = false;
      if (_runnerMusicStarted &&
          (this.state == 'run' || this.state == 'finish')) {
        unawaited(AudioManager.instance.resumeRunnerMusic());
      }
      return;
    }
    _runnerAudioPaused = true;
    AudioManager.instance.stopRunnerFootsteps();
    _footSign = 0;
    unawaited(AudioManager.instance.pauseRunnerMusic());
  }

  @override
  void onRemove() {
    stopRunnerAudio();
    super.onRemove();
  }

  /// HTML orb pickup: `cloudBurst()` + `slotFly(x,y,idx)`.
  void _startLetterCatch(double x, double y, int slotIdx) {
    burstT = 0;
    catchLeaves
      ..clear()
      ..addAll(
        List<_CatchLeaf>.generate(18, (int i) {
          final double a = _rng.nextDouble() * math.pi * 2;
          final double r = 170 + _rng.nextDouble() * 230;
          return _CatchLeaf(
            ox: midX + (_rng.nextDouble() - 0.5) * 120,
            oy: 290 + (_rng.nextDouble() - 0.5) * 80,
            dx: math.cos(a) * r,
            dy: math.sin(a) * r * 0.8,
            rot: (_rng.nextDouble() * 720 - 360) * math.pi / 180,
            delay: 0.15,
            dur: 0.9 + _rng.nextDouble() * 0.7,
          );
        }),
      );
    if (slotIdx >= 0 && slotIdx < 3) {
      final Offset dest = liveSlotCenter(slotIdx);
      flies.removeWhere((_SlotFly f) => f.slotIdx == slotIdx);
      flies.add(
        _SlotFly(
          x0: x,
          y0: y,
          x1: dest.dx,
          y1: dest.dy,
          slotIdx: slotIdx,
        ),
      );
    }
  }

  void _updateCatchFx(double dt) {
    if (burstT >= 0) {
      burstT += dt;
      if (burstT >= 1.9) {
        burstT = -1;
      }
    }
    for (int i = catchLeaves.length - 1; i >= 0; i--) {
      final _CatchLeaf l = catchLeaves[i];
      l.age += dt;
      if (l.age > l.delay + l.dur) {
        catchLeaves.removeAt(i);
      }
    }
    for (int i = flies.length - 1; i >= 0; i--) {
      final _SlotFly f = flies[i];
      f.t += dt;
      if (f.t >= _SlotFly.duration) {
        if (f.slotIdx >= 0 && f.slotIdx < slots.length) {
          slots[f.slotIdx] = true;
        }
        flies.removeAt(i);
      }
    }
  }

  double _platTop() {
    final double fxp = foxX;
    double best = 0;
    for (final RaRunObj o in objs) {
      if (o.kind == RaRunObjKind.plat &&
          (sx(o.w) - fxp).abs() < o.wid / 2 &&
          o.top > best) {
        best = o.top;
      }
    }
    return best;
  }

  void _queueOrb() {
    events?.event('target_spawn', <String, Object?>{'u': u.round()});
    const double gy = RaRunConfig.groundY;
    double w = u + 2000;
    for (int tries = 0; tries < 30; tries++) {
      bool ok = true;
      for (final RaRunObj o in objs) {
        if (o.kind == RaRunObjKind.coin) {
          continue;
        }
        if ((o.w - w).abs() < 700) {
          ok = false;
          break;
        }
      }
      if ((w - RaRunConfig.paperW0).abs() < 500 ||
          (w - RaRunConfig.paperW1).abs() < 500) {
        ok = false;
      }
      if (ok) {
        break;
      }
      w += 300;
    }
    final bool paper = w > RaRunConfig.paperW0 && w < RaRunConfig.paperW1;
    if (paper) {
      objs.add(RaRunObj(kind: RaRunObjKind.bushP, w: w));
      objs.add(RaRunObj(kind: RaRunObjKind.orb, w: w, y: gy - 250, bob: 2));
    } else {
      objs.add(RaRunObj(kind: RaRunObjKind.plat, w: w, top: 170, wid: 320));
      objs.add(RaRunObj(kind: RaRunObjKind.orb, w: w, y: gy - 255, bob: 3));
    }
    // A distractor letter on its own platform after the target, at the
    // same jump height: the child chooses by sound which one to jump for.
    if (distractors.isNotEmpty) {
      final double dw = _freeSpot(w + 900);
      final PaintLetter d = distractors[_decoyN++ % distractors.length];
      events?.event('target_spawn', <String, Object?>{'u': u.round(), 'letter': d.name});
      objs.add(RaRunObj(kind: RaRunObjKind.plat, w: dw, top: 170, wid: 320));
      objs.add(RaRunObj(kind: RaRunObjKind.orb, w: dw, y: gy - 255, bob: 1, text: d.name));
    }
    objs.sort((RaRunObj a, RaRunObj b) => a.w.compareTo(b.w));
  }

  /// The first place at or after [start] clear of other objects (700) and
  /// of the paper section.
  double _freeSpot(double start) {
    double w = start;
    for (int tries = 0; tries < 30; tries++) {
      final bool clear = objs.every((RaRunObj o) => o.kind == RaRunObjKind.coin || (o.w - w).abs() >= 700) &&
          (w - RaRunConfig.paperW0).abs() >= 500 &&
          (w - RaRunConfig.paperW1).abs() >= 500 &&
          !(w > RaRunConfig.paperW0 && w < RaRunConfig.paperW1);
      if (clear) {
        return w;
      }
      w += 300;
    }
    return w;
  }

  void _finish() {
    if (state == 'end') {
      return;
    }
    state = 'end';
    events?.event('run_finish', <String, Object?>{'caught': collected, 'misses': misses, 'coins': coins});
    bubble = 'أحسَنْتَ!';
    bubbleT = 99;
    AudioManager.instance.stopRunnerFootsteps();
    _footSign = 0;
    unawaited(AudioManager.instance.playPack(PackAudio.successShort));
    Future<void>.delayed(const Duration(milliseconds: 1500), () {
      if (isMounted) {
        dockOn = true;
      }
    });
  }

  void _emit(double x, double y, List<Color> cols, int n, double spd) {
    final math.Random r = math.Random();
    for (int i = 0; i < n; i++) {
      final double a = r.nextDouble() * 6.28;
      final double s = spd * (0.4 + r.nextDouble());
      parts.add(
        _Part(
          x: x,
          y: y,
          vx: math.cos(a) * s,
          vy: math.sin(a) * s - 120,
          life: 0.6 + r.nextDouble() * 0.5,
          max: 1.1,
          rad: 3 + r.nextDouble() * 5,
          c: cols[i % cols.length],
        ),
      );
    }
  }
}

class _Part {
  _Part({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.max,
    required this.rad,
    required this.c,
  });
  double x, y, vx, vy, life, max, rad;
  Color c;
}

/// HTML `.leaf` spawn from `cloudBurst` (ease-out radial fly, 900–1600 ms).
class _CatchLeaf {
  _CatchLeaf({
    required this.ox,
    required this.oy,
    required this.dx,
    required this.dy,
    required this.rot,
    required this.delay,
    required this.dur,
  });
  final double ox, oy, dx, dy, rot, delay, dur;
  double age = 0;
}

/// HTML `.fly` → HUD slot (`slotFly`, 650 ms, cubic-bezier(.5,0,.3,1)).
class _SlotFly {
  _SlotFly({
    required this.x0,
    required this.y0,
    required this.x1,
    required this.y1,
    required this.slotIdx,
  });
  static const double duration = 0.65;
  final double x0, y0, x1, y1;
  final int slotIdx;
  double t = 0;

  /// Approximate CSS cubic-bezier(.5, 0, .3, 1) with a smoothstep-ish ease.
  double get progress {
    final double u = (t / duration).clamp(0.0, 1.0);
    // Fast settle toward end (matches .5,0,.3,1 feel closely enough).
    return 1 - math.pow(1 - u, 2.6).toDouble();
  }

  Offset get pos {
    final double p = progress;
    return Offset(x0 + (x1 - x0) * p, y0 + (y1 - y0) * p);
  }
}

/// Sample HTML `@keyframes bIn` (1.9s both) for the catch cloud.
({double scale, double rot, double opacity}) burstAnim(double t) {
  final double u = (t / 1.9).clamp(0.0, 1.0);
  if (u <= 0.16) {
    final double k = u / 0.16;
    return (
      scale: 0.1 + (1.12 - 0.1) * k,
      rot: (-12 + (3 - -12) * k) * math.pi / 180,
      opacity: 1,
    );
  }
  if (u <= 0.24) {
    final double k = (u - 0.16) / 0.08;
    return (
      scale: 1.12 + (1 - 1.12) * k,
      rot: (3 + (0 - 3) * k) * math.pi / 180,
      opacity: 1,
    );
  }
  if (u <= 0.82) {
    return (scale: 1, rot: 0, opacity: 1);
  }
  final double k = (u - 0.82) / 0.18;
  return (
    scale: 1 + (0.2 - 1) * k,
    rot: 0,
    opacity: 1 - k,
  );
}

class _WorldLayer extends Component with HasGameReference<ThaloobRunGame> {
  _WorldLayer(this.g);
  final ThaloobRunGame g;

  /// Cached sky fill; rebuilt only when the visible world size changes.
  Picture? _skyPic;
  double _cacheW = -1;
  double _cacheH = -1;

  @override
  void onRemove() {
    _skyPic?.dispose();
    _skyPic = null;
    super.onRemove();
  }

  void _ensureSky(double w, double top, double bottom) {
    if (_skyPic != null &&
        (w - _cacheW).abs() < 0.5 &&
        (bottom - top - _cacheH).abs() < 0.5) {
      return;
    }
    _skyPic?.dispose();
    final PictureRecorder rec = PictureRecorder();
    final Canvas c = Canvas(rec);
    RunWorldPaint(
      c,
      stageW: w,
      stageTop: top,
      stageBottom: bottom,
    ).sky();
    _skyPic = rec.endRecording();
    _cacheW = w;
    _cacheH = bottom - top;
  }

  @override
  void render(Canvas canvas) {
    final Rect view = g.camera.visibleWorldRect;
    final double w = g.worldWidth;
    final double top = math.min(0, view.top);
    final double bottom = math.max(RaRunConfig.stage.height, view.bottom);
    if (!g.started) {
      // Full-bleed idle wash — covers every visible design unit.
      canvas.drawRect(
        Rect.fromLTRB(-40, top - 40, w + 40, bottom + 40),
        Paint()..color = const Color(0xFF150C33),
      );
      if (ThaloobRunGame.debugViewportProof) {
        final Paint mag = Paint()
          ..color = const Color(0xFFFF00FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3;
        canvas.drawRect(const Rect.fromLTWH(0, 0, 1280, 720), mag);
        canvas.drawLine(Offset(w, 0), Offset(w, 720), mag);
      }
      return;
    }
    final RunWorldPaint paint = RunWorldPaint(
      canvas,
      stageW: w,
      stageTop: top,
      stageBottom: bottom,
    );
    // HTML layer order: #gsky → #gsky2 → #gsun/#rays → canvas
    // forest/scenery/lane/ff → orange wash → paper → ribbon → objs → parts → leaves
    _ensureSky(w, top, bottom);
    if (_skyPic != null) {
      canvas.drawPicture(_skyPic!);
    } else {
      paint.sky();
    }
    paint.sunsetSky(g.sunset);
    paint.sunAndRays(g.tt, g.sunset, reduceMotion: g.reduceMotion);
    paint.forest(g.u, RaRunConfig.dir);
    paint.scenery(g.u, RaRunConfig.dir, g.tt);
    paint.lane(g.u, RaRunConfig.dir);
    paint.fireflies(g.fireflies, g.tt, g.u, RaRunConfig.dir);
    paint.sunsetOrange(g.sunset);
    paint.paperPass(g.u, RaRunConfig.dir, g.sx);
    // The pack skin's placeholder tint over the scenery only (not the orbs).
    SkinTint.paint(canvas, Rect.fromLTWH(-w, -RaRunConfig.stage.height, w * 3, RaRunConfig.stage.height * 3), g.activity.skinTint);

    final double hy = RaRunConfig.groundY + 6 - 105 - g.h;
    paint.drawRibbon(g.rib, hy, g.foxX, RaRunConfig.dir, g.sx);

    final double cullL = -400;
    final double cullR = w + 420;
    // Platforms + signs first (HTML), then obstacles/coins/orbs
    for (final RaRunObj o in g.objs) {
      final double x = g.sx(o.w);
      if (x < cullL || x > cullR) {
        continue;
      }
      if (o.kind == RaRunObjKind.plat) {
        paint.drawPlat(x, o.top, o.wid);
      } else if (o.kind == RaRunObjKind.sign) {
        paint.drawSign(x, o.text);
      }
    }
    for (final RaRunObj o in g.objs) {
      final double x = g.sx(o.w);
      if (x < cullL || x > cullR) {
        continue;
      }
      if (kRaObstacles.containsKey(o.kind)) {
        paint.drawOb(o.kind.name, x, o.wob);
      } else if (o.kind == RaRunObjKind.coin && !o.done) {
        final double cyb = o.y + math.sin(g.tt * 4 + o.bob) * 5;
        paint.drawCoin(x, cyb, g.tt + o.bob);
      } else if (o.kind == RaRunObjKind.orb && !o.done) {
        final double by = o.y + math.sin(g.tt * 3 + o.bob) * 8;
        final bool decoy = o.text.isNotEmpty;
        paint.drawOrb(x, by, g.tt, hint: !decoy && g.misses >= 2, glyph: decoy ? PaintLetter.byName(o.text).glyph : g.targetGlyph);
      }
    }

    if (g.gateW != null) {
      final double gx = g.sx(g.gateW!);
      if (gx > -300 && gx < w + 320) {
        paint.drawGate(gx);
      }
    }

    for (final _Part p in g.parts) {
      canvas.drawCircle(
        Offset(p.x, p.y),
        p.rad,
        Paint()..color = p.c.withValues(alpha: (p.life / p.max).clamp(0.0, 1.0)),
      );
    }
    paint.leaves(g.leaves, g.tt, g.u, RaRunConfig.dir);

    if (ThaloobRunGame.debugViewportProof) {
      final Paint mag = Paint()
        ..color = const Color(0xFFFF00FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      // Design reference box — must fit exactly the screen height when correct.
      canvas.drawRect(const Rect.fromLTWH(0, 0, 1280, 720), mag);
      // Right edge of the visible world — must sit on the right screen edge.
      canvas.drawLine(Offset(w, 0), Offset(w, 720), mag);
    }
  }
}

class _HudLayer extends Component with HasGameReference<ThaloobRunGame> {
  _HudLayer(this.g);
  final ThaloobRunGame g;

  @override
  int get priority => 20;

  @override
  void render(Canvas canvas) {
    if (!g.started) {
      return;
    }
    final EdgeInsets inset = g.safeWorld;
    final double btnR = g.hudBtnRadius;
    final double homeX = inset.left + btnR + 13;
    final double homeY = inset.top + btnR + 13;
    final double muteX = homeX + btnR * 2 + 14;
    // Home + sound — notch-safe, ≥48 logical-px touch targets.
    _roundBtn(canvas, homeX, homeY, '⌂', btnR);
    _roundBtn(
      canvas,
      muteX,
      homeY,
      AudioManager.instance.enabled ? '♪' : '✗',
      btnR,
    );

    // Star pill — right visible edge, inside safe inset
    _drawText(
      canvas,
      arNum(g.coins),
      g.worldWidth - inset.right - 180,
      inset.top + 30,
      30,
      const Color(0xFF4A2300),
    );

    // Slots — centred on worldWidth/2 (notch may clip edge of screen, not slots)
    final double sx0 = g.midX - 110.0;
    final double slotY = inset.top + 14;
    for (int i = 0; i < 3; i++) {
      final bool full = g.slots[i];
      final RRect r = RRect.fromRectAndRadius(
        Rect.fromLTWH(sx0 + i * 74, slotY, 60, 66),
        const Radius.circular(16),
      );
      canvas.drawRRect(
        r,
        Paint()
          ..color = full ? const Color(0xFFFFFFFF) : const Color(0x14FFFFFF),
      );
      _drawText(
        canvas,
        'ر',
        sx0 + i * 74 + 30,
        slotY + 14,
        36,
        full ? const Color(0xFF7B3FE4) : const Color(0x59FFFFFF),
      );
    }

    if (g.countVisible) {
      _drawText(
        canvas,
        g.countText,
        g.midX,
        200,
        120,
        const Color(0xFFFFFFFF),
      );
    }

    if (g.tapHint) {
      canvas.drawCircle(
        Offset(g.foxX, RaRunConfig.groundY - 280),
        36,
        Paint()
          ..color = const Color(0x99FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }

    if (g.bubble.isNotEmpty) {
      final double bx = g.foxX;
      final double by = RaRunConfig.groundY + 6 - g.h - 150 * 1.5 - 40;
      final RRect bub = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(bx, by), width: 160, height: 56),
        const Radius.circular(28),
      );
      canvas.drawRRect(bub, Paint()..color = const Color(0xFFFFFFFF));
      _drawText(canvas, g.bubble, bx, by - 16, 28, const Color(0xFF2A1B54));
    }

    // HTML `cloudBurst` + `#burst` (above character, under dock)
    if (g.burstT >= 0) {
      _drawCatchBurst(canvas, g.burstT);
    }
    for (final _CatchLeaf l in g.catchLeaves) {
      if (l.age < l.delay) {
        continue;
      }
      final double u = ((l.age - l.delay) / l.dur).clamp(0.0, 1.0);
      final double ease = 1 - math.pow(1 - u, 2).toDouble();
      final double x = l.ox + l.dx * ease;
      final double y = l.oy + l.dy * ease;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(l.rot * ease);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 18, height: 10),
        Paint()..color = Color.fromRGBO(63, 216, 115, 1 - u),
      );
      canvas.restore();
    }
    for (final _SlotFly f in g.flies) {
      final Offset p = f.pos;
      final RRect card = RRect.fromRectAndRadius(
        Rect.fromCenter(center: p, width: 60, height: 66),
        const Radius.circular(16),
      );
      canvas.drawRRect(card, Paint()..color = const Color(0xFFFFFFFF));
      canvas.drawRRect(
        card,
        Paint()
          ..color = const Color(0xFFB7A2E6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      _drawText(canvas, 'ر', p.dx, p.dy - 18, 40, const Color(0xFF7B3FE4));
    }

    if (g.dockOn) {
      final RRect cta = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(g.midX, 640), width: 360, height: 84),
        const Radius.circular(46),
      );
      canvas.drawRRect(cta, Paint()..color = const Color(0xFFFFB52E));
      _drawText(
        canvas,
        'هَيّا نُكْمِل',
        g.midX,
        612,
        40,
        const Color(0xFFFFFFFF),
      );
    }
  }

  void _drawCatchBurst(Canvas canvas, double t) {
    final ({double scale, double rot, double opacity}) a = burstAnim(t);
    if (a.opacity <= 0.01) {
      return;
    }
    // HTML `#burst` centered on stage mid (640 on 1280 design).
    canvas.save();
    canvas.translate(g.midX, 290);
    canvas.rotate(a.rot);
    canvas.scale(a.scale);
    canvas.saveLayer(
      const Rect.fromLTWH(-200, -200, 400, 400),
      Paint()..color = Color.fromRGBO(255, 255, 255, a.opacity),
    );
    // Drop shadow under cloud (HTML filter drop-shadow)
    canvas.drawCircle(
      const Offset(0, 14),
      158,
      Paint()..color = const Color(0x2E14503C),
    );
    // White cloud (center disc + 16 petals) — HTML `#burstSvg`
    final Paint cloud = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawCircle(Offset.zero, 150, cloud);
    for (int i = 0; i < 16; i++) {
      final double ang = i / 16 * math.pi * 2;
      canvas.drawCircle(
        Offset(math.cos(ang) * 148, math.sin(ang) * 148),
        34 + (i % 3) * 5.0,
        cloud,
      );
    }
    // Big gold ر + smaller pink ر (HTML `.big` / `.sm`)
    _drawText(canvas, 'ر', 0, -155, 170, const Color(0xFFFFC93C));
    _drawText(canvas, 'ر', 0, 48, 96, const Color(0xFFFF5470));
    canvas.restore();
    canvas.restore();
  }

  void _roundBtn(
    Canvas canvas,
    double x,
    double y,
    String label, [
    double radius = 31,
  ]) {
    canvas.drawCircle(
      Offset(x, y),
      radius,
      Paint()..color = const Color(0x991B1040),
    );
    final double font = math.max(22, radius * 0.9);
    _drawText(canvas, label, x, y - font * 0.5, font, const Color(0xFFFFFFFF));
  }

  void _drawText(
    Canvas c,
    String text,
    double x,
    double y,
    double size,
    Color color,
  ) {
    final ParagraphBuilder b = ParagraphBuilder(
      ParagraphStyle(
        textAlign: TextAlign.center,
        fontFamily: 'Cairo',
        fontSize: size,
        fontWeight: FontWeight.w900,
      ),
    )
      ..pushStyle(
        TextStyle(
          color: color,
          fontFamily: 'Cairo',
          fontSize: size,
          fontWeight: FontWeight.w900,
        ),
      )
      ..addText(text);
    final Paragraph p = b.build()
      ..layout(ParagraphConstraints(width: size * text.length * 1.2 + 40));
    c.drawParagraph(p, Offset(x - p.width / 2, y));
  }
}

/// A validated Step 2 checkpoint.
class _RunResume {
  const _RunResume({required this.u, required this.collected, required this.misses, required this.coins});

  final int u, collected, misses, coins;

  /// Null unless [c] is a complete, consistent Step 2 checkpoint.
  static _RunResume? parse(GameCheckpoint c) {
    if (c.stateVersion != ThaloobRunGame.checkpointVersion) {
      return null;
    }
    final Map<String, Object?> m = c.state;
    final int? u = CheckpointRead.integer(m, 'u', max: 60000);
    final int? collected = CheckpointRead.integer(m, 'collected', max: RaRunConfig.quota);
    final int? misses = CheckpointRead.integer(m, 'misses', max: 10000);
    final int? coins = CheckpointRead.integer(m, 'coins', max: 10000);
    // A checkpoint is made at a catch: at least one رَ, and the round index
    // is the number caught.
    if (u == null || collected == null || collected < 1 || collected != c.nextRound || misses == null || coins == null) {
      return null;
    }
    return _RunResume(u: u, collected: collected, misses: misses, coins: coins);
  }
}

