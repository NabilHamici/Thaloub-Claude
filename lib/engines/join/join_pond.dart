import 'dart:math' as math;
import 'dart:ui';

import 'join_art.dart';

/// Living touches over the painted pond (assets/games/join/join_pond_bg.jpg):
/// soft light shafts through the cave opening, glints drifting on the
/// water, fireflies over the gardens, spores floating down and a drip from
/// the vines. Positions are in the painting's pixels (mapped with the
/// layout), motion is keyed to time only; everything is subtle so the
/// letter stones and the bridge stay the focus.
abstract final class JoinPond {
  static double _h(int i) {
    final double v = math.sin(i * 127.1 + 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  static void ambient(Canvas c, JoinLayout L, double t) {
    // Light shafts from the opening in the cave roof (upper middle).
    for (int i = 0; i < 4; i++) {
      final Offset top = L.img(980 + i * 150.0, -20);
      final Offset bot = L.img(760 + i * 190.0, 1000);
      final double a = .05 + .035 * math.sin(t * .45 + i * 1.7);
      final double w = (60 + i * 14) * L.s;
      c.drawPath(
          Path()
            ..moveTo(top.dx - w * .4, top.dy)
            ..lineTo(top.dx + w * .4, top.dy)
            ..lineTo(bot.dx + w * 1.6, bot.dy)
            ..lineTo(bot.dx - w * 1.6, bot.dy)
            ..close(),
          Paint()..shader = Gradient.linear(top, bot, <Color>[Color.fromRGBO(220, 255, 200, a), const Color(0x00DCFFC8)]));
    }
    // Glints drifting on the pond (in the open water, away from the path).
    const List<Offset> glints = <Offset>[
      Offset(1500, 800), Offset(1700, 860), Offset(1900, 900), Offset(1600, 980), Offset(1820, 1020), //
      Offset(560, 960), Offset(700, 1050), Offset(860, 1130), Offset(980, 1060), Offset(1380, 760),
    ];
    for (int i = 0; i < glints.length; i++) {
      final double u = (t * .35 + _h(i)) % 1;
      final Offset p = L.img(glints[i].dx + u * 60, glints[i].dy);
      final double a = math.sin(u * math.pi) * .7;
      final double w = (26 + 30 * _h(i + 20)) * L.s;
      c.drawLine(p - Offset(w, 0), p + Offset(w, 0), Paint()
        ..color = Color.fromRGBO(235, 255, 255, a)
        ..strokeWidth = 3 * L.s + 1
        ..strokeCap = StrokeCap.round);
    }
    // Fireflies over the two gardens.
    for (int i = 0; i < 12; i++) {
      final double ph = _h(i + 40) * 6.28;
      final bool leftGarden = i.isEven;
      final Offset base = leftGarden ? L.img(300 + _h(i + 41) * 700, 560 + _h(i + 42) * 160) : L.img(1500 + _h(i + 43) * 700, 560 + _h(i + 44) * 180);
      final Offset p = base + Offset(math.sin(t * (.3 + _h(i + 45) * .3) + ph) * 40, math.sin(t * (.5 + _h(i + 46) * .3) + ph * 1.3) * 22);
      final double b = .3 + .7 * math.pow(.5 + .5 * math.sin(t * 2.1 + ph * 2), 3).toDouble();
      c.drawCircle(p, 10, Paint()..shader = Gradient.radial(p, 10, <Color>[Color.fromRGBO(230, 255, 160, .55 * b), const Color(0x00E6FFA0)]));
      c.drawCircle(p, 2, Paint()..color = Color.fromRGBO(250, 255, 215, b));
    }
    // Spores floating down through the light.
    for (int i = 0; i < 10; i++) {
      final double u = (t * .05 + i / 10) % 1;
      final Offset p = L.img(800 + _h(i + 60) * 900 + math.sin(t * .8 + i) * 30, 80 + u * 700);
      c.drawCircle(p, 2, Paint()..color = Color.fromRGBO(255, 255, 230, .7 * math.sin(u * math.pi)));
    }
    // A drop falling from the hanging vines into the pond, now and then.
    final double d = (t % 3.4) / 3.4;
    if (d < .35) {
      final Offset a = L.img(1250, 520), b = L.img(1250, 760);
      final double u = d / .35;
      c.drawCircle(Offset.lerp(a, b, u * u)!, 2.6, Paint()..color = const Color(0xCCDFFBFF));
    } else if (d < .6) {
      final double u = (d - .35) / .25;
      final Offset b = L.img(1250, 760);
      c.drawOval(Rect.fromCenter(center: b, width: 10 + 60 * u * L.s, height: 4 + 16 * u * L.s), Paint()
        ..color = Color.fromRGBO(230, 255, 255, .7 * (1 - u))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5);
    }
  }
}
