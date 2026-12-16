import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/localization/path_strings.dart';
import '../../../design_system/tokens/nabil_colors.dart';
import '../../../design_system/tokens/nabil_typography.dart';
import '../path_step_data.dart';

/// Client-board style illustration for one path step.
class PathStepScene extends StatelessWidget {
  const PathStepScene({
    super.key,
    required this.step,
    this.width = 160,
    this.height = 110,
  });

  final PathStepData step;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(math.max(8, width * 0.08)),
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: _ScenePainter(step: step),
          child: step.scene == PathSceneKind.mix
              ? Align(
                  alignment: const Alignment(0, 0.72),
                  child: Text(
                    PathStrings.footMix,
                    style: NabilTypography.tagNew.copyWith(
                      fontSize: math.max(9, height * 0.11),
                      color: NabilColors.ink,
                      height: 1.1,
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  _ScenePainter({required this.step});

  final PathStepData step;

  @override
  void paint(Canvas canvas, Size size) {
    final PathNodePalette pal = step.palette;
    _sky(canvas, size, pal);

    switch (step.scene) {
      case PathSceneKind.listenRa:
        _paintListen(canvas, size, pal, PathStrings.letterRa, _Animal.fox);
      case PathSceneKind.playRa:
        _paintRun(canvas, size, pal, PathStrings.letterRa);
      case PathSceneKind.listenSa:
        _paintListen(canvas, size, pal, PathStrings.letterSin, _Animal.rabbit);
      case PathSceneKind.playSa:
        _paintBalloons(canvas, size, pal, PathStrings.letterSin);
      case PathSceneKind.listenMa:
        _paintListen(canvas, size, pal, PathStrings.letterMim, _Animal.squirrel);
      case PathSceneKind.playMa:
        _paintBasket(canvas, size, pal, PathStrings.letterMim);
      case PathSceneKind.mix:
        _paintMix(canvas, size);
      case PathSceneKind.join:
        _paintJoin(canvas, size);
      case PathSceneKind.trail:
        _paintTrail(canvas, size);
    }
  }

  void _sky(Canvas canvas, Size size, PathNodePalette pal) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color.lerp(pal.c1, NabilColors.white, 0.55)!,
            Color.lerp(pal.c1, NabilColors.paper, 0.75)!,
          ],
        ).createShader(Offset.zero & size),
    );
    // Soft ground
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 1.05),
        width: size.width * 1.2,
        height: size.height * 0.45,
      ),
      Paint()..color = Color.lerp(pal.c2, NabilColors.paper, 0.55)!,
    );
  }

  void _paintListen(
    Canvas canvas,
    Size size,
    PathNodePalette pal,
    String letter,
    _Animal animal,
  ) {
    final double s = size.shortestSide;
    _drawEasel(
      canvas,
      Offset(size.width * 0.62, size.height * 0.58),
      s * 0.42,
      pal,
      letter,
    );
    _drawAnimal(
      canvas,
      animal,
      Offset(size.width * 0.28, size.height * 0.68),
      s * 0.38,
      facingRight: true,
    );
    _drawPlayChip(canvas, Offset(size.width * 0.82, size.height * 0.82), s * 0.16);
  }

  void _paintRun(Canvas canvas, Size size, PathNodePalette pal, String letter) {
    final double s = size.shortestSide;
    final Paint ground = Paint()..color = const Color(0xFF5B3A1A);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.06, size.height * 0.72, size.width * 0.88, s * 0.08),
        const Radius.circular(4),
      ),
      ground,
    );
    for (int i = 0; i < 3; i++) {
      final double x = size.width * (0.42 + i * 0.18);
      final double y = size.height * (0.28 + (i.isEven ? 0.04 : -0.02));
      _drawLetterOrb(canvas, Offset(x, y), s * 0.14, pal, letter);
    }
    _drawAnimal(
      canvas,
      _Animal.fox,
      Offset(size.width * 0.22, size.height * 0.62),
      s * 0.34,
      facingRight: true,
      jump: true,
    );
  }

  void _paintBalloons(
    Canvas canvas,
    Size size,
    PathNodePalette pal,
    String letter,
  ) {
    final double s = size.shortestSide;
    final List<Offset> balloons = <Offset>[
      Offset(size.width * 0.28, size.height * 0.28),
      Offset(size.width * 0.48, size.height * 0.18),
      Offset(size.width * 0.68, size.height * 0.30),
      Offset(size.width * 0.82, size.height * 0.22),
    ];
    for (int i = 0; i < balloons.length; i++) {
      _drawBalloon(
        canvas,
        balloons[i],
        s * 0.13,
        i == 1 || i == 3 ? pal : PathNodePalette.all[PathColourKey.ra]!,
        i.isEven ? letter : PathStrings.letterRa,
      );
    }
    _drawAnimal(
      canvas,
      _Animal.rabbit,
      Offset(size.width * 0.42, size.height * 0.72),
      s * 0.34,
      facingRight: false,
    );
  }

  void _paintBasket(
    Canvas canvas,
    Size size,
    PathNodePalette pal,
    String letter,
  ) {
    final double s = size.shortestSide;
    for (int i = 0; i < 3; i++) {
      final Rect r = Rect.fromCenter(
        center: Offset(size.width * (0.3 + i * 0.22), size.height * (0.2 + i * 0.05)),
        width: s * 0.16,
        height: s * 0.16,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(r, const Radius.circular(4)),
        Paint()..color = pal.c2,
      );
      _drawLetter(canvas, r.center, s * 0.1, letter, NabilColors.white);
    }
    _drawAnimal(
      canvas,
      _Animal.squirrel,
      Offset(size.width * 0.45, size.height * 0.72),
      s * 0.36,
      facingRight: true,
    );
    // Basket
    final Path basket = Path()
      ..moveTo(size.width * 0.58, size.height * 0.68)
      ..lineTo(size.width * 0.88, size.height * 0.68)
      ..lineTo(size.width * 0.82, size.height * 0.88)
      ..lineTo(size.width * 0.64, size.height * 0.88)
      ..close();
    canvas.drawPath(basket, Paint()..color = const Color(0xFFC48A3A));
    canvas.drawPath(
      basket,
      Paint()
        ..color = const Color(0xFF8A5A20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  void _paintMix(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    _drawAnimal(
      canvas,
      _Animal.fox,
      Offset(size.width * 0.5, size.height * 0.62),
      s * 0.36,
      facingRight: true,
    );
    final List<(Offset, PathColourKey, String)> bubbles =
        <(Offset, PathColourKey, String)>[
      (Offset(size.width * 0.18, size.height * 0.28), PathColourKey.ra, PathStrings.letterRa),
      (Offset(size.width * 0.5, size.height * 0.18), PathColourKey.sa, PathStrings.letterSin),
      (Offset(size.width * 0.82, size.height * 0.30), PathColourKey.ma, PathStrings.letterMim),
    ];
    for (final (Offset o, PathColourKey k, String l) in bubbles) {
      _drawLetterOrb(canvas, o, s * 0.15, PathNodePalette.all[k]!, l);
    }
    // Hearts
    for (int i = 0; i < 3; i++) {
      _drawHeart(
        canvas,
        Offset(size.width * (0.12 + i * 0.1), size.height * 0.86),
        s * 0.06,
        i < 2 ? const Color(0xFFFF5A7A) : const Color(0x66FF5A7A),
      );
    }
  }

  void _paintJoin(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    final List<(String, Color)> letters = <(String, Color)>[
      (PathStrings.letterRa, NabilColors.ra),
      (PathStrings.letterSin, NabilColors.sa),
      (PathStrings.letterMim, NabilColors.ma),
    ];
    for (int i = 0; i < 3; i++) {
      final Offset c = Offset(size.width * (0.22 + i * 0.28), size.height * 0.42);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: c, width: s * 0.28, height: s * 0.32),
          const Radius.circular(8),
        ),
        Paint()..color = NabilColors.white.withValues(alpha: 0.9),
      );
      _drawLetter(canvas, c, s * 0.16, letters[i].$1, letters[i].$2);
      if (i < 2) {
        final bool connects = i > 0;
        final Offset mid = Offset(
          size.width * (0.36 + i * 0.28),
          size.height * 0.42,
        );
        canvas.drawCircle(
          mid,
          s * 0.07,
          Paint()..color = connects ? NabilColors.sa : const Color(0xFFE25555),
        );
        final TextPainter tp = TextPainter(
          text: TextSpan(
            text: connects ? '✓' : '✗',
            style: TextStyle(
              color: NabilColors.white,
              fontSize: s * 0.09,
              fontWeight: FontWeight.w900,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, mid - Offset(tp.width / 2, tp.height / 2));
      }
    }
    _drawLetter(
      canvas,
      Offset(size.width * 0.5, size.height * 0.82),
      s * 0.18,
      PathStrings.wordRasama,
      NabilColors.ink,
    );
  }

  void _paintTrail(Canvas canvas, Size size) {
    final double s = size.shortestSide;
    _drawAnimal(
      canvas,
      _Animal.fox,
      Offset(size.width * 0.28, size.height * 0.68),
      s * 0.28,
      facingRight: true,
    );
    _drawAnimal(
      canvas,
      _Animal.rabbit,
      Offset(size.width * 0.5, size.height * 0.7),
      s * 0.26,
      facingRight: true,
    );
    _drawAnimal(
      canvas,
      _Animal.squirrel,
      Offset(size.width * 0.72, size.height * 0.68),
      s * 0.28,
      facingRight: false,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width * 0.5, size.height * 0.22),
          width: size.width * 0.7,
          height: s * 0.22,
        ),
        const Radius.circular(10),
      ),
      Paint()..color = NabilColors.white.withValues(alpha: 0.92),
    );
    _drawLetter(
      canvas,
      Offset(size.width * 0.5, size.height * 0.22),
      s * 0.14,
      PathStrings.wordRasama,
      NabilColors.ink,
    );
    // RTL hand cue (arrow pointing left = reading start on right)
    final Paint hand = Paint()
      ..color = NabilColors.gold
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.78, size.height * 0.4),
      Offset(size.width * 0.22, size.height * 0.4),
      hand,
    );
    final Path tip = Path()
      ..moveTo(size.width * 0.22, size.height * 0.4)
      ..lineTo(size.width * 0.28, size.height * 0.36)
      ..lineTo(size.width * 0.28, size.height * 0.44)
      ..close();
    canvas.drawPath(tip, Paint()..color = NabilColors.gold);
  }

  void _drawEasel(
    Canvas canvas,
    Offset center,
    double scale,
    PathNodePalette pal,
    String letter,
  ) {
    final Paint wood = Paint()..color = const Color(0xFF8B5A2B);
    canvas.drawLine(
      center + Offset(-scale * 0.35, scale * 0.55),
      center + Offset(0, -scale * 0.15),
      wood
        ..strokeWidth = scale * 0.06
        ..style = PaintingStyle.stroke,
    );
    canvas.drawLine(
      center + Offset(scale * 0.35, scale * 0.55),
      center + Offset(0, -scale * 0.15),
      wood,
    );
    final Rect board = Rect.fromCenter(
      center: center + Offset(0, -scale * 0.05),
      width: scale * 0.7,
      height: scale * 0.7,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, const Radius.circular(4)),
      Paint()..color = NabilColors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, const Radius.circular(4)),
      Paint()
        ..color = pal.edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    _drawLetter(canvas, board.center, scale * 0.38, letter, pal.c2);
  }

  void _drawPlayChip(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(c, r, Paint()..color = NabilColors.cta2);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = NabilColors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    final Path tri = Path()
      ..moveTo(c.dx - r * 0.2, c.dy - r * 0.35)
      ..lineTo(c.dx + r * 0.4, c.dy)
      ..lineTo(c.dx - r * 0.2, c.dy + r * 0.35)
      ..close();
    canvas.drawPath(tri, Paint()..color = NabilColors.white);
  }

  void _drawLetterOrb(
    Canvas canvas,
    Offset c,
    double r,
    PathNodePalette pal,
    String letter,
  ) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[pal.c1, pal.c2],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = NabilColors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    _drawLetter(canvas, c, r * 1.1, letter, NabilColors.white);
  }

  void _drawBalloon(
    Canvas canvas,
    Offset c,
    double r,
    PathNodePalette pal,
    String letter,
  ) {
    canvas.drawOval(
      Rect.fromCenter(center: c, width: r * 1.6, height: r * 2),
      Paint()..color = pal.c1,
    );
    canvas.drawLine(
      c + Offset(0, r),
      c + Offset(0, r * 2.2),
      Paint()
        ..color = pal.edge
        ..strokeWidth = 1.2,
    );
    _drawLetter(canvas, c, r * 0.9, letter, NabilColors.white);
  }

  void _drawHeart(Canvas canvas, Offset c, double s, Color color) {
    final Path p = Path()
      ..moveTo(c.dx, c.dy + s * 0.35)
      ..cubicTo(
        c.dx - s,
        c.dy - s * 0.1,
        c.dx - s * 0.5,
        c.dy - s,
        c.dx,
        c.dy - s * 0.35,
      )
      ..cubicTo(
        c.dx + s * 0.5,
        c.dy - s,
        c.dx + s,
        c.dy - s * 0.1,
        c.dx,
        c.dy + s * 0.35,
      );
    canvas.drawPath(p, Paint()..color = color);
  }

  void _drawLetter(
    Canvas canvas,
    Offset c,
    double fontSize,
    String text,
    Color color,
  ) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: NabilTypography.letterBubble.copyWith(
          fontSize: fontSize,
          color: color,
          height: 1.0,
          shadows: const <Shadow>[],
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawAnimal(
    Canvas canvas,
    _Animal animal,
    Offset feet,
    double scale, {
    required bool facingRight,
    bool jump = false,
  }) {
    canvas.save();
    canvas.translate(feet.dx, feet.dy - (jump ? scale * 0.12 : 0));
    canvas.scale(facingRight ? 1 : -1, 1);
    switch (animal) {
      case _Animal.fox:
        _fox(canvas, scale);
      case _Animal.rabbit:
        _rabbit(canvas, scale);
      case _Animal.squirrel:
        _squirrel(canvas, scale);
    }
    canvas.restore();
  }

  void _fox(Canvas canvas, double s) {
    final Paint body = Paint()..color = const Color(0xFFE85A2A);
    final Paint belly = Paint()..color = const Color(0xFFFFD4A8);
    final Paint stroke = Paint()
      ..color = const Color(0xFF5B2A12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, s * 0.03);
    // Tail
    final Path tail = Path()
      ..moveTo(-s * 0.15, -s * 0.25)
      ..quadraticBezierTo(-s * 0.55, -s * 0.55, -s * 0.35, -s * 0.05)
      ..quadraticBezierTo(-s * 0.2, -s * 0.15, -s * 0.1, -s * 0.2);
    canvas.drawPath(tail, body);
    canvas.drawPath(tail, stroke);
    // Body
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, -s * 0.22), width: s * 0.45, height: s * 0.4),
      body,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.02, -s * 0.18), width: s * 0.22, height: s * 0.22),
      belly,
    );
    // Head
    canvas.drawCircle(Offset(s * 0.18, -s * 0.48), s * 0.2, body);
    // Ears
    final Path ear = Path()
      ..moveTo(s * 0.08, -s * 0.58)
      ..lineTo(s * 0.05, -s * 0.78)
      ..lineTo(s * 0.2, -s * 0.62);
    canvas.drawPath(ear, body);
    canvas.drawPath(ear, stroke);
    final Path ear2 = Path()
      ..moveTo(s * 0.22, -s * 0.6)
      ..lineTo(s * 0.32, -s * 0.78)
      ..lineTo(s * 0.34, -s * 0.58);
    canvas.drawPath(ear2, body);
    // Face
    canvas.drawCircle(Offset(s * 0.28, -s * 0.48), s * 0.06, belly);
    canvas.drawCircle(Offset(s * 0.22, -s * 0.5), s * 0.03, Paint()..color = NabilColors.ink);
    canvas.drawCircle(Offset(s * 0.3, -s * 0.5), s * 0.03, Paint()..color = NabilColors.ink);
    // Legs
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-s * 0.12, -s * 0.08, s * 0.1, s * 0.12),
        const Radius.circular(3),
      ),
      body,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.04, -s * 0.08, s * 0.1, s * 0.12),
        const Radius.circular(3),
      ),
      body,
    );
  }

  void _rabbit(Canvas canvas, double s) {
    final Paint body = Paint()..color = const Color(0xFFF2EDE6);
    final Paint pink = Paint()..color = const Color(0xFFFFB6C8);
    final Paint stroke = Paint()
      ..color = const Color(0xFF6A5A4A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, s * 0.03);
    // Ears
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-s * 0.05, -s * 0.72), width: s * 0.1, height: s * 0.35),
        const Radius.circular(8),
      ),
      body,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(s * 0.1, -s * 0.72), width: s * 0.1, height: s * 0.35),
        const Radius.circular(8),
      ),
      body,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(-s * 0.05, -s * 0.72), width: s * 0.04, height: s * 0.22),
        const Radius.circular(4),
      ),
      pink,
    );
    // Body + head
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, -s * 0.22), width: s * 0.38, height: s * 0.4),
      body,
    );
    canvas.drawCircle(Offset(s * 0.05, -s * 0.48), s * 0.18, body);
    canvas.drawCircle(Offset(s * 0.02, -s * 0.5), s * 0.025, Paint()..color = NabilColors.ink);
    canvas.drawCircle(Offset(s * 0.1, -s * 0.5), s * 0.025, Paint()..color = NabilColors.ink);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.14, -s * 0.44), width: s * 0.06, height: s * 0.04),
      pink,
    );
    canvas.drawCircle(Offset(-s * 0.12, -s * 0.18), s * 0.07, body); // fluff tail
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, -s * 0.22), width: s * 0.38, height: s * 0.4),
      stroke,
    );
  }

  void _squirrel(Canvas canvas, double s) {
    final Paint body = Paint()..color = const Color(0xFFC47A3A);
    final Paint belly = Paint()..color = const Color(0xFFFFE0B8);
    final Paint stroke = Paint()
      ..color = const Color(0xFF5B2A12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, s * 0.03);
    // Fluffy tail
    final Path tail = Path()
      ..moveTo(-s * 0.05, -s * 0.25)
      ..quadraticBezierTo(-s * 0.5, -s * 0.7, -s * 0.15, -s * 0.85)
      ..quadraticBezierTo(s * 0.05, -s * 0.55, -s * 0.02, -s * 0.2);
    canvas.drawPath(tail, body);
    canvas.drawPath(tail, stroke);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(0, -s * 0.22), width: s * 0.4, height: s * 0.38),
      body,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.02, -s * 0.18), width: s * 0.18, height: s * 0.18),
      belly,
    );
    canvas.drawCircle(Offset(s * 0.16, -s * 0.48), s * 0.16, body);
    // Ears
    canvas.drawCircle(Offset(s * 0.08, -s * 0.62), s * 0.07, body);
    canvas.drawCircle(Offset(s * 0.24, -s * 0.62), s * 0.07, body);
    canvas.drawCircle(Offset(s * 0.2, -s * 0.5), s * 0.025, Paint()..color = NabilColors.ink);
    canvas.drawCircle(Offset(s * 0.28, -s * 0.5), s * 0.025, Paint()..color = NabilColors.ink);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-s * 0.1, -s * 0.06, s * 0.09, s * 0.1),
        const Radius.circular(3),
      ),
      body,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.04, -s * 0.06, s * 0.09, s * 0.1),
        const Radius.circular(3),
      ),
      body,
    );
  }

  @override
  bool shouldRepaint(covariant _ScenePainter oldDelegate) {
    return oldDelegate.step.scene != step.scene;
  }
}

enum _Animal { fox, rabbit, squirrel }
