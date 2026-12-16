import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart' hide Matrix4;
import 'package:material_ui/material_ui.dart' show Matrix4;

import 'thaloob_assets.dart';
import 'thaloob_performances.dart';
import 'thaloob_rig.dart';
import 'thaloob_rig_painter.dart';
import 'thaloob_springs.dart';

/// Flame-hosted Claude SVG puppet (same rig math as Home, world-space).
///
/// [size] is the playable world bounds, not a clip. The runner resizes it to
/// the visible world so the actor is not stuck in a 1280-wide box.
class ThaloobFlameComponent extends PositionComponent {
  ThaloobFlameComponent({
    Size stageSize = const Size(1280, 720),
  }) : super(
          size: Vector2(stageSize.width, stageSize.height),
          anchor: Anchor.topLeft,
          position: Vector2.zero(),
        );

  final ThaloobJoints joints = ThaloobJoints();
  final ThaloobScene scene = ThaloobScene()
    ..heroFit = false
    ..u = 1.5
    ..y = 590
    ..x = 930;

  /// Per-channel spring system (replaces single-blend exponential).
  final ThaloobSpringSystem springs = ThaloobSpringSystem();

  /// Idle life: breathing, blinks, saccades, ear flicks.
  final IdleLife idleLife = IdleLife();

  /// Performance runner for scripted animation sequences.
  final ThaloobPerformanceRunner performer = ThaloobPerformanceRunner();

  /// When true, idle life is applied. Set false during tightly-scripted
  /// sequences where breathing/saccades would interfere.
  bool enableIdleLife = true;

  /// When true, secondary motion (ear/tail reactive) is applied.
  bool enableSecondaryMotion = true;

  Map<String, Matrix4> parts = <String, Matrix4>{};
  bool _ready = false;

  @override
  Future<void> onLoad() async {
    await ensureReady();
  }

  /// Idempotent SVG preload — safe to call from clip hosts / frame tests.
  Future<void> ensureReady() async {
    await ThaloobAssets.preloadAll();
    _ready = true;
    _tick(0);
  }

  void setPose(String pose, {double? facing}) {
    scene.pose = pose;
    final String want = kPoseView[pose] ?? 'front';
    if (want != scene.view) {
      scene.view = want;
    }
    if (facing != null) {
      scene.facing = facing;
    } else if (want == 'front') {
      scene.facing = 1;
    }
  }

  void setWorld({
    double? x,
    double? y,
    double? jy,
    double? u,
    double? asx,
    double? asy,
    double? tuck,
    double? k,
    double? tScale,
    bool? vyUp,
    double? facing,
    double? worldRotDeg,
    bool? visible,
    double? lookX,
  }) {
    if (x != null) {
      scene.x = x;
    }
    if (y != null) {
      scene.y = y;
    }
    if (jy != null) {
      scene.jy = jy;
    }
    if (u != null) {
      scene.u = u;
    }
    if (asx != null) {
      scene.asx = asx;
    }
    if (asy != null) {
      scene.asy = asy;
    }
    if (tuck != null) {
      scene.tuck = tuck;
    }
    if (k != null) {
      scene.k = k;
    }
    if (tScale != null) {
      scene.tScale = tScale;
    }
    if (vyUp != null) {
      scene.vyUp = vyUp;
    }
    if (facing != null) {
      scene.facing = facing;
    }
    if (worldRotDeg != null) {
      scene.worldRotDeg = worldRotDeg;
    }
    if (visible != null) {
      scene.visible = visible;
    }
    if (lookX != null) {
      scene.look = lookX;
    }
  }

  /// Snap joints to the current pose (Letter س seeks / hard cuts).
  void snapPose() {
    if (!_ready) {
      return;
    }
    final ThaloobJoints target = ThaloobJoints();
    applyPose(scene.pose, scene.t, target, scene);
    // Snap springs so there's no blend lag
    springs.snapTo(target);
    springs.integrate(joints, target, 0);
    final String want = kPoseView[scene.pose] ?? scene.view;
    if (want != scene.view) {
      scene.view = want;
      if (want == 'front') {
        scene.facing = scene.facing;
      }
    }
    parts = renderParts(scene.view, joints, scene);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!_ready) {
      return;
    }
    _tick(math.min(0.05, dt));
  }

  /// Start a performance. Cancels any currently running one.
  void startPerformance(ThaloobPerformance perf) {
    performer.start(perf, springs);
    // Set the first pose immediately
    if (perf.steps.isNotEmpty) {
      scene.pose = perf.steps.first.pose;
    }
  }

  /// Stop the current performance.
  void stopPerformance() => performer.stop();

  void _tick(double dt) {
    scene.t += dt * scene.tScale;

    // Advance performance runner if active
    final String? perfPose = performer.advance(dt);
    if (perfPose != null) {
      scene.pose = perfPose;
    }

    // Compute target from current pose
    final ThaloobJoints target = ThaloobJoints();
    applyPose(scene.pose, scene.t, target, scene);

    // Apply idle life (breathing, varied blinks, saccades, ear flicks)
    if (enableIdleLife) {
      idleLife.apply(target, dt, scene.t, springs);
    } else {
      // Still do basic auto-blink even when idle life is off
      final double bt = scene.t % 3.8;
      final double ab = bt < 0.16 ? math.sin(bt / 0.16 * math.pi) : 0;
      target.blink = math.max(target.blink, ab);
    }

    // Per-channel spring integration (replaces single blendK)
    springs.integrate(joints, target, dt);

    // Secondary motion: ears and tail react to head/body movement
    if (enableSecondaryMotion) {
      springs.secondaryMotion(joints, dt);
    }

    // View switching
    final String want = kPoseView[scene.pose] ?? scene.view;
    if (want != scene.view) {
      scene.view = want;
      if (want == 'front') {
        scene.facing = 1;
      }
    }

    parts = renderParts(scene.view, joints, scene);
  }

  @override
  void render(Canvas canvas) {
    if (!_ready || !scene.visible || parts.isEmpty) {
      return;
    }
    // Ground shadow (HTML #gshadow).
    final double sk = math.max(0, 1 - scene.jy / 420);
    final Paint shadow = Paint()
      ..color = Color.fromRGBO(0, 0, 0, 0.2 * sk);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(scene.x, scene.y + 4),
        width: scene.u * 60 * (0.6 + 0.4 * sk),
        height: scene.u * 8.8 * (0.6 + 0.4 * sk),
      ),
      shadow,
    );
    paintThaloobRig(canvas, view: scene.view, parts: parts);
  }
}
