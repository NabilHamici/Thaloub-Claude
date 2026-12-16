import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'clip_constants.dart';
import 'clip_easing.dart';
import 'clip_particles.dart';

/// Stateless painters for the clip intro (HTML `renderClip` visuals).
class ClipScenePaint {
  ClipScenePaint(this.canvas, {this.stageW = 1280});

  final Canvas canvas;

  /// Visible design-space width (grows past 1280 on wide phones).
  final double stageW;
  double get midX => stageW * 0.5;

  static Path? _letterPathCache;
  static double? _letterLenCache;

  static Path letterPath() {
    return _letterPathCache ??= Path()
      ..moveTo(124, -176)
      ..cubicTo(148, -56, 128, 46, 62, 106)
      ..cubicTo(2, 160, -92, 164, -146, 122);
  }

  static double letterLen() {
    if (_letterLenCache != null) {
      return _letterLenCache!;
    }
    final ui.PathMetric? m = letterPath().computeMetrics().isEmpty
        ? null
        : letterPath().computeMetrics().first;
    _letterLenCache = m?.length ?? ClipConst.letterLenFallback;
    return _letterLenCache!;
  }

  void background() {
    final Paint bg = Paint()
      ..shader = ui.Gradient.radial(
        Offset(midX, 300),
        math.max(700, stageW * 0.55),
        const <Color>[
          Color(0xFFFFFBF0),
          Color(0xFFFFF1D6),
          Color(0xFFFFE2B8),
        ],
        const <double>[0, 0.6, 1],
      );
    canvas.drawRect(Rect.fromLTWH(-40, -40, stageW + 80, 800), bg);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(midX, 650),
        width: math.max(1960, stageW * 1.5),
        height: 240,
      ),
      Paint()..color = const Color(0x47FFC27A),
    );
  }

  void shapes(double t, ClipCam cam) {
    for (int i = 0; i < ClipConst.shapes.length; i++) {
      final (String kind, double x, double y, double z, Color c, double par,
          double spin) = ClipConst.shapes[i];
      final double pop = spring(t, 0.15 + i * 0.07, 12, 6);
      final double fl = math.sin(t * 1.1 + i) * 9;
      final double px = x + (640 - cam.cx) * par * 0.35;
      final double py = y + fl + (360 - cam.cy) * par * 0.35;
      final double sc = pop * (1 + (cam.z - 1) * par);
      if (sc <= 0.001) {
        continue;
      }
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate((t * spin * 12 + i * 40) * math.pi / 180);
      canvas.scale(sc);
      _drawShape(kind, z, c);
      canvas.restore();
    }
  }

  void _drawShape(String kind, double z, Color c) {
    final Paint fill = Paint()..color = c;
    switch (kind) {
      case 'c':
        canvas.drawCircle(Offset.zero, z / 2, fill);
      case 'r':
        canvas.drawCircle(
          Offset.zero,
          z / 2,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = z * 0.2,
        );
      case 't':
        final Path tri = Path()
          ..moveTo(-z / 2, z / 2)
          ..lineTo(z / 2, z / 2)
          ..lineTo(0, -z / 2)
          ..close();
        canvas.drawPath(tri, fill);
        canvas.drawPath(
          tri,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10
            ..strokeJoin = StrokeJoin.round,
        );
      case 'p':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: z, height: z * 0.28),
            Radius.circular(z * 0.14),
          ),
          fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: z * 0.28, height: z),
            Radius.circular(z * 0.14),
          ),
          fill,
        );
      case 's':
        final Path star = Path();
        for (int q = 0; q < 10; q++) {
          final double a = -math.pi / 2 + q * math.pi / 5;
          final double r = q.isOdd ? z * 0.22 : z * 0.5;
          final Offset o = Offset(math.cos(a) * r, math.sin(a) * r);
          if (q == 0) {
            star.moveTo(o.dx, o.dy);
          } else {
            star.lineTo(o.dx, o.dy);
          }
        }
        star.close();
        canvas.drawPath(star, fill);
        canvas.drawPath(
          star,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = 6
            ..strokeJoin = StrokeJoin.round,
        );
      case 'w':
        final Path wave = Path()
          ..moveTo(-z / 2, 0)
          ..quadraticBezierTo(-z / 2 + z / 8, -z / 4, -z / 2 + z / 4, 0)
          ..quadraticBezierTo(-z / 2 + 3 * z / 8, z / 4, 0, 0)
          ..quadraticBezierTo(z / 8, -z / 4, z / 4, 0)
          ..quadraticBezierTo(3 * z / 8, z / 4, z / 2, 0);
        canvas.drawPath(
          wave,
          Paint()
            ..color = c
            ..style = PaintingStyle.stroke
            ..strokeWidth = 14
            ..strokeCap = StrokeCap.round,
        );
      case 'd':
        for (final double x in <double>[-z / 3, 0, z / 3]) {
          canvas.drawCircle(Offset(x, 0), 9, fill);
        }
    }
  }

  void blob(double t, int sh) {
    double bt0 = 1.0;
    double bx = 520;
    double by = 365;
    double br = 270;
    Color bc = const Color(0xFFFFE7A0);
    if (sh == 3) {
      bt0 = 8.2;
      bx = 640;
      by = 310;
      br = 310;
      bc = const Color(0xFFFFD6E0);
    } else if (sh == 4) {
      bt0 = 11.6;
      bx = 880;
      by = 350;
      br = 285;
      bc = const Color(0xFFE6DAFF);
    } else if (sh == 2) {
      bt0 = 1.0;
    }
    final double r =
        math.max(0, br * spring(t, bt0, 10, 6) * (1 + 0.02 * math.sin(t * 2)));
    canvas.drawCircle(Offset(bx, by), r, Paint()..color = bc);
  }

  void letter(double t, int sh) {
    final bool show = sh != 3 && t > 0.28;
    if (!show) {
      return;
    }
    double lx = 520;
    double ly = 365;
    double sc2 = 1;
    double rot = 0;
    final double draw = seg(t, 0.3, 1.25, ClipE.io);
    double pulse = 0;
    for (final double p in ClipConst.pulses) {
      pulse += bump(t, p);
    }
    final double fill = spring(t, 1.3, 13, 6);
    if (sh == 4) {
      lx = 880;
      ly = 360;
      sc2 = 0.88 * spring(t, 11.6, 12, 6);
    } else if (sh == 1 && t < 1.3) {
      sc2 = 1;
    } else if (sh == 1) {
      sc2 = 0.9 + 0.1 * fill;
    }
    sc2 *= 1 + 0.12 * pulse;
    if (t > 14.4) {
      rot = math.sin((t - 14.4) * 14) * 8 * math.exp(-(t - 14.4) * 3);
    }

    // Shadow
    final double shadowOp = 0.16 * clipClamp((t - 0.5) * 2);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(lx, 592),
        width: 380 * math.min(1, sc2),
        height: 34,
      ),
      Paint()..color = Color.fromRGBO(27, 16, 64, shadowOp),
    );

    canvas.save();
    canvas.translate(lx, ly);
    canvas.rotate(rot * math.pi / 180);
    canvas.scale(math.max(0.001, sc2));

    final Path full = letterPath();
    final double len = letterLen();
    final double dash = (len + 60) * (1 - draw);
    final Path visible = _dashed(full, len, dash);

    // Extruded depth (#5326B5)
    for (int i = 6; i >= 1; i--) {
      canvas.save();
      canvas.translate(i * 3.0, i * 5.0);
      canvas.drawPath(
        visible,
        Paint()
          ..color = const Color(0xFF5326B5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 108
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.restore();
    }
    // Main stroke
    canvas.drawPath(
      visible,
      Paint()
        ..color = const Color(0xFF7B3FE4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 108
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    // White highlight
    canvas.save();
    canvas.translate(-20, -6);
    canvas.drawPath(
      visible,
      Paint()
        ..color = const Color(0x4DFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    // Fatha
    final double fathaT = sh == 4 ? 11.7 : 1.35;
    final double fSpring = spring(t, fathaT, 14, 6);
    final double fScale = (sh == 1 && t < 1.3) ? 0.001 : 1;
    canvas.save();
    canvas.translate(0, -40 * (1 - fSpring));
    canvas.scale(fScale);
    for (int j = 5; j >= 1; j--) {
      canvas.drawLine(
        Offset(72 + j * 2, -262 + j * 3),
        Offset(158 + j * 2, -292 + j * 3),
        Paint()
          ..color = const Color(0xFFD99A00)
          ..strokeWidth = 34
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.drawLine(
      const Offset(72, -262),
      const Offset(158, -292),
      Paint()
        ..color = const Color(0xFFFFC93C)
        ..strokeWidth = 34
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    // Sparks
    if (sh != 3) {
      final double spOp = clipClamp((t - 1.3) * 3);
      final Paint spark = Paint()..color = Color.fromRGBO(255, 201, 60, spOp);
      for (final (double sx, double sy, double sr) in <(double, double, double)>[
        (-170, -190, 16),
        (200, 150, 11),
        (-190, 120, 9),
      ]) {
        canvas.drawPath(_spark(sr).shift(Offset(sx, sy)), spark);
      }
    }
    canvas.restore();

    // Rings
    int ri = 0;
    for (final double rt in ClipConst.ringT) {
      final double u = (t - rt) / 1.0;
      if (u > 0 && u < 1 && ri < 3) {
        canvas.drawCircle(
          Offset(lx, ly),
          90 + 260 * ClipE.easeOut(u),
          Paint()
            ..color = Color.fromRGBO(123, 63, 228, 0.55 * (1 - u))
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10,
        );
        ri++;
      }
    }
  }

  Path _dashed(Path full, double len, double offset) {
    if (offset <= 0) {
      return full;
    }
    if (offset >= len + 60) {
      return Path();
    }
    final double visibleLen = math.max(0, len - offset);
    final Path out = Path();
    for (final ui.PathMetric m in full.computeMetrics()) {
      out.addPath(m.extractPath(0, visibleLen.clamp(0, m.length)), Offset.zero);
    }
    return out;
  }

  Path _spark(double s) {
    return Path()
      ..moveTo(0, -s)
      ..lineTo(s * 0.28, -s * 0.28)
      ..lineTo(s, 0)
      ..lineTo(s * 0.28, s * 0.28)
      ..lineTo(0, s)
      ..lineTo(-s * 0.28, s * 0.28)
      ..lineTo(-s, 0)
      ..lineTo(-s * 0.28, -s * 0.28)
      ..close();
  }

  void fruitAndWord(double t, int sh) {
    if (sh != 3) {
      return;
    }
    final double fd = t - 8.45;
    double fy;
    double sqx = 1;
    double sqy = 1;
    if (fd < 0) {
      fy = -400;
    } else {
      fy = -300 + (300 + 310) * ClipE.easeIn(clipClamp(fd / 0.35));
      final bool land = fd > 0.35;
      if (land) {
        fy = 310;
        final double u2 = fd - 0.35;
        final double d = math.exp(-7 * u2) * math.cos(u2 * 20);
        sqx = 1 + 0.22 * d;
        sqy = 1 - 0.22 * d;
      }
    }
    final double wob = t > 9.5
        ? math.sin((t - 9.5) * 10) * 3 * math.exp(-(t - 9.5) * 1.5)
        : 0;

    canvas.save();
    canvas.translate(640, fy);
    canvas.rotate(wob * math.pi / 180);
    canvas.scale(sqx, sqy);
    _drawPomegranate();
    canvas.restore();

    // Word card
    const double wr1 = 150;
    const double wr2 = 380;
    const double xr = 640 + (wr1 + wr2) / 2;
    const double wy = 600;
    final double wr = spring(t, 9.0, 13, 6);
    final double ccx = xr - wr1 / 2;
    final double wrScale = math.max(0.001, wr * (1 + 0.18 * bump(t, 9.5)));

    // clip wipe for مّانة
    final double cr = seg(t, 9.12, 9.6, ClipE.easeOut);
    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(
        xr - wr1 + 10 - (wr2 + 40) * cr,
        wy - 140,
        (wr2 + 40) * cr,
        200,
      ),
    );
    _drawText('مّانة', xr - wr1, wy - 90, 132, const Color(0xFF2A1B54),
        anchorEnd: true);
    canvas.restore();

    canvas.save();
    canvas.translate(ccx, wy - 50);
    canvas.scale(wrScale);
    canvas.translate(-ccx, -(wy - 50));
    _drawText('رُ', xr, wy - 90, 132, const Color(0xFF7B3FE4), anchorEnd: true);
    canvas.restore();

    final double hbw = wr1 * spring(t, 9.4, 12, 7);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(xr - wr1 / 2, wy + 24),
          width: math.max(0, hbw),
          height: 16,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFFFC93C),
    );

    if (t > 9.5 && t < 10.5) {
      final double ru = (t - 9.5) / 1.0;
      canvas.drawCircle(
        Offset(ccx, wy - 50),
        60 + 170 * ClipE.easeOut(ru),
        Paint()
          ..color = Color.fromRGBO(123, 63, 228, 0.5 * (1 - ru))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10,
      );
    }
  }

  void _drawPomegranate() {
    // Shadow
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 128), width: 240, height: 28),
      Paint()..color = const Color(0x291B1040),
    );
    // Crown
    final Path crown = Path()
      ..moveTo(-30, -108)
      ..lineTo(-24, -152)
      ..lineTo(-10, -122)
      ..lineTo(0, -160)
      ..lineTo(10, -122)
      ..lineTo(24, -152)
      ..lineTo(30, -108)
      ..close();
    canvas.drawPath(
      crown,
      Paint()
        ..color = const Color(0xFFB5172F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(crown, Paint()..color = const Color(0xFFB5172F));
    // Body
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 8), width: 256, height: 236),
      Paint()..color = const Color(0xFFB5172F),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-6, 2), width: 244, height: 224),
      Paint()..color = const Color(0xFFE8344E),
    );
    canvas.drawPath(
      Path()
        ..moveTo(-84, -42)
        ..cubicTo(-70, -78, -40, -92, -10, -92),
      Paint()
        ..color = const Color(0xBFFFB3BE)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round,
    );
    final Paint seed = Paint()..color = const Color(0xE6FFD0D6);
    for (final Offset o in <Offset>[
      const Offset(-52, 52),
      const Offset(8, 78),
      const Offset(62, 40),
      const Offset(34, 0),
      const Offset(-18, 22),
    ]) {
      canvas.drawCircle(o, o.dx.abs() > 30 ? 7 : 6, seed);
    }
    canvas.drawPath(
      Path()
        ..moveTo(-6, -124)
        ..cubicTo(-4, -150, 8, -170, 30, -178)
        ..cubicTo(34, -154, 22, -134, -6, -124)
        ..close(),
      Paint()..color = const Color(0xFF2E9B58),
    );
  }

  void wavesAndToken(double t, int sh) {
    if (sh != 2) {
      return;
    }
    double tokOp = 0;
    double tokScale = 0.001;
    for (final double p in <double>[5.4, 6.2, 7.0]) {
      for (int j = 0; j < 3; j++) {
        final double u3 = (t - p - j * 0.13) / 0.7;
        if (u3 > 0 && u3 < 1) {
          canvas.save();
          canvas.translate(900 - 30 - 190 * ClipE.easeOut(u3), 372);
          canvas.scale(0.7 + u3 * 1.1);
          canvas.drawPath(
            Path()
              ..moveTo(0, -30)
              ..quadraticBezierTo(-22, 0, 0, 30),
            Paint()
              ..color = Color.fromRGBO(255, 201, 60, 1 - u3)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 10
              ..strokeCap = StrokeCap.round,
          );
          canvas.restore();
        }
      }
      final double tu = t - p;
      if (tu > 0 && tu < 0.9) {
        tokOp = 1;
        final double ts = spring(t, p, 16, 8) *
            (tu > 0.65 ? 1 - (tu - 0.65) / 0.25 : 1);
        tokScale = math.max(0.001, ts);
      }
    }
    if (tokOp > 0) {
      canvas.save();
      canvas.translate(790, 235);
      canvas.scale(tokScale);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-70, -62, 140, 110),
          const Radius.circular(34),
        ),
        Paint()..color = const Color(0xFFFFFFFF),
      );
      final Path tail = Path()
        ..moveTo(-14, 46)
        ..lineTo(0, 70)
        ..lineTo(14, 46)
        ..close();
      canvas.drawPath(tail, Paint()..color = const Color(0xFFFFFFFF));
      _drawText('رَ', 0, -30, 86, const Color(0xFF7B3FE4));
      canvas.restore();
    }
  }

  void uiChrome(double t) {
    // Shift authored 1280 chrome so it stays centred on the expanded stage.
    final double ox = midX - 640;
    // Title حَرْفُ الرَّاء
    final double ty = -60 +
        130 * seg(t, 1.5, 2.0, ClipE.back) -
        (t > 4.7 ? 180 * seg(t, 4.7, 5.0, ClipE.easeIn) : 0);
    canvas.save();
    canvas.translate(930 + ox, ty);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-190, -44, 380, 88),
        const Radius.circular(44),
      ),
      Paint()..color = const Color(0xFF7B3FE4),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-190, -44, 380, 88),
        const Radius.circular(44),
      ),
      Paint()
        ..color = const Color(0x80FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    _drawText('حَرْفُ الرَّاء', 0, -22, 52, const Color(0xFFFFFFFF));
    canvas.restore();

    // Caption
    if (t > 11.9 && t < 15.5) {
      final double cs = spring(t, 11.9, 14, 7);
      final String txt = t < 14.4 ? 'دَوْرُكَ الآن!' : 'ممتاز!';
      final Color fill =
          t < 14.4 ? const Color(0xFF7B3FE4) : const Color(0xFF13A777);
      final double sc =
          math.max(0.001, t < 14.4 ? cs : 1 + 0.1 * bump(t, 14.4));
      canvas.save();
      canvas.translate(midX, 70);
      canvas.scale(sc);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-230, -48, 460, 96),
          const Radius.circular(48),
        ),
        Paint()..color = fill,
      );
      _drawText(txt, 0, -24, 54, const Color(0xFFFFFFFF));
      canvas.restore();
    }

    // Mic
    if (t > 12.0 && t < 15.5) {
      final double mp = clipClamp((t - 12.4) / 2.0);
      final double ms2 = spring(t, 12.0, 14, 7) *
          (1 +
              (t < 14.4 ? 0.04 * math.sin(t * 9) : 0) +
              (t >= 14.4 ? 0.12 * bump(t, 14.4) : 0));
      canvas.save();
      canvas.translate(880 + ox, 636);
      canvas.scale(math.max(0.001, ms2));
      canvas.drawCircle(Offset.zero, 62, Paint()..color = const Color(0xFFFFFFFF));
      canvas.drawCircle(
        Offset.zero,
        54,
        Paint()
          ..color = const Color(0xFFE4D6FF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9,
      );
      // Progress ring
      final Paint ring = Paint()
        ..color = const Color(0xFF7B3FE4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: 54),
        -math.pi / 2,
        2 * math.pi * mp,
        false,
        ring,
      );
      if (t < 14.4) {
        // Mic icon
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(-11, -30, 22, 38),
            const Radius.circular(11),
          ),
          Paint()..color = const Color(0xFF7B3FE4),
        );
        canvas.drawPath(
          Path()
            ..moveTo(-22, -2)
            ..arcToPoint(const Offset(22, -2), radius: const Radius.circular(22))
            ..moveTo(0, 20)
            ..lineTo(0, 32),
          Paint()
            ..color = const Color(0xFF7B3FE4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawPath(
          Path()
            ..moveTo(-24, 2)
            ..lineTo(-8, 18)
            ..lineTo(24, -16),
          Paint()
            ..color = const Color(0xFF13A777)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 12
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
      canvas.restore();
    }

    // Home affordance
    canvas.drawCircle(
      const Offset(60, 60),
      28,
      Paint()..color = const Color(0x662A1B54),
    );
  }

  void stingers(double q) {
    if (q <= 0 || q >= HtmlStinger.qEnd) {
      return;
    }
    // HTML span is 1700 on a 1280 stage. Wider phones use the same
    // easing and stagger, with the span grown so the bands still cover.
    final double span = math.max(1700.0, stageW + 420);
    final double skew = HtmlStinger.skewTan();
    for (int i = 0; i < 3; i++) {
      final double x = HtmlStinger.bandX(q, i, span);
      canvas.save();
      canvas.translate(x, 0);
      canvas.skew(skew, 0);
      canvas.drawRect(
        Rect.fromLTWH(-210, -60, span, 840),
        Paint()..color = ClipConst.bands[i],
      );
      canvas.restore();
    }
  }

  /// HTML sound ring. Hero: r = 90+260·out(u), opacity 0.55·(1-u).
  /// Word letter: r = 60+170·out(u), opacity 0.50·(1-u). `u` is seconds
  /// since the pulse, visible on (0, 1).
  void htmlSoundRing(
    double x,
    double y,
    double u, {
    double startR = 90,
    double grow = 260,
    double alpha = 0.55,
  }) {
    if (u <= 0 || u >= 1) {
      return;
    }
    canvas.drawCircle(
      Offset(x, y),
      startR + grow * ClipE.easeOut(u),
      Paint()
        ..color = Color.fromRGBO(123, 63, 228, alpha * (1 - u))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10,
    );
  }

  /// Scene 1 hero ر — path letter at [x],[y].
  ///
  /// [pulseScale] is [htmlLetterPulseScale] (HTML `1+.12*bump`). The ring is
  /// outside that scale, matching `#rings` beside `#letterG`.
  void introLetterAt(
    double x,
    double y,
    double scale,
    double revealT, {
    double pulseScale = 1,
    double ringU = -1,
    double rotationDeg = 0,
  }) {
    canvas.save();
    canvas.translate(x, y);
    if (rotationDeg != 0) {
      canvas.rotate(rotationDeg * math.pi / 180);
    }
    canvas.scale(math.max(0.001, scale));
    htmlSoundRing(0, 0, ringU);
    canvas.scale(math.max(0.001, pulseScale));
    canvas.translate(-520, -365);
    letter(revealT, 1);
    canvas.restore();
  }

  /// Scene 2 — gold disc stays put. Only رَ uses the HTML letter bump.
  /// [blobBreath] is the HTML blob `1+.02*sin(t*2)`, not the letter pulse.
  void soundLetterAt(
    double x,
    double y, {
    double pulseScale = 1,
    double ringU = -1,
    double blobBreath = 1,
  }) {
    canvas.save();
    canvas.translate(x, y);
    final double radius = 188 * blobBreath;
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()..color = const Color(0xFFFFE7A0),
    );
    canvas.drawCircle(
      Offset.zero,
      radius,
      Paint()
        ..color = const Color(0xFFFFC93C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8,
    );
    const double top = -118;
    final TextPainter glyph =
        _layoutText(IntroExampleWord.lead, 210, const Color(0xFF7B3FE4));
    final Offset pivot = Offset(0, top + glyph.height / 2);
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.scale(pulseScale);
    canvas.translate(-pivot.dx, -pivot.dy);
    glyph.paint(canvas, Offset(-glyph.width / 2, top));
    canvas.restore();
    htmlSoundRing(0, 0, ringU);
    canvas.restore();
  }

  /// Scene 3 — pointing board. Only the first letter رَ takes the HTML bump.
  /// سَمَ, the board, and the underline stay still.
  void exampleBoardAt(
    double x,
    double y,
    double intro, {
    double leadScale = 1,
    double ringU = -1,
  }) {
    final double s = math.max(0.001, intro);
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(s);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-250, -150, 500, 280),
        const Radius.circular(36),
      ),
      Paint()..color = const Color(0xFF8A5A2B),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-232, -134, 464, 248),
        const Radius.circular(28),
      ),
      Paint()..color = const Color(0xFFFFF6E4),
    );
    // Pointer stick toward Thaloub (standing to the right of the board).
    canvas.drawLine(
      const Offset(210, -10),
      const Offset(310, -70),
      Paint()
        ..color = const Color(0xFF8A5A2B)
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      const Offset(318, -78),
      12,
      Paint()..color = const Color(0xFF5C3A1E),
    );
    _paintExampleWord(leadScale, ringU);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: const Offset(0, 96),
          width: 180,
          height: 12,
        ),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFFFC93C),
    );
    canvas.restore();
  }

  /// RTL رَسَمَ. ر is rightmost. Only that cluster is scaled.
  void _paintExampleWord(double leadScale, double ringU) {
    const double top = -88;
    const double size = 108;
    const Color ink = Color(0xFF7B3FE4);
    final TextPainter lead = _layoutText(IntroExampleWord.lead, size, ink);
    final TextPainter rest = _layoutText(IntroExampleWord.rest, size, ink);
    final double total = lead.width + rest.width;
    final double left = -total / 2;
    rest.paint(canvas, Offset(left, top));
    final double leadLeft = left + rest.width;
    final Offset pivot = Offset(leadLeft + lead.width / 2, top + lead.height / 2);
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.scale(leadScale);
    canvas.translate(-pivot.dx, -pivot.dy);
    lead.paint(canvas, Offset(leadLeft, top));
    canvas.restore();
    // HTML word ring is smaller than the hero ring, same ease-out.
    htmlSoundRing(pivot.dx, pivot.dy, ringU, startR: 60, grow: 170, alpha: 0.5);
  }

  /// Scene 4 card. The path letter sits on the HTML lavender blob (`#E6DAFF`,
  /// r=285). [pulseScale] and [ringU] are the shared HTML bump and ring.
  /// [rotationDeg] is [htmlSuccessLetterRotation]. [success] swaps the caption
  /// to «ممتاز!» and the mic glyph to the check. The mic is a drawing, not a
  /// recorder: the HTML listen-meter is not filled.
  void scene4Card({
    required double letterX,
    required double pulseScale,
    required double ringU,
    required double rotationDeg,
    required double decorT,
    required bool success,
    required double successU,
  }) {
    final double breath = 1 + 0.02 * math.sin(decorT * 2);
    canvas.drawCircle(
      Offset(letterX, 350),
      285 * breath,
      Paint()..color = const Color(0xFFE6DAFF),
    );
    // Ring in world units, behind the glyph, not inside the 0.88 scale.
    htmlSoundRing(letterX, 360, ringU);
    introLetterAt(
      letterX,
      360,
      0.88,
      2.4,
      pulseScale: pulseScale,
      ringU: -1,
      rotationDeg: rotationDeg,
    );
    _scene4Caption(success, successU);
    _scene4Mic(letterX, decorT, success, successU);
  }

  void _scene4Caption(bool success, double successU) {
    final double sc = success ? htmlSuccessCaptionScale(successU) : 1;
    canvas.save();
    canvas.translate(midX, 70);
    canvas.scale(math.max(0.001, sc));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-230, -48, 460, 96),
        const Radius.circular(48),
      ),
      Paint()
        ..color = success ? const Color(0xFF13A777) : const Color(0xFF7B3FE4),
    );
    _drawText(
      success ? 'ممتاز!' : 'دَوْرُكَ الآن!',
      0,
      -24,
      54,
      const Color(0xFFFFFFFF),
    );
    canvas.restore();
  }

  void _scene4Mic(
    double letterX,
    double decorT,
    bool success,
    double successU,
  ) {
    final double sc = success
        ? 1 + 0.12 * bump(successU, 0)
        : 1 + 0.04 * math.sin(decorT * 9);
    canvas.save();
    canvas.translate(letterX, 636);
    canvas.scale(math.max(0.001, sc));
    canvas.drawCircle(
      Offset.zero,
      62,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    canvas.drawCircle(
      Offset.zero,
      54,
      Paint()
        ..color = const Color(0xFFE4D6FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9,
    );
    if (success) {
      canvas.drawPath(
        Path()
          ..moveTo(-24, 2)
          ..lineTo(-8, 18)
          ..lineTo(24, -16),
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
          const Rect.fromLTWH(-11, -30, 22, 38),
          const Radius.circular(11),
        ),
        Paint()..color = const Color(0xFF7B3FE4),
      );
      canvas.drawPath(
        Path()
          ..moveTo(-22, -2)
          ..arcToPoint(
            const Offset(22, -2),
            radius: const Radius.circular(22),
          )
          ..moveTo(0, 20)
          ..lineTo(0, 32),
        Paint()
          ..color = const Color(0xFF7B3FE4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  /// Home button only — drawn as geometry so it does not depend on a glyph.
  void introHome({double radius = 36}) {
    const Offset c = Offset(78, 72);
    canvas.drawCircle(c, radius, Paint()..color = const Color(0xCC2A1B54));
    final double s = radius * 0.42;
    final Paint ink = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.5, radius * 0.1)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - s, c.dy - s * 0.05)
        ..lineTo(c.dx, c.dy - s)
        ..lineTo(c.dx + s, c.dy - s * 0.05),
      ink,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(c.dx, c.dy + s * 0.38),
          width: s * 1.2,
          height: s * 0.85,
        ),
        Radius.circular(s * 0.12),
      ),
      ink,
    );
  }

  void applyCamera(ClipCam cam, void Function() draw) {
    canvas.save();
    canvas.translate(midX, 360);
    canvas.scale(cam.z);
    canvas.translate(-cam.cx, -cam.cy);
    draw();
    canvas.restore();
  }

  TextPainter _layoutText(String text, double size, Color color) {
    return TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontFamily: 'Cairo',
          fontFamilyFallback: const <String>[
            'NotoNaskhArabic',
            'NotoKufiArabic',
            'Tajawal',
          ],
          fontSize: size,
          fontWeight: FontWeight.w800,
          height: 1.4,
        ),
      ),
      textDirection: TextDirection.rtl,
    )..layout(maxWidth: 900);
  }

  void _drawText(
    String text,
    double x,
    double y,
    double size,
    Color color, {
    bool anchorEnd = false,
  }) {
    final TextPainter tp = _layoutText(text, size, color);
    final double dx = anchorEnd ? x - tp.width : x - tp.width / 2;
    tp.paint(canvas, Offset(dx, y));
  }
}

/// Approved example word. ر does not join, so the split matches رَسَمَ.
abstract final class IntroExampleWord {
  static const String lead = 'رَ';
  static const String rest = 'سَمَ';
  static const String full = '$lead$rest';
}

/// Render particles helper used by the game layer.
void paintClipParticles(Canvas canvas, ClipParticles parts) =>
    parts.render(canvas);
