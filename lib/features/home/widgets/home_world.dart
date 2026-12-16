import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../design_system/tokens/nabil_colors.dart';
import '../../../design_system/tokens/nabil_typography.dart';

/// Home's living world, painted in layers behind the cards:
/// sky → nebula → stars (twinkle) → shooting star → planets → floating
/// letter islands → far / near hills with glowing flowers.
///
/// One slow controller drives every layer; all motion is small and calm so
/// it never competes with the cards. Reduce motion: a still frame.
class HomeWorldBackground extends StatefulWidget {
  const HomeWorldBackground({super.key, this.reduceMotion = false, this.zoneRight = 0.36});

  final bool reduceMotion;

  /// Where Thaloub's zone ends (fraction of the width): islands and the
  /// big planet stay inside it, the card side stays calm.
  final double zoneRight;

  @override
  State<HomeWorldBackground> createState() => _HomeWorldBackgroundState();
}

class _HomeWorldBackgroundState extends State<HomeWorldBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 24));

  @override
  void initState() {
    super.initState();
    if (!widget.reduceMotion) {
      _t.repeat();
    } else {
      _t.value = 0.3;
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _WorldPainter(t: _t, zoneRight: widget.zoneRight),
        size: Size.infinite,
      ),
    );
  }
}

class _WorldPainter extends CustomPainter {
  _WorldPainter({required this.t, required this.zoneRight}) : super(repaint: t);

  final Animation<double> t;
  final double zoneRight;

  /// Seconds into the 24 s cycle.
  double get s => t.value * 24;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width, h = size.height;
    final Rect all = Offset.zero & size;

    // 1. Sky: deep night at the top, violet in the middle, a warm magenta
    //    glow on the horizon.
    canvas.drawRect(
      all,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF0F0830), Color(0xFF2A1670), Color(0xFF5B2AA8), Color(0xFFA2449E)],
          stops: <double>[0, 0.38, 0.72, 1],
        ).createShader(all),
    );

    // 2. Nebula: soft colour clouds (violet, teal, pink).
    void blob(Offset c, double r, Color col) {
      canvas.drawCircle(
        c,
        r,
        Paint()..shader = RadialGradient(colors: <Color>[col, col.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    blob(Offset(w * 0.62, h * 0.30), h * 0.55, const Color(0x447C4DFF));
    blob(Offset(w * 0.92, h * 0.12), h * 0.40, const Color(0x3313A777));
    blob(Offset(w * 0.18, h * 0.62), h * 0.50, const Color(0x40FF6FA8));
    blob(Offset(w * 0.40, h * 0.05), h * 0.35, const Color(0x2252C8FF));

    // 3. Stars, twinkling on their own phases.
    final math.Random rng = math.Random(5);
    for (int i = 0; i < 110; i++) {
      final double x = rng.nextDouble() * w;
      final double y = rng.nextDouble() * h * 0.72;
      final double r = 0.8 + rng.nextDouble() * 2.0;
      final double ph = rng.nextDouble() * math.pi * 2;
      final double tw = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(s * (0.6 + rng.nextDouble()) + ph));
      final Paint p = Paint()..color = (i % 9 == 0 ? NabilColors.gold : NabilColors.white).withValues(alpha: 0.75 * tw);
      if (i % 13 == 0) {
        _sparkle(canvas, Offset(x, y), r * 3.2, p);
      } else {
        canvas.drawCircle(Offset(x, y), r, p);
      }
    }

    // 4. A shooting star every 8 s (0.9 s streak), top right → left.
    final double sc = s % 8;
    if (sc < 0.9) {
      final double u = Curves.easeOut.transform(sc / 0.9);
      final Offset a = Offset(w * (0.95 - 0.35 * u), h * (0.04 + 0.16 * u));
      final Offset tail = a + Offset(w * 0.09, -h * 0.045);
      canvas.drawLine(
        a,
        tail,
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(colors: <Color>[NabilColors.white.withValues(alpha: 1 - u * 0.6), NabilColors.white.withValues(alpha: 0)]).createShader(Rect.fromPoints(a, tail)),
      );
      canvas.drawCircle(a, 3.2, Paint()..color = NabilColors.white.withValues(alpha: 1 - u * 0.5));
    }

    // 5. Planets: a ringed gold planet over Thaloub's corner, a small teal
    //    moon near the card side's top edge. Slow bob.
    final double bob = math.sin(s * math.pi * 2 / 12) * h * 0.008;
    _ringedPlanet(canvas, Offset(w * zoneRight * 0.16, h * 0.34 + bob), h * 0.06);
    _moon(canvas, Offset(w * 0.975, h * 0.30 - bob), h * 0.04);
    _moon(canvas, Offset(w * zoneRight * 0.86, h * 0.12 + bob * 0.5), h * 0.022, col: const Color(0xFFFF9FC8));

    // 6. Floating letter islands in Thaloub's sky (letters he has taught).
    _island(canvas, Offset(w * zoneRight * 0.78, h * 0.24 + math.sin(s * 0.7) * h * 0.012), h * 0.05, 'رَ', const Color(0xFFB38AFF));
    _island(canvas, Offset(w * zoneRight * 0.12, h * 0.56 + math.sin(s * 0.7 + 2) * h * 0.012), h * 0.04, 'سَ', const Color(0xFF58E6B2));

    // 7. Hills: far violet range, then a nearer range with glowing flowers.
    _hills(canvas, size, h * 0.78, h * 0.05, const Color(0xFF3A1E86), 0.9, 1);
    _hills(canvas, size, h * 0.86, h * 0.04, const Color(0xFF2A1468), 1.6, 2);
    final math.Random f = math.Random(17);
    for (int i = 0; i < 26; i++) {
      final double x = f.nextDouble() * w;
      final double y = h * (0.88 + f.nextDouble() * 0.1);
      final double g = 0.5 + 0.5 * math.sin(s * 1.3 + i);
      final Color c = <Color>[NabilColors.gold, const Color(0xFF58E6B2), const Color(0xFFFF9FC8), const Color(0xFF52C8FF)][i % 4];
      canvas.drawCircle(Offset(x, y), 6, Paint()..color = c.withValues(alpha: 0.18 * g));
      canvas.drawCircle(Offset(x, y), 2.4, Paint()..color = c.withValues(alpha: 0.65 + 0.3 * g));
    }
    // Ground shade so the cards' track reads.
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.9, w, h * 0.1),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0x00120A35), Color(0xAA120A35)],
        ).createShader(Rect.fromLTWH(0, h * 0.9, w, h * 0.1)),
    );
  }

  void _sparkle(Canvas c, Offset o, double r, Paint p) {
    final Path path = Path()
      ..moveTo(o.dx, o.dy - r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx + r, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx - r, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r)
      ..close();
    c.drawPath(path, p);
  }

  void _ringedPlanet(Canvas c, Offset o, double r) {
    final Rect ring = Rect.fromCenter(center: o, width: r * 3.4, height: r * 0.9);
    final Paint ringP = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.16
      ..color = const Color(0xCCFFD98A);
    // Back half of the ring.
    c.drawArc(ring, math.pi, math.pi, false, ringP);
    c.drawCircle(o, r * 1.5, Paint()..color = const Color(0x22FFC93C));
    c.drawCircle(
      o,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.5),
          colors: <Color>[Color(0xFFFFE3A0), Color(0xFFF5A23C), Color(0xFFB0581A)],
          stops: <double>[0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
    // Bands.
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: r)));
    for (int i = -1; i <= 1; i++) {
      c.drawRect(Rect.fromCenter(center: o + Offset(0, i * r * 0.45), width: r * 2, height: r * 0.14), Paint()..color = const Color(0x33FFFFFF));
    }
    c.restore();
    // Front half of the ring.
    c.drawArc(ring, 0, math.pi, false, ringP);
  }

  void _moon(Canvas c, Offset o, double r, {Color col = const Color(0xFF7FE3D0)}) {
    c.drawCircle(o, r * 1.8, Paint()..color = col.withValues(alpha: 0.12));
    c.drawCircle(
      o,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: <Color>[Color.lerp(col, NabilColors.white, 0.5)!, col, Color.lerp(col, const Color(0xFF1B1040), 0.45)!],
        ).createShader(Rect.fromCircle(center: o, radius: r)),
    );
    c.drawCircle(o + Offset(r * 0.3, r * 0.2), r * 0.18, Paint()..color = const Color(0x33000000));
  }

  void _island(Canvas c, Offset o, double r, String letter, Color glow) {
    // Rock underside.
    final Path rock = Path()
      ..moveTo(o.dx - r * 1.6, o.dy)
      ..quadraticBezierTo(o.dx - r * 0.9, o.dy + r * 1.1, o.dx, o.dy + r * 1.6)
      ..quadraticBezierTo(o.dx + r * 0.9, o.dy + r * 1.1, o.dx + r * 1.6, o.dy)
      ..close();
    c.drawPath(
      rock,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF6A46C9), Color(0xFF2E1A6B)],
        ).createShader(Rect.fromCenter(center: o + Offset(0, r * 0.8), width: r * 3.2, height: r * 1.6)),
    );
    // Grass cap.
    c.drawOval(Rect.fromCenter(center: o, width: r * 3.3, height: r * 0.7), Paint()..color = const Color(0xFF3FBF7F));
    c.drawOval(Rect.fromCenter(center: o - Offset(0, r * 0.06), width: r * 2.9, height: r * 0.45), Paint()..color = const Color(0xFF6BE39C));
    // Glowing letter crystal.
    final Offset lc = o - Offset(0, r * 0.95);
    c.drawCircle(lc, r * 0.95, Paint()..color = glow.withValues(alpha: 0.28));
    final TextPainter tp = TextPainter(
      text: TextSpan(
        text: letter,
        style: NabilTypography.letterBubble.copyWith(fontSize: r * 1.25, color: NabilColors.white, height: 1.2, shadows: <Shadow>[Shadow(color: glow, blurRadius: 10)]),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    tp.paint(c, lc - Offset(tp.width / 2, tp.height / 2));
  }

  void _hills(Canvas c, Size size, double baseY, double amp, Color col, double freq, int seed) {
    final double w = size.width;
    final Path p = Path()..moveTo(0, size.height);
    for (double x = 0; x <= w + 10; x += 10) {
      final double y = baseY - amp * (math.sin(x / w * math.pi * 2 * freq + seed) * 0.6 + math.sin(x / w * math.pi * 5 * freq + seed * 2) * 0.4);
      p.lineTo(x, y);
    }
    p
      ..lineTo(w, size.height)
      ..close();
    c.drawPath(p, Paint()..color = col);
  }

  @override
  bool shouldRepaint(covariant _WorldPainter old) => old.zoneRight != zoneRight;
}

/// Thaloub's launch pad: a gold-rimmed round deck with a glowing core,
/// running rim lights and the three letter lights orbiting it.
class ThaloubLaunchPad extends StatefulWidget {
  const ThaloubLaunchPad({super.key, required this.width, required this.height, this.reduceMotion = false});

  final double width;
  final double height;
  final bool reduceMotion;

  @override
  State<ThaloubLaunchPad> createState() => _ThaloubLaunchPadState();
}

class _ThaloubLaunchPadState extends State<ThaloubLaunchPad> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void initState() {
    super.initState();
    if (!widget.reduceMotion) {
      _t.repeat();
    }
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(widget.width, widget.height),
          painter: _PadPainter(t: _t),
        ),
      ),
    );
  }
}

class _PadPainter extends CustomPainter {
  _PadPainter({required this.t}) : super(repaint: t);

  final Animation<double> t;

  static const List<(String, Color)> _letters = <(String, Color)>[
    ('رَ', Color(0xFF7B3FE4)),
    ('سَ', Color(0xFF13A777)),
    ('مَ', Color(0xFFF5871F)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width, h = size.height;
    final Offset c = Offset(w / 2, h * 0.42);
    final double rx = w * 0.5, ry = h * 0.42;
    final double a = t.value * math.pi * 2;

    void orbit(bool front) {
      for (int i = 0; i < _letters.length; i++) {
        final double ang = a + i * math.pi * 2 / 3;
        final double depth = math.sin(ang); // > 0: in front of the deck
        if ((depth > 0) != front) {
          continue;
        }
        final Offset p = c + Offset(math.cos(ang) * rx * 0.98, math.sin(ang) * ry * 0.85 - h * 0.12);
        final double sc = 0.78 + 0.22 * (depth + 1) / 2;
        final double r = h * 0.105 * sc;
        final (String l, Color col) = _letters[i];
        canvas.drawCircle(p, r * 1.5, Paint()..color = col.withValues(alpha: 0.22 * sc));
        canvas.drawCircle(
          p,
          r,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.35, -0.4),
              colors: <Color>[Color.lerp(col, NabilColors.white, 0.55)!, col],
            ).createShader(Rect.fromCircle(center: p, radius: r)),
        );
        canvas.drawCircle(
          p,
          r,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.12
            ..color = NabilColors.white.withValues(alpha: 0.85),
        );
        final TextPainter tp = TextPainter(
          text: TextSpan(text: l, style: NabilTypography.letterBubble.copyWith(fontSize: r * 1.1, color: NabilColors.white, height: 1.25)),
          textDirection: TextDirection.rtl,
        )..layout();
        tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
      }
    }

    // Light beam rising from the core: feathered strips, brightest in the
    // middle, fading upward (no hard edges).
    for (int k = 0; k < 7; k++) {
      final double f = 1 - (k / 7);
      final double half = rx * 0.55 * (k + 1) / 7;
      final Rect strip = Rect.fromLTRB(c.dx - half, -h * 2.2, c.dx + half, c.dy);
      canvas.drawRect(
        strip,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: <Color>[const Color(0xFF52C8FF).withValues(alpha: 0.05 + 0.03 * f), const Color(0x0052C8FF)],
          ).createShader(strip),
      );
    }

    orbit(false);

    // Deck shadow, side wall, top.
    canvas.drawOval(Rect.fromCenter(center: c + Offset(0, ry * 0.55), width: rx * 2.2, height: ry * 1.4), Paint()..color = const Color(0x55080420));
    canvas.drawOval(
      Rect.fromCenter(center: c + Offset(0, ry * 0.32), width: rx * 2, height: ry * 2),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFFF5A23C), Color(0xFFB0581A)],
        ).createShader(Rect.fromCenter(center: c + Offset(0, ry * 0.32), width: rx * 2, height: ry * 2)),
    );
    final Rect top = Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);
    canvas.drawOval(
      top,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFFFFE08A), Color(0xFFFFB52E)],
        ).createShader(top),
    );
    // Inner deck.
    final Rect deck = Rect.fromCenter(center: c, width: rx * 1.7, height: ry * 1.7);
    canvas.drawOval(
      deck,
      Paint()
        ..shader = const RadialGradient(
          colors: <Color>[Color(0xFF6A46C9), Color(0xFF3A1E86)],
        ).createShader(deck),
    );
    // Glowing core, pulsing.
    final double pulse = 0.5 + 0.5 * math.sin(a * 2);
    final Rect core = Rect.fromCenter(center: c, width: rx * 1.15, height: ry * 1.15);
    canvas.drawOval(
      core,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            Color.lerp(const Color(0xFF9BF2FF), NabilColors.white, pulse * 0.4)!,
            const Color(0xFF52C8FF),
            const Color(0x0052C8FF),
          ],
          stops: const <double>[0, 0.55, 1],
        ).createShader(core),
    );
    canvas.drawOval(
      Rect.fromCenter(center: c, width: rx * 0.9, height: ry * 0.9),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = NabilColors.white.withValues(alpha: 0.55),
    );
    // Running rim lights.
    for (int i = 0; i < 16; i++) {
      final double ang = i / 16 * math.pi * 2;
      final Offset p = c + Offset(math.cos(ang) * rx * 0.925, math.sin(ang) * ry * 0.925);
      final double on = 0.5 + 0.5 * math.cos(ang * 2 - a * 4);
      canvas.drawCircle(p, h * 0.022, Paint()..color = const Color(0xFF9BF2FF).withValues(alpha: 0.3 + 0.7 * on));
    }

    orbit(true);
  }

  @override
  bool shouldRepaint(covariant _PadPainter old) => false;
}
