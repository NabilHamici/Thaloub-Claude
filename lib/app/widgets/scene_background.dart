import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Premium aurora stage (HTML `#stage` + hills + stars + fireflies).
///
/// One driving [AnimationController]; layered [RepaintBoundary]s; no per-frame layout.
class SceneBackground extends StatefulWidget {
  const SceneBackground({
    super.key,
    this.reduceMotion = false,
    this.child,
  });

  final bool reduceMotion;
  final Widget? child;

  @override
  State<SceneBackground> createState() => _SceneBackgroundState();
}

class _SceneBackgroundState extends State<SceneBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: AppMotion.ambient,
    );
    if (!widget.reduceMotion) {
      _ctrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant SceneBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _ctrl
        ..stop()
        ..value = 0;
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        const DecoratedBox(
          decoration: BoxDecoration(gradient: AppColors.homeSkyGradient),
        ),
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (BuildContext context, Widget? child) {
              return CustomPaint(
                painter: _AuroraPainter(
                  t: widget.reduceMotion ? 0 : _ctrl.value,
                  reduceMotion: widget.reduceMotion,
                ),
                size: Size.infinite,
              );
            },
          ),
        ),
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (BuildContext context, Widget? child) {
              return CustomPaint(
                painter: _SkyFxPainter(
                  t: widget.reduceMotion ? 0 : _ctrl.value,
                  reduceMotion: widget.reduceMotion,
                ),
                size: Size.infinite,
              );
            },
          ),
        ),
        const RepaintBoundary(
          child: CustomPaint(
            painter: _HillsPainter(),
            size: Size.infinite,
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({required this.t, required this.reduceMotion});

  final double t;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Centre violet bloom
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.42),
        width: w * 0.7,
        height: h * 0.78,
      ),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(w * 0.5, h * 0.42),
          w * 0.45,
          <Color>[
            AppColors.stageGlow.withValues(alpha: 0.85),
            AppColors.stageGlow.withValues(alpha: 0),
          ],
        ),
    );

    // Corner auroras
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.92, h * 0.06),
        width: w * 0.48,
        height: h * 0.58,
      ),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(w * 0.92, h * 0.06),
          w * 0.3,
          <Color>[
            AppColors.auroraCorner.withValues(alpha: 0.55),
            AppColors.auroraCorner.withValues(alpha: 0),
          ],
        ),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.04, h * 0.96),
        width: w * 0.55,
        height: h * 0.66,
      ),
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(w * 0.04, h * 0.96),
          w * 0.35,
          <Color>[
            AppColors.auroraCornerTeal.withValues(alpha: 0.55),
            AppColors.auroraCornerTeal.withValues(alpha: 0),
          ],
        ),
    );

    if (reduceMotion) {
      _blob(canvas, Offset(w * 0.05, h * 0.2), 260, 150, AppColors.auroraPurple, 0.45);
      _blob(canvas, Offset(w * 0.85, h * 0.45), 240, 140, AppColors.auroraTeal, 0.4);
      _blob(canvas, Offset(w * 0.45, h * 0.02), 210, 120, AppColors.auroraPink, 0.25);
      return;
    }

    final double drift = math.sin(t * math.pi * 2) * 0.5 + 0.5;
    _blob(
      canvas,
      Offset(w * (-0.06 + drift * 0.05), h * (0.05 + drift * 0.04)),
      260 * (1 + drift * 0.12),
      150 * (1 + drift * 0.12),
      AppColors.auroraPurple,
      0.45,
    );
    _blob(
      canvas,
      Offset(w * (0.88 - drift * 0.04), h * (0.36 + drift * 0.03)),
      240 * (1 + (1 - drift) * 0.1),
      140,
      AppColors.auroraTeal,
      0.4,
    );
    _blob(
      canvas,
      Offset(w * (0.33 + drift * 0.04), h * (-0.08 + drift * 0.02)),
      210,
      120,
      AppColors.auroraPink,
      0.28,
    );
  }

  void _blob(
    Canvas canvas,
    Offset c,
    double w,
    double h,
    Color color,
    double opacity,
  ) {
    canvas.drawOval(
      Rect.fromCenter(center: c, width: w, height: h),
      Paint()
        ..color = color.withValues(alpha: opacity)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 48),
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) {
    return oldDelegate.t != t || oldDelegate.reduceMotion != reduceMotion;
  }
}

class _SkyFxPainter extends CustomPainter {
  _SkyFxPainter({required this.t, required this.reduceMotion});

  final double t;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final math.Random rng = math.Random(11);

    for (int i = 0; i < 46; i++) {
      final double x = rng.nextDouble() * w;
      final double y = rng.nextDouble() * h * 0.46;
      double opacity = 0.4 + rng.nextDouble() * 0.6;
      double r = 1.2 + rng.nextDouble() * 1.2;
      if (!reduceMotion) {
        final double tw = 0.5 + 0.5 * math.sin(t * math.pi * 2 * 3 + i);
        opacity *= 0.15 + 0.85 * tw;
        r *= 0.5 + 0.5 * tw;
      }
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()..color = AppColors.white.withValues(alpha: opacity),
      );
    }

    if (reduceMotion) {
      return;
    }
    for (int i = 0; i < 9; i++) {
      final double baseX = 60 + (i * 137) % (w - 120);
      final double baseY = h * 0.46 + (i % 5) * (h * 0.06);
      final double phase = t * math.pi * 2 + i * 0.7;
      final double px = baseX + math.sin(phase) * 50;
      final double py = baseY + math.cos(phase * 0.8) * -40;
      final double a = 0.2 + 0.8 * (0.5 + 0.5 * math.sin(phase * 1.4));
      canvas.drawCircle(
        Offset(px, py),
        3.5,
        Paint()
          ..color = AppColors.firefly.withValues(alpha: a)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SkyFxPainter oldDelegate) {
    return oldDelegate.t != t || oldDelegate.reduceMotion != reduceMotion;
  }
}

class _HillsPainter extends CustomPainter {
  const _HillsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double base = h - (h * 330 / 720);

    // Far hill
    final Path far = Path()
      ..moveTo(0, h)
      ..lineTo(0, base + h * 0.08)
      ..cubicTo(w * 0.16, base - h * 0.04, w * 0.3, base, w * 0.44, base + h * 0.04)
      ..cubicTo(w * 0.62, base + h * 0.08, w * 0.75, base - h * 0.02, w, base + h * 0.02)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      far,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, base - 40),
          Offset(0, h),
          const <Color>[AppColors.hillFarTop, AppColors.hillFarBottom],
        ),
    );
    _rim(canvas, far, w, base, 2.5, 0.7);

    // Near hill
    final Path near = Path()
      ..moveTo(0, h)
      ..lineTo(0, base + h * 0.18)
      ..cubicTo(
        w * 0.19,
        base + h * 0.08,
        w * 0.41,
        base + h * 0.18,
        w * 0.59,
        base + h * 0.16,
      )
      ..cubicTo(
        w * 0.78,
        base + h * 0.14,
        w * 0.88,
        base + h * 0.1,
        w,
        base + h * 0.14,
      )
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      near,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, base + 40),
          Offset(0, h),
          <Color>[
            AppColors.hillNearTop.withValues(alpha: 0.9),
            AppColors.hillNearBottom,
          ],
        ),
    );
    _rim(canvas, near, w, base + h * 0.12, 2, 0.5);

    // Tiny silhouettes
    final Paint sil = Paint()..color = AppColors.hillSilhouette;
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.075, base + h * 0.04)
        ..lineTo(w * 0.058, base + h * 0.14)
        ..lineTo(w * 0.092, base + h * 0.14)
        ..close(),
      sil,
    );
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.93, base + h * 0.02)
        ..lineTo(w * 0.913, base + h * 0.12)
        ..lineTo(w * 0.947, base + h * 0.12)
        ..close(),
      sil,
    );
  }

  void _rim(
    Canvas canvas,
    Path filled,
    double w,
    double y,
    double width,
    double opacity,
  ) {
    // Stroke only the top edge by extracting a simplified top path is hard;
    // approximate with a horizontal-ish stroke along the crest.
    final Path crest = Path();
    // Re-use bounds: paint a thin arc line using the same cubic anchors roughly.
    crest.moveTo(0, y);
    crest.cubicTo(w * 0.25, y - 40, w * 0.55, y + 20, w, y - 10);
    canvas.drawPath(
      crest,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(w, 0),
          const <Color>[
            AppColors.rimStart,
            AppColors.rimMid,
            AppColors.rimEnd,
          ],
          const <double>[0, 0.5, 1],
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = AppColors.rimMid.withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
