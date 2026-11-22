import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

enum PathStopKind { clip, game }

enum PathStopState { done, current, locked }

class PathStopData {
  const PathStopData({
    required this.id,
    required this.kind,
    required this.state,
    required this.letter,
  });

  final int id;
  final PathStopKind kind;
  final PathStopState state;
  final String letter; // ر / س / م
}

/// Visual-only 9-stop winding trail. No game logic.
class PathTrail extends StatefulWidget {
  const PathTrail({
    super.key,
    required this.stops,
    this.reduceMotion = false,
    this.height = 88,
  }) : assert(stops.length == 9);

  final List<PathStopData> stops;
  final bool reduceMotion;
  final double height;

  /// Default رَسَمَ path: clips at 1,3,5; games at 2,4,6,7,8,9.
  static List<PathStopData> rasamaStarter({int currentIndex = 0}) {
    const List<String> letters = <String>[
      'ر', 'ر', 'ر', 'س', 'س', 'س', 'م', 'م', 'م',
    ];
    const List<PathStopKind> kinds = <PathStopKind>[
      PathStopKind.clip,
      PathStopKind.game,
      PathStopKind.clip,
      PathStopKind.game,
      PathStopKind.clip,
      PathStopKind.game,
      PathStopKind.game,
      PathStopKind.game,
      PathStopKind.game,
    ];
    return List<PathStopData>.generate(9, (int i) {
      final PathStopState state;
      if (i < currentIndex) {
        state = PathStopState.done;
      } else if (i == currentIndex) {
        state = PathStopState.current;
      } else {
        state = PathStopState.locked;
      }
      return PathStopData(
        id: i + 1,
        kind: kinds[i],
        state: state,
        letter: letters[i],
      );
    });
  }

  @override
  State<PathTrail> createState() => _PathTrailState();
}

class _PathTrailState extends State<PathTrail>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: AppMotion.pulse);
    if (!widget.reduceMotion) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant PathTrail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _pulse
        ..stop()
        ..value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (BuildContext context, Widget? child) {
          return CustomPaint(
            painter: _PathTrailPainter(
              stops: widget.stops,
              pulse: widget.reduceMotion ? 0 : _pulse.value,
            ),
            child: child,
          );
        },
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _PathTrailPainter extends CustomPainter {
  _PathTrailPainter({required this.stops, required this.pulse});

  final List<PathStopData> stops;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final double yMid = size.height * 0.55;
    final List<Offset> centers = <Offset>[];
    for (int i = 0; i < 9; i++) {
      final double t = i / 8;
      final double x = size.width * (0.06 + t * 0.88);
      final double wave = math.sin(t * math.pi * 2) * (size.height * 0.18);
      centers.add(Offset(x, yMid + wave));
    }

    final Paint pathPaint = Paint()
      ..color = AppColors.white.withValues(alpha: 0.55)
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final Path path = Path()..moveTo(centers.first.dx, centers.first.dy);
    for (int i = 1; i < centers.length; i++) {
      final Offset a = centers[i - 1];
      final Offset b = centers[i];
      final Offset mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
      path.quadraticBezierTo(a.dx, a.dy, mid.dx, mid.dy);
    }
    path.lineTo(centers.last.dx, centers.last.dy);
    canvas.drawPath(path, pathPaint);

    for (int i = 0; i < stops.length; i++) {
      final PathStopData stop = stops[i];
      final Offset c = centers[i];
      final Color letterColor = AppColors.letterFor(stop.letter);
      final bool isClip = stop.kind == PathStopKind.clip;

      Color fill;
      double scale = 1;
      switch (stop.state) {
        case PathStopState.done:
          fill = letterColor;
        case PathStopState.current:
          fill = letterColor;
          scale = 1 + pulse * 0.18;
          final Paint glow = Paint()
            ..color = letterColor.withValues(alpha: 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
          canvas.drawCircle(c, 22 * scale, glow);
        case PathStopState.locked:
          fill = AppColors.trailLocked.withValues(alpha: 0.85);
      }

      final double r = (isClip ? 16.0 : 14.0) * scale;
      final Paint fillPaint = Paint()..color = fill;
      if (isClip) {
        // Soft diamond for clip stops
        final Path diamond = Path()
          ..moveTo(c.dx, c.dy - r)
          ..lineTo(c.dx + r, c.dy)
          ..lineTo(c.dx, c.dy + r)
          ..lineTo(c.dx - r, c.dy)
          ..close();
        canvas.drawPath(diamond, fillPaint);
        canvas.drawPath(
          diamond,
          Paint()
            ..color = AppColors.white.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      } else {
        canvas.drawCircle(c, r, fillPaint);
        canvas.drawCircle(
          c,
          r,
          Paint()
            ..color = AppColors.white.withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }

      // Friendly lock hint (not scary): tiny ink dot when locked
      if (stop.state == PathStopState.locked) {
        canvas.drawCircle(
          c,
          3,
          Paint()..color = AppColors.inkMuted.withValues(alpha: 0.55),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PathTrailPainter oldDelegate) {
    return oldDelegate.pulse != pulse || oldDelegate.stops != stops;
  }
}
