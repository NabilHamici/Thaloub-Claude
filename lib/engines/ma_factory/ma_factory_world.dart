import 'dart:math' as math;
import 'dart:ui';

/// Palette of one factory hall.
class MaHall {
  const MaHall({
    required this.wallTop,
    required this.wallBottom,
    required this.far,
    required this.mid,
    required this.trim,
    required this.liquid,
    required this.floor,
  });
  final Color wallTop, wallBottom, far, mid, trim, liquid, floor;

  /// Stage 1: the cube hall (cool teal and lavender, so orange pops).
  static const MaHall cubes = MaHall(
    wallTop: Color(0xFF26517A),
    wallBottom: Color(0xFF5E8FC2),
    far: Color(0xFF3C6A99),
    mid: Color(0xFF7A6BC9),
    trim: Color(0xFFE0A15A),
    liquid: Color(0xFF6FF0D6),
    floor: Color(0xFF2B2952),
  );

  /// Stage 2: the fruit hall (dusky rose and violet).
  static const MaHall fruit = MaHall(
    wallTop: Color(0xFF4A2F73),
    wallBottom: Color(0xFFB56C9E),
    far: Color(0xFF6E4494),
    mid: Color(0xFF3E8F9C),
    trim: Color(0xFFF2B866),
    liquid: Color(0xFFFFD23F),
    floor: Color(0xFF2E2347),
  );
}

/// The magical letter factory, in parallax layers. [scroll] = how far the
/// cart has travelled (world px).
abstract final class MaFactoryWorld {
  static const double floor = 604;

  /// Overhead pipe outlets the items drop from: one every [outletGap] px.
  static const double outletGap = 260;

  /// The repeating elements of a parallax layer: each one's stable index and
  /// its screen x. The index stays the same for as long as the element is on
  /// screen, so every animation phase keyed to it is continuous while the
  /// layer scrolls (phases must never depend on the screen x itself: that
  /// changes every frame while the cart moves and made parts shake).
  static Iterable<(int, double)> tiles(double scroll, double parallax, double period, double width) sync* {
    final double off = scroll * parallax;
    for (int i = (off / period).floor() - 1; i * period - off < width + period; i++) {
      yield (i, i * period - off);
    }
  }

  /// A fixed per-element phase offset (radians).
  static double seed(int i) => (((i * 7919) % 997 + 997) % 997) / 997 * 2 * math.pi;

  static void back(Canvas canvas, Size s, MaHall h, double scroll, double t) {
    final Rect r = Offset.zero & s;
    canvas.drawRect(r, Paint()..shader = Gradient.linear(Offset.zero, Offset(0, s.height), <Color>[h.wallTop, h.wallBottom]));
    // Tall arched windows with a sunrise and drifting clouds (far, 0.12).
    for (final (int i, double x) in tiles(scroll, .12, 420, s.width)) {
      final Rect win = Rect.fromLTWH(x + 120, 70, 150, 300);
      final Path arch = Path()
        ..moveTo(win.left, win.bottom)
        ..lineTo(win.left, win.top + 75)
        ..arcToPoint(Offset(win.right, win.top + 75), radius: const Radius.circular(75))
        ..lineTo(win.right, win.bottom)
        ..close();
      canvas.save();
      canvas.clipPath(arch);
      canvas.drawRect(win, Paint()..shader = Gradient.linear(win.topCenter, win.bottomCenter, const <Color>[Color(0xFF9ED8FF), Color(0xFFFFD6A8)]));
      final double cx = win.left + ((t * 8 + seed(i) * 35) % 220) - 40;
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, win.top + 120), width: 70, height: 24), Paint()..color = const Color(0xDDFFFFFF));
      canvas.restore();
      canvas.drawPath(arch, Paint()
        ..color = h.trim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10);
      canvas.drawLine(Offset(win.center.dx, win.top + 10), Offset(win.center.dx, win.bottom), Paint()
        ..color = h.trim
        ..strokeWidth = 6);
      canvas.drawLine(Offset(win.left, win.top + 170), Offset(win.right, win.top + 170), Paint()
        ..color = h.trim
        ..strokeWidth = 6);
    }
    // Giant slow gears in the haze (0.25).
    for (final (int i, double x) in tiles(scroll, .25, 560, s.width)) {
      _gear(canvas, Offset(x + 60, 430), 150, t * .15 + seed(i), h.far, 16);
      _gear(canvas, Offset(x + 300, 250), 90, -t * .25 + .2 + seed(i), h.far, 12);
    }
  }

  static void mid(Canvas canvas, Size s, MaHall h, double scroll, double t) {
    // Glass tubes with glowing bubbles travelling, and bubbling vats (0.5).
    for (final (int i, double x) in tiles(scroll, .5, 640, s.width)) {
      final double ph = seed(i);
      // Tube.
      final Path tube = Path()
        ..moveTo(x, 170)
        ..lineTo(x + 380, 170)
        ..quadraticBezierTo(x + 420, 170, x + 420, 210)
        ..lineTo(x + 420, 380);
      canvas.drawPath(tube, Paint()
        ..color = const Color(0x55FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 26
        ..strokeCap = StrokeCap.round);
      canvas.drawPath(tube, Paint()
        ..color = h.trim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
      final PathMetric pm = tube.computeMetrics().first;
      for (int i = 0; i < 6; i++) {
        final double d = ((t * 90 + i * pm.length / 6 + ph * 20) % pm.length);
        final Tangent? tg = pm.getTangentForOffset(d);
        if (tg != null) {
          canvas.drawCircle(tg.position, 7, Paint()..color = h.liquid);
          canvas.drawCircle(tg.position, 12, Paint()..color = h.liquid.withValues(alpha: .25));
        }
      }
      // Vat.
      final Rect vat = Rect.fromLTWH(x + 360, 380, 130, 150);
      canvas.drawRRect(RRect.fromRectAndRadius(vat, const Radius.circular(24)), Paint()..color = h.mid);
      final Rect glass = vat.deflate(16);
      canvas.drawRRect(RRect.fromRectAndRadius(glass, const Radius.circular(14)), Paint()..color = const Color(0x55FFFFFF));
      final double level = glass.top + 30 + math.sin(t * 1.3 + ph) * 4;
      canvas.drawRRect(
        RRect.fromRectAndCorners(Rect.fromLTRB(glass.left, level, glass.right, glass.bottom), bottomLeft: const Radius.circular(14), bottomRight: const Radius.circular(14)),
        Paint()..color = h.liquid.withValues(alpha: .85),
      );
      for (int i = 0; i < 4; i++) {
        final double by = glass.bottom - ((t * 40 + i * 30) % (glass.bottom - level));
        canvas.drawCircle(Offset(glass.left + 18 + i * 22, by), 4 + i % 2 * 2, Paint()..color = const Color(0xBBFFFFFF));
      }
      // Gauge with a wobbling needle.
      final Offset g = Offset(x + 200, 260);
      canvas.drawCircle(g, 26, Paint()..color = h.trim);
      canvas.drawCircle(g, 20, Paint()..color = const Color(0xFFFFF4E0));
      final double a = -2 + math.sin(t * 1.6 + ph) * .4;
      canvas.drawLine(g, g + Offset(math.cos(a), math.sin(a)) * 16, Paint()
        ..color = const Color(0xFFE84855)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round);
    }
  }

  /// Head travel (0 up … 1 fully down) of each near-layer press that is on
  /// screen, matching [near]'s drawing, so its thump can land in sync.
  static List<double> pressBobs(double width, double scroll, double t) {
    return <double>[
      for (final (int i, double x) in tiles(scroll, .8, 900, width))
        if (x + 210 > 0 && x + 70 < width) pressBob(i, t),
    ];
  }

  /// Press [i]'s head travel at time [t] (a steady ~2.6 s stroke).
  static double pressBob(int i, double t) => math.sin(t * 2.4 + seed(i)) * .5 + .5;

  /// Near machines: stamping presses that bob and a waving robot arm (0.8).
  static void near(Canvas canvas, Size s, MaHall h, double scroll, double t) {
    for (final (int i, double x) in tiles(scroll, .8, 900, s.width)) {
      // Press.
      final double bob = pressBob(i, t);
      canvas.drawRect(Rect.fromLTWH(x + 80, 390, 120, 160), Paint()..color = h.mid);
      canvas.drawRect(Rect.fromLTWH(x + 70, 380, 140, 22), Paint()..color = h.trim);
      canvas.drawRect(Rect.fromLTWH(x + 132, 402, 16, 40 + bob * 40), Paint()..color = const Color(0xFFCBC4F2));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 100, 438 + bob * 40, 80, 24), const Radius.circular(8)), Paint()..color = h.trim);
      // Robot arm.
      final Offset base = Offset(x + 560, 560);
      final double a1 = -1.9 + math.sin(t * 1.3 + seed(i)) * .25;
      final Offset elbow = base + Offset(math.cos(a1), math.sin(a1)) * 120;
      final double a2 = a1 + .9 + math.sin(t * 1.9 + seed(i)) * .4;
      final Offset hand = elbow + Offset(math.cos(a2), math.sin(a2)) * 90;
      final Paint arm = Paint()
        ..color = h.mid
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round;
      canvas.drawCircle(base, 30, Paint()..color = h.trim);
      canvas.drawLine(base, elbow, arm);
      canvas.drawLine(elbow, hand, arm);
      canvas.drawCircle(elbow, 14, Paint()..color = h.trim);
      canvas.drawCircle(hand, 16, Paint()..color = const Color(0xFFFFE066));
    }
  }

  /// Ceiling rail and the overhead outlets items drop from (1.0).
  static void ceiling(Canvas canvas, Size s, MaHall h, double scroll, double t, {Map<int, double> puffs = const <int, double>{}}) {
    canvas.drawRect(Rect.fromLTWH(0, 0, s.width, 34), Paint()..color = h.floor);
    canvas.drawRect(Rect.fromLTWH(0, 30, s.width, 6), Paint()..color = h.trim);
    final int first = (scroll / outletGap).floor() - 1;
    for (int i = first; i < first + (s.width / outletGap).ceil() + 3; i++) {
      final double x = i * outletGap - scroll;
      canvas.drawRect(Rect.fromLTWH(x - 14, 30, 28, 34), Paint()..color = h.trim);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, 70), width: 64, height: 18), const Radius.circular(9)), Paint()..color = h.mid);
      final double p = puffs[i] ?? 0;
      if (p > 0) {
        canvas.drawCircle(Offset(x, 86 + (1 - p) * 20), 18 + (1 - p) * 26, Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: .6 * p));
      }
    }
  }

  /// The conveyor floor: moving treads, rivets and a safety stripe.
  static void floorBelt(Canvas canvas, Size s, MaHall h, double scroll) {
    final Rect f = Rect.fromLTRB(0, floor, s.width, s.height);
    canvas.drawRect(f, Paint()..color = h.floor);
    canvas.drawRect(Rect.fromLTRB(0, floor, s.width, floor + 18), Paint()..color = const Color(0xFF45417A));
    final double off = -scroll % 40;
    final Paint tread = Paint()
      ..color = const Color(0xFF5E59A0)
      ..strokeWidth = 4;
    for (double x = off - 40; x < s.width + 40; x += 40) {
      canvas.drawLine(Offset(x, floor + 3), Offset(x - 10, floor + 15), tread);
    }
    // Safety stripe.
    final double so = -scroll % 60;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, floor + 30, s.width, floor + 46));
    canvas.drawRect(Rect.fromLTRB(0, floor + 30, s.width, floor + 46), Paint()..color = const Color(0xFFFFC94A));
    for (double x = so - 60; x < s.width + 60; x += 60) {
      canvas.drawPath(
        Path()
          ..moveTo(x, floor + 46)
          ..lineTo(x + 20, floor + 30)
          ..lineTo(x + 40, floor + 30)
          ..lineTo(x + 20, floor + 46)
          ..close(),
        Paint()..color = const Color(0xFF2E2A4F),
      );
    }
    canvas.restore();
  }

  /// Lamps hanging in front (they sway; foreground depth).
  static void lamps(Canvas canvas, Size s, MaHall h, double scroll, double t) {
    for (final (int i, double x) in tiles(scroll, 1.15, 700, s.width)) {
      final double sw = math.sin(t * 1.2 + seed(i)) * .08;
      final Offset bulb = Offset(x + 340 + math.sin(sw) * 90, 92);
      canvas.drawLine(Offset(x + 340, 0), bulb, Paint()
        ..color = const Color(0xFF1C1A38)
        ..strokeWidth = 3);
      canvas.drawPath(
        Path()
          ..moveTo(bulb.dx - 26, bulb.dy + 12)
          ..quadraticBezierTo(bulb.dx, bulb.dy - 22, bulb.dx + 26, bulb.dy + 12)
          ..close(),
        Paint()..color = h.trim,
      );
      canvas.drawCircle(bulb + const Offset(0, 14), 8, Paint()..color = const Color(0xFFFFF3C4));
      canvas.drawCircle(bulb + const Offset(0, 14), 26, Paint()..color = const Color(0x33FFF3C4));
    }
  }

  /// A hall's end wall; [edge] is its inner face on screen.
  static void endWall(Canvas canvas, Size s, MaHall h, double edge, {required bool left}) {
    if (left ? edge < -20 : edge > s.width + 20) {
      return;
    }
    final Rect r = left ? Rect.fromLTRB(-20, 34, edge, floor + 46) : Rect.fromLTRB(edge, 34, s.width + 20, floor + 46);
    canvas.drawRect(r, Paint()..color = h.floor);
    final double face = left ? edge - 26 : edge;
    canvas.drawRect(Rect.fromLTWH(face, 34, 26, floor + 12), Paint()..color = h.trim);
    // Hazard stripes on the face.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(face, 34, 26, floor + 12));
    for (double y = 20; y < floor + 60; y += 44) {
      canvas.drawPath(
        Path()
          ..moveTo(face, y)
          ..lineTo(face + 26, y - 18)
          ..lineTo(face + 26, y + 4)
          ..lineTo(face, y + 22)
          ..close(),
        Paint()..color = const Color(0xFF2E2A4F),
      );
    }
    canvas.restore();
    // Rivets.
    for (double y = 80; y < floor; y += 90) {
      canvas.drawCircle(Offset(left ? edge - 60 : edge + 60, y), 7, Paint()..color = h.mid);
    }
  }

  static void _gear(Canvas canvas, Offset c, double r, double a, Color col, int teeth) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(a);
    final Path g = Path();
    for (int i = 0; i < teeth * 2; i++) {
      final double ang = i * math.pi / teeth;
      final double rr = i.isEven ? r : r * .86;
      final Offset p = Offset(math.cos(ang), math.sin(ang)) * rr;
      i == 0 ? g.moveTo(p.dx, p.dy) : g.lineTo(p.dx, p.dy);
    }
    g.close();
    canvas.drawPath(g, Paint()..color = col.withValues(alpha: .55));
    canvas.drawCircle(Offset.zero, r * .55, Paint()..color = col.withValues(alpha: .25));
    canvas.drawCircle(Offset.zero, r * .18, Paint()..color = col.withValues(alpha: .7));
    canvas.restore();
  }
}
