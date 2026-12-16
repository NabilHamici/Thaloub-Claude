import 'package:material_ui/material_ui.dart';

import '../../features/ra_run/ra_run_config.dart';

/// How the 1280×720 design reference maps into the available landscape area.
enum GameStageFit {
  /// Uniform contain-fit (HTML `min(iw/1280, ih/720)`). Letterboxes on phones
  /// wider or taller than 16:9. Used by Step 1 clip.
  contain,

  /// Height-locked expand: keep design height 720 and grow visible world width
  /// when the display is wider than 16:9. Narrower-than-16:9 still contain-fits
  /// so gameplay is never cropped. Used by Thaloub Run.
  expandWidth,
}

/// Flutter-side stage host for Flame games at the 1280×720 design reference.
///
/// [GameStageFit.contain] mirrors HTML
/// `scale(min(innerWidth/1280, innerHeight/720))`.
///
/// [GameStageFit.expandWidth] keeps vertical design scale and reveals extra
/// horizontal world on wide phones (no stretch, no cover-crop).
class GameDesignStage extends StatelessWidget {
  const GameDesignStage({
    super.key,
    required this.child,
    this.letterboxColor = const Color(0xFF150C33),
    this.fit = GameStageFit.contain,
  });

  static Size get designSize => RaRunConfig.stage;

  final Widget child;
  final Color letterboxColor;
  final GameStageFit fit;

  /// Design-space canvas for [GameStageFit.expandWidth].
  ///
  /// Wide (≥16:9): `Size(screenW × 720/screenH, 720)`.
  /// Narrow (<16:9): fixed 1280×720 (host contain-fits with letterbars).
  static Size expandingCanvasFor(Size screen) {
    final Size design = designSize;
    if (screen.width <= 0 ||
        screen.height <= 0 ||
        !screen.width.isFinite ||
        !screen.height.isFinite) {
      return design;
    }
    final double screenAspect = screen.width / screen.height;
    final double designAspect = design.width / design.height;
    if (screenAspect + 1e-6 >= designAspect) {
      return Size(screen.width * design.height / screen.height, design.height);
    }
    return design;
  }

  @override
  Widget build(BuildContext context) {
    final Size design = designSize;
    return ColoredBox(
      color: letterboxColor,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Size available = Size(
            constraints.maxWidth,
            constraints.maxHeight,
          );
          if (fit == GameStageFit.contain) {
            return SizedBox(
              width: available.width,
              height: available.height,
              child: FittedBox(
                fit: BoxFit.contain,
                alignment: Alignment.center,
                child: SizedBox(
                  width: design.width,
                  height: design.height,
                  child: child,
                ),
              ),
            );
          }

          final Size canvas = expandingCanvasFor(available);
          final bool aspectsMatch = available.height > 0 &&
              (canvas.width / canvas.height -
                          available.width / available.height)
                      .abs() <
                  0.002;
          return SizedBox(
            width: available.width,
            height: available.height,
            child: FittedBox(
              fit: aspectsMatch ? BoxFit.fill : BoxFit.contain,
              alignment: Alignment.center,
              child: SizedBox(
                width: canvas.width,
                height: canvas.height,
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }
}
