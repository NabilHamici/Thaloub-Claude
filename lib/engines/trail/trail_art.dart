import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show TextPainter, TextSpan;

import '../join/join_art.dart' show JoinArt;
import '../ma_common/ma_art.dart';
import '../paint/paint_art.dart' show PaintArt;
import '../paint/paint_voice.dart';

/// Where everything sits (world px; height 720, width follows the screen).
///
/// The scene is a painted ancient valley (assets/games/trail/), drawn
/// "cover": phones crop sky from the top, iPads crop the sides (the four
/// rune stones and the circle stay in view on every screen). Every anchor
/// is a pixel of the painting mapped through the same transform, so the
/// monuments, the circle and Thaloub line up on every device.
class TrailLayout {
  TrailLayout(this.w, this.h, {this.left = 0, this.right = 0});
  final double w, h, left, right;

  static const double imgW = 2136, imgH = 1199;
  static const double replayR = 46;

  double get usable => w - left - right;
  double get x0 => left;
  double fx(double f) => x0 + usable * f;

  double get s => math.max(w / imgW, h / imgH);
  double get ox => (w - imgW * s) * .5;
  double get oy => (h - imgH * s) * 1.0;
  Offset img(double x, double y) => Offset(ox + x * s, oy + y * s);

  /// The meadow line Thaloub walks on, and his spot (in front of the big
  /// rock, right of the circle).
  double get floor => img(0, 1030).dy;
  double get thaloubX => img(1720, 0).dx;

  /// The magic circle on the ground (centre and radii).
  Offset get circle => img(1048, 1043);
  double get circleRx => 451 * s;
  double get circleRy => 155 * s;

  /// Where he stands for the last reading: the circle's right rim.
  Offset get circleStand => Offset(circle.dx + circleRx * .78, floor);

  /// The rune monuments, in the order they awaken (right to left).
  static const List<String> monuments = <String>['rune4', 'rune3', 'rune2', 'rune1'];

  /// Layer rectangles in painting pixels (x, y, w, h) — see
  /// docs/m9_trail_evidence/valley_layers/layers.json.
  static const Map<String, Rect> layers = <String, Rect>{
    'rune1': Rect.fromLTWH(433, 537, 180, 313),
    'rune2': Rect.fromLTWH(873, 584, 85, 160),
    'rune3': Rect.fromLTWH(1212, 581, 70, 93),
    'rune4': Rect.fromLTWH(1449, 558, 86, 144),
    'circle': Rect.fromLTWH(597, 888, 902, 311),
    'canopy_right': Rect.fromLTWH(1040, 0, 1096, 560),
    'canopy_left': Rect.fromLTWH(0, 0, 720, 520),
    'grass_left': Rect.fromLTWH(0, 880, 420, 319),
    'grass_right': Rect.fromLTWH(1700, 1000, 436, 199),
  };
  static const Map<String, Offset> pivots = <String, Offset>{
    'canopy_right': Offset(1660, 700),
    'canopy_left': Offset(170, 520),
    'grass_left': Offset(150, 1199),
    'grass_right': Offset(1950, 1199),
  };

  /// A layer's rectangle in world coordinates.
  Rect layer(String name) {
    final Rect r = layers[name]!;
    return Rect.fromPoints(img(r.left, r.top), img(r.right, r.bottom));
  }

  Offset pivot(String name) => img(pivots[name]!.dx, pivots[name]!.dy);

  /// The glowing heart of monument [i]'s runes.
  Offset monument(int i) => layer(monuments[i]).center;

  /// The light-painting that appears over the circle at the end.
  Rect get canvas {
    final double cw = (usable * .22).clamp(230.0, 330.0);
    final double ch = cw * .72;
    return Rect.fromCenter(center: Offset(circle.dx, math.min(350, circle.dy - circleRy - ch / 2 - 52)), width: cw, height: ch);
  }

  /// The reading word (rounds 1–3), floating over the far valley between
  /// the stones (clear of every rune).
  Offset get wordCentre => Offset(circle.dx, 168);
  double get wordSize => (usable * .062).clamp(84.0, 100.0);

  /// Word cards for round 4 (index 0 on the right).
  List<Offset> cards(int n) {
    final double gap = math.min(215, usable * .19);
    final Offset c = Offset(circle.dx, 172);
    return <Offset>[for (int i = 0; i < n; i++) Offset(c.dx + ((n - 1) / 2 - i) * gap, c.dy)];
  }

  Size get cardSize {
    final double cw = math.min(190, usable * .16);
    return Size(cw, cw * .6);
  }

  Offset get replay => Offset(x0 + usable - 74, 86);
  Offset get stars => Offset(circle.dx, 52);
}

/// Letter boxes of a word laid out at [centre] (world coords), letter 0 on
/// the right as read.
class WordGeom {
  WordGeom(this.letters, this.centre, this.fs, {this.spread = 0}) {
    final TextPainter tp = JoinArt.word(letters, fs, spread: spread);
    size = Size(tp.width, tp.height);
    final Offset o = centre - Offset(tp.width / 2, tp.height / 2);
    boxes = <Rect>[for (final Rect b in JoinArt.letterBoxes(letters, fs, spread: spread)) b.shift(o)];
  }

  /// Letter spacing for reading (see [JoinArt.spacedText]).
  final int spread;
  final List<PaintLetter> letters;
  final Offset centre;
  final double fs;
  late final Size size;
  late final List<Rect> boxes;

  Rect get bounds => Rect.fromCenter(center: centre, width: size.width, height: size.height);

  /// The touch band around the word (generous for small fingers).
  Rect get band => bounds.inflate(fs * .45);

  /// The letter whose column contains x (−1 = none).
  int letterAtX(double x) {
    for (int i = 0; i < boxes.length; i++) {
      if (x >= boxes[i].left - 6 && x <= boxes[i].right + 6) {
        return i;
      }
    }
    return -1;
  }
}

abstract final class TrailArt {
  // =========================================================== the word

  /// The reading word with a lit state per letter ([lit] 0 → 1 each),
  /// [bounce] per letter, numbered dots and an arrow when [guides].
  static void word(Canvas c, WordGeom g, double t, {List<double> lit = const <double>[0, 0, 0], List<double> bounce = const <double>[0, 0, 0], bool guides = true, double alpha = 1, double ribbon = 1}) {
    final Rect b = g.bounds;
    if (ribbon > 0) {
      // A soft ribbon of light the word rests on.
      final RRect rr = RRect.fromRectAndRadius(Rect.fromLTRB(b.left - g.fs * .3, b.top - g.fs * .12, b.right + g.fs * .3, b.bottom + (guides ? 34 : g.fs * .12)), Radius.circular(g.fs * .45));
      c.drawRRect(rr.shift(const Offset(0, 6)), Paint()..color = Color.fromRGBO(60, 30, 90, .18 * alpha * ribbon));
      c.drawRRect(rr, Paint()..color = Color.fromRGBO(255, 252, 244, .9 * alpha * ribbon));
      c.drawRRect(rr, Paint()
        ..color = Color.fromRGBO(200, 170, 255, .7 * alpha * ribbon)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
    if (alpha < 1) {
      c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    }
    // Glow behind the lit letters.
    for (int i = 0; i < g.boxes.length; i++) {
      if (lit[i] > 0) {
        final Rect r = g.boxes[i];
        c.drawCircle(r.center, r.height * .55, Paint()..shader = Gradient.radial(r.center, r.height * .6, <Color>[g.letters[i].color.withValues(alpha: .45 * lit[i]), g.letters[i].color.withValues(alpha: 0)]));
      }
    }
    // Each letter dims until it has been heard (all bright when none is lit
    // yet, so the word reads as a whole first).
    final bool any = lit.any((double v) => v > 0);
    c.save();
    final double bo = bounce.fold(0, (double a, double v) => a + v);
    if (bo > 0) {
      // Per-letter lift: draw the word once per letter, clipped.
      for (int i = 0; i < g.boxes.length; i++) {
        final Rect r = g.boxes[i];
        c.save();
        c.clipRect(Rect.fromLTRB(r.left - 2, r.top - g.fs, r.right + 2, r.bottom + g.fs));
        c.translate(0, -bounce[i] * g.fs * .12);
        _letters(c, g);
        c.restore();
      }
    } else {
      _letters(c, g);
      if (any) {
        for (int i = 0; i < g.boxes.length; i++) {
          if (lit[i] < 1) {
            final Rect r = g.boxes[i];
            c.drawRect(Rect.fromLTRB(r.left, r.top - g.fs * .5, r.right, r.bottom + 4), Paint()..color = Color.fromRGBO(255, 252, 244, .55 * (1 - lit[i])));
          }
        }
      }
    }
    c.restore();
    if (guides) {
      // Numbered dots under each letter and a dashed arrow, right to left.
      final double y = b.bottom + 2;
      for (int i = 0; i < g.boxes.length; i++) {
        final Offset p = Offset(g.boxes[i].center.dx, y);
        final PaintLetter l = g.letters[i];
        c.drawCircle(p, 12, Paint()..color = lit[i] > .5 ? l.color : const Color(0xFFFFFFFF));
        c.drawCircle(p, 12, Paint()
          ..color = l.deep
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
        final TextPainter n = MaArt.text(TextSpan(text: '${i + 1}', style: MaArt.cairo(15, lit[i] > .5 ? const Color(0xFFFFFFFF) : l.deep)));
        n.paint(c, p - Offset(n.width / 2, n.height / 2));
      }
      final Paint dash = Paint()
        ..color = const Color(0xFF9A6BFF)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      final double ay = y + 22;
      final double xr = b.right + 10, xl = b.left - 10;
      final double off = (t * 40) % 22;
      for (double x = xr - off; x > xl + 16; x -= 22) {
        c.drawLine(Offset(x, ay), Offset(math.max(xl + 16, x - 11), ay), dash);
      }
      c.drawPath(
          Path()
            ..moveTo(xl, ay)
            ..lineTo(xl + 18, ay - 10)
            ..lineTo(xl + 18, ay + 10)
            ..close(),
          Paint()..color = const Color(0xFF9A6BFF));
    }
    if (alpha < 1) {
      c.restore();
    }
  }

  static void _letters(Canvas c, WordGeom g) {
    JoinArt.lettersWord(c, g.centre, g.letters, g.fs, outline: 1.3, spread: g.spread);
  }

  /// The trail of light left by the finger.
  static void fingerTrail(Canvas c, List<Offset> pts, double t) {
    if (pts.length < 2) {
      return;
    }
    for (int i = 1; i < pts.length; i++) {
      final double u = i / pts.length;
      c.drawLine(pts[i - 1], pts[i], Paint()
        ..color = Color.fromRGBO(255, 236, 150, .7 * u)
        ..strokeWidth = 4 + 14 * u
        ..strokeCap = StrokeCap.round);
    }
    final Offset h = pts.last;
    c.drawCircle(h, 20, Paint()..shader = Gradient.radial(h, 20, const <Color>[Color(0xCCFFF6C8), Color(0x00FFF6C8)]));
  }

  /// A word card (round 4).
  static void card(Canvas c, Offset p, Size s, List<PaintLetter> letters, double t, {double alpha = 1, double glow = 0, double wobble = 0, double lift = 0, List<double>? lit}) {
    if (alpha <= .01) {
      return;
    }
    c.save();
    c.translate(p.dx + math.sin(wobble * 30) * 10 * wobble, p.dy - lift);
    if (alpha < 1) {
      c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    }
    final Rect r = Rect.fromCenter(center: Offset.zero, width: s.width, height: s.height);
    if (glow > 0) {
      c.drawRRect(RRect.fromRectAndRadius(r.inflate(14 * glow), const Radius.circular(30)), Paint()..color = Color.fromRGBO(255, 236, 150, .6 * glow));
    }
    c.drawRRect(RRect.fromRectAndRadius(r.shift(const Offset(0, 6)), const Radius.circular(22)), Paint()..color = const Color(0x33402060));
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(22)), Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const <Color>[Color(0xFFFFFCF2), Color(0xFFF4E8D2)]));
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(22)), Paint()
      ..color = const Color(0xFFB89BE8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    final double fs = s.height * .62;
    JoinArt.lettersWord(c, const Offset(0, 4), letters, fs);
    if (lit != null) {
      final WordGeom g = WordGeom(letters, const Offset(0, 4), fs);
      for (int i = 0; i < 3; i++) {
        if (lit[i] > 0) {
          final Rect b = g.boxes[i];
          c.drawCircle(Offset(b.center.dx, r.bottom - 12), 6 * lit[i], Paint()..color = letters[i].color);
        }
      }
    }
    if (alpha < 1) {
      c.restore();
    }
    c.restore();
  }

  // =========================================================== the canvas

  /// The painting of light that the last reading draws above the circle:
  /// a glowing frame, the picture painting itself in ([paint] 0 → 1),
  /// shown as it appears ([k] 0 → 1).
  static void bigCanvas(Canvas c, TrailLayout L, double t, {double paint = 0, double glow = 0, double k = 1}) {
    if (k <= 0) {
      return;
    }
    final Rect r = L.canvas;
    c.save();
    final double sc = .6 + .4 * k;
    c.translate(r.center.dx, r.center.dy + (1 - k) * 60);
    c.scale(sc);
    c.translate(-r.center.dx, -r.center.dy);
    final RRect fr = RRect.fromRectAndRadius(r.inflate(12), const Radius.circular(14));
    c.drawRRect(fr.inflate(18 + 6 * math.sin(t * 2)), Paint()..color = Color.fromRGBO(140, 230, 255, .22 * k));
    c.drawRRect(fr, Paint()..color = Color.fromRGBO(200, 245, 255, .85 * k));
    c.drawRect(r, Paint()..color = Color.fromRGBO(255, 253, 246, .95 * k));
    if (paint > 0) {
      c.save();
      c.clipRect(r);
      _painting(c, r, t, paint);
      c.restore();
    }
    c.drawRRect(fr, Paint()
      ..color = Color.fromRGBO(120, 220, 255, k)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4);
    c.restore();
  }

  /// The finished picture of the journey: a sunny sky, hills, a river with
  /// stepping stones (the bridge), the little house, a tree, three balloons
  /// in the letters' colours. [u] 0 → 1 paints it in, brush-sweep by
  /// brush-sweep, bottom-right to top-left (as a hand moves when painting
  /// right to left).
  static void _painting(Canvas c, Rect r, double t, double u) {
    double part(double a, double b) => ((u - a) / (b - a)).clamp(0.0, 1.0);
    void sweep(double k, void Function() draw) {
      if (k <= 0) {
        return;
      }
      c.save();
      c.clipRect(Rect.fromLTRB(r.right - r.width * 1.1 * k, r.top, r.right, r.bottom));
      draw();
      c.restore();
    }

    final double w = r.width, h = r.height;
    Offset P(double x, double y) => Offset(r.left + w * x, r.top + h * y);
    sweep(part(0, .3), () {
      c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const <Color>[Color(0xFF8FD3FF), Color(0xFFDDF3FF)]));
      c.drawCircle(P(.8, .22), h * .12, Paint()..color = const Color(0xFFFFD45A));
      for (int i = 0; i < 8; i++) {
        final double a = i * math.pi / 4 + t * .3;
        c.drawLine(P(.8, .22) + Offset(math.cos(a), math.sin(a)) * h * .16, P(.8, .22) + Offset(math.cos(a), math.sin(a)) * h * .22, Paint()
          ..color = const Color(0xFFFFC23D)
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
      }
    });
    sweep(part(.3, .6), () {
      c.drawPath(
          Path()
            ..moveTo(r.left, P(0, .62).dy)
            ..quadraticBezierTo(P(.3, .42).dx, P(.3, .42).dy, P(.6, .6).dx, P(.6, .6).dy)
            ..quadraticBezierTo(P(.85, .5).dx, P(.85, .5).dy, r.right, P(1, .58).dy)
            ..lineTo(r.right, r.bottom)
            ..lineTo(r.left, r.bottom)
            ..close(),
          Paint()..color = const Color(0xFF6CC46A));
      // The river with its stepping stones.
      c.drawPath(
          Path()
            ..moveTo(P(.42, .64).dx, P(.42, .64).dy)
            ..quadraticBezierTo(P(.5, .8).dx, P(.5, .8).dy, P(.38, 1).dx, r.bottom)
            ..lineTo(P(.62, 1).dx, r.bottom)
            ..quadraticBezierTo(P(.66, .8).dx, P(.66, .8).dy, P(.5, .64).dx, P(.5, .64).dy)
            ..close(),
          Paint()..color = const Color(0xFF5CC3E4));
      for (int i = 0; i < 4; i++) {
        c.drawOval(Rect.fromCenter(center: P(.47 + i * .035, .72 + i * .07), width: w * .07, height: h * .035), Paint()..color = const Color(0xFFEFE0B4));
      }
    });
    sweep(part(.6, 1), () {
      // The house.
      final Rect hs = Rect.fromLTWH(P(.12, .48).dx, P(.12, .48).dy, w * .2, h * .2);
      c.drawRect(hs, Paint()..color = const Color(0xFFFFF1D6));
      c.drawPath(
          Path()
            ..moveTo(hs.left - 6, hs.top)
            ..lineTo(hs.center.dx, hs.top - h * .13)
            ..lineTo(hs.right + 6, hs.top)
            ..close(),
          Paint()..color = const Color(0xFFE5533D));
      c.drawRect(Rect.fromLTWH(hs.center.dx - w * .025, hs.bottom - h * .1, w * .05, h * .1), Paint()..color = const Color(0xFF8A5A36));
      // A tree.
      c.drawLine(P(.86, .7), P(.86, .52), Paint()
        ..color = const Color(0xFF7A5238)
        ..strokeWidth = 5);
      c.drawCircle(P(.86, .46), h * .1, Paint()..color = const Color(0xFF3F9E55));
      // Three balloons: رَ purple, سَ green, مَ orange.
      final List<Color> bc = <Color>[PaintLetter.ra.color, PaintLetter.sa.color, PaintLetter.ma.color];
      for (int i = 0; i < 3; i++) {
        final Offset b = P(.62 - i * .1, .2 + (i % 2) * .06) + Offset(0, math.sin(t * 1.5 + i) * 3);
        c.drawLine(b + Offset(0, h * .06), b + Offset(0, h * .2), Paint()
          ..color = const Color(0x88444444)
          ..strokeWidth = 1.2);
        c.drawOval(Rect.fromCenter(center: b, width: w * .07, height: h * .12), Paint()..color = bc[i]);
        c.drawOval(Rect.fromCenter(center: b - Offset(w * .01, h * .025), width: w * .02, height: h * .03), Paint()..color = const Color(0x88FFFFFF));
      }
    });
  }

  // =========================================================== HUD bits

  static void stars(Canvas c, Offset p, int n, int filled, double t, {double pop = 0}) => JoinArt.stars(c, p, n, filled, t, pop: pop);

  static void replay(Canvas c, Offset p, double t, {bool playing = false, double nudge = 0}) => PaintArt.replay(c, p, t, playing: playing, nudge: nudge);

  static void hand(Canvas c, Offset tip, double t) => PaintArt.hand(c, tip, t);
}
