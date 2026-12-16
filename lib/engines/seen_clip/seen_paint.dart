import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'seen_math.dart';

/// Canvas port of the Letter س HTML `frame()` scene (no WebView).
///
/// Thaloub is **not** painted here — the production SVG rig is a Flame
/// component driven by [SeenThaloobMap].
abstract final class SeenScenePaint {
  static const Size design = Size(1280, 720);

  /// Legacy HTML `LP` stroke (kept for geometry / tooth reference).
  static Path letterPath() {
    return Path()
      ..moveTo(215, 14)
      ..lineTo(172, 14)
      ..cubicTo(165, -36, 115, -36, 108, 14)
      ..cubicTo(101, -36, 51, -36, 44, 14)
      ..cubicTo(37, -36, -13, -36, -20, 14)
      ..lineTo(-40, 14)
      ..cubicTo(-130, 14, -190, 30, -180, 80)
      ..cubicTo(-170, 125, -80, 112, 50, 102);
  }

  static void paintBackground(Canvas canvas, Size size) {
    final Rect r = Offset.zero & size;
    final Paint fill = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.16),
        radius: 1.1,
        colors: <Color>[
          Color(0xFFFFFBF0),
          Color(0xFFFFF1D6),
          Color(0xFFFFE2B8),
        ],
        stops: <double>[0, 0.6, 1],
      ).createShader(r);
    canvas.drawRect(r, fill);
  }

  static void paintFrame(
    Canvas canvas, {
    required double t,
    required double originX,
    TextStyle? cairo,
    /// Local time of an audio-armed pulse (≥0), or −1 when idle.
    double audioPulseT = -1,
  }) {
    canvas.save();
    canvas.translate(originX, 0);

    final SeenLetterPose L = SeenLetterPose.at(t);

    _bgs(canvas, t);
    _blob(canvas, t, L);
    _water(canvas, t);
    _letter(canvas, t, L, cairo, audioPulseT: audioPulseT);
    _rings(canvas, t, L, audioPulseT: audioPulseT);
    _dust(canvas, t);
    // Production Thaloub is rendered by [ThaloobFlameComponent] in the game.
    _fish(canvas, t);
    _splash(canvas, t);
    _tokens(canvas, t, L, cairo);
    _word(canvas, t, cairo);
    _ui(canvas, t, cairo);
    _confetti(canvas, t);

    canvas.restore();
  }

  /// Combined HTML timeline pulses + optional audio-driven pulse (same bump).
  static double letterPulseAmount(double t, double audioPulseT) {
    double pulse = 0;
    for (final double q in SeenMath.pulses) {
      pulse += SeenMath.bump(t, q);
    }
    if (audioPulseT >= 0) {
      pulse += SeenMath.bump(audioPulseT, 0);
    }
    return pulse;
  }

  static final List<(double, double, double, Color, double)> _bgShapes =
      <(double, double, double, Color, double)>[
    (70, 90, 120, Color(0xFFFFD966), 0.6),
    (210, 540, 90, Color(0xFFC9B2FF), 1),
    (120, 330, 70, Color(0xFF9FE3C4), 2),
    (1180, 110, 80, Color(0xFF9BD7FF), 3),
    (1200, 520, 150, Color(0xFFFFC08A), 0.4),
    (1050, 60, 70, Color(0xFF9FE3C4), 1),
    (1090, 360, 60, Color(0xFFFFB5CF), 2.5),
    (760, 670, 60, Color(0xFFFFD966), 1.4),
  ];

  static void _bgs(Canvas canvas, double t) {
    for (int i = 0; i < _bgShapes.length; i++) {
      final (double x, double y0, double d, Color c, double spin) =
          _bgShapes[i];
      final double p = SeenMath.spring(t, 0.15 + i * 0.07);
      if (p < 0.001) {
        continue;
      }
      final double y = y0 + math.sin(t * 1.1 + i) * 9;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * spin * 12 * math.pi / 180);
      canvas.scale(p);
      if (i.isOdd) {
        canvas.drawCircle(
          Offset.zero,
          d / 2,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = d * 0.2,
        );
      } else {
        canvas.drawCircle(
          Offset.zero,
          d / 2,
          Paint()..color = c.withValues(alpha: 0.55),
        );
      }
      canvas.restore();
    }
  }

  static void _blob(Canvas canvas, double t, SeenLetterPose L) {
    final double b = SeenMath.seg(t, 10.8, 11.6, SeenMath.easeInOutCubic);
    final Color fill;
    final double cx;
    final double cy;
    final double r;
    if (b > 0.5) {
      fill = const Color(0xFFE6DAFF);
      cx = L.x;
      cy = L.y;
      r = 260;
    } else if (t < 7.4) {
      fill = const Color(0xFFFFE7A0);
      cx = L.x + 100;
      cy = L.y;
      r = 300;
    } else {
      fill = const Color(0xFFFFD6E0);
      cx = L.x;
      cy = L.y;
      r = 260;
    }
    final double sc = SeenMath.spring(t, 0.6);
    if (sc < 0.01) {
      return;
    }
    canvas.drawCircle(
      Offset(cx, cy),
      r * sc,
      Paint()..color = fill,
    );
  }

  static void _letter(
    Canvas canvas,
    double t,
    SeenLetterPose L,
    TextStyle? cairo, {
    double audioPulseT = -1,
  }) {
    final double dr = SeenMath.seg(t, 0.3, 1.3, SeenMath.easeInOutCubic);
    if (dr < 0.01) {
      return;
    }
    final double pulse = letterPulseAmount(t, audioPulseT);
    final double S = L.s * (1 + 0.1 * pulse) * (0.55 + 0.45 * dr);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(L.x, L.y + 120 * L.s),
        width: 400 * L.s,
        height: 32,
      ),
      Paint()..color = const Color(0xFF1B1040).withValues(alpha: 0.15),
    );

    canvas.save();
    canvas.translate(L.x, L.y);
    canvas.scale(S);

    // Clear Cairo سَ — readable for young children (replaces ambiguous stroke).
    // Soft dual shadow (not a 6-layer extrusion) keeps purple style without jagged edges.
    final double fathaK = t > 1.35 ? SeenMath.spring(t, 1.35) : 0;
    final String glyph = fathaK > 0.15 ? 'سَ' : 'س';
    _drawSaGlyph(
      canvas,
      cairo,
      text: glyph,
      offset: const Offset(10, 14),
      color: const Color(0xFF3D1A8A).withValues(alpha: 0.35),
      size: 268,
    );
    _drawSaGlyph(
      canvas,
      cairo,
      text: glyph,
      offset: const Offset(5, 7),
      color: const Color(0xFF5326B5),
    );
    _drawSaGlyph(
      canvas,
      cairo,
      text: glyph,
      offset: Offset.zero,
      color: const Color(0xFF7B3FE4),
    );
    _drawSaGlyph(
      canvas,
      cairo,
      text: glyph,
      offset: const Offset(-3, -4),
      color: const Color(0xFFFFFFFF).withValues(alpha: 0.22),
      size: 252,
    );

    // Gold fatha highlight springs in on top of the font diacritic.
    if (fathaK > 0.01) {
      canvas.save();
      canvas.translate(22, -132);
      canvas.scale(fathaK);
      final Paint fathaShadow = Paint()
        ..color = const Color(0xFFD99A00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round;
      final Paint fatha = Paint()
        ..color = const Color(0xFFFFC93C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round;
      canvas.save();
      canvas.translate(2, 3);
      canvas.drawLine(const Offset(-22, 0), const Offset(22, -6), fathaShadow);
      canvas.restore();
      canvas.drawLine(const Offset(-22, 0), const Offset(22, -6), fatha);
      canvas.restore();
    }
    canvas.restore();
  }

  static void _drawSaGlyph(
    Canvas canvas,
    TextStyle? cairo, {
    required String text,
    required Offset offset,
    required Color color,
    double size = 260,
  }) {
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: text,
        style: (cairo ?? const TextStyle()).copyWith(
          fontSize: size,
          fontWeight: FontWeight.w900,
          color: color,
          height: 1.0,
          fontFamily: 'Cairo',
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout();
    tp.paint(canvas, Offset(offset.dx - tp.width / 2, offset.dy - tp.height / 2));
  }

  static void _rings(
    Canvas canvas,
    double t,
    SeenLetterPose L, {
    double audioPulseT = -1,
  }) {
    void ringAt(double u) {
      if (u <= 0 || u >= 1) {
        return;
      }
      canvas.drawCircle(
        Offset(L.x, L.y),
        90 + 260 * SeenMath.easeOutCubic(u),
        Paint()
          ..color = const Color(0xFF7B3FE4).withValues(alpha: 0.55 * (1 - u))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10,
      );
    }

    for (final double q in SeenMath.pulses) {
      ringAt(t - q);
    }
    if (audioPulseT >= 0) {
      ringAt(audioPulseT);
    }
  }

  static void _dust(Canvas canvas, double t) {
    for (int i = 0; i < 6; i++) {
      final double u = t - 3.1 - i * 0.05;
      if (u < 0 || u > 0.6) {
        continue;
      }
      canvas.drawCircle(
        Offset(900 + i * 14 + u * 60, 612 - u * 30),
        8 + u * 40,
        Paint()
          ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.7 * (1 - u / 0.6)),
      );
    }
  }

  static void _water(Canvas canvas, double t) {
    final double k =
        SeenMath.spring(t, 8.0) * (1 - SeenMath.seg(t, 10.8, 11.4));
    if (k < 0.02) {
      return;
    }
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(910, 670), width: 660 * k, height: 92),
      Paint()..color = const Color(0xFF1E8FE0).withValues(alpha: k),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(910, 660), width: 660 * k, height: 80),
      Paint()..color = const Color(0xFF35B5FF).withValues(alpha: k),
    );
    final Path wave = Path()..moveTo(700, 660);
    for (int i = 0; i < 4; i++) {
      final double x0 = 700.0 + i * 60;
      wave.quadraticBezierTo(x0 + 30, 650, x0 + 60, 660);
    }
    canvas.drawPath(
      wave,
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.6 * k)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  static void _fish(Canvas canvas, double t) {
    final double u = (t - 8.5) / 0.9;
    if (u < 0 || u > 1) {
      return;
    }
    final double x = 1060 - 300 * u;
    final double y = 650 - 1200 * u * (1 - u);
    final double dx = -300;
    final double dy = -1200 * (1 - 2 * u);
    final double a = math.atan2(-dy, -dx);

    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(a);
    canvas.scale(-1, 1);

    final Path tail = Path()
      ..moveTo(-48, 0)
      ..lineTo(-88, -28)
      ..lineTo(-88, 28)
      ..close();
    canvas.drawPath(tail, Paint()..color = const Color(0xFFFF8A3D));
    final Path fin = Path()
      ..moveTo(-10, -30)
      ..quadraticBezierTo(2, -54, 24, -30)
      ..close();
    canvas.drawPath(fin, Paint()..color = const Color(0xFFFF8A3D));
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 112, height: 64),
      Paint()..color = const Color(0xFF35B5FF),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 12), width: 80, height: 28),
      Paint()..color = const Color(0xFFBDEBFF),
    );
    canvas.drawCircle(
      const Offset(30, -8),
      10,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    canvas.drawCircle(
      const Offset(33, -8),
      5,
      Paint()..color = const Color(0xFF2A1B54),
    );
    canvas.drawPath(
      Path()
        ..moveTo(42, 12)
        ..quadraticBezierTo(50, 18, 56, 10),
      Paint()
        ..color = const Color(0xFF2A1B54)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  static void _splash(Canvas canvas, double t) {
    for (final (double t0, double sx) in <(double, double)>[(8.5, 1060), (9.4, 760)]) {
      final double u = t - t0;
      if (u < 0 || u > 0.8) {
        continue;
      }
      for (int i = 0; i < 9; i++) {
        final double v = 0.5 + (i % 3) * 0.3;
        canvas.drawCircle(
          Offset(sx + (i - 4) * 16, 650 - 260 * v * u + 380 * u * u),
          (8 - i % 3 * 2).toDouble(),
          Paint()
            ..color = const Color(0xFF9FDCFF).withValues(alpha: 1 - u / 0.8),
        );
      }
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(sx, 664),
          width: 2 * (30 + 180 * u),
          height: 2 * (6 + 14 * u),
        ),
        Paint()
          ..color = const Color(0xFFFFFFFF).withValues(alpha: 1 - u / 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
    }
  }

  static void _tokens(
    Canvas canvas,
    double t,
    SeenLetterPose L,
    TextStyle? cairo,
  ) {
    for (final double q in <double>[5.4, 6.2, 7.0]) {
      final double u = (t - q) / 0.9;
      if (u < 0 || u > 1) {
        continue;
      }
      final double k = SeenMath.easeInOutCubic(u);
      final double x = SeenMath.mix(L.x + 160, 900, k);
      final double y = SeenMath.mix(L.y - 110, 330, k) - math.sin(k * math.pi) * 50;
      final double sc = math.sin(u * math.pi) * 1.1 + 0.2;
      canvas.save();
      canvas.translate(x, y);
      canvas.scale(sc);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-62, -52, 124, 96),
          const Radius.circular(30),
        ),
        Paint()..color = const Color(0xFFFFFFFF),
      );
      _drawText(
        canvas,
        'سَ',
        Offset.zero,
        (cairo ?? const TextStyle()).copyWith(
          fontSize: 76,
          fontWeight: FontWeight.w900,
          color: const Color(0xFF7B3FE4),
          height: 1.2,
          fontFamily: 'Cairo',
        ),
      );
      canvas.restore();
    }
  }

  static void _word(Canvas canvas, double t, TextStyle? cairo) {
    final double k =
        SeenMath.spring(t, 9.6) * (1 - SeenMath.seg(t, 10.8, 11.3));
    if (k < 0.02) {
      return;
    }
    final double sc = k * (1 + 0.1 * SeenMath.bump(t, 9.9));
    canvas.save();
    canvas.translate(860, 300);
    canvas.scale(sc);
    // HTML: <tspan fill="#7B3FE4">س</tspan>مكة — purple س + dark rest.
    final TextPainter tp = TextPainter(
      text: TextSpan(
        style: (cairo ?? const TextStyle()).copyWith(
          fontSize: 170,
          fontWeight: FontWeight.w900,
          color: const Color(0xFF2A1B54),
          height: 1.1,
          fontFamily: 'Cairo',
        ),
        children: const <InlineSpan>[
          TextSpan(text: 'س', style: TextStyle(color: Color(0xFF7B3FE4))),
          TextSpan(text: 'مكة'),
        ],
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  static void _ui(Canvas canvas, double t, TextStyle? cairo) {
    double ty = -60 + 130 * SeenMath.seg(t, 1.5, 2, SeenMath.easeBack);
    if (t > 4.7) {
      ty -= 190 * SeenMath.seg(t, 4.7, 5, SeenMath.easeInCubic);
    }
    canvas.save();
    canvas.translate(1000, ty);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-190, -44, 380, 88),
        const Radius.circular(44),
      ),
      Paint()..color = const Color(0xFF7B3FE4),
    );
    _drawText(
      canvas,
      'حَرْفُ السِّين',
      Offset.zero,
      (cairo ?? const TextStyle()).copyWith(
        fontSize: 50,
        fontWeight: FontWeight.w900,
        color: const Color(0xFFFFFFFF),
        height: 1.3,
        fontFamily: 'Cairo',
      ),
    );
    canvas.restore();

    if (t <= 12.9) {
      return;
    }
    final bool ok = t >= 14.4;
    final double s = SeenMath.spring(t, 12.9) *
        (ok ? 1 + 0.1 * SeenMath.bump(t, 14.4) : 1);
    canvas.save();
    canvas.translate(640, 70);
    canvas.scale(s);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-230, -48, 460, 96),
        const Radius.circular(48),
      ),
      Paint()..color = Color(ok ? 0xFF13A777 : 0xFF7B3FE4),
    );
    _drawText(
      canvas,
      ok ? 'ممتاز!' : 'دَوْرُكَ الآن!',
      Offset.zero,
      (cairo ?? const TextStyle()).copyWith(
        fontSize: 54,
        fontWeight: FontWeight.w900,
        color: const Color(0xFFFFFFFF),
        height: 1.3,
        fontFamily: 'Cairo',
      ),
    );
    canvas.restore();

    final double p = SeenMath.clamp((t - 13) / 1.4, 0, 1);
    final double micS = math.max(0.01, SeenMath.spring(t, 12.9));
    canvas.save();
    canvas.translate(1140, 590);
    canvas.scale(micS);
    canvas.drawCircle(Offset.zero, 62, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(
      Offset.zero,
      46,
      Paint()
        ..color = const Color(0xFFE4D6FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );
    canvas.save();
    canvas.rotate(-math.pi / 2);
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: 46),
      0,
      2 * math.pi * p,
      false,
      Paint()
        ..color = const Color(0xFF7B3FE4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
    if (ok) {
      final Path check = Path()
        ..moveTo(-22, 2)
        ..lineTo(-7, 17)
        ..lineTo(23, -15);
      canvas.drawPath(
        check,
        Paint()
          ..color = const Color(0xFF13A777)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-10, -28, 20, 36),
          const Radius.circular(10),
        ),
        Paint()..color = const Color(0xFF7B3FE4),
      );
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(0, -2), width: 40, height: 40),
        0.15,
        math.pi - 0.3,
        false,
        Paint()
          ..color = const Color(0xFF7B3FE4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        const Offset(0, 18),
        const Offset(0, 28),
        Paint()
          ..color = const Color(0xFF7B3FE4)
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  static void _confetti(Canvas canvas, double t) {
    final double u = t - 14.4;
    if (u < 0) {
      return;
    }
    const List<Color> cols = <Color>[
      Color(0xFFFFC93C),
      Color(0xFF7B3FE4),
      Color(0xFF13A777),
      Color(0xFFFF7A18),
      Color(0xFFFF6FA8),
      Color(0xFF52C8FF),
    ];
    for (int i = 0; i < 44; i++) {
      final double a = i * 2.399;
      final double x = 640 + math.cos(a) * (120 + (i * 37) % 260) * u * 1.6;
      final double y = 300 - (280 + (i * 53) % 240) * u + 640 * u * u;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate((i * 40 + u * 500) * math.pi / 180);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6, -9, 12, 18),
          const Radius.circular(3),
        ),
        Paint()..color = cols[i % 6],
      );
      canvas.restore();
    }
  }

  static void _drawText(Canvas canvas, String text, Offset c, TextStyle style) {
    final TextPainter tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    )..layout();
    tp.paint(canvas, Offset(c.dx - tp.width / 2, c.dy - tp.height / 2));
  }
}
