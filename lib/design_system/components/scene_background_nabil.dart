import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../tokens/nabil_colors.dart';
import '../tokens/nabil_motion.dart';
import '../tokens/nabil_spacing.dart';
import '../tokens/nabil_typography.dart';

/// World layers from Nabil `#world` — orbs, stars, ghost letters, hills.
class SceneBackgroundNabil extends StatefulWidget {
  const SceneBackgroundNabil({super.key, this.reduceMotion = false});

  final bool reduceMotion;

  @override
  State<SceneBackgroundNabil> createState() => _SceneBackgroundNabilState();
}

class _SceneBackgroundNabilState extends State<SceneBackgroundNabil>
    with TickerProviderStateMixin {
  late final AnimationController _twinkle;
  late final AnimationController _drift;
  late final List<_StarSpec> _stars;

  @override
  void initState() {
    super.initState();
    final math.Random rng = math.Random(42);
    _stars = List<_StarSpec>.generate(42, (int i) {
      return _StarSpec(
        left: rng.nextDouble() * NabilSpacing.stageW,
        top: rng.nextDouble() * 380,
        delay: rng.nextDouble() * 3.2,
        large: i % 5 == 0,
      );
    });
    _twinkle = AnimationController(
      vsync: this,
      duration: NabilMotion.starTwinkle,
    );
    _drift = AnimationController(vsync: this, duration: NabilMotion.ghostDrift);
    if (!widget.reduceMotion) {
      _twinkle.repeat();
      _drift.repeat(reverse: true);
    } else {
      _twinkle.value = 0.5;
      _drift.value = 0.5;
    }
  }

  @override
  void didUpdateWidget(covariant SceneBackgroundNabil oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion != oldWidget.reduceMotion) {
      if (widget.reduceMotion) {
        _twinkle
          ..stop()
          ..value = 0.5;
        _drift
          ..stop()
          ..value = 0.5;
      } else {
        _twinkle.repeat();
        _drift.repeat(reverse: true);
      }
    }
  }

  @override
  void dispose() {
    _twinkle.dispose();
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          const DecoratedBox(
            decoration: BoxDecoration(gradient: NabilColors.stageBackground),
          ),
          _orb(
            size: 520,
            right: 120,
            top: -160,
            color: NabilColors.orb1.withValues(alpha: 0.55),
          ),
          _orb(
            size: 420,
            left: -100,
            bottom: -60,
            color: NabilColors.orb2.withValues(alpha: 0.28),
          ),
          _orb(
            size: 360,
            right: -80,
            bottom: 60,
            color: NabilColors.orb3.withValues(alpha: 0.22),
          ),
          AnimatedBuilder(
            animation: _twinkle,
            builder: (BuildContext context, Widget? child) {
              return LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final double spread = constraints.maxWidth.isFinite
                      ? constraints.maxWidth / NabilSpacing.stageW
                      : 1;
                  return Stack(
                    children: <Widget>[
                      for (final _StarSpec s in _stars)
                        Positioned(
                          left: s.left * spread,
                          top: s.top,
                          child: _StarDot(
                            large: s.large,
                            phase: (_twinkle.value + s.delay / 3.2) % 1.0,
                          ),
                        ),
                    ],
                  );
                },
              );
            },
          ),
          AnimatedBuilder(
            animation: _drift,
            builder: (BuildContext context, Widget? child) {
              final double t = _drift.value;
              final double dy = -26 * t;
              final double rot = (-6 + 12 * t) * math.pi / 180;
              return Stack(
                children: <Widget>[
                  Positioned(
                    right: 520,
                    top: 300 + dy,
                    child: Transform.rotate(
                      angle: rot,
                      child: Text(
                        'ر',
                        style: NabilTypography.ghostLetter.copyWith(
                          fontSize: 150,
                          color: NabilColors.ra.withValues(alpha: 0.12),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 140,
                    top: 560 + dy,
                    child: Transform.rotate(
                      angle: rot,
                      child: Text(
                        'س',
                        style: NabilTypography.ghostLetter.copyWith(
                          fontSize: 120,
                          color: NabilColors.sa.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 420,
                    top: 80 + dy,
                    child: Transform.rotate(
                      angle: rot,
                      child: Text(
                        'م',
                        style: NabilTypography.ghostLetter.copyWith(
                          fontSize: 130,
                          color: NabilColors.ma.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 230,
            child: CustomPaint(painter: _HillsPainter()),
          ),
        ],
      ),
    );
  }

  Widget _orb({
    required double size,
    required Color color,
    double? left,
    double? right,
    double? top,
    double? bottom,
  }) {
    return Positioned(
      left: left,
      right: right,
      top: top,
      bottom: bottom,
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 60, sigmaY: 60),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
      ),
    );
  }
}

class _StarSpec {
  const _StarSpec({
    required this.left,
    required this.top,
    required this.delay,
    required this.large,
  });
  final double left;
  final double top;
  final double delay;
  final bool large;
}

class _StarDot extends StatelessWidget {
  const _StarDot({required this.large, required this.phase});
  final bool large;
  final double phase;

  @override
  Widget build(BuildContext context) {
    // 0/1 → opacity .15 scale .7; 0.5 → .95 / 1.2
    final double wave = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
    final double opacity = 0.15 + 0.8 * wave;
    final double scale = 0.7 + 0.5 * wave;
    final double side = large ? 9.0 : 6.0;
    return Transform.scale(
      scale: scale,
      child: Opacity(
        opacity: opacity,
        child: Container(
          width: side,
          height: side,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: NabilColors.white,
          ),
        ),
      ),
    );
  }
}

class _HillsPainter extends CustomPainter {
  const _HillsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double sx = size.width / 1280;
    final double sy = size.height / 230;
    canvas.save();
    canvas.scale(sx, sy);

    void hill(Path Function() build, Color color) {
      canvas.drawPath(build(), Paint()..color = color);
    }

    hill(
      () => Path()
        ..moveTo(0, 120)
        ..cubicTo(180, 40, 340, 70, 520, 110)
        ..cubicTo(700, 150, 860, 60, 1060, 80)
        ..cubicTo(1160, 90, 1230, 110, 1280, 100)
        ..lineTo(1280, 230)
        ..lineTo(0, 230)
        ..close(),
      NabilColors.hillFar,
    );
    hill(
      () => Path()
        ..moveTo(0, 170)
        ..cubicTo(220, 110, 380, 150, 560, 170)
        ..cubicTo(760, 192, 940, 120, 1130, 140)
        ..cubicTo(1200, 148, 1250, 160, 1280, 156)
        ..lineTo(1280, 230)
        ..lineTo(0, 230)
        ..close(),
      NabilColors.hillMid,
    );
    hill(
      () => Path()
        ..moveTo(0, 205)
        ..cubicTo(200, 180, 420, 210, 640, 200)
        ..cubicTo(860, 190, 1060, 176, 1280, 196)
        ..lineTo(1280, 230)
        ..lineTo(0, 230)
        ..close(),
      NabilColors.hillNear,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
