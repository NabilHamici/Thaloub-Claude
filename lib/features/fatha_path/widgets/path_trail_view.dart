import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../design_system/tokens/nabil_colors.dart';
import '../path_step_data.dart';
import 'path_node.dart';

/// Painted Catmull-Rom trail + interactive [PathNode]s.
class PathTrailView extends StatelessWidget {
  const PathTrailView({
    super.key,
    required this.progress,
    required this.onNodeTap,
    this.reduceMotion = false,
    this.intro = false,
    this.wobbleTokens = const <int>[],
    this.popTokens = const <int>[],
    this.freshSegment = -1,
  });

  /// Completed steps (0…9). Current index == progress when progress < 9.
  final int progress;
  final void Function(int index) onNodeTap;
  final bool reduceMotion;
  final bool intro;
  final List<int> wobbleTokens;
  final List<int> popTokens;
  final int freshSegment;

  @override
  Widget build(BuildContext context) {
    final List<Offset> pts = RasamaPath.positions();
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _TrailPainter(
                points: pts,
                progress: progress,
                freshSegment: freshSegment,
              ),
            ),
          ),
        ),
        for (int i = 0; i < RasamaPath.stepCount; i++)
          Positioned(
            left: pts[i].dx - 62,
            top: pts[i].dy - 62,
            child: PathNode(
              step: RasamaPath.steps[i],
              state: _stateFor(i),
              onTap: () => onNodeTap(i),
              reduceMotion: reduceMotion,
              intro: intro,
              introDelay: Duration(milliseconds: 350 + i * 70),
              wobbleToken: i < wobbleTokens.length ? wobbleTokens[i] : 0,
              popToken: i < popTokens.length ? popTokens[i] : 0,
            ),
          ),
      ],
    );
  }

  PathNodeVisualState _stateFor(int i) {
    if (i < progress) {
      return PathNodeVisualState.done;
    }
    if (i == progress && progress < RasamaPath.stepCount) {
      return PathNodeVisualState.current;
    }
    return PathNodeVisualState.locked;
  }
}

class _TrailPainter extends CustomPainter {
  _TrailPainter({
    required this.points,
    required this.progress,
    required this.freshSegment,
  });

  final List<Offset> points;
  final int progress;
  final int freshSegment;

  Offset _pt(int i) {
    if (i < 0) {
      return points.first;
    }
    if (i >= points.length) {
      return points.last;
    }
    return points[i];
  }

  Path _seg(int k) {
    final Offset p0 = _pt(k - 1);
    final Offset p1 = _pt(k);
    final Offset p2 = _pt(k + 1);
    final Offset p3 = _pt(k + 2);
    final Offset c1 = Offset(
      p1.dx + (p2.dx - p0.dx) / 6,
      p1.dy + (p2.dy - p0.dy) / 6,
    );
    final Offset c2 = Offset(
      p2.dx - (p3.dx - p1.dx) / 6,
      p2.dy - (p3.dy - p1.dy) / 6,
    );
    return Path()
      ..moveTo(p1.dx, p1.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (int k = 0; k < points.length - 1; k++) {
      final Path path = _seg(k);
      // PathMetrics is single-pass — materialize once.
      final List<ui.PathMetric> metrics = path.computeMetrics().toList();
      final ui.PathMetric? metric = metrics.isEmpty ? null : metrics.first;
      final double len = metric?.length ?? 1;

      // Base dashed (approximate dasharray 1 20)
      if (metric != null) {
        double d = 0;
        while (d < len) {
          final double end = (d + 1).clamp(0, len);
          canvas.drawPath(
            metric.extractPath(d, end),
            Paint()
              ..color = NabilColors.white.withValues(alpha: 0.22)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 8
              ..strokeCap = StrokeCap.round,
          );
          d += 21;
        }
      } else {
        canvas.drawPath(
          path,
          Paint()
            ..color = NabilColors.white.withValues(alpha: 0.22)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8
            ..strokeCap = StrokeCap.round,
        );
      }

      final bool on = k < progress || (k == RasamaPath.stepCount - 1 && progress >= RasamaPath.stepCount) ||
          (k == RasamaPath.stepCount && progress >= RasamaPath.stepCount);
      // HTML: paint.on when k < p (segments between completed nodes)
      final bool paintOn = k < progress ||
          (k == RasamaPath.stepCount - 1 && progress >= RasamaPath.stepCount);

      if (paintOn || on) {
        final int stepIdx = k.clamp(0, RasamaPath.stepCount - 1);
        final Color stroke = RasamaPath.steps[stepIdx].palette.c2;
        canvas.drawPath(
          path,
          Paint()
            ..color = stroke
            ..style = PaintingStyle.stroke
            ..strokeWidth = 20
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
        canvas.drawPath(
          path,
          Paint()
            ..color = stroke
            ..style = PaintingStyle.stroke
            ..strokeWidth = 20
            ..strokeCap = StrokeCap.round,
        );
        // Highlight
        canvas.save();
        canvas.translate(0, -4);
        canvas.drawPath(
          path,
          Paint()
            ..color = NabilColors.white.withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrailPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.freshSegment != freshSegment;
  }
}
