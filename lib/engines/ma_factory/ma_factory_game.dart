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
import '../common/voice_line_director.dart';
import '../engine_registry.dart';
import '../ma_common/ma_art.dart';
import '../ma_common/ma_voice.dart';
import '../sa_balloons/sa_balloons.dart' show BalloonFx;
import 'ma_factory_sound.dart';
import 'ma_factory_world.dart';

/// Non-voice moments, each voiced by an effect in [MaFactorySound].
enum MaFactoryCue {
  itemDrop,
  targetAppear,
  catchRight,
  counterFill,
  catchWrong,
  missed,
  stageDone,

  /// The gear iris starts turning shut.
  gate,

  /// Behind the iris, the next hall swaps in.
  roomChange,
  celebrate,
  confetti,
  complete,
}

enum MaFactoryPhase { idle, welcome, instruct, play, stageDone, toNext, sayIt, finale, done }

enum MaItemKind { maCube, raCube, saCube, banana, apple, carrot, cupcake }

class MaItem {
  MaItem(this.kind, this.wx, this.outlet);
  final MaItemKind kind;
  double wx;
  final int outlet;
  double y = 60, vy = 0, vx = 0, rot = 0, t = 0;

  /// falling → inCart / bouncing (wrong) / landed (missed).
  String state = 'falling';
  double stateT = 0;

  bool get isTarget => kind == MaItemKind.maCube || kind == MaItemKind.banana;
}

/// Path step 6 — "The Letter Factory": Thaloub pushes the cart along the
/// moving factory floor while items parachute down from the ceiling; the
/// child holds to push and lets go to stop, catching the مَ targets.
class MaFactoryGame extends FlameGame with TapCallbacks, DragCallbacks {
  /// The home button needs a second tap (PDF p5: no accidental exit).
  final ExitGuard exitGuard = ExitGuard();

  MaFactoryGame({ContentPack? pack, this.onComplete, this.onHome, this.onCue, this.reduceMotion = false, this.resume, this.onCheckpoint, this.events})
      : _content = _bindFactory(pack);

  final _FactoryContent _content;
  ContentActivity get activity => _content.activity;
  String get engineId => EngineIds.popCatch;
  String get skin => activity.skin;
  String get contentVersion => activity.contentVersion;
  List<(MaItemKind, List<MaItemKind>)> get stages => _content.stages;
  static List<(MaItemKind, List<MaItemKind>)> get kStages => _bindFactory(null).stages;

  /// Attempts and learning events (PDF G01 events p10, §11.1 p28). Catching
  /// the letter is training, never reading evidence (§11.4).
  final LearningEventSink? events;

  /// The prompt for the next catch of the current hall.
  String get _pid => 'ma_factory.s$stage.c$found';

  /// A saved position to continue from (SAVE-01). Ignored unless it is a
  /// valid Step 6 checkpoint ([acceptsCheckpoint]).
  final GameCheckpoint? resume;

  /// Receives a checkpoint at every safe point (the first instruction, each
  /// catch, a hall finished, the "say it" pause, the finale).
  final CheckpointSink? onCheckpoint;

  final void Function()? onComplete;
  final void Function()? onHome;
  final bool reduceMotion;

  /// Extra listener for every [MaFactoryCue] (logging); [sound] plays them.
  void Function(MaFactoryCue cue)? onCue;

  /// Ambience, machinery and effects (bundled CC0 sounds).
  final MaFactorySound sound = MaFactorySound();

  static bool get autoplay => const String.fromEnvironment('MA_FACTORY_AUTOPLAY') == '1';
  bool autoPush = autoplay;

  static const double kWorldU = 1.85;
  static const int perStage = 3;
  static const double maxSpeed = 270;
  static const double fallSpeed = 92;
  /// Idle hint (PDF p8: after 4–6 s without action).
  static const double hintAfter = 5;

  /// Hint after this many wrong catches since the last right one (PDF p8).
  static const int hintAfterWrong = 2;
  static const double sayPause = 3.2;

  final ThaloubActorComponent thaloob = ThaloubActorComponent(worldU: kWorldU, groundY: MaFactoryWorld.floor)
    // Catch hops and celebration FX (hall SFX stay in ma_sfx).
    ..enableFoley();
  final VoiceLineDirector<MaFactoryVoice> voice = VoiceLineDirector<MaFactoryVoice>(tag: 'MaFactory');
  final BalloonFx fx = BalloonFx();
  final List<MaItem> items = <MaItem>[];
  final List<MaItemKind> cargo = <MaItemKind>[];
  final math.Random _rnd = math.Random(4);

  MaFactoryPhase phase = MaFactoryPhase.idle;
  double t = 0, phaseT = 0;
  int stage = 0, found = 0;
  bool started = false, finishing = false;

  /// The view's scroll = the cart's world position minus [cartX] (world px),
  /// and the cart's signed speed (px/s, + right, − left).
  double dist = startDist, speed = 0;

  /// The hall's ends: the cart stops at end walls here.
  static const double minDist = 0, maxDist = 9000, startDist = 2600;

  /// Fingers on the screen: pointer → direction (−1 left of the cart, +1
  /// right). The newest finger wins; lifting it hands over to the others.
  final Map<int, int> _touches = <int, int>{};
  bool get holding => _touches.isNotEmpty;

  /// Direction the child is asking for (0 = none).
  int get wantDir => _touches.isNotEmpty ? _touches.values.last : (_nudge > 0 ? _nudgeDir : 0);
  double _nudge = 0;
  int _nudgeDir = 1;
  bool everPushed = false;

  /// Which side Thaloub pushes from: +1 = behind the cart's left end
  /// (pushing right), −1 = behind its right end (pushing left).
  int side = 1;

  /// Thaloub's anchor on screen; glides when he walks round the cart.
  double _anchor = 0, _anchorV = 0;

  double worldWidth = 1280, worldHeight = 720;
  Vector2 logicalCanvas = Vector2(1280, 720);
  EdgeInsets safeInsets = EdgeInsets.zero;

  double _spawnT = 0, _sinceCatch = 0, _faceT = 0, _wrongVoiceAt = -10, _handT = 0;
  int _lastOutlet = -999, _spawned = 0, _hints = 0;
  double iris = 0; // 0 open … 1 closed
  bool _swapped = false;
  double pauseT = -1;
  double _confT = 0;
  bool _goodbye = false;
  bool _gateCued = false, _confettiCued = false;
  final Map<int, double> _outletPuff = <int, double>{};

  @visibleForTesting
  final List<MaFactoryCue> cueLog = <MaFactoryCue>[];
  @visibleForTesting
  int wrongCatches = 0, missed = 0;

  MaHall get hall => stage == 0 ? MaHall.cubes : MaHall.fruit;
  MaItemKind get target => stages[stage].$1;

  /// The hall's targets are مَ cubes (the only kind the pack allows since
  /// VOCAB-01; the banana lines stay unused).
  bool get _cubes => target == MaItemKind.maCube;

  /// Wrong catches since the last right one (for the error hint).
  int _wrongSinceRight = 0;

  @override
  Color backgroundColor() => const Color(0xFF26517A);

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
    if (started) {
      _anchor = thaloubX;
      thaloob.anchorX = _anchor;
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

  // ------------------------------------------------------------ layout

  /// The cart sits mid-screen, so "left of the cart" is the left half.
  double get cartX => safeWorld.left + (worldWidth - safeWorld.left - safeWorld.right) / 2;
  static const double rimY = MaFactoryWorld.floor - 106;
  double get thaloubX => cartX - 225 * side;
  Offset get handle => Offset(cartX - 162 * side, rimY - 34);

  /// The cart's world position (moves both ways, between the end walls).
  double get cartWorldX => dist + cartX;
  Offset get panel => Offset(cartX - 70, 140);
  double screenX(MaItem i) => i.wx - dist;

  // ------------------------------------------------------------ helpers

  void _cue(MaFactoryCue c) {
    cueLog.add(c);
    sound.cue(c, this);
    onCue?.call(c);
  }

  void _setPhase(MaFactoryPhase p) {
    phase = p;
    phaseT = 0;
  }

  void _face(String f, double secs) {
    thaloob.actor.faceLayer = f;
    _faceT = secs;
  }

  void _markStage(String name, Offset world) => thaloob.actor.marks[name] = thaloob.worldToStage(world);

  // ------------------------------------------------------------ lifecycle

  void start() {
    if (started) {
      return;
    }
    started = true;
    events?.event('game_start', <String, Object?>{'resume': resume?.nextRound});
    t = 0;
    stage = 0;
    found = 0;
    dist = startDist;
    speed = 0;
    side = 1;
    _touches.clear();
    _nudge = 0;
    items.clear();
    cargo.clear();
    cueLog.clear();
    voice.reset();
    final FoxActor a = thaloob.actor;
    a.reset();
    thaloob.fx.clear();
    thaloob.place(thaloubX, view: 'front');
    _anchor = thaloubX;
    thaloob.anchorX = _anchor;
    sound.start();
    final _MaResume? res = resume == null ? null : _MaResume.parse(resume!);
    if (res != null) {
      _restore(res);
      return;
    }
    _setPhase(MaFactoryPhase.welcome);
    a.mood = 'attentive';
    thaloob.play('hello');
    voice.say(MaFactoryVoice.welcome);
    unawaited(AudioManager.instance.startRunnerMusic(volume: MaFactorySound.musicLevel));
  }

  // ------------------------------------------------------------ checkpoints

  /// Format of Step 6 checkpoints.
  /// v2 (Stage 6, VOCAB-01): one مَ hall; v1 had a second, fruit hall and
  /// is migrated by [_MaResume.parse].
  static const int checkpointVersion = 2;

  /// Whether [c] is a Step 6 checkpoint this version can restore.
  static bool acceptsCheckpoint(GameCheckpoint c) => _MaResume.parse(c) != null;

  /// A checkpoint saved before VOCAB-01 (v1) in today's format, or null.
  static GameCheckpoint? migrateV1(GameCheckpoint c) => _MaResume.migrateV1(c);

  /// Restore point used by the last [start] (tests), or null.
  @visibleForTesting
  String? restoredAt;

  /// The checkpoint for hall [next] (0 cubes, 1 bananas; 2 = the finale):
  /// `play` with [found] caught so far and the cart's place, or `say` = the
  /// last hall is complete and the "say it" pause follows.
  @visibleForTesting
  GameCheckpoint snapshot({int? next, String stage = 'play'}) {
    final int n = next ?? this.stage;
    final int f = n == this.stage && n < stages.length ? found : 0;
    return GameCheckpoint(
      stateVersion: checkpointVersion,
      nextRound: n,
      roundsCompleted: stage == 'say' ? n + 1 : n,
      state: <String, Object?>{
        'stage': stage,
        'found': f,
        'dist': n == this.stage ? dist.round() : startDist.round(),
        'wrong_catches': wrongCatches,
        'missed': missed,
        'hints': _hints,
      },
    );
  }

  void _checkpoint({int? next, String stage = 'play'}) {
    final GameCheckpoint c = snapshot(next: next, stage: stage);
    debugPrint('[MaFactory] checkpoint ${c.nextRound} ${c.state}');
    onCheckpoint?.call(c);
  }

  /// Rebuilds the factory as it was: the right hall, the cart where it
  /// stood with what it already holds; then the hall's instruction and play
  /// (or the "say it" pause, or the finale). The welcome is not replayed.
  void _restore(_MaResume res) {
    final FoxActor a = thaloob.actor;
    stage = math.min(res.next, stages.length - 1);
    wrongCatches = res.wrongCatches;
    missed = res.missed;
    _hints = res.hints;
    dist = res.dist.toDouble().clamp(minDist, maxDist);
    restoredAt = '${res.next}:${res.stage}:${res.found}';
    debugPrint('[MaFactory] restored $restoredAt');
    if (res.next >= stages.length) {
      found = perStage;
      cargo.addAll(List<MaItemKind>.filled(perStage, target));
      _setPhase(MaFactoryPhase.finale);
      _cue(MaFactoryCue.celebrate);
      voice.say(MaFactoryVoice.goodbye);
      a.mood = 'attentive';
      thaloob.play('celebrate');
      _goodbye = false;
      _confettiCued = false;
      return;
    }
    if (res.stage == 'say') {
      found = perStage;
      cargo.addAll(List<MaItemKind>.filled(perStage, target));
      _setPhase(MaFactoryPhase.sayIt);
      pauseT = -1;
      voice.say(MaFactoryVoice.sayMa);
      a.mood = 'attentive';
      thaloob.play('explain');
      return;
    }
    found = res.found;
    cargo.addAll(List<MaItemKind>.filled(found, target));
    // Once the cart has been pushed, the "how to push" line is not needed.
    everPushed = found > 0;
    _setPhase(MaFactoryPhase.instruct);
    voice.say(_cubes ? MaFactoryVoice.findCubes : MaFactoryVoice.findBananas);
    a.mood = 'attentive';
    thaloob.play('balloonPoint');
  }

  void cancelForExit() {
    voice.stop();
    sound.dispose();
    AudioManager.instance.stopRunnerAudio();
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
      voice.stop();
      _touches.clear();
      sound.pause();
      unawaited(AudioManager.instance.pauseRunnerMusic());
    } else if (state == AppLifecycleState.resumed) {
      sound.resume();
      unawaited(AudioManager.instance.resumeRunnerMusic());
    } else if (state == AppLifecycleState.detached) {
      cancelForExit();
    }
  }

  // ------------------------------------------------------------ input

  bool _isHome(Offset w) {
    final EdgeInsets inset = safeWorld;
    final double r = hudBtnRadius;
    return (w - Offset(inset.left + r + 13, inset.top + r + 13)).distance <= r + 8;
  }

  Offset _w(Vector2 canvasPos) {
    final Vector2 p = camera.globalToLocal(canvasPos);
    return Offset(p.x, p.y);
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!started) {
      return;
    }
    final Offset w = _w(event.canvasPosition);
    if (_isHome(w)) {
      // Two taps within 2 s (the first only arms the button).
      if (!exitGuard.tap()) {
        return;
      }
      finishing = true;
      cancelForExit();
      onHome?.call();
      return;
    }
    press(w, event.pointerId);
  }

  @override
  void onTapUp(TapUpEvent event) => release(event.pointerId);

  @override
  void onTapCancel(TapCancelEvent event) => release(event.pointerId);

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (started && !_isHome(_w(event.canvasPosition))) {
      press(_w(event.canvasPosition), event.pointerId);
    }
  }

  /// Sliding the finger across the cart switches direction while holding.
  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (_touches.containsKey(event.pointerId)) {
      steer(_w(event.canvasEndPosition), event.pointerId);
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    release(event.pointerId);
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    release(event.pointerId);
  }

  /// Which way a touch at [w] asks for: toward the touch (left or right of
  /// the cart). Right on the cart keeps the current way.
  int dirAt(Offset w) {
    final double d = w.dx - cartX;
    return d.abs() < 30 ? side : (d < 0 ? -1 : 1);
  }

  /// Finger down: Thaloub pushes the cart toward the finger while it is held
  /// (a quick tap still nudges it that way). Without [w] it pushes right.
  void press([Offset? w, int pointer = -1]) {
    if (phase == MaFactoryPhase.sayIt && pauseT >= 1.2) {
      pauseT = sayPause;
      return;
    }
    if (!pushAllowed) {
      return;
    }
    final int dir = w == null ? 1 : dirAt(w);
    _touches.remove(pointer);
    _touches[pointer] = dir;
    _nudge = .35;
    _nudgeDir = dir;
    everPushed = true;
  }

  /// A held finger moved to [w]: follow it to the other side if it crossed.
  void steer(Offset w, [int pointer = -1]) {
    if (!_touches.containsKey(pointer)) {
      return;
    }
    final int dir = dirAt(w);
    if (dir != _touches[pointer]) {
      _touches.remove(pointer);
      _touches[pointer] = dir;
      _nudgeDir = dir;
    }
  }

  /// Finger up (all fingers when [pointer] is null): the cart stops.
  void release([int? pointer]) {
    if (pointer == null) {
      _touches.clear();
    } else {
      _touches.remove(pointer);
    }
  }

  bool get pushAllowed => phase == MaFactoryPhase.play || (phase == MaFactoryPhase.instruct && voice.spoke(MaFactoryVoice.findCubes) && stage == 0);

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
    if (!finishing) {
      _direct(dt);
    }
    _drive(dt);
    _stepItems(dt);
    if (_faceT > 0) {
      _faceT -= dt;
      if (_faceT <= 0) {
        thaloob.actor.faceLayer = null;
      }
    }
    _outletPuff.updateAll((int k, double v) => math.max(0, v - dt * 2));
    _outletPuff.removeWhere((int k, double v) => v <= 0);
    _handT = math.max(0, _handT - dt);
    _markStage('handle', handle);
    _markStage('target', _pointAt());
    sound.frame(dt, this);
    thaloob.speaking = voice.speaking;
    thaloob.advance(dt);
    fx.update(dt);
  }

  Offset _pointAt() {
    MaItem? best;
    for (final MaItem i in items) {
      if (i.isTarget && i.state == 'falling') {
        if (best == null || (screenX(i) - cartX).abs() < (screenX(best) - cartX).abs()) {
          best = i;
        }
      }
    }
    return best != null ? Offset(screenX(best), best.y) : panel;
  }

  /// Side the hint hand shows: toward the nearest target (right if none).
  int get hintDir {
    final Offset p = _pointAt();
    return p == panel || (p.dx - cartX).abs() < 30 ? 1 : (p.dx < cartX ? -1 : 1);
  }

  void _drive(double dt) {
    final FoxActor a = thaloob.actor;
    if (_nudge > 0) {
      _nudge -= dt;
    }
    if (!pushAllowed && phase != MaFactoryPhase.toNext) {
      _touches.clear();
      _nudge = 0;
    }
    final bool auto = phase == MaFactoryPhase.toNext && phaseT > .6;
    int dir = auto ? 1 : (pushAllowed ? wantDir : 0);
    // To push the other way he first walks round to the cart's other end.
    if (dir != 0 && dir != side && speed.abs() < 25) {
      side = dir;
      a.mood = 'maPush';
      thaloob.play('maPush', side);
    }
    final bool rounding = (_anchor - thaloubX).abs() > 20;
    if (dir != side || rounding) {
      dir = 0;
    }
    final double want = dir * (auto ? 340.0 : maxSpeed);
    final double acc = want.abs() > speed.abs() && want * speed >= 0 ? 700 : 1100;
    speed += (want - speed).clamp(-acc * dt, acc * dt);
    dist += speed * dt;
    // End walls: the cart stops there.
    if (dist < minDist || dist > maxDist) {
      dist = dist.clamp(minDist, maxDist);
      speed = 0;
    }
    // Thaloub's anchor glides round the cart (he walks behind it).
    final double to = thaloubX - _anchor;
    final double va = (to * 10).clamp(-900.0, 900.0);
    _anchorV = to.abs() < .5 ? 0 : va;
    _anchor = to.abs() < .5 ? thaloubX : _anchor + va * dt;
    thaloob.anchorX = _anchor;
    // Thaloub pushes: the conveyor gait runs at the floor's speed (plus his
    // own walk while he goes round), so planted feet never slide.
    if (dir != 0 && a.name != 'maPush') {
      a.mood = 'maPush';
      thaloob.play('maPush', side);
    }
    a.loco.forcedV = a.name == 'maPush' ? (speed + _anchorV) / thaloob.k : null;
  }

  void _stepItems(double dt) {
    for (final MaItem i in items) {
      i.t += dt;
      i.stateT += dt;
      switch (i.state) {
        case 'falling':
          i.vy = fallSpeed;
          i.y += i.vy * dt;
          i.wx += math.sin(i.t * 1.6 + i.outlet) * 14 * dt;
          i.rot = math.sin(i.t * 1.6 + i.outlet) * .12;
          final double sx = screenX(i);
          if (i.y + 30 >= rimY && i.y + 30 - i.vy * dt < rimY && (sx - cartX).abs() <= 100 && phase == MaFactoryPhase.play) {
            _caught(i);
          } else if (i.y + 34 >= MaFactoryWorld.floor) {
            i.state = 'landed';
            i.stateT = 0;
            missed++;
            if (i.kind == target) {
              events?.event('target_missed', <String, Object?>{'prompt': _pid, 'kind': i.kind.name});
            }
            fx.sparkle(Offset(sx, MaFactoryWorld.floor - 10), 4, color: const Color(0xFFFFFFFF), speed: 120);
            _cue(MaFactoryCue.missed);
          }
        case 'inCart':
          break;
        case 'bouncing':
          i.vy += 1400 * dt;
          i.y += i.vy * dt;
          i.wx += i.vx * dt;
          i.rot += dt * 8;
        case 'landed':
          break;
        case 'rain':
          i.vy += 700 * dt;
          i.y += i.vy * dt;
          i.wx += i.vx * dt;
          i.rot += dt * 3;
      }
    }
    items.removeWhere((MaItem i) =>
        i.state == 'inCart' ||
        (i.state == 'landed' && i.stateT > .5) ||
        (i.state == 'bouncing' && i.stateT > .75) ||
        (i.state == 'rain' && i.y > worldHeight + 80) ||
        screenX(i) < -160);
  }

  void _caught(MaItem i) {
    final FoxActor a = thaloob.actor;
    final String pid = _pid;
    _sinceCatch = 0;
    if (i.isTarget && i.kind == target) {
      _wrongSinceRight = 0;
      events?.attempt(pid, choice: i.kind.name, correct: true);
      events?.event('target_hit', <String, Object?>{'prompt': pid, 'kind': i.kind.name});
      i.state = 'inCart';
      cargo.add(i.kind);
      found++;
      fx.sparkle(Offset(cartX, rimY - 10), 14);
      fx.ring(Offset(cartX, rimY - 10), 30, 150, AppColors.letterMim);
      _cue(MaFactoryCue.catchRight);
      _cue(MaFactoryCue.counterFill);
      _face('joy', .9);
      a.kick('headY', -40);
      a.kick('earBendL', -200);
      a.kick('earBendR', -200);
      final int n = found.clamp(1, 3) - 1;
      voice.say(_cubes
          ? <MaFactoryVoice>[MaFactoryVoice.catchCube1, MaFactoryVoice.catchCube2, MaFactoryVoice.catchCube3][n]
          : <MaFactoryVoice>[MaFactoryVoice.catchBanana1, MaFactoryVoice.catchBanana2, MaFactoryVoice.catchBanana3][n]);
      if (found >= perStage) {
        // The hall is done: the next start point is the next hall (or the
        // "say it" pause after the last one).
        if (stage + 1 < stages.length) {
          _checkpoint(next: stage + 1);
        } else {
          _checkpoint(stage: 'say');
        }
        _setPhase(MaFactoryPhase.stageDone);
        _cue(MaFactoryCue.stageDone);
        events?.event('round_complete', <String, Object?>{'stage': stage});
      } else {
        _checkpoint();
        // The next catch of this hall is the next prompt.
        events?.prompt(_pid, item: target.name);
      }
    } else {
      // Not مَ: it bounces out with a puff. No penalty.
      i.state = 'bouncing';
      i.stateT = 0;
      i.vy = -520;
      i.vx = -160;
      wrongCatches++;
      events?.attempt(pid, choice: i.kind.name, correct: false);
      events?.event('distractor_hit', <String, Object?>{'prompt': pid, 'kind': i.kind.name});
      fx.sparkle(Offset(cartX, rimY - 20), 6, color: const Color(0xFFFFFFFF), speed: 160);
      _cue(MaFactoryCue.catchWrong);
      _face('surprised', .5);
      a.kick('headY', 30);
      a.kick('headR', -80);
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (_faceT <= 0.05) {
          _face('silly', .7);
        }
      });
      _wrongSinceRight++;
      if (_wrongSinceRight >= hintAfterWrong) {
        // Two wrong catches: the hint (hand + line), not a scolding. It
        // queues behind any line in progress (one voice at a time).
        _wrongSinceRight = 0;
        _sinceCatch = 0;
        _hints++;
        events?.hint(pid, kind: 'after_wrong');
        _handT = 2.5;
        voice.say(_cubes ? MaFactoryVoice.hintCube : MaFactoryVoice.hintBanana);
      } else if (voice.idle && t - _wrongVoiceAt > 6) {
        // A gentle word now and then (never on every wrong catch).
        _wrongVoiceAt = t;
        voice.say(_cubes ? MaFactoryVoice.wrongCube : MaFactoryVoice.wrongFruit);
      }
    }
  }

  void _spawn() {
    // A free ceiling outlet ahead of the cart (whether or not the cart is
    // moving, there is always somewhere for the next item to come from).
    // Any free outlet on screen, on either side, clear of the cart, that the
    // cart can actually reach between the end walls.
    final double minX = safeWorld.left + 90, maxX = worldWidth - safeWorld.right - 90;
    final Set<int> busy = <int>{for (final MaItem i in items) if (i.state == 'falling') i.outlet};
    final int lo = ((dist + minX) / MaFactoryWorld.outletGap).ceil();
    final int hi = ((dist + maxX) / MaFactoryWorld.outletGap).floor();
    bool ok(int o) {
      final double wx = o * MaFactoryWorld.outletGap;
      return (wx - dist - cartX).abs() >= 230 && wx >= minDist + cartX && wx <= maxDist + cartX;
    }

    final List<int> free = <int>[for (int o = lo; o <= hi; o++) if (!busy.contains(o) && o != _lastOutlet && ok(o)) o];
    if (free.isEmpty) {
      return;
    }
    final int o = free[_rnd.nextInt(free.length)];
    _lastOutlet = o;
    final bool targetFalling = items.any((MaItem i) => i.isTarget && i.state == 'falling');
    final List<MaItemKind> decoys = stages[stage].$2;
    final MaItemKind k = (!targetFalling || _rnd.nextDouble() < .45) && _spawned != 1 ? target : decoys[_rnd.nextInt(decoys.length)];
    items.add(MaItem(k, o * MaFactoryWorld.outletGap, o)..y = 70);
    _outletPuff[o] = 1;
    _spawned++;
    _cue(MaFactoryCue.itemDrop);
    if (k == target) {
      _cue(MaFactoryCue.targetAppear);
    }
  }

  void _direct(double dt) {
    final FoxActor a = thaloob.actor;
    switch (phase) {
      case MaFactoryPhase.idle:
      case MaFactoryPhase.done:
        return;
      case MaFactoryPhase.welcome:
        if (voice.spoke(MaFactoryVoice.welcome) && !a.busy) {
          _checkpoint();
          _setPhase(MaFactoryPhase.instruct);
          voice.say(_cubes ? MaFactoryVoice.findCubes : MaFactoryVoice.findBananas);
          a.mood = 'attentive';
          thaloob.play('balloonPoint');
        }
      case MaFactoryPhase.instruct:
        final MaFactoryVoice what = _cubes ? MaFactoryVoice.findCubes : MaFactoryVoice.findBananas;
        if (voice.spoke(what)) {
          if (stage == 0) {
            voice.say(MaFactoryVoice.howToPush);
            _handT = 3.5;
          }
          if (stage > 0 || voice.spoke(MaFactoryVoice.howToPush) || everPushed) {
            _setPhase(MaFactoryPhase.play);
            events?.prompt(_pid, item: target.name);
            _sinceCatch = 0;
            _spawnT = 0;
            if (a.name != 'maPush') {
              a.mood = 'maPush';
              thaloob.play('maPush');
            }
          }
        }
      case MaFactoryPhase.play:
        _spawnT -= dt;
        final int falling = items.where((MaItem i) => i.state == 'falling').length;
        if (_spawnT <= 0 && falling < 3) {
          _spawnT = 2.3 + _rnd.nextDouble() * .8;
          _spawn();
        }
        if (!holding) {
          _sinceCatch += dt;
        }
        if (_sinceCatch >= hintAfter && voice.idle) {
          _sinceCatch = 0;
          _hints++;
          events?.hint(_pid);
          _handT = 2.5;
          voice.say(_cubes ? MaFactoryVoice.hintCube : MaFactoryVoice.hintBanana);
          a.mood = 'maPush';
          thaloob.play('balloonPoint');
        }
        if (autoPush) {
          _autoDrive();
        }
      case MaFactoryPhase.stageDone:
        _touches.clear();
        for (final MaItem i in items) {
          if (i.state == 'falling') {
            i.state = 'landed';
            i.stateT = 0;
          }
        }
        if (phaseT > .4 && a.name == 'maPush' && speed < 5) {
          a.mood = 'attentive';
          thaloob.play('celebrate');
          if (stage + 1 < stages.length) {
            voice.say(MaFactoryVoice.stage1Done);
          }
        }
        final MaFactoryVoice last = _cubes ? MaFactoryVoice.catchCube3 : MaFactoryVoice.catchBanana3;
        final bool more = stage + 1 < stages.length;
        final bool spoken = more ? voice.spoke(MaFactoryVoice.stage1Done) : voice.spoke(last);
        if (spoken && voice.idle && !a.busy && phaseT > 1.5) {
          if (more) {
            _setPhase(MaFactoryPhase.toNext);
            voice.say(MaFactoryVoice.toNextRoom);
            _swapped = false;
            _gateCued = false;
          } else {
            _setPhase(MaFactoryPhase.sayIt);
            pauseT = -1;
            voice.say(MaFactoryVoice.sayMa);
            a.mood = 'attentive';
            thaloob.play('explain');
          }
        }
      case MaFactoryPhase.toNext:
        // Rolls on into the gear gate; the iris closes, the next hall opens.
        if (phaseT > 1.6 && !_swapped) {
          if (!_gateCued) {
            _gateCued = true;
            _cue(MaFactoryCue.gate);
          }
          iris = math.min(1, iris + dt / .7);
        }
        if (iris >= 1 && !_swapped) {
          _swapped = true;
          _cue(MaFactoryCue.roomChange);
          stage += 1;
          found = 0;
          cargo.clear();
          items.clear();
          _lastOutlet = -999;
          _spawned = 0;
          speed = 0;
          dist = startDist;
        }
        if (_swapped) {
          iris = math.max(0, iris - dt / .7);
          if (iris <= 0 && voice.idle) {
            _setPhase(MaFactoryPhase.instruct);
            voice.say(_cubes ? MaFactoryVoice.findCubes : MaFactoryVoice.findBananas);
            a.mood = 'attentive';
            thaloob.play('balloonPoint');
          }
        }
      case MaFactoryPhase.sayIt:
        if (pauseT < 0 && voice.spoke(MaFactoryVoice.sayMa) && voice.idle) {
          pauseT = 0;
          thaloob.actor.marks['letter'] = thaloob.worldToStage(Offset(worldWidth / 2, 300));
          thaloob.play('earListen');
        } else if (pauseT >= 0) {
          pauseT += dt;
        }
        if (pauseT >= sayPause) {
          _checkpoint(next: stages.length);
          _setPhase(MaFactoryPhase.finale);
          _cue(MaFactoryCue.celebrate);
          voice.say(MaFactoryVoice.goodbye);
          a.mood = 'attentive';
          thaloob.play('celebrate');
          _goodbye = false;
          _confettiCued = false;
        }
      case MaFactoryPhase.finale:
        _confT -= dt;
        if (_confT <= 0 && phaseT < 3.4) {
          _confT = .16;
          final int o = ((dist + 120 + _rnd.nextDouble() * (worldWidth - 200)) / MaFactoryWorld.outletGap).floor();
          const MaItemKind k = MaItemKind.maCube;
          final MaItem i = MaItem(k, dist + 100 + _rnd.nextDouble() * (worldWidth - 200), o)
            ..state = 'rain'
            ..y = -60
            ..vy = 120
            ..vx = (_rnd.nextDouble() - .5) * 120;
          items.add(i);
        }
        if (phaseT > .4 && phaseT < .5) {
          fx.confetti(Offset(worldWidth / 2, -20), 60);
          if (!_confettiCued) {
            _confettiCued = true;
            _cue(MaFactoryCue.confetti);
          }
        }
        if (!_goodbye && phaseT > 2.4 && !a.busy) {
          _goodbye = true;
          thaloob.play('goodbye');
        }
        if (voice.spoke(MaFactoryVoice.goodbye) && voice.idle && phaseT > 3.5 && !finishing) {
          finishing = true;
          _setPhase(MaFactoryPhase.done);
          events?.event('game_complete', <String, Object?>{'stage': stage});
          _cue(MaFactoryCue.complete);
          Future<void>.delayed(const Duration(milliseconds: 600), () => onComplete?.call());
        }
    }
  }

  /// Simulator verification only: holds and releases like a child would,
  /// pressing on whichever side of the cart the next target is (so it
  /// drives both ways), and misjudging once per stage.
  void _autoDrive() {
    final bool chaseDecoy = wrongCatches <= stage && found >= 1;
    MaItem? next;
    for (final MaItem i in items) {
      if (i.state == 'falling' && (i.kind == target) != chaseDecoy && i.y < rimY - 60) {
        if (next == null || (screenX(i) - cartX).abs() < (screenX(next) - cartX).abs()) {
          next = i;
        }
      }
    }
    // Waits once per stage long enough for the hint.
    if ((_hints <= stage && found == 0) || next == null) {
      if (_touches.containsKey(-7)) {
        debugPrint('[MaFactory] autoplay release');
      }
      release(-7);
      return;
    }
    final double gap = screenX(next) - cartX;
    final int dir = gap < 0 ? -1 : 1;
    final int? had = _touches[-7];
    // Like a child aiming "close enough": the catch window is ±100 px, so it
    // starts pushing only when clearly off (> 60 px), keeps pushing until the
    // braking distance would carry it there, and never reverses for a nudge.
    final double brake = speed * speed / (2 * 1100);
    final bool want = had == dir ? gap.abs() > 25 + brake : gap.abs() > 60 + brake && (speed == 0 || speed.sign == dir);
    if (want && had != dir) {
      debugPrint('[MaFactory] autoplay press ${dir < 0 ? 'LEFT' : 'RIGHT'} (gap ${gap.round()})');
      press(Offset(cartX + dir * 300, 400), -7);
    } else if (!want && had != null) {
      debugPrint('[MaFactory] autoplay release (gap ${gap.round()})');
      release(-7);
    }
  }


  void syncSafeInsets(BuildContext context) => safeInsets = MediaQuery.paddingOf(context);

  @visibleForTesting
  void paintStage(Canvas canvas) {
    _Back(this).render(canvas);
    thaloob.render(canvas);
    _Front(this).render(canvas);
    _Hud(this).render(canvas);
  }
}

// ------------------------------------------------------------ layers

void _paintItem(Canvas canvas, MaItemKind k, Offset c, double rot, {double s = 1}) {
  switch (k) {
    case MaItemKind.maCube:
      MaArt.mCube(canvas, c, s: 70 * s, rot: rot);
    case MaItemKind.raCube:
      MaArt.cube(canvas, c, 'رَ', AppColors.letterRa, AppColors.letterRaDeep, s: 70 * s, rot: rot);
    case MaItemKind.saCube:
      MaArt.cube(canvas, c, 'سَ', AppColors.letterSin, AppColors.letterSinDeep, s: 70 * s, rot: rot);
    case MaItemKind.banana:
      MaArt.banana(canvas, c, s: s, rot: rot);
    case MaItemKind.apple:
      MaArt.apple(canvas, c, s: s, rot: rot);
    case MaItemKind.carrot:
      MaArt.carrot(canvas, c, s: s, rot: rot);
    case MaItemKind.cupcake:
      MaArt.cupcake(canvas, c, s: s, rot: rot);
  }
}

class _Back extends Component {
  _Back(this.g);
  final MaFactoryGame g;

  @override
  void render(Canvas canvas) {
    final Size s = Size(g.worldWidth, g.worldHeight);
    final MaHall h = g.hall;
    MaFactoryWorld.back(canvas, s, h, g.dist, g.t);
    MaFactoryWorld.mid(canvas, s, h, g.dist, g.t);
    MaFactoryWorld.near(canvas, s, h, g.dist, g.t);
    MaFactoryWorld.floorBelt(canvas, s, h, g.dist);
    MaFactoryWorld.ceiling(canvas, s, h, g.dist, g.t, puffs: g._outletPuff);
    // The hall's end walls (the cart stops 300 px from each).
    MaFactoryWorld.endWall(canvas, s, h, g.cartX - 300 - (g.dist - MaFactoryGame.minDist), left: true);
    MaFactoryWorld.endWall(canvas, s, h, g.cartX + 300 + (MaFactoryGame.maxDist - g.dist), left: false);
    // The gear gate at the end of hall 1.
    if (g.phase == MaFactoryPhase.toNext && !g._swapped) {
      final double gx = g.worldWidth + 260 - g.phaseT * 340;
      canvas.drawRect(Rect.fromLTWH(gx - 40, 40, 400, MaFactoryWorld.floor - 40), Paint()..color = h.mid);
      canvas.drawCircle(Offset(gx + 160, 380), 170, Paint()..color = const Color(0xFF1C1A38));
      canvas.drawCircle(Offset(gx + 160, 380), 170, Paint()
        ..color = h.trim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18);
    }
    // Falling items with parachutes (behind Thaloub and the cart).
    for (final MaItem i in g.items) {
      final Offset c = Offset(g.screenX(i), i.y);
      if (i.state == 'falling') {
        MaArt.parachute(canvas, c + const Offset(0, -30), i.rot, color: i.outlet.isEven ? const Color(0xFF52D1C6) : const Color(0xFFFF9CC8));
      }
      if (i.state != 'landed' || i.stateT < .5) {
        final double a = i.state == 'landed' ? 1 - i.stateT / .5 : 1;
        canvas.saveLayer(null, Paint()..color = Color.fromRGBO(255, 255, 255, a));
        _paintItem(canvas, i.kind, c, i.rot);
        canvas.restore();
      }
    }
  }
}

class _Front extends Component {
  _Front(this.g);
  final MaFactoryGame g;

  @override
  void render(Canvas canvas) {
    // Cargo in the cart, then the cart in front of it.
    for (int i = 0; i < g.cargo.length; i++) {
      _paintItem(canvas, g.cargo[i], Offset(g.cartX - 60 + i * 60.0, MaFactoryGame.rimY - 14 - (i.isOdd ? 6 : 0)), (i - 1) * .2, s: .8);
    }
    MaArt.cart(canvas, Offset(g.cartX, MaFactoryGame.rimY), g.dist / 20);
    MaFactoryWorld.lamps(canvas, Size(g.worldWidth, g.worldHeight), g.hall, g.dist, g.t);
    g.fx.render(canvas);
  }
}

class _Hud extends Component {
  _Hud(this.g);
  final MaFactoryGame g;

  @override
  void render(Canvas canvas) {
    final double w = g.worldWidth, h = g.worldHeight;
    // Counter panel hanging from the ceiling: what to catch, and the slots.
    final Offset p = g.panel;
    canvas.drawLine(Offset(p.dx, 34), Offset(p.dx, p.dy - 50), Paint()
      ..color = const Color(0xFF1C1A38)
      ..strokeWidth = 6);
    final RRect box = RRect.fromRectAndRadius(Rect.fromCenter(center: p, width: 330, height: 100), const Radius.circular(22));
    canvas.drawRRect(box.shift(const Offset(0, 6)), Paint()..color = const Color(0x44000000));
    canvas.drawRRect(box, Paint()..color = const Color(0xFF2E2A4F));
    canvas.drawRRect(box, Paint()
      ..color = g.hall.trim
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6);
    _paintItem(canvas, g.target, p + const Offset(110, 0), 0, s: .9);
    for (int i = 0; i < MaFactoryGame.perStage; i++) {
      final Offset c = p + Offset(30 - i * 68.0, 0);
      if (i < g.found) {
        _paintItem(canvas, g.target, c, 0, s: .62);
      } else {
        canvas.drawCircle(c, 24, Paint()
          ..color = const Color(0x66FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
      }
    }
    // "Press and hold" hand.
    if (g._handT > 0 || (g.phase == MaFactoryPhase.play && !g.everPushed)) {
      final double k = (math.sin(g.t * 4) * .5 + .5);
      final Offset hp = Offset(g.cartX + g.hintDir * 330, 470 + k * 16);
      canvas.drawCircle(hp + const Offset(-6, -40), 30 + k * 20, Paint()..color = Color.fromRGBO(255, 255, 255, .5 * (1 - k)));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: hp, width: 40, height: 64), const Radius.circular(18)), Paint()..color = const Color(0xFFFFE0C4));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(hp.dx - 14, hp.dy - 66, 18, 42), const Radius.circular(9)), Paint()..color = const Color(0xFFFFE0C4));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: hp + const Offset(0, 40), width: 44, height: 20), const Radius.circular(6)), Paint()..color = AppColors.letterMim);
    }
    // Say it: the letter مَ (VOCAB-01: no word card), and the listening ring.
    if (g.phase == MaFactoryPhase.sayIt) {
      final double k = MaArt.ease(g.phaseT / .5);
      if (k > .01) {
        MaArt.mCube(canvas, Offset(w / 2, 300), s: 170 * k);
      }
      if (g.pauseT >= 0) {
        final Offset c = Offset(w / 2, 450);
        final double fill = (g.pauseT / MaFactoryGame.sayPause).clamp(0.0, 1.0);
        canvas.drawCircle(c, 56, Paint()..color = const Color(0xFFFFFFFF));
        canvas.drawArc(Rect.fromCircle(center: c, radius: 42), -math.pi / 2, 2 * math.pi * fill, false, Paint()
          ..color = AppColors.letterMim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: c + const Offset(0, -6), width: 18, height: 32), const Radius.circular(9)), Paint()..color = AppColors.letterMimDeep);
      }
    }
    // Gear iris between halls.
    if (g.iris > 0) {
      final double r = math.sqrt(w * w + h * h) * (1 - g.iris);
      final Offset c = Offset(g.cartX, MaFactoryGame.rimY - 40);
      final Path hole = Path.combine(
        PathOperation.difference,
        Path()..addRect(Rect.fromLTWH(0, 0, w, h)),
        Path()..addOval(Rect.fromCircle(center: c, radius: r)),
      );
      canvas.drawPath(hole, Paint()..color = const Color(0xFF1C1A38));
      final Paint tooth = Paint()..color = g.hall.trim;
      for (int i = 0; i < 24; i++) {
        final double a = i * math.pi / 12 + g.t;
        canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * (r + 10), 12, tooth);
      }
    }
    // Home.
    final EdgeInsets inset = g.safeWorld;
    final double r = g.hudBtnRadius;
    final Offset hc = Offset(inset.left + r + 13, inset.top + r + 13);
    g.exitGuard.paint(canvas, hc, r);
    canvas.drawCircle(hc, r, Paint()..color = AppColors.letterMimDeep);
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

/// A validated Step 6 checkpoint.
class _MaResume {
  const _MaResume({required this.next, required this.stage, required this.found, required this.dist, required this.wrongCatches, required this.missed, required this.hints});

  final int next, found, dist, wrongCatches, missed, hints;
  final String stage;

  /// Null unless [c] is a complete, consistent Step 6 checkpoint.
  static _MaResume? parse(GameCheckpoint c) {
    if (c.stateVersion == 1) {
      final GameCheckpoint? up = migrateV1(c);
      return up == null ? null : parse(up);
    }
    final int n = MaFactoryGame.kStages.length;
    if (c.stateVersion != MaFactoryGame.checkpointVersion || c.nextRound < 0 || c.nextRound > n) {
      return null;
    }
    final Map<String, Object?> m = c.state;
    final Object? stage = m['stage'];
    final int? found = CheckpointRead.integer(m, 'found', max: MaFactoryGame.perStage);
    final int? dist = CheckpointRead.integer(m, 'dist', max: MaFactoryGame.maxDist.round());
    final int? wc = CheckpointRead.integer(m, 'wrong_catches', max: 100000);
    final int? missed = CheckpointRead.integer(m, 'missed', max: 100000);
    final int? hints = CheckpointRead.integer(m, 'hints', max: 1000);
    if ((stage != 'play' && stage != 'say') || found == null || dist == null || wc == null || missed == null || hints == null) {
      return null;
    }
    // "play": fewer than three caught; "say": only after the last hall,
    // complete; the finale has nothing in progress.
    final bool ok = c.nextRound == n
        ? stage == 'play' && found == 0
        : (stage == 'play' ? found < MaFactoryGame.perStage : c.nextRound == n - 1 && found == MaFactoryGame.perStage);
    if (!ok) {
      return null;
    }
    return _MaResume(next: c.nextRound, stage: stage! as String, found: found, dist: dist, wrongCatches: wc, missed: missed, hints: hints);
  }

  /// A v1 checkpoint (saved before VOCAB-01) in today's format, or null.
  ///
  /// v1 had two halls: 0 = مَ cubes, 1 = bananas (its "say it" came after
  /// hall 1), 2 = the finale. Hall 0 in progress is unchanged. Being in
  /// hall 1 means the مَ hall was complete: today that is the "say it"
  /// pause that follows it. The finale stays the finale.
  static GameCheckpoint? migrateV1(GameCheckpoint c) {
    if (c.stateVersion != 1 || c.nextRound < 0 || c.nextRound > 2) {
      return null;
    }
    final Map<String, Object?> m = c.state;
    final int? found = CheckpointRead.integer(m, 'found', max: MaFactoryGame.perStage);
    if (found == null || (m['stage'] != 'play' && m['stage'] != 'say')) {
      return null;
    }
    // Only what v1 itself accepted: "play" with fewer than three caught,
    // "say" only after hall 1 with three caught, the finale with nothing.
    final bool v1ok = c.nextRound == 2
        ? m['stage'] == 'play' && found == 0
        : (m['stage'] == 'play' ? found < MaFactoryGame.perStage : c.nextRound == 1 && found == MaFactoryGame.perStage);
    if (!v1ok) {
      return null;
    }
    final int n = MaFactoryGame.kStages.length;
    GameCheckpoint v2(int next, String stage, int f, int done) =>
        GameCheckpoint(stateVersion: MaFactoryGame.checkpointVersion, nextRound: next, roundsCompleted: done, state: <String, Object?>{...m, 'stage': stage, 'found': f});
    if (c.nextRound == 0) {
      // v1 never saved "say" in hall 0; a full hall 0 was saved as next = 1.
      return m['stage'] == 'play' ? v2(0, 'play', found, 0) : null;
    }
    if (c.nextRound == 1) {
      return v2(n - 1, 'say', MaFactoryGame.perStage, n);
    }
    return v2(n, 'play', 0, n);
  }
}

class _FactoryContent {
  const _FactoryContent(this.activity, this.stages);
  final ContentActivity activity;
  final List<(MaItemKind, List<MaItemKind>)> stages;
}

_FactoryContent _bindFactory(ContentPack? pack) {
  final ContentActivity activity = EngineRegistry.open(pack ?? ContentCatalog.fatha, 'ma_factory', engineId: EngineIds.popCatch);
  if (activity.mode != 'decoy_stages') {
    throw ContentPackException('ma_factory is not a decoy-stage activity');
  }
  return _FactoryContent(
    activity,
    <(MaItemKind, List<MaItemKind>)>[
      for (final Map<String, Object?> row in activity.rounds)
        (
          MaItemKind.values.byName(row['target']! as String),
          <MaItemKind>[for (final Object? name in row['decoys']! as List) MaItemKind.values.byName(name! as String)],
        ),
    ],
  );
}

