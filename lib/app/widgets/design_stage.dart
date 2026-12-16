import 'package:material_ui/material_ui.dart';

/// 1280×720 artboard, scaled to the window.
///
/// The canvas grows on the long side so the page meets every edge. A wider
/// phone gets a wider stage; a taller one gets a taller stage. Art is never
/// stretched, and there is no letterbox band.
class DesignStage extends StatelessWidget {
  const DesignStage({super.key, required this.child});

  static const Size designSize = Size(1280, 720);

  final Widget child;

  /// Design-space size that covers [screen] at a uniform scale.
  static Size canvasFor(Size screen) {
    if (screen.width <= 0 ||
        screen.height <= 0 ||
        !screen.width.isFinite ||
        !screen.height.isFinite) {
      return designSize;
    }
    final double sx = screen.width / designSize.width;
    final double sy = screen.height / designSize.height;
    if (sx >= sy) {
      return Size(screen.width / sy, designSize.height);
    }
    return Size(designSize.width, screen.height / sx);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double maxW = constraints.maxWidth;
        final double maxH = constraints.maxHeight;
        final Size canvas = canvasFor(Size(maxW, maxH));
        return SizedBox(
          width: maxW,
          height: maxH,
          child: FittedBox(
            fit: BoxFit.fill,
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: canvas.width,
              height: canvas.height,
              child: child,
            ),
          ),
        );
      },
    );
  }
}
