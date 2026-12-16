import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../tokens/nabil_colors.dart';
import '../tokens/nabil_motion.dart';

/// Left-side canvas that fills ر → س → م as path progress advances.
class PaintingFrame extends StatelessWidget {
  const PaintingFrame({
    super.key,
    required this.progress,
    this.reduceMotion = false,
  });

  /// Completed step count 0…9.
  final int progress;
  final bool reduceMotion;

  static const double width = 300;
  static const double height = 234;

  bool get _ra => progress >= 2;
  bool get _sa => progress >= 4;
  bool get _ma => progress >= 6;
  bool get _done => progress >= 9;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -2 * math.pi / 180,
      child: SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: <BoxShadow>[
              const BoxShadow(
                color: Color(0x8C080420),
                blurRadius: 22,
                offset: Offset(0, 22),
              ),
              if (_done)
                BoxShadow(
                  color: NabilColors.gold.withValues(alpha: 0.8),
                  blurRadius: 26,
                  spreadRadius: 2,
                ),
            ],
          ),
          child: CustomPaint(
            painter: _FramePainter(
              ra: _ra,
              sa: _sa,
              ma: _ma,
              done: _done,
              twinkle: reduceMotion
                  ? 0.5
                  : (DateTime.now().millisecondsSinceEpoch % 1800) / 1800,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

/// Animated wrapper that twinkles sparkles when the painting is complete.
class PaintingFrameLive extends StatefulWidget {
  const PaintingFrameLive({
    super.key,
    required this.progress,
    this.reduceMotion = false,
  });

  final int progress;
  final bool reduceMotion;

  @override
  State<PaintingFrameLive> createState() => _PaintingFrameLiveState();
}

class _PaintingFrameLiveState extends State<PaintingFrameLive>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tw;

  @override
  void initState() {
    super.initState();
    _tw = AnimationController(vsync: this, duration: NabilMotion.starTwinkle);
    if (!widget.reduceMotion) {
      _tw.repeat();
    } else {
      _tw.value = 0.5;
    }
  }

  @override
  void didUpdateWidget(covariant PaintingFrameLive oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion != oldWidget.reduceMotion) {
      if (widget.reduceMotion) {
        _tw
          ..stop()
          ..value = 0.5;
      } else {
        _tw.repeat();
      }
    }
  }

  @override
  void dispose() {
    _tw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _tw,
      builder: (BuildContext context, Widget? child) {
        return Transform.rotate(
          angle: -2 * math.pi / 180,
          child: SizedBox(
            width: PaintingFrame.width,
            height: PaintingFrame.height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: <BoxShadow>[
                  const BoxShadow(
                    color: Color(0x8C080420),
                    blurRadius: 22,
                    offset: Offset(0, 22),
                  ),
                  if (widget.progress >= 9)
                    BoxShadow(
                      color: NabilColors.gold.withValues(alpha: 0.8),
                      blurRadius: 26,
                      spreadRadius: 2,
                    ),
                ],
              ),
              child: CustomPaint(
                painter: _FramePainter(
                  ra: widget.progress >= 2,
                  sa: widget.progress >= 4,
                  ma: widget.progress >= 6,
                  done: widget.progress >= 9,
                  twinkle: _tw.value,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter({
    required this.ra,
    required this.sa,
    required this.ma,
    required this.done,
    required this.twinkle,
  });

  final bool ra;
  final bool sa;
  final bool ma;
  final bool done;
  final double twinkle;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(18),
    );
    canvas.drawRRect(outer, Paint()..color = const Color(0xFFA06A2C));
    canvas.drawRRect(
      outer,
      Paint()
        ..color = const Color(0xFF6B4520)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );

    final RRect mid = RRect.fromRectAndRadius(
      const Rect.fromLTWH(9, 9, 282, 216),
      const Radius.circular(10),
    );
    canvas.drawRRect(mid, Paint()..color = const Color(0xFF7A4A1E));

    final RRect paper = RRect.fromRectAndRadius(
      const Rect.fromLTWH(16, 16, 268, 202),
      const Radius.circular(6),
    );
    canvas.drawRRect(paper, Paint()..color = NabilColors.paper);
    canvas.save();
    canvas.clipRRect(paper);

    // ر region
    final Path raPath = Path()
      ..moveTo(16, 16)
      ..lineTo(284, 16)
      ..lineTo(284, 118)
      ..cubicTo(236, 98, 190, 128, 142, 110)
      ..cubicTo(98, 94, 56, 116, 16, 106)
      ..close();
    if (ra) {
      canvas.drawPath(raPath, Paint()..color = NabilColors.ra);
      final Path highlight = Path()
        ..moveTo(16, 60)
        ..cubicTo(70, 44, 110, 70, 160, 56)
        ..cubicTo(210, 42, 250, 60, 284, 52)
        ..lineTo(284, 76)
        ..cubicTo(240, 84, 206, 66, 160, 80)
        ..cubicTo(110, 94, 70, 70, 16, 84)
        ..close();
      canvas.drawPath(
        highlight,
        Paint()..color = const Color(0xB39B6BFF),
      );
    } else {
      _dashStroke(canvas, raPath, NabilColors.ra);
    }

    // م sun
    if (ma) {
      canvas.drawCircle(
        const Offset(222, 72),
        34,
        Paint()..color = NabilColors.ma,
      );
      canvas.drawCircle(
        const Offset(222, 72),
        22,
        Paint()..color = const Color(0xFFFFC27A),
      );
      final Paint ray = Paint()
        ..color = NabilColors.ma
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(222, 20), const Offset(222, 28), ray);
      canvas.drawLine(const Offset(222, 116), const Offset(222, 124), ray);
      canvas.drawLine(const Offset(170, 72), const Offset(178, 72), ray);
      canvas.drawLine(const Offset(266, 72), const Offset(274, 72), ray);
    } else {
      _dashStroke(
        canvas,
        Path()..addOval(Rect.fromCircle(center: const Offset(222, 72), radius: 34)),
        NabilColors.ma,
      );
    }

    // س hills
    final Path saPath = Path()
      ..moveTo(16, 218)
      ..lineTo(16, 148)
      ..cubicTo(66, 122, 112, 168, 170, 148)
      ..cubicTo(216, 132, 252, 148, 284, 138)
      ..lineTo(284, 218)
      ..close();
    if (sa) {
      canvas.drawPath(saPath, Paint()..color = NabilColors.sa);
      final Path dark = Path()
        ..moveTo(16, 218)
        ..lineTo(16, 186)
        ..cubicTo(80, 168, 150, 198, 284, 174)
        ..lineTo(284, 218)
        ..close();
      canvas.drawPath(dark, Paint()..color = const Color(0xFF0E8F62));
      canvas.drawCircle(
        const Offset(70, 176),
        5,
        Paint()..color = NabilColors.paper.withValues(alpha: 0.8),
      );
      canvas.drawCircle(
        const Offset(150, 190),
        4,
        Paint()..color = NabilColors.paper.withValues(alpha: 0.8),
      );
    } else {
      _dashStroke(canvas, saPath, NabilColors.sa);
    }

    canvas.restore();

    if (done) {
      final double o = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(twinkle * math.pi * 2));
      _spark(canvas, const Offset(40, 40), 12, o);
      _spark(canvas, const Offset(262, 190), 10, o);
      _spark(canvas, const Offset(150, 36), 7, o);
    }
  }

  void _dashStroke(Canvas canvas, Path path, Color color) {
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void _spark(Canvas canvas, Offset c, double r, double opacity) {
    final Path p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r * 0.3, c.dy - r * 0.3)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx + r * 0.3, c.dy + r * 0.3)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r * 0.3, c.dy + r * 0.3)
      ..lineTo(c.dx - r, c.dy)
      ..lineTo(c.dx - r * 0.3, c.dy - r * 0.3)
      ..close();
    canvas.drawPath(
      p,
      Paint()..color = const Color(0xFFFFE27A).withValues(alpha: opacity),
    );
    canvas.drawPath(
      p,
      Paint()
        ..color = const Color(0xFFE0A800).withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _FramePainter oldDelegate) {
    return oldDelegate.ra != ra ||
        oldDelegate.sa != sa ||
        oldDelegate.ma != ma ||
        oldDelegate.done != done ||
        oldDelegate.twinkle != twinkle;
  }
}
