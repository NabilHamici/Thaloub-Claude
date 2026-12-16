import 'dart:math' as math;
import 'dart:ui';

import '../ma_common/ma_art.dart';

/// Layout of the مَ intro room (world px; designed on 1280 wide, centred).
class MaIntroLayout {
  MaIntroLayout(this.width, this.height);
  final double width, height;

  double get cx0 => (width - 1280) / 2;
  static const double floor = 604;

  /// Machine body centre x; body spans ±170 and stands on the floor.
  double get mx => cx0 + 1010;
  static const double mTop = 236;
  Rect get body => Rect.fromLTRB(mx - 170, mTop, mx + 170, floor);
  Offset get eyeL => Offset(mx - 72, 330);
  Offset get eyeR => Offset(mx + 72, 330);
  Offset get button => Offset(mx - 196, 412);
  Offset get leverPivot => Offset(mx - 182, 488);
  Offset get chimneyTop => Offset(mx + 100, 150);
  Offset get slot => Offset(mx - 170, 560);

  /// Where the letter stands (on the conveyor).
  double get lx => cx0 + 470;
  static const double beltTop = 560;
  static const double letterSize = 290;
  Offset get letterCentre => Offset(lx, beltTop - letterSize * .48);

  /// Where Thaloub works the machine.
  double get workX => mx - 285;

  /// The gate in the back wall (left).
  Rect get door => Rect.fromLTRB(cx0 + 70, 250, cx0 + 270, floor);
}

/// The machine's moving parts.
class MaMachine {
  double awake = 0; // 0 asleep … 1 eyes open
  double shake = 0; // rumble amount
  double gears = 0; // gear angle
  double lights = 0; // 0 off … 1 chasing
  double button = 0; // press depth (spring)
  double buttonV = 0;
  double lever = 0; // 0 up … 1 pulled
  double leverV = 0;
  double press = 0; // stamp head 0 up … 1 down
  double blink = 0;
  Offset look = Offset.zero; // pupils

  void step(double dt) {
    buttonV += (-260 * button - 14 * buttonV) * dt;
    button += buttonV * dt;
    leverV += (-120 * lever - 10 * leverV) * dt;
    lever += leverV * dt;
    if (blink > 0) {
      blink = math.max(0, blink - dt * 6);
    }
  }
}

abstract final class MaIntroPaint {
  static void room(Canvas canvas, MaIntroLayout L, double t, {double glow = 0, double doorOpen = 0}) {
    final double w = L.width, h = L.height;
    // Back wall: soft lavender-blue, warmer where the lamps hang.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = Gradient.linear(Offset.zero, Offset(0, h), const <Color>[Color(0xFF3B3F86), Color(0xFF5C64B5), Color(0xFF6F78C6)], const <double>[0, .55, 1]),
    );
    // Wall panels.
    final Paint seam = Paint()
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = 2;
    for (double x = (L.cx0 % 160) - 160; x < w; x += 160) {
      canvas.drawLine(Offset(x, 0), Offset(x, L.door.top - 20 < 0 ? 0 : MaIntroLayout.floor), seam);
    }
    // Portholes with the evening sky.
    for (int i = 0; i < 3; i++) {
      final Offset c = Offset(L.cx0 + 420 + i * 230.0, 120);
      canvas.drawCircle(c, 52, Paint()..color = const Color(0xFFC98A4E));
      canvas.drawCircle(
        c,
        42,
        Paint()..shader = Gradient.linear(c - const Offset(0, 42), c + const Offset(0, 42), const <Color>[Color(0xFF8FD3FF), Color(0xFFFFC9A0)]),
      );
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: 42)));
      final double cx = c.dx - 60 + ((t * 9 + i * 40) % 120);
      canvas.drawOval(Rect.fromCenter(center: Offset(cx, c.dy + 6), width: 50, height: 18), Paint()..color = const Color(0xDDFFFFFF));
      canvas.restore();
      for (int k = 0; k < 8; k++) {
        final double a = k * math.pi / 4;
        canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * 47, 3, Paint()..color = const Color(0xFF8A5A30));
      }
    }
    // Copper pipes with gauges, a little steam.
    final Paint pipe = Paint()
      ..color = const Color(0xFFD98A4E)
      ..strokeWidth = 22
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final Path p = Path()
      ..moveTo(-20, 210)
      ..lineTo(L.cx0 + 330, 210)
      ..quadraticBezierTo(L.cx0 + 360, 210, L.cx0 + 360, 240)
      ..lineTo(L.cx0 + 360, 250);
    canvas.drawPath(p, pipe);
    canvas.drawPath(
      Path()
        ..moveTo(L.mx + 200, -20)
        ..lineTo(L.mx + 200, 300)
        ..quadraticBezierTo(L.mx + 200, 330, L.mx + 230, 330)
        ..lineTo(w + 20, 330),
      pipe,
    );
    final Paint hi = Paint()
      ..color = const Color(0x55FFE0C0)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(-20, 204), Offset(L.cx0 + 330, 204), hi);
    // Gauge.
    final Offset g = Offset(L.cx0 + 200, 210);
    canvas.drawCircle(g, 24, Paint()..color = const Color(0xFFFFF4E0));
    canvas.drawCircle(
      g,
      24,
      Paint()
        ..color = const Color(0xFF8A5A30)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final double needle = -1.2 + math.sin(t * 2.3) * .2 + glow * 1.6;
    canvas.drawLine(g, g + Offset(math.cos(needle), math.sin(needle)) * 18, Paint()
      ..color = const Color(0xFFE84855)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round);
    // The gate (back wall, left): closed doors, then light pours through.
    final Rect d = L.door;
    if (doorOpen > .01) {
      canvas.drawRect(
        d,
        Paint()..shader = Gradient.linear(d.topCenter, d.bottomCenter, const <Color>[Color(0xFFFFF4D6), Color(0xFFFFD08A)]),
      );
      // Light rays spilling into the room.
      canvas.drawPath(
        Path()
          ..moveTo(d.left, d.bottom)
          ..lineTo(d.right, d.bottom)
          ..lineTo(d.right + 260 * doorOpen, h)
          ..lineTo(d.left - 60 * doorOpen, h)
          ..close(),
        Paint()..color = const Color(0xFFFFE3B0).withValues(alpha: .35 * doorOpen),
      );
    }
    final double half = d.width / 2 * (1 - MaArt.ease(doorOpen));
    final Paint door = Paint()..color = const Color(0xFF8A5A30);
    canvas.drawRect(Rect.fromLTWH(d.left, d.top, half, d.height), door);
    canvas.drawRect(Rect.fromLTWH(d.right - half, d.top, half, d.height), door);
    for (final double x in <double>[d.left + half - 14, d.right - half + 6]) {
      if (half > 20) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, d.center.dy - 30, 8, 60), const Radius.circular(4)), Paint()..color = const Color(0xFFFFC94A));
      }
    }
    canvas.drawRect(
      d.inflate(8),
      Paint()
        ..color = const Color(0xFFC98A4E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14,
    );
    // Floor: warm boards.
    final Rect f = Rect.fromLTRB(0, MaIntroLayout.floor, w, h);
    canvas.drawRect(f, Paint()..color = const Color(0xFF9A6644));
    for (double y = MaIntroLayout.floor + 22; y < h; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(w, y), Paint()
        ..color = const Color(0x22000000)
        ..strokeWidth = 2);
    }
    canvas.drawRect(Rect.fromLTRB(0, MaIntroLayout.floor, w, MaIntroLayout.floor + 6), Paint()..color = const Color(0xFFC08860));
    // Hanging lamps (swing), with warm light cones.
    for (int i = 0; i < 2; i++) {
      final double lxp = L.cx0 + 300 + i * 520.0;
      final double sw = math.sin(t * 1.1 + i * 2) * .06;
      final Offset bulb = Offset(lxp + math.sin(sw) * 120, 120);
      canvas.drawLine(Offset(lxp, 0), bulb, Paint()
        ..color = const Color(0xFF2A2350)
        ..strokeWidth = 3);
      canvas.drawPath(
        Path()
          ..moveTo(bulb.dx - 20, bulb.dy + 14)
          ..lineTo(bulb.dx + 20, bulb.dy + 14)
          ..lineTo(bulb.dx + 190, MaIntroLayout.floor)
          ..lineTo(bulb.dx - 190, MaIntroLayout.floor)
          ..close(),
        Paint()..color = const Color(0xFFFFE9B8).withValues(alpha: .08 + .06 * glow),
      );
      canvas.drawPath(
        Path()
          ..moveTo(bulb.dx - 30, bulb.dy + 14)
          ..quadraticBezierTo(bulb.dx, bulb.dy - 26, bulb.dx + 30, bulb.dy + 14)
          ..close(),
        Paint()..color = const Color(0xFF2FA39A),
      );
      canvas.drawCircle(bulb + const Offset(0, 16), 9, Paint()..color = const Color(0xFFFFF3C4));
    }
  }

  /// The conveyor from the machine's slot to the letter's stage.
  static void conveyor(Canvas canvas, MaIntroLayout L, double t, double run) {
    final double x0 = L.lx - 230, x1 = L.slot.dx + 10;
    const double y = MaIntroLayout.beltTop;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(x0, y, x1, y + 26), const Radius.circular(13)), Paint()..color = const Color(0xFF2E2A4F));
    final Paint tread = Paint()
      ..color = const Color(0xFF55508A)
      ..strokeWidth = 4;
    final double off = (run * 60) % 30;
    for (double x = x0 + 14 + off; x < x1 - 10; x += 30) {
      canvas.drawLine(Offset(x, y + 4), Offset(x - 8, y + 22), tread);
    }
    for (double x = x0 + 13; x < x1; x += 52) {
      canvas.save();
      canvas.translate(x, y + 13);
      canvas.rotate(-run * 4);
      canvas.drawCircle(Offset.zero, 9, Paint()..color = const Color(0xFF8C86C8));
      canvas.drawLine(const Offset(-6, 0), const Offset(6, 0), Paint()
        ..color = const Color(0xFF2E2A4F)
        ..strokeWidth = 2);
      canvas.restore();
    }
    // Legs.
    for (double x = x0 + 40; x < x1; x += 160) {
      canvas.drawRect(Rect.fromLTWH(x, y + 26, 12, MaIntroLayout.floor - y - 26), Paint()..color = const Color(0xFF2E2A4F));
    }
  }

  /// The stamp press over the letter: a rail, a piston and a padded head.
  static void press(Canvas canvas, MaIntroLayout L, double down) {
    final double x = L.lx;
    canvas.drawRect(Rect.fromLTWH(x - 160, 0, 320, 26), Paint()..color = const Color(0xFF2E2A4F));
    final double headY = 70 + down * (L.letterCentre.dy - MaIntroLayout.letterSize * .56 - 26 - 70);
    canvas.drawRect(Rect.fromLTWH(x - 14, 20, 28, headY - 20), Paint()..color = const Color(0xFF8C86C8));
    canvas.drawRect(Rect.fromLTWH(x - 8, 20, 6, headY - 20), Paint()..color = const Color(0x55FFFFFF));
    final RRect head = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, headY), width: 200, height: 40), const Radius.circular(14));
    canvas.drawRRect(head, Paint()..color = const Color(0xFF2FA39A));
    canvas.drawRRect(head.deflate(6), Paint()..color = const Color(0xFF52D1C6));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, headY + 22), width: 170, height: 12), const Radius.circular(6)), Paint()..color = const Color(0xFFFFC94A));
  }

  /// The machine: a big friendly letter machine with gauge eyes.
  static void machine(Canvas canvas, MaIntroLayout L, MaMachine m, double t) {
    final Rect b = L.body;
    final double sh = m.shake * math.sin(t * 60) * 3;
    final double breath = (1 - m.awake) * math.sin(t * 2.2) * .012;
    canvas.save();
    canvas.translate(sh, 0);
    canvas.translate(b.center.dx, b.bottom);
    canvas.scale(1 - breath * .5, 1 + breath);
    canvas.translate(-b.center.dx, -b.bottom);
    // Chimney.
    final Offset ch = L.chimneyTop;
    canvas.drawRect(Rect.fromLTRB(ch.dx - 28, ch.dy, ch.dx + 28, b.top + 20), Paint()..color = const Color(0xFFC98A4E));
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: ch, width: 76, height: 22), const Radius.circular(8)), Paint()..color = const Color(0xFFD98A4E));
    // Body.
    final RRect body = RRect.fromRectAndRadius(b, const Radius.circular(40));
    canvas.drawRRect(body.shift(const Offset(8, 10)), Paint()..color = const Color(0x33000000));
    canvas.drawRRect(
      body,
      Paint()..shader = Gradient.linear(b.topCenter, b.bottomCenter, const <Color>[Color(0xFFFFF1DA), Color(0xFFF1D3A6)]),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..color = const Color(0xFFC98A4E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8,
    );
    // Gear window.
    final Offset gw = Offset(b.center.dx, b.top + 205);
    canvas.drawCircle(gw, 58, Paint()..color = const Color(0xFF2E2A4F));
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: gw, radius: 54)));
    _gear(canvas, gw + const Offset(-18, 6), 34, m.gears, const Color(0xFFFFC94A));
    _gear(canvas, gw + const Offset(30, -18), 24, -m.gears * 1.4 + .3, const Color(0xFF52D1C6));
    canvas.restore();
    canvas.drawCircle(
      gw,
      58,
      Paint()
        ..color = const Color(0xFFC98A4E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    // Chasing lights.
    for (int i = 0; i < 7; i++) {
      final double on = m.lights * (.5 + .5 * math.sin(t * 8 - i * .9));
      final Offset c = Offset(b.left + 50 + i * 40.0, b.bottom - 50);
      canvas.drawCircle(c, 9, Paint()..color = Color.lerp(const Color(0xFF6B5A44), const Color(0xFFFFE066), on)!);
      if (on > .5) {
        canvas.drawCircle(c, 16, Paint()..color = const Color(0xFFFFE066).withValues(alpha: .25 * on));
      }
    }
    // Eyes: gauges; asleep = closed lids, awake = pupils that look.
    for (final Offset e in <Offset>[L.eyeL, L.eyeR]) {
      canvas.drawCircle(e, 46, Paint()..color = const Color(0xFFC98A4E));
      canvas.drawCircle(e, 38, Paint()..color = const Color(0xFFFFFFFF));
      final double open = (m.awake * (1 - m.blink)).clamp(0.0, 1.0);
      final Offset pup = e + m.look * 12;
      canvas.save();
      canvas.clipPath(Path()..addOval(Rect.fromCircle(center: e, radius: 38)));
      canvas.drawCircle(pup, 15, Paint()..color = MaArt.ink);
      canvas.drawCircle(pup + const Offset(-5, -5), 5, Paint()..color = const Color(0xFFFFFFFF));
      // Lid.
      canvas.drawRect(Rect.fromLTRB(e.dx - 40, e.dy - 40, e.dx + 40, e.dy - 40 + 80 * (1 - open)), Paint()..color = const Color(0xFFF1D3A6));
      canvas.restore();
      if (open < .2) {
        canvas.drawArc(Rect.fromCircle(center: e + const Offset(0, 4), radius: 22), .3, math.pi - .6, false, Paint()
          ..color = MaArt.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round);
      }
    }
    // Mouth: a speaker grille that smiles when awake.
    final Offset mo = Offset(b.center.dx, b.top + 125);
    canvas.drawArc(Rect.fromCenter(center: mo, width: 90, height: 40 + 20 * m.awake), .2, math.pi - .4, false, Paint()
      ..color = MaArt.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round);
    // Output slot.
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(b.left - 6, L.slot.dy - 74, b.left + 60, L.slot.dy + 4), const Radius.circular(12)), Paint()..color = const Color(0xFF2E2A4F));
    // Button (on the left side).
    final Offset bt = L.button;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: bt + const Offset(14, 0), width: 40, height: 56), const Radius.circular(10)), Paint()..color = const Color(0xFFC98A4E));
    canvas.drawCircle(bt + Offset(m.button.clamp(0.0, 1.0) * 10, 0), 22, Paint()..color = const Color(0xFFE84855));
    canvas.drawCircle(bt + Offset(m.button.clamp(0.0, 1.0) * 10 - 6, -7), 7, Paint()..color = const Color(0x88FFFFFF));
    // Lever.
    final Offset lp = L.leverPivot;
    final double la = -2.3 + m.lever.clamp(-0.2, 1.2) * 1.2;
    final Offset knob = lp + Offset(math.cos(la), math.sin(la)) * 76;
    canvas.drawLine(lp, knob, Paint()
      ..color = const Color(0xFF8C86C8)
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round);
    canvas.drawCircle(knob, 16, Paint()..color = const Color(0xFFFFC94A));
    canvas.drawCircle(lp, 12, Paint()..color = const Color(0xFF2E2A4F));
    canvas.restore();
  }

  static Offset leverKnob(MaIntroLayout L, MaMachine m) {
    final double la = -2.3 + m.lever.clamp(-0.2, 1.2) * 1.2;
    return L.leverPivot + Offset(math.cos(la), math.sin(la)) * 76;
  }

  static void _gear(Canvas canvas, Offset c, double r, double a, Color col) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(a);
    final Path g = Path();
    const int teeth = 10;
    for (int i = 0; i < teeth * 2; i++) {
      final double ang = i * math.pi / teeth;
      final double rr = i.isEven ? r : r * .8;
      final Offset p = Offset(math.cos(ang), math.sin(ang)) * rr;
      i == 0 ? g.moveTo(p.dx, p.dy) : g.lineTo(p.dx, p.dy);
    }
    g.close();
    canvas.drawPath(g, Paint()..color = col);
    canvas.drawCircle(Offset.zero, r * .3, Paint()..color = const Color(0xFF2E2A4F));
    canvas.restore();
  }

  /// The crate the letter comes in; [open] lifts the lid off.
  static void crate(Canvas canvas, Offset c, double open) {
    final Rect r = Rect.fromCenter(center: c, width: 150, height: 96);
    canvas.drawRect(r, Paint()..color = const Color(0xFFD9A066));
    final Paint plank = Paint()
      ..color = const Color(0xFFB27A44)
      ..strokeWidth = 6;
    canvas.drawLine(r.topLeft, r.bottomRight, plank);
    canvas.drawRect(r, Paint()
      ..color = const Color(0xFF8A5A30)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6);
    if (open < 1) {
      canvas.save();
      canvas.translate(r.left + open * 160, r.top - open * 140);
      canvas.rotate(-open * 1.6);
      canvas.drawRect(const Rect.fromLTWH(-6, -16, 162, 18), Paint()..color = const Color(0xFFB27A44));
      canvas.restore();
    }
  }
}
