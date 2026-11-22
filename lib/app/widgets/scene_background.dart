import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Layered forest world (HTML preview look). One controller; paint-only motion.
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
    _ctrl = AnimationController(vsync: this, duration: AppMotion.ambient);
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
        const DecoratedBox(decoration: BoxDecoration(gradient: AppColors.skyGradient)),
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (BuildContext context, Widget? child) {
              return CustomPaint(
                painter: _ScenePainter(
                  t: widget.reduceMotion ? 0 : _ctrl.value,
                  reduceMotion: widget.reduceMotion,
                ),
                size: Size.infinite,
              );
            },
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter({required this.t, required this.reduceMotion});

  final double t;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double breath = reduceMotion ? 0 : math.sin(t * math.pi * 2) * 0.5 + 0.5;

    // Soft sun glow (breathes)
    final double sunR = math.min(w, h) * (0.28 + breath * 0.03);
    final Offset sun = Offset(w * 0.82, h * 0.18);
    final Paint sunPaint = Paint()
      ..shader = ui.Gradient.radial(
        sun,
        sunR,
        <Color>[
          AppColors.sunGlow.withValues(alpha: 0.9),
          AppColors.sunGlow.withValues(alpha: 0),
        ],
      );
    canvas.drawCircle(sun, sunR, sunPaint);
    canvas.drawCircle(
      sun,
      sunR * 0.18,
      Paint()..color = AppColors.sunCore.withValues(alpha: 0.85),
    );

    // Drifting clouds (transform via offset only)
    _cloud(canvas, Offset(w * (0.12 + t) % (w + 200) - 100, h * 0.16), 1);
    _cloud(canvas, Offset(w * ((0.45 + t * 0.7) % 1.2) - 40, h * 0.1), 0.85);
    _cloud(canvas, Offset(w * ((0.72 + t * 1.1) % 1.3) - 60, h * 0.22), 0.9);

    // Far hills (slight parallax)
    final double farShift = reduceMotion ? 0 : math.sin(t * math.pi * 2) * 6;
    _hill(
      canvas,
      size,
      y: h * 0.58,
      amp: h * 0.08,
      shift: farShift,
      top: AppColors.hillFarTop,
      bottom: AppColors.hillFarBottom,
    );

    // Trees on far ridge (sway)
    final double sway = reduceMotion ? 0 : math.sin(t * math.pi * 2) * 0.04;
    _tree(canvas, Offset(w * 0.12, h * 0.52), sway);
    _tree(canvas, Offset(w * 0.88, h * 0.5), -sway * 0.8);

    // Mid hills
    _hill(
      canvas,
      size,
      y: h * 0.68,
      amp: h * 0.07,
      shift: farShift * 0.5,
      top: AppColors.hillMidTop,
      bottom: AppColors.hillMidBottom,
    );

    // Windmill (slow spin)
    _windmill(
      canvas,
      Offset(w * 0.72, h * 0.52),
      h * 0.14,
      reduceMotion ? 0 : t * math.pi * 2,
    );

    // Near hills
    _hill(
      canvas,
      size,
      y: h * 0.82,
      amp: h * 0.05,
      shift: 0,
      top: AppColors.hillNearTop,
      bottom: AppColors.hillNearBottom,
    );

    // Grass tufts / flowers (sway)
    _flowers(canvas, size, sway);

    // Butterflies + sparkles
    if (!reduceMotion) {
      _butterfly(canvas, Offset(w * 0.3 + math.sin(t * math.pi * 4) * 40, h * 0.4 + math.cos(t * math.pi * 3) * 18), t);
      _butterfly(canvas, Offset(w * 0.55 + math.cos(t * math.pi * 3) * 50, h * 0.35 + math.sin(t * math.pi * 5) * 20), t + 0.3);
      _sparkle(canvas, Offset(w * 0.2, h * 0.28), breath);
      _sparkle(canvas, Offset(w * 0.48, h * 0.18), 1 - breath);
      _sparkle(canvas, Offset(w * 0.9, h * 0.32), breath * 0.8);
    }
  }

  void _cloud(Canvas canvas, Offset o, double opacity) {
    final Paint p = Paint()..color = AppColors.cloud.withValues(alpha: 0.95 * opacity);
    canvas.drawOval(Rect.fromCenter(center: o, width: 120, height: 44), p);
    canvas.drawOval(Rect.fromCenter(center: o.translate(-40, 12), width: 90, height: 36), p);
    canvas.drawOval(Rect.fromCenter(center: o.translate(42, 14), width: 100, height: 34), p);
  }

  void _hill(
    Canvas canvas,
    Size size, {
    required double y,
    required double amp,
    required double shift,
    required Color top,
    required Color bottom,
  }) {
    final Path path = Path()..moveTo(0, size.height);
    path.lineTo(0, y);
    path.cubicTo(
      size.width * 0.25 + shift,
      y - amp,
      size.width * 0.55 - shift,
      y + amp * 0.4,
      size.width,
      y - amp * 0.2,
    );
    path.lineTo(size.width, size.height);
    path.close();
    final Paint paint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, y - amp),
        Offset(0, size.height),
        <Color>[top, bottom],
      );
    canvas.drawPath(path, paint);
  }

  void _tree(Canvas canvas, Offset base, double sway) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(sway);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-5, -8, 10, 36),
        const Radius.circular(4),
      ),
      Paint()..color = AppColors.treeTrunk,
    );
    canvas.drawCircle(const Offset(0, -18), 26, Paint()..color = AppColors.treeCanopy);
    canvas.drawCircle(const Offset(-16, -6), 16, Paint()..color = AppColors.treeCanopyLite);
    canvas.drawCircle(const Offset(16, -4), 16, Paint()..color = AppColors.treeCanopyLite);
    canvas.restore();
  }

  void _windmill(Canvas canvas, Offset base, double height, double angle) {
    final Paint wood = Paint()..color = AppColors.windmillWood;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: base.translate(0, height * 0.35), width: 14, height: height),
        const Radius.circular(4),
      ),
      wood,
    );
    canvas.save();
    canvas.translate(base.dx, base.dy - height * 0.15);
    canvas.rotate(angle * 0.25);
    final Paint sail = Paint()..color = AppColors.windmillSail.withValues(alpha: 0.92);
    for (int i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-6, -height * 0.45, 12, height * 0.45),
          const Radius.circular(3),
        ),
        sail,
      );
      canvas.rotate(math.pi / 2);
    }
    canvas.drawCircle(Offset.zero, 7, wood);
    canvas.restore();
  }

  void _flowers(Canvas canvas, Size size, double sway) {
    final List<Offset> spots = <Offset>[
      Offset(size.width * 0.08, size.height * 0.9),
      Offset(size.width * 0.42, size.height * 0.93),
      Offset(size.width * 0.68, size.height * 0.91),
      Offset(size.width * 0.92, size.height * 0.9),
    ];
    for (int i = 0; i < spots.length; i++) {
      final Offset o = spots[i];
      canvas.save();
      canvas.translate(o.dx, o.dy);
      canvas.rotate(sway * (i.isEven ? 1 : -1));
      canvas.drawCircle(const Offset(0, -10), 5, Paint()..color = AppColors.hillNearBottom);
      final Color petal = i.isEven ? AppColors.flowerYellow : AppColors.flowerPink;
      canvas.drawCircle(const Offset(0, -18), 6, Paint()..color = petal);
      canvas.drawCircle(const Offset(0, -18), 2.5, Paint()..color = AppColors.white);
      canvas.restore();
    }
  }

  void _butterfly(Canvas canvas, Offset o, double t) {
    canvas.save();
    canvas.translate(o.dx, o.dy);
    canvas.rotate(math.sin(t * math.pi * 2) * 0.2);
    final double flap = 0.6 + math.sin(t * math.pi * 8) * 0.25;
    final Paint wing = Paint()..color = AppColors.butterfly.withValues(alpha: 0.85);
    canvas.drawOval(Rect.fromCenter(center: Offset(-7 * flap, 0), width: 14, height: 10), wing);
    canvas.drawOval(Rect.fromCenter(center: Offset(7 * flap, 0), width: 14, height: 10), wing);
    canvas.drawCircle(Offset.zero, 2, Paint()..color = AppColors.ink);
    canvas.restore();
  }

  void _sparkle(Canvas canvas, Offset o, double a) {
    canvas.drawCircle(
      o,
      3 + a * 2,
      Paint()..color = AppColors.sparkle.withValues(alpha: 0.35 + a * 0.45),
    );
  }

  @override
  bool shouldRepaint(covariant _ScenePainter oldDelegate) {
    return oldDelegate.t != t || oldDelegate.reduceMotion != reduceMotion;
  }
}
