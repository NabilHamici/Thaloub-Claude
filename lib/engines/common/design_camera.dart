import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';

import '../../features/ra_run/ra_run_config.dart';

/// Shared 1280×720 design-camera setup for Osratouna Flame games.
///
/// Matches the HTML stage: fixed design resolution, top-left origin, uniform
/// contain-fit via [FixedResolutionViewport]. Used by the Step 1 clip, which
/// stays a fixed 16:9 composition.
void applyDesignCamera(FlameGame game) {
  final Vector2 resolution = Vector2(
    RaRunConfig.stage.width,
    RaRunConfig.stage.height,
  );
  game.camera.viewport = FixedResolutionViewport(resolution: resolution);
  game.camera.viewfinder.anchor = Anchor.topLeft;
  game.camera.viewfinder.position = Vector2.zero();
  game.camera.viewfinder.zoom = 1;
}

/// Zoom that maps the runner onto [canvas] with uniform scale only.
///
/// Wide (aspect ≥ 16:9): **fit height** — `zoom = canvasH / 720`, so
/// `worldWidth = canvasW / zoom` grows past 1280.
///
/// Narrow (aspect < 16:9): **fit width** — `zoom = canvasW / 1280`, so the
/// visible world grows past 720 tall. Backgrounds must paint the extra
/// vertical band (never letterbox, never crop gameplay).
double runnerZoomFor(Size canvas) {
  const double designW = 1280;
  const double designH = 720;
  if (canvas.width <= 1 ||
      canvas.height <= 1 ||
      !canvas.width.isFinite ||
      !canvas.height.isFinite) {
    return 1;
  }
  final double aspect = canvas.width / canvas.height;
  if (aspect + 1e-6 >= designW / designH) {
    return canvas.height / designH;
  }
  return canvas.width / designW;
}

/// Visible world size for [canvas] under [runnerZoomFor].
Size runnerWorldSize(Size canvas) {
  final double zoom = runnerZoomFor(canvas);
  if (zoom <= 0) {
    return RaRunConfig.stage;
  }
  return Size(canvas.width / zoom, canvas.height / zoom);
}

/// Runner camera: the viewport is the entire **logical** canvas.
///
/// Scale is applied **once**, via [Viewfinder.zoom] only:
/// `zoom = canvasH / 720` (wide) or `canvasW / 1280` (tall).
/// Do **not** also `canvas.scale`, use [FixedResolutionViewport], or wrap the
/// game in a [FittedBox] — that doubles the scale.
///
/// Gameplay components **must** live under `game.world` so the viewfinder
/// transform applies. Root-level `game.add(...)` draws in screen pixels at 1:1
/// and is the usual cause of a ~2× zoomed-in runner.
///
/// [canvasSize] must be Flame's logical `onGameResize` size — never physical
/// pixels (`× devicePixelRatio`) and never a size already divided by zoom.
void applyRunnerCamera(FlameGame game, Vector2 canvasSize) {
  final Viewfinder view = game.camera.viewfinder;
  if (!game.hasLayout) {
    // Unit tests calling onLoad without a GameWidget — FixedResolution so
    // Flame never reads canvasSize. Zoom stays 1 (design units = viewport).
    game.camera.viewport = FixedResolutionViewport(
      resolution: Vector2(
        RaRunConfig.stage.width,
        RaRunConfig.stage.height,
      ),
    );
    view.anchor = Anchor.topLeft;
    view.position = Vector2.zero();
    view.zoom = 1;
    return;
  }
  if (game.camera.viewport is! MaxViewport) {
    game.camera.viewport = MaxViewport();
  }
  // MaxViewport sizes itself from the game canvas in onGameResize — do not
  // assign viewport.size here (avoids a size/zoom feedback loop).
  view.anchor = Anchor.topLeft;
  final Size canvas = Size(canvasSize.x, canvasSize.y);
  final double zoom = runnerZoomFor(canvas);
  view.zoom = zoom;
  final double worldH =
      zoom > 0 ? canvasSize.y / zoom : RaRunConfig.stage.height;
  final double designH = RaRunConfig.stage.height;
  // Tall (narrow aspect): center the 720 playfield vertically; extra bands
  // above/below are filled by background paint, not scaffold letterbars.
  final double dy = worldH > designH + 0.5 ? -(worldH - designH) / 2 : 0;
  view.position = Vector2(0, dy);
}

/// Legacy contain zoom (min of both axes). Kept for callers that still need it.
double containZoomFor(Size canvas) {
  const double designW = 1280;
  const double designH = 720;
  if (canvas.width <= 1 || canvas.height <= 1) {
    return 1;
  }
  return math.min(canvas.width / designW, canvas.height / designH);
}
