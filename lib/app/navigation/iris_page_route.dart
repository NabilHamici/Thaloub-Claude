import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_manager.dart';
import '../../design_system/tokens/nabil_colors.dart';
import '../../design_system/tokens/nabil_motion.dart';
import '../../design_system/tokens/nabil_typography.dart';

/// Coordinates iris navigation — busy lock prevents double pushes.
class IrisController {
  IrisController();

  bool _busy = false;
  bool get busy => _busy;

  Future<T?> push<T extends Object?>(
    BuildContext context, {
    required WidgetBuilder builder,
    required Offset originGlobal,
    String? label,
    bool reduceMotion = false,
  }) async {
    if (_busy) {
      return null;
    }
    _busy = true;
    AudioManager.instance.play(UiSfx.uiGo);
    AudioManager.instance.play(UiSfx.uiPop);
    Future<void>.delayed(NabilMotion.irisBusyLock, () {
      _busy = false;
    });
    return Navigator.of(context).push<T>(
      IrisPageRoute<T>(
        builder: builder,
        originGlobal: originGlobal,
        label: label,
        reduceMotion: reduceMotion,
      ),
    );
  }
}

/// Iris expand → hold (swap) → shrink reveal. Total 1.5s, cubic-bezier(.6,0,.3,1).
class IrisPageRoute<T> extends PageRouteBuilder<T> {
  IrisPageRoute({
    required WidgetBuilder builder,
    required this.originGlobal,
    this.label,
    this.reduceMotion = false,
  }) : super(
          transitionDuration: reduceMotion
              ? NabilMotion.reducedCrossFade
              : NabilMotion.iris,
          reverseTransitionDuration: reduceMotion
              ? NabilMotion.reducedCrossFade
              : NabilMotion.iris,
          pageBuilder: (
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
          ) =>
              builder(context),
          opaque: false,
          barrierDismissible: false,
        );

  final Offset originGlobal;
  final String? label;
  final bool reduceMotion;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduceMotion) {
      return FadeTransition(opacity: animation, child: child);
    }

    final CurvedAnimation curved = CurvedAnimation(
      parent: animation,
      curve: NabilMotion.irisCurve,
    );

    return AnimatedBuilder(
      animation: curved,
      builder: (BuildContext context, Widget? _) {
        final Size size = MediaQuery.sizeOf(context);
        final RenderBox? box = context.findRenderObject() as RenderBox?;
        Offset localOrigin = Offset(size.width / 2, size.height / 2);
        if (box != null && box.hasSize) {
          localOrigin = box.globalToLocal(originGlobal);
        }
        final double t = curved.value;
        // 0–40% expand, 40–70% hold full, 70–100% shrink to centre.
        double radius;
        Offset centre;
        if (t <= 0.4) {
          final double u = t / 0.4;
          radius = u * _coverRadius(size, localOrigin);
          centre = localOrigin;
        } else if (t <= 0.7) {
          radius = _coverRadius(size, localOrigin);
          centre = localOrigin;
        } else {
          final double u = (t - 0.7) / 0.3;
          final Offset mid = Offset(size.width / 2, size.height / 2);
          centre = Offset.lerp(localOrigin, mid, u)!;
          radius = (1 - u) * _coverRadius(size, centre);
        }

        // Label fade: in at 45%, out 65–75%.
        double labelOpacity = 0;
        if (t >= 0.45 && t <= 0.65) {
          labelOpacity = 1;
        } else if (t > 0.35 && t < 0.45) {
          labelOpacity = (t - 0.35) / 0.1;
        } else if (t > 0.65 && t < 0.75) {
          labelOpacity = 1 - (t - 0.65) / 0.1;
        }

        // Underneath: show new page only after hold starts (~40%).
        final Widget page = Opacity(
          opacity: t >= 0.4 ? 1 : 0,
          child: child,
        );

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            page,
            IgnorePointer(
              child: CustomPaint(
                painter: _IrisPainter(
                  centre: centre,
                  radius: radius,
                  color: NabilColors.iris,
                ),
                child: Center(
                  child: Opacity(
                    opacity: labelOpacity.clamp(0.0, 1.0),
                    child: label == null
                        ? const SizedBox.shrink()
                        : Text(label!, style: NabilTypography.irisLabel),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static double _coverRadius(Size size, Offset origin) {
    final double dx = math.max(origin.dx, size.width - origin.dx);
    final double dy = math.max(origin.dy, size.height - origin.dy);
    return math.sqrt(dx * dx + dy * dy) * 1.05;
  }
}

class _IrisPainter extends CustomPainter {
  _IrisPainter({
    required this.centre,
    required this.radius,
    required this.color,
  });

  final Offset centre;
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Path screen = Path()..addRect(Offset.zero & size);
    final Path hole = Path()
      ..addOval(Rect.fromCircle(center: centre, radius: math.max(0, radius)));
    // Fill iris circle (covering), not a hole — HTML uses clip-path circle of solid colour.
    canvas.drawPath(hole, Paint()..color = color);
    // When shrinking we still draw the circle; page is already visible underneath
    // outside the circle — clip the overlay to the circle only (already done).
    // Silence unused for analyzer when radius is 0:
    screen;
  }

  @override
  bool shouldRepaint(covariant _IrisPainter oldDelegate) {
    return oldDelegate.centre != centre ||
        oldDelegate.radius != radius ||
        oldDelegate.color != color;
  }
}
