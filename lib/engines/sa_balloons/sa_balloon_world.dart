import 'dart:math' as math;
import 'dart:ui';

/// "Lantern Rooftops at Dusk": the world of the Letter س balloon game.
///
/// An old Arabic-style city at the blue hour, in parallax layers. The sky
/// is cool violet to apricot so warm, glossy balloons pop against it, and
/// green is left to the letter alone.
///
/// [scroll] is the camera's travel (world px). Each layer moves by its own
/// factor; the city repeats every [period] so flights can go on forever.
abstract final class SaBalloonWorld {
  /// Where the near rooftops start (balloons rise from behind them).
  static const double skylineY = 548;

  /// Floor of Thaloub's terrace.
  static const double terraceFloor = 604;

  // ------------------------------------------------------------ sky

  static void sky(Canvas canvas, Size size, double t) {
    final Rect r = Offset.zero & size;
    canvas.drawRect(
      r,
      Paint()
        ..shader = Gradient.linear(
          Offset.zero,
          Offset(0, size.height * .82),
          const <Color>[
            Color(0xFF2B2363),
            Color(0xFF5B3F8F),
            Color(0xFFB06A9E),
            Color(0xFFF2A98A),
            Color(0xFFFFD6A0),
          ],
          const <double>[0, .32, .6, .82, 1],
        ),
    );
    // Stars, appearing near the top; a slow twinkle.
    final math.Random rnd = math.Random(11);
    final Paint star = Paint();
    for (int i = 0; i < 46; i++) {
      final double x = rnd.nextDouble() * size.width;
      final double y = rnd.nextDouble() * size.height * .42;
      final double tw = .45 + .55 * (.5 + .5 * math.sin(t * (1.2 + rnd.nextDouble() * 1.8) + i));
      final double fade = 1 - y / (size.height * .42);
      star.color = const Color(0xFFFFF6E0).withValues(alpha: .75 * tw * fade);
      canvas.drawCircle(Offset(x, y), .9 + rnd.nextDouble() * 1.4, star);
    }
    // Crescent moon with a soft halo.
    final Offset m = Offset(size.width * .78, 96);
    canvas.drawCircle(
      m,
      110,
      Paint()
        ..shader = Gradient.radial(m, 110, const <Color>[Color(0x55FFF3C4), Color(0x00FFF3C4)]),
    );
    final Path moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: m, radius: 30)),
      Path()..addOval(Rect.fromCircle(center: m + const Offset(13, -8), radius: 27)),
    );
    canvas.drawPath(moon, Paint()..color = const Color(0xFFFFF1C2));
    // A few long, thin clouds lit from below by the sunset.
    for (int i = 0; i < 3; i++) {
      final double w = size.width + 500;
      final double x = ((i * 520 + t * (6 + i * 2)) % w) - 250;
      final double y = 250.0 + i * 70;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y), width: 260 - i * 40, height: 14), const Radius.circular(7)),
        Paint()..color = const Color(0xFFFFC7A8).withValues(alpha: .35),
      );
    }
  }

  // ------------------------------------------------------------ city

  /// Far skyline: soft violet silhouettes (domes, a minaret).
  static void far(Canvas canvas, Size size, double scroll) {
    const double period = 900;
    final double off = -(scroll * .15) % period;
    final Paint p = Paint()..color = const Color(0xFF7A5A9E);
    for (double base = off - period; base < size.width + period; base += period) {
      final Path s = Path()..moveTo(base, 560);
      s.lineTo(base, 470);
      s.lineTo(base + 120, 470);
      _dome(s, base + 120, 470, 70, 60);
      s.lineTo(base + 260, 470);
      s.lineTo(base + 260, 440);
      s.lineTo(base + 360, 440);
      // Minaret.
      s.lineTo(base + 360, 360);
      s.lineTo(base + 372, 348);
      s.lineTo(base + 372, 300);
      s.lineTo(base + 380, 280);
      s.lineTo(base + 388, 300);
      s.lineTo(base + 388, 348);
      s.lineTo(base + 400, 360);
      s.lineTo(base + 400, 450);
      s.lineTo(base + 520, 450);
      _dome(s, base + 520, 450, 110, 80);
      s.lineTo(base + 700, 450);
      s.lineTo(base + 700, 480);
      s.lineTo(base + 900, 480);
      s.lineTo(base + 900, 560);
      s.close();
      canvas.drawPath(s, p);
    }
  }

  /// Mid skyline: houses with arched windows that glow warm.
  static void mid(Canvas canvas, Size size, double scroll, double t) {
    const double period = 760;
    final double off = -(scroll * .4) % period;
    final Paint wall = Paint()..color = const Color(0xFF55407F);
    final Paint win = Paint();
    for (double base = off - period; base < size.width + period; base += period) {
      final List<(double, double, double, bool)> houses = <(double, double, double, bool)>[
        (0, 150, 470, false),
        (150, 120, 500, true),
        (270, 170, 455, false),
        (440, 110, 490, true),
        (550, 210, 470, false),
      ];
      for (int i = 0; i < houses.length; i++) {
        final (double x0, double w, double top, bool dome) = houses[i];
        final double x = base + x0;
        final Path h = Path()..addRect(Rect.fromLTRB(x, top, x + w, 580));
        canvas.drawPath(h, wall);
        if (dome) {
          final Path d = Path()..moveTo(x + w * .15, top);
          _dome(d, x + w * .15, top, w * .7, w * .45);
          d.close();
          canvas.drawPath(d, wall);
        } else {
          // Crenellated parapet.
          for (double c = x; c < x + w - 8; c += 22) {
            canvas.drawRect(Rect.fromLTWH(c, top - 10, 12, 10), wall);
          }
        }
        // Windows: warm arches that switch on at different moments.
        for (int k = 0; k < 3; k++) {
          final double wx = x + 22 + k * (w - 44) / 2.4;
          final double wy = top + 30 + (k.isOdd ? 26 : 0);
          final double on = (.5 + .5 * math.sin(t * .35 + i * 1.7 + k * 2.3 + base * .01)).clamp(0.0, 1.0);
          win.color = Color.lerp(const Color(0xFF3E2D66), const Color(0xFFFFC46B), .25 + .75 * on)!;
          canvas.drawPath(_arch(Rect.fromLTWH(wx, wy, 16, 26)), win);
        }
      }
    }
  }

  /// Near rooftops band (in front of the balloons' launch zone).
  static void near(Canvas canvas, Size size, double scroll) {
    const double period = 640;
    final double off = -(scroll * .7) % period;
    final Paint roof = Paint()..color = const Color(0xFF3A2A5E);
    for (double base = off - period; base < size.width + period; base += period) {
      final Path s = Path()..moveTo(base, size.height);
      s.lineTo(base, 568);
      s.lineTo(base + 140, 568);
      _dome(s, base + 140, 568, 90, 54);
      s.lineTo(base + 300, 568);
      s.lineTo(base + 300, 548);
      s.lineTo(base + 470, 548);
      s.lineTo(base + 470, 580);
      s.lineTo(base + 640, 580);
      s.lineTo(base + 640, size.height);
      s.close();
      canvas.drawPath(s, roof);
      // Tiny lit windows.
      for (int k = 0; k < 4; k++) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(base + 330 + k * 34, 566, 12, 18), const Radius.circular(6)),
          Paint()..color = const Color(0xFFFFB85C).withValues(alpha: .8),
        );
      }
    }
    // Ground haze where the city meets the street.
    canvas.drawRect(
      Rect.fromLTRB(0, 600, size.width, size.height),
      Paint()
        ..shader = Gradient.linear(
          const Offset(0, 600),
          Offset(0, size.height),
          const <Color>[Color(0xFF34265A), Color(0xFF21183F)],
        ),
    );
  }

  /// Thaloub's terrace: a carved parapet, potted plants, a string of
  /// paper lanterns that sways. [x] is the terrace's left edge.
  static void terrace(Canvas canvas, Size size, double x, double t, {double width = 420}) {
    final double y = terraceFloor;
    // Back parapet with arched openings (the city glows through them).
    final Rect back = Rect.fromLTRB(x, y - 58, x + width, y + 2);
    canvas.drawRect(back, Paint()..color = const Color(0xFFD9A273));
    canvas.drawRect(Rect.fromLTRB(x, y - 66, x + width, y - 56), Paint()..color = const Color(0xFFF0C08C));
    for (double ax = x + 26; ax < x + width - 40; ax += 52) {
      canvas.drawPath(_arch(Rect.fromLTWH(ax, y - 46, 26, 40)), Paint()..color = const Color(0xFF6A4A8C));
      canvas.drawPath(_arch(Rect.fromLTWH(ax + 3, y - 43, 20, 37)), Paint()..color = const Color(0xFFFFB86B).withValues(alpha: .35));
    }
    // Floor slab.
    canvas.drawRect(Rect.fromLTRB(x, y, x + width, size.height), Paint()..color = const Color(0xFFE8B98A));
    canvas.drawRect(Rect.fromLTRB(x, y, x + width, y + 10), Paint()..color = const Color(0xFFF7D2A6));
    // A small rug under his feet.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x + width * .22, y + 2, width * .5, 16), const Radius.circular(8)),
      Paint()..color = const Color(0xFFB8436A),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x + width * .25, y + 5, width * .44, 10), const Radius.circular(5)),
      Paint()
        ..color = const Color(0xFFFFC94A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Front wall with a carved geometric frieze.
    final Rect wall = Rect.fromLTRB(x, y + 26, x + width, size.height);
    canvas.drawRect(wall, Paint()..color = const Color(0xFFC98D62));
    final Paint carve = Paint()
      ..color = const Color(0xFFA9714D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    for (double cx = x + 30; cx < x + width - 20; cx += 56) {
      final Path star = Path();
      for (int k = 0; k < 8; k++) {
        final double a = k * math.pi / 4;
        final double r = k.isEven ? 16 : 7;
        final Offset p = Offset(cx + math.cos(a) * r, y + 66 + math.sin(a) * r);
        k == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
      }
      star.close();
      canvas.drawPath(star, carve);
    }
    // Plants.
    for (final double px in <double>[x + 28, x + width - 40]) {
      canvas.drawPath(
        Path()
          ..moveTo(px - 18, y)
          ..lineTo(px + 18, y)
          ..lineTo(px + 13, y - 34)
          ..lineTo(px - 13, y - 34)
          ..close(),
        Paint()..color = const Color(0xFFB4562F),
      );
      final Paint leaf = Paint()..color = const Color(0xFF3E8F72);
      for (int k = -2; k <= 2; k++) {
        final double sway = math.sin(t * 1.4 + k) * 3;
        canvas.drawOval(
          Rect.fromCenter(center: Offset(px + k * 9 + sway, y - 52 - (2 - k.abs()) * 10), width: 14, height: 34),
          leaf,
        );
      }
    }
  }

  /// Lantern string over the terrace (drawn in front of the city).
  static void lanterns(Canvas canvas, double x0, double x1, double y, double t) {
    final Paint cord = Paint()
      ..color = const Color(0xFF3A2A5E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final double sag = 46 + math.sin(t * 1.1) * 4;
    final Path c = Path()
      ..moveTo(x0, y)
      ..quadraticBezierTo((x0 + x1) / 2, y + sag * 2, x1, y);
    canvas.drawPath(c, cord);
    const List<Color> cols = <Color>[Color(0xFFFF8A65), Color(0xFFFFC94A), Color(0xFFFF6FA8), Color(0xFF9B7BFF)];
    for (int i = 1; i < 6; i++) {
      final double u = i / 6;
      final double lx = x0 + (x1 - x0) * u;
      final double ly = (1 - u) * (1 - u) * y + 2 * (1 - u) * u * (y + sag * 2) + u * u * y;
      final double sw = math.sin(t * 1.7 + i) * .12;
      canvas.save();
      canvas.translate(lx, ly);
      canvas.rotate(sw);
      final Color col = cols[i % cols.length];
      canvas.drawCircle(const Offset(0, 22), 30, Paint()..shader = Gradient.radial(const Offset(0, 22), 30, <Color>[col.withValues(alpha: .45), col.withValues(alpha: 0)]));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 22), width: 24, height: 30), const Radius.circular(10)), Paint()..color = col);
      canvas.drawRect(Rect.fromCenter(center: const Offset(0, 6), width: 14, height: 4), Paint()..color = const Color(0xFF3A2A5E));
      canvas.drawRect(Rect.fromCenter(center: const Offset(0, 38), width: 12, height: 4), Paint()..color = const Color(0xFF3A2A5E));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(-4, 18), width: 5, height: 14), const Radius.circular(3)), Paint()..color = const Color(0x66FFFFFF));
      canvas.restore();
    }
  }

  static void _dome(Path p, double x, double y, double w, double h) {
    p.lineTo(x, y);
    p.cubicTo(x, y - h * .75, x + w * .3, y - h, x + w * .5, y - h);
    p.cubicTo(x + w * .7, y - h, x + w, y - h * .75, x + w, y);
  }

  static Path _arch(Rect r) => Path()
    ..moveTo(r.left, r.bottom)
    ..lineTo(r.left, r.top + r.width / 2)
    ..arcToPoint(Offset(r.right, r.top + r.width / 2), radius: Radius.circular(r.width / 2))
    ..lineTo(r.right, r.bottom)
    ..close();
}
