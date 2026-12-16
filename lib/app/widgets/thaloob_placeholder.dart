import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Vector-ish Thaloob placeholder matching Home HTML (bob + blink + wave).
/// No flutter_svg — painted to avoid a new package / disk hit.
class ThaloobPlaceholder extends StatefulWidget {
  const ThaloobPlaceholder({
    super.key,
    this.reduceMotion = false,
    this.height = 426,
    this.width = 380,
  });

  final bool reduceMotion;
  final double height;
  final double width;

  @override
  State<ThaloobPlaceholder> createState() => _ThaloobPlaceholderState();
}

class _ThaloobPlaceholderState extends State<ThaloobPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 4));
    if (!widget.reduceMotion) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant ThaloobPlaceholder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _ctrl
        ..stop()
        ..value = 0.5;
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (BuildContext context, Widget? child) {
        final double bob = widget.reduceMotion ? 0 : (_ctrl.value - 0.5) * 14;
        final double blink =
            (!widget.reduceMotion && _ctrl.value > 0.92 && _ctrl.value < 0.97)
                ? 0.08
                : 1.0;
        final double wave =
            widget.reduceMotion ? 0 : math.sin(_ctrl.value * math.pi * 2) * 0.18;
        return Transform.translate(
          offset: Offset(0, bob),
          child: CustomPaint(
            size: Size(widget.width, widget.height),
            painter: _ThaloobPainter(blink: blink, wave: wave),
          ),
        );
      },
    );
  }
}

class _ThaloobPainter extends CustomPainter {
  _ThaloobPainter({required this.blink, required this.wave});

  final double blink;
  final double wave;

  @override
  void paint(Canvas canvas, Size size) {
    final double sx = size.width / 500;
    final double sy = size.height / 560;
    canvas.scale(sx, sy);

    final Paint fur = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Color(0xFFFFB357), Color(0xFFFF8A2B), Color(0xFFE9641A)],
      ).createShader(const Rect.fromLTWH(100, 100, 300, 400));
    final Paint cream = Paint()..color = const Color(0xFFFFF6E4);
    final Paint dark = Paint()..color = const Color(0xFF2E1A45);
    final Paint pink = Paint()..color = const Color(0xFFFF9DB5);

    // shadow
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(250, 532), width: 340, height: 44),
      Paint()..color = const Color(0x8014083C),
    );

    // tail
    final Path tail = Path()
      ..moveTo(322, 470)
      ..cubicTo(430, 486, 496, 400, 476, 296)
      ..cubicTo(468, 250, 436, 214, 398, 206)
      ..cubicTo(412, 258, 396, 306, 362, 346)
      ..cubicTo(336, 376, 312, 420, 322, 470)
      ..close();
    canvas.drawPath(tail, fur);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(430, 250), width: 90, height: 70),
      cream,
    );

    // feet
    canvas.drawOval(const Rect.fromLTWH(140, 488, 104, 52), dark);
    canvas.drawOval(const Rect.fromLTWH(256, 488, 104, 52), dark);

    // body
    final Path body = Path()
      ..moveTo(168, 332)
      ..cubicTo(146, 424, 156, 512, 250, 518)
      ..cubicTo(344, 512, 354, 424, 332, 332)
      ..cubicTo(312, 292, 188, 292, 168, 332)
      ..close();
    canvas.drawPath(body, fur);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(250, 436), width: 144, height: 164),
      cream,
    );

    // left arm + brush
    canvas.drawLine(
      const Offset(132, 478),
      const Offset(108, 372),
      Paint()
        ..color = const Color(0xFFE7B369)
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
    canvas.save();
    canvas.translate(436, 300);
    canvas.rotate(wave);
    canvas.translate(-436, -300);
    canvas.drawLine(
      const Offset(318, 366),
      const Offset(434, 292),
      Paint()
        ..shader = fur.shader
        ..strokeWidth = 42
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(436, 278), 28, dark);
    canvas.restore();

    // head
    canvas.drawPath(
      Path()
        ..moveTo(250, 104)
        ..cubicTo(168, 104, 116, 138, 102, 198)
        ..lineTo(74, 226)
        ..lineTo(110, 242)
        ..lineTo(98, 276)
        ..lineTo(146, 272)
        ..cubicTo(170, 308, 210, 326, 250, 326)
        ..cubicTo(290, 326, 330, 308, 354, 272)
        ..lineTo(402, 276)
        ..lineTo(390, 242)
        ..lineTo(426, 226)
        ..lineTo(398, 198)
        ..cubicTo(384, 138, 332, 104, 250, 104)
        ..close(),
      fur,
    );
    // ears
    canvas.drawPath(
      Path()
        ..moveTo(132, 160)
        ..cubicTo(112, 108, 112, 56, 124, 20)
        ..cubicTo(172, 36, 212, 72, 228, 118)
        ..close(),
      fur,
    );
    canvas.drawPath(
      Path()
        ..moveTo(368, 160)
        ..cubicTo(388, 108, 388, 56, 376, 20)
        ..cubicTo(328, 36, 288, 72, 272, 118)
        ..close(),
      fur,
    );
    canvas.drawPath(
      Path()
        ..moveTo(140, 140)
        ..cubicTo(126, 104, 126, 68, 134, 44)
        ..cubicTo(168, 58, 192, 82, 204, 112)
        ..close(),
      pink,
    );
    canvas.drawPath(
      Path()
        ..moveTo(360, 140)
        ..cubicTo(374, 104, 374, 68, 366, 44)
        ..cubicTo(332, 58, 308, 82, 296, 112)
        ..close(),
      pink,
    );

    // snout
    canvas.drawPath(
      Path()
        ..moveTo(250, 192)
        ..cubicTo(200, 192, 150, 220, 110, 244)
        ..lineTo(98, 276)
        ..lineTo(146, 272)
        ..cubicTo(170, 308, 210, 326, 250, 326)
        ..cubicTo(290, 326, 330, 308, 354, 272)
        ..lineTo(402, 276)
        ..lineTo(390, 244)
        ..cubicTo(350, 220, 300, 192, 250, 192)
        ..close(),
      cream,
    );

    // eyes
    canvas.save();
    canvas.translate(192, 226);
    canvas.scale(1, blink);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 64, height: 76), Paint()..color = AppColors.white);
    canvas.drawOval(Rect.fromCenter(center: const Offset(4, 6), width: 46, height: 58), dark);
    canvas.drawCircle(const Offset(12, -8), 9, Paint()..color = AppColors.white);
    canvas.restore();

    canvas.save();
    canvas.translate(308, 226);
    canvas.scale(1, blink);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 64, height: 76), Paint()..color = AppColors.white);
    canvas.drawOval(Rect.fromCenter(center: const Offset(-4, 6), width: 46, height: 58), dark);
    canvas.drawCircle(const Offset(8, -8), 9, Paint()..color = AppColors.white);
    canvas.restore();

    // nose + smile
    canvas.drawPath(
      Path()
        ..moveTo(228, 252)
        ..cubicTo(228, 240, 272, 240, 272, 252)
        ..cubicTo(272, 266, 256, 280, 250, 280)
        ..cubicTo(244, 280, 228, 266, 228, 252)
        ..close(),
      dark,
    );
    canvas.drawPath(
      Path()
        ..moveTo(214, 284)
        ..quadraticBezierTo(250, 330, 286, 284)
        ..quadraticBezierTo(250, 296, 214, 284)
        ..close(),
      Paint()
        ..color = const Color(0xFF5A1E3C)
        ..style = PaintingStyle.fill,
    );
  }

  @override
  bool shouldRepaint(covariant _ThaloobPainter oldDelegate) {
    return oldDelegate.blink != blink || oldDelegate.wave != wave;
  }
}
