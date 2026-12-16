import 'dart:ui';

import 'package:flame/components.dart';

import 'fox_actor.dart';
import 'fox_foley.dart';
import 'fox_fx.dart';

export 'fox_actor.dart';
export 'fox_foley.dart';

/// Flame host for the ported studio actor (full face rig, bending body,
/// stepped springs, performances).
///
/// The actor works in studio space (U = 3.1, the scale the performances,
/// gait speeds and effects were authored at). This component maps that to
/// world space with one uniform scale `k = worldU / 3.1`, so world (x, y)
/// = actor (x, y) * k.
///
/// The owning game calls [advance] from its own update, so the scene
/// director and the character always step together (and tests that drive
/// the game without mounting it still drive the character).
class ThaloubActorComponent extends PositionComponent {
  ThaloubActorComponent({this.worldU = 1.85, double groundY = 590})
      : actor = FoxActor(homeX: 0, ground: groundY / (worldU / kStudioU), U: kStudioU),
        super(anchor: Anchor.topLeft, position: Vector2.zero()) {
    actor.fx = fx;
  }

  static const double kStudioU = 3.1;

  final double worldU;
  final FoxActor actor;
  final FoxFx fx = FoxFx(size: 1.7);

  /// Character sound effects, when the game turns them on ([enableFoley]).
  ThaloubFoley? foley;

  /// Gives Thaloub his own sound effects (jumps, landings, trips, dizzy
  /// stars, sparkles …), synced to the actor. [steps]: footsteps too (only
  /// where the game has none of its own). Speech always wins.
  ThaloubFoley enableFoley({bool steps = false}) => foley ??= ThaloubFoley(actor, fx, steps: steps);

  /// When false nothing is painted (the actor still steps).
  bool visible = true;

  /// Extra scale about his feet (depth in a scene drawn in perspective:
  /// smaller further away). 1 = unchanged, the default for every scene.
  double zoom = 1;

  /// Ground shadow. Off while he stands on something that is not the floor
  /// (e.g. the top of a letter), where a floor shadow would float.
  bool shadow = true;

  double get k => worldU / kStudioU;

  /// Side-scrollers: Thaloub is drawn at this fixed world x while his own
  /// x keeps advancing with the gait (the world scrolls under him). Stage
  /// points then map with [stageToWorld] / [worldToStage].
  double? anchorX;

  double get worldX => anchorX ?? actor.x * k;

  Offset stageToWorld(Offset p) => anchorX == null
      ? p * k
      : Offset(anchorX! + (p.dx - actor.x) * k, p.dy * k);

  Offset worldToStage(Offset w) => anchorX == null
      ? w / k
      : Offset(actor.x + (w.dx - anchorX!) / k, w.dy / k);
  double get worldGround => actor.ground * k;

  /// World-space height of the jump / hop, for tests and layout checks.
  double get worldAir => actor.air * actor.U * k;

  String get performance => actor.name;

  /// Puts Thaloub on a world x (and makes it his home mark), standing still.
  void place(double worldX, {double? facingDir, String view = 'front'}) {
    actor
      ..x = worldX / k
      ..homeX = worldX / k
      ..airborne = false
      ..air = 0
      ..vy = 0
      ..spin = 0
      ..view = view
      ..dir = view == 'front' ? 1 : (facingDir ?? 1);
    actor.loco
      ..v = 0
      ..vT = 0
      ..acc = 0
      ..goal = null
      ..on = false
      ..w = 0
      ..release();
  }

  /// Home mark in world x (where scripted walks end).
  set homeWorldX(double x) => actor.homeX = x / k;

  /// Scene marks (e.g. the letter) in world coordinates.
  void mark(String name, Offset world) => actor.marks[name] = world / k;

  void play(String perf, [Object? arg]) => actor.play(perf, arg);

  set speaking(bool on) => actor.speaking = on;

  void advance(double dt) {
    actor.update(dt);
    fx.update(dt);
    foley?.update(dt);
  }

  /// Steps the actor to [seconds] in fixed frames (frame grabs / seeks).
  void settle(double seconds) {
    final bool wasMuted = foley?.muted ?? false;
    foley?.muted = true;
    double left = seconds;
    while (left > 1e-6) {
      final double s = left < 1 / 60 ? left : 1 / 60;
      advance(s);
      left -= s;
    }
    foley?.muted = wasMuted;
  }

  @override
  void onRemove() {
    foley?.dispose();
    foley = null;
    super.onRemove();
  }

  @override
  void render(Canvas canvas) {
    if (!visible) {
      return;
    }
    canvas.save();
    if (anchorX != null) {
      canvas.translate(anchorX! - actor.x * k, 0);
    }
    if (zoom != 1) {
      final double fx = actor.x * k, fy = actor.ground * k;
      canvas.translate(fx, fy);
      canvas.scale(zoom);
      canvas.translate(-fx, -fy);
    }
    canvas.scale(k);
    if (shadow) {
      actor.paintShadow(canvas);
    }
    actor.paint(canvas);
    fx.render(canvas);
    canvas.restore();
  }
}
