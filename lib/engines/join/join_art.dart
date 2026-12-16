import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show TextBox, TextPainter, TextSelection, TextSpan;

import '../../core/arabic/arabic_joining.dart';
import '../ma_common/ma_art.dart';
import '../paint/paint_art.dart' show PaintArt;
import '../paint/paint_voice.dart';

/// Where everything sits (world px; height 720, width follows the screen).
///
/// The scene is a painted cave pond (assets/games/join/join_pond_bg.jpg,
/// drawn "cover": the width-fit on phones crops cave ceiling, the
/// height-fit on iPads crops the sides). Every gameplay anchor is defined in
/// the painting's own pixels and mapped through the same transform, so the
/// stepping-stone bridge, the banks and Thaloub's spots line up with the
/// painting on every screen. The bridge runs from Thaloub's bank (bottom
/// right) to the far bank (upper left): built right to left, as Arabic
/// reads, and away from us into the cave.
class JoinLayout {
  JoinLayout(this.w, this.h, {this.left = 0, this.right = 0});
  final double w, h, left, right;

  /// The painting's size in pixels.
  static const double imgW = 2348, imgH = 1342;

  /// Bridge stones: Thaloub's demonstration, then one per round.
  static const int segments = 6;

  static const double tileR = 60;
  static const double replayR = 46;

  double get usable => w - left - right;
  double get x0 => left;

  /// Cover scale and offset of the painting.
  double get s => math.max(w / imgW, h / imgH);
  double get ox => (w - imgW * s) * .5;
  double get oy => (h - imgH * s) * .8;

  /// A painting pixel in world coordinates.
  Offset img(double x, double y) => Offset(ox + x * s, oy + y * s);

  /// Thaloub's bank: the ground line he stands on.
  double get floor => img(0, 1182).dy;

  /// His spot (the paving stones of the near bank), where he arrives and
  /// where he stands during the game.
  double get thaloubX => img(1710, 0).dx;
  double get standX => img(1645, 0).dx;

  /// The lip of his bank, over the water.
  double get edgeX => img(1420, 0).dx;

  /// The reed pen, stuck between the paving stones and the edge.
  Offset get qalam => Offset(img(1492, 0).dx, floor + 2);

  /// Where he stands to pull the pen out (just right of it).
  double get pullX => qalam.dx + 58;

  /// The far bank's paving stones: where he lands after crossing.
  Offset get far => img(468, 828);
  double get farX => far.dx;

  /// The bridge stones' resting places (top-face centre), 0 next to his bank.
  static const List<Offset> _slots = <Offset>[Offset(1288, 1098), Offset(1164, 1010), Offset(1042, 950), Offset(926, 904), Offset(806, 868), Offset(690, 838)];
  Offset slot(int i) => img(_slots[i].dx, _slots[i].dy);

  /// Depth of stone [i]: 1 near … smaller far away.
  static double depth(int i) => 1 - .36 * i / (segments - 1);

  /// The stone's width (top face) and its visible thickness.
  double slabW(int i) => 236 * s * depth(i);
  double slabH(int i) => slabW(i) * .3;

  /// Stone [i]'s footprint (top face) in world coordinates.
  Rect segment(int i) => Rect.fromCenter(center: slot(i), width: slabW(i), height: slabH(i));

  /// The water surface just around stone [i] (splashes, ripples).
  Offset waterAt(int i) => slot(i) + Offset(0, slabH(i) * .9);

  /// Bridge extents (used for "on the bridge" checks).
  double get bankR => slot(0).dx + slabW(0) * .6;
  double get bankL => slot(segments - 1).dx - slabW(segments - 1) * .6;
  double get span => bankR - bankL;

  /// Thaloub's scale with depth: full size on his bank, smaller far away.
  double zoomAt(double x) {
    final double u = ((standX - x) / (standX - farX)).clamp(0.0, 1.0);
    return .92 - .28 * u;
  }

  /// The letter stones float in a row over the back of the pond, between
  /// the far bank and Thaloub.
  Offset get tileCentre => Offset((farX + 40 + standX - 80) / 2, 300);

  /// Stone places for [n] stones, index 0 on the right (read first).
  List<Offset> tiles(int n) {
    final double room = (standX - 80) - (farX + 40);
    final double gap = n <= 1 ? 0 : math.min(230, (room - 2 * tileR) / (n - 1));
    final Offset c = tileCentre;
    return <Offset>[for (int i = 0; i < n; i++) Offset(c.dx + ((n - 1) / 2 - i) * gap, c.dy)];
  }

  /// Where the letter stones rise from (the pond below them).
  Offset riseFrom(Offset home) => Offset(home.dx, home.dy + 190);

  /// The water's surface under a letter stone.
  double get water => tileCentre.dy + 150;

  /// "Listen again" (top right).
  Offset get replay => Offset(x0 + usable - 74, 86);

  /// The star ribbon.
  Offset get stars => Offset(tileCentre.dx, 58);
}

/// The letter of each glyph used on the bridge.
PaintLetter? joinLetterOf(String base) {
  for (final PaintLetter l in PaintLetter.values) {
    if (l.base == base) {
      return l;
    }
  }
  return null;
}

abstract final class JoinArt {
  static const Color ink = Color(0xFF2B1A5C);
  static const Color inkHi = Color(0xFF7C5CFF);
  static const Color wood = Color(0xFFFFF4DE);
  static const Color woodDeep = Color(0xFF7A5232);

  static final Map<String, TextPainter> _tp = <String, TextPainter>{};

  /// Cached text: [letters] (bare, no harakat) shaped into one word in one
  /// colour. Cairo shapes the real joined forms: سم joins, ر never joins
  /// the letter after it. Fathas are drawn by hand on top (Cairo's own are
  /// too small at bridge size: رَ would read as ز).
  static TextPainter word(List<PaintLetter> letters, double fs, {Color? solid, int spread = 0}) {
    final String key = '${letters.map((PaintLetter l) => l.name).join()}|${fs.toStringAsFixed(1)}|${(solid ?? ink).toARGB32()}|$spread';
    return _tp.putIfAbsent(key, () {
      if (_tp.length > 400) {
        _tp.clear();
      }
      return MaArt.text(TextSpan(text: spacedText(letters, spread).$1, style: MaArt.cairo(fs, solid ?? ink)));
    });
  }

  /// The word's display text and where each letter starts in it. With
  /// [spread] > 0 the letters are spaced out for reading: a joined pair is
  /// stretched with tatweel (U+0640, the join stays connected), and after a
  /// non-joining letter thin spaces are added. The letters themselves stay
  /// logical Unicode; only the display is wider (step 9).
  static (String, List<int>) spacedText(List<PaintLetter> letters, int spread) {
    final StringBuffer sb = StringBuffer();
    final List<int> starts = <int>[];
    for (int i = 0; i < letters.length; i++) {
      starts.add(sb.length);
      sb.write(letters[i].base);
      if (spread > 0 && i < letters.length - 1) {
        sb.write((ArabicJoining.connects(letters[i].glyph, letters[i + 1].glyph) ? '\u0640' : '\u2009') * spread);
      }
    }
    return (sb.toString(), starts);
  }

  static final Map<String, List<Rect>> _boxes = <String, List<Rect>>{};

  /// Where each letter of the shaped word sits (relative to its painter).
  static List<Rect> letterBoxes(List<PaintLetter> letters, double fs, {int spread = 0}) {
    final String key = '${letters.map((PaintLetter l) => l.name).join()}|${fs.toStringAsFixed(1)}|$spread';
    return _boxes.putIfAbsent(key, () {
      if (_boxes.length > 400) {
        _boxes.clear();
      }
      final TextPainter tp = word(letters, fs, spread: spread);
      final List<int> starts = spacedText(letters, spread).$2;
      return <Rect>[
        for (int i = 0; i < letters.length; i++)
          () {
            final List<TextBox> b = tp.getBoxesForSelection(TextSelection(baseOffset: starts[i], extentOffset: starts[i] + 1));
            return b.isEmpty ? Rect.zero : b.first.toRect();
          }(),
      ];
    });
  }

  /// A word of joined letters: ink outline, each letter in its own colour
  /// (clipped to its glyph), a clear fatha over the start of each.
  static void lettersWord(Canvas c, Offset center, List<PaintLetter> letters, double fs, {double outline = 1, int spread = 0}) {
    final TextPainter edge = word(letters, fs, spread: spread);
    final Offset o = center - Offset(edge.width / 2, edge.height / 2);
    final double d = math.max(1.2, fs / 34) * outline;
    for (final Offset k in <Offset>[Offset(-d, 0), Offset(d, 0), Offset(0, -d), Offset(0, d), Offset(d * .7, d * 1.4)]) {
      edge.paint(c, o + k);
    }
    final List<Rect> boxes = letterBoxes(letters, fs, spread: spread);
    for (int i = 0; i < letters.length; i++) {
      final Rect b = boxes[i];
      if (b.isEmpty) {
        continue;
      }
      // With spacing, a joined letter's stretched join (tatweel, on its left
      // in RTL) takes the letter's colour up to the next letter.
      final bool stretched = spread > 0 && i < letters.length - 1 && ArabicJoining.connects(letters[i].glyph, letters[i + 1].glyph) && !boxes[i + 1].isEmpty;
      final double left = stretched ? boxes[i + 1].right : b.left;
      c.save();
      c.clipRect(Rect.fromLTRB(o.dx + left - .6, o.dy - fs, o.dx + b.right + .6, o.dy + edge.height + fs));
      word(letters, fs, solid: letters[i].color, spread: spread).paint(c, o);
      c.restore();
    }
    for (int i = 0; i < letters.length; i++) {
      final Rect b = boxes[i];
      if (b.isEmpty) {
        continue;
      }
      final PaintLetter l = letters[i];
      final double x = o.dx + b.right - math.min(b.width * .38, fs * .24);
      final double y = o.dy + b.center.dy + l.fathaAt.dy * fs;
      PaintArt.fatha(c, Offset(x, y), fs * .26, l.color, outline: ink);
    }
  }

  // ------------------------------------------------------------ the bridge

  static const Color stoneTop = Color(0xFFEFE0B4);
  static const Color stoneTop2 = Color(0xFFE2CF9C);
  static const Color stoneSide = Color(0xFFA9875A);
  static const Color stoneSideDeep = Color(0xFF7D6142);
  static const Color stoneEdge = Color(0xFF5E4A36);

  /// A slot still waiting for its stone: rings of light on the water and a
  /// faint dotted outline, brighter for the next one to be built.
  static void marker(Canvas c, JoinLayout L, int i, double t, {bool next = false}) {
    final Rect r = L.segment(i);
    final Offset w = L.waterAt(i);
    final double k = next ? 1 : .45;
    for (int q = 0; q < 2; q++) {
      final double u = (t * .55 + q * .5 + i * .17) % 1;
      c.drawOval(Rect.fromCenter(center: w, width: r.width * (.6 + u * .7), height: r.height * (.9 + u)), Paint()
        ..color = Color.fromRGBO(200, 255, 245, .45 * (1 - u) * k)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5);
    }
    if (next) {
      final double g = .5 + .5 * math.sin(t * 3);
      c.drawOval(Rect.fromCenter(center: w, width: r.width * .9, height: r.height * 1.1), Paint()..shader = Gradient.radial(w, r.width * .5, <Color>[Color.fromRGBO(255, 240, 170, .35 * g), const Color(0x00FFF0AA)]));
    }
    // Dotted outline of the stone to come.
    final RRect top = RRect.fromRectAndRadius(r.shift(Offset(0, r.height * .5)), Radius.circular(r.height * .45));
    final Path p = Path()..addRRect(top);
    final Paint dash = Paint()
      ..color = Color.fromRGBO(255, 250, 220, .55 * k)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final PathMetric m in p.computeMetrics()) {
      for (double d = (t * 14) % 14; d < m.length; d += 14) {
        c.drawPath(m.extractPath(d, d + 7), dash);
      }
    }
  }

  /// A stepping stone of the bridge (in the painting's style: a cream top,
  /// warm sides, a soft shadow on the water). [rise] 0 → 1 lifts it out of
  /// the water; [crack] draws the old, broken kind.
  static Path stoneShape(Rect top) => Path()..addRRect(RRect.fromRectAndRadius(top, Radius.circular(top.height * .42)));

  static void slab(Canvas c, Rect top, double t, {double rise = 1, double glow = 0, double bob = 0, bool crack = false, double alpha = 1, double tilt = 0}) {
    if (alpha <= .01) {
      return;
    }
    final double thick = top.height * .7;
    final double sink = (1 - rise) * (top.height + thick) * 1.1;
    final Rect r = top.shift(Offset(0, sink + bob));
    c.save();
    // Below the water line nothing shows (the stone surfaces).
    final double waterline = top.bottom + thick * .55 + bob;
    c.clipRect(Rect.fromLTRB(r.left - 60, r.top - 400, r.right + 60, waterline + 2));
    if (tilt != 0) {
      c.translate(r.center.dx, r.center.dy);
      c.rotate(tilt);
      c.translate(-r.center.dx, -r.center.dy);
    }
    if (alpha < 1) {
      c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    }
    if (glow > 0) {
      c.drawRRect(RRect.fromRectAndRadius(r.inflate(10 * glow), Radius.circular(r.height)), Paint()..color = Color.fromRGBO(255, 236, 150, .55 * glow));
    }
    // Side (thickness), then the top face.
    final RRect side = RRect.fromRectAndRadius(Rect.fromLTRB(r.left, r.top + r.height * .45, r.right, r.bottom + thick), Radius.circular(r.height * .42));
    c.drawRRect(side, Paint()..shader = Gradient.linear(side.outerRect.topCenter, side.outerRect.bottomCenter, const <Color>[stoneSide, stoneSideDeep]));
    c.drawRRect(side, Paint()
      ..color = stoneEdge.withValues(alpha: .7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6);
    final RRect face = RRect.fromRectAndRadius(r, Radius.circular(r.height * .42));
    c.drawRRect(face, Paint()..shader = Gradient.linear(r.topLeft, r.bottomRight, crack ? const <Color>[Color(0xFFCFC3A2), Color(0xFFA9A07C)] : const <Color>[stoneTop, stoneTop2]));
    c.drawRRect(face, Paint()
      ..color = stoneEdge.withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6);
    // Light catching the near edge.
    c.drawLine(Offset(r.left + r.height * .5, r.bottom - 2), Offset(r.right - r.height * .5, r.bottom - 2), Paint()
      ..color = const Color(0x55FFFFFF)
      ..strokeWidth = 2);
    if (crack) {
      final Paint cr = Paint()
        ..color = const Color(0xFF6C5A40)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      c.drawPath(
          Path()
            ..moveTo(r.left + r.width * .3, r.top + 2)
            ..lineTo(r.left + r.width * .42, r.center.dy)
            ..lineTo(r.left + r.width * .36, r.bottom - 2),
          cr);
      // Moss.
      c.drawOval(Rect.fromLTWH(r.right - r.width * .35, r.top + 2, r.width * .3, r.height * .4), Paint()..color = const Color(0xCC5FAE5A));
    }
    if (alpha < 1) {
      c.restore();
    }
    c.restore();
    // Its ripple ring on the water.
    final double u = (t * .6 + top.left * .001) % 1;
    c.drawOval(Rect.fromCenter(center: Offset(top.center.dx, waterline), width: top.width * (1.05 + u * .25), height: thick * (1 + u)), Paint()
      ..color = Color.fromRGBO(220, 255, 250, .45 * (1 - u) * alpha * rise)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
  }

  /// A built stone of the bridge, with the round's letters carved on top
  /// (each group that holds hands on one stone; letters that don't join
  /// stand on stones of their own, side by side).
  static void deck(Canvas c, Rect seg, List<List<PaintLetter>> groups, double t, {double glow = 0, double bounce = 0, double rise = 1}) {
    const double gap = 6;
    final int n = groups.length;
    // Widths in proportion to the letters each group carries.
    final List<double> wts = <double>[for (final List<PaintLetter> g in groups) g.length + .6];
    final double tw = wts.fold(0, (double a, double b) => a + b);
    final double avail = seg.width - gap * (n - 1);
    double x = seg.right;
    for (int i = 0; i < n; i++) {
      final double bw = avail * wts[i] / tw;
      final Rect top = Rect.fromLTRB(x - bw, seg.top, x, seg.bottom);
      slab(c, top, t, rise: rise, glow: glow, bob: bounce);
      if (rise > .6) {
        final double fs = math.min(top.height * 1.35, top.width / (groups[i].length * .62 + .5));
        c.save();
        // Carved into the top face (squashed a little by the angle).
        final Offset cc = top.center + Offset(0, (1 - rise) * top.height * 3 + bounce - top.height * .08);
        c.translate(cc.dx, cc.dy);
        c.scale(1, .82);
        lettersWord(c, Offset.zero, groups[i], fs, outline: .8);
        c.restore();
      }
      x -= bw + gap;
    }
  }

  /// A letter block: cream wood, ink border, the (joined) letters carved in
  /// their colours.
  static void block(Canvas c, Rect r, List<PaintLetter> letters, double fs, {double glow = 0, double alpha = 1}) {
    final RRect rr = RRect.fromRectAndRadius(r, Radius.circular(math.min(14, r.height * .3)));
    if (glow > 0) {
      c.drawRRect(rr.inflate(8 * glow), Paint()..color = Color.fromRGBO(255, 236, 150, .6 * glow * alpha));
    }
    c.drawRRect(rr.shift(const Offset(0, 4)), Paint()..color = Color.fromRGBO(60, 30, 20, .25 * alpha));
    c.drawRRect(rr, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, <Color>[wood.withValues(alpha: alpha), const Color(0xFFF2DDB6).withValues(alpha: alpha)]));
    c.drawRRect(rr, Paint()
      ..color = woodDeep.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    _carved(c, r.center + Offset(0, fs * .04), letters, fs, alpha: alpha);
  }

  static void _carved(Canvas c, Offset center, List<PaintLetter> letters, double fs, {double alpha = 1}) {
    if (alpha < 1) {
      c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    }
    lettersWord(c, center + Offset(0, fs * .06), letters, fs);
    if (alpha < 1) {
      c.restore();
    }
  }

  // ------------------------------------------------------------ stones

  /// A floating letter stone with its "hands": a knob on the right (it can
  /// hold the letter before it) and, except for رَ, a knob on the left (it
  /// can hold the letter after it).
  static void stone(Canvas c, Offset p, PaintLetter l, double t,
      {double r = JoinLayout.tileR, double alpha = 1, double glow = 0, double squash = 0, double rot = 0, bool selected = false, double knobPulse = 0}) {
    if (alpha <= .01) {
      return;
    }
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(rot);
    c.scale(1 + squash, 1 - squash);
    if (glow > 0 || selected) {
      final double g = math.max(glow, selected ? .8 : 0);
      c.drawCircle(Offset.zero, r * 1.55, Paint()..shader = Gradient.radial(Offset.zero, r * 1.55, <Color>[Color.fromRGBO(255, 244, 170, .8 * g * alpha), const Color(0x00FFF4AA)]));
    }
    // Shadow on the water far below is drawn by the game; here a soft drop.
    final RRect body = RRect.fromRectAndRadius(Rect.fromCircle(center: Offset.zero, radius: r), Radius.circular(r * .42));
    c.drawRRect(body.shift(const Offset(0, 6)), Paint()..color = Color.fromRGBO(40, 20, 80, .25 * alpha));
    // Hands.
    final Paint knob = Paint()..color = l.deep.withValues(alpha: alpha);
    final Paint knobHi = Paint()..color = Color.lerp(l.color, const Color(0xFFFFFFFF), .45)!.withValues(alpha: alpha);
    final double kr = r * .24 * (1 + knobPulse * .25 * math.sin(t * 9).abs());
    c.drawCircle(Offset(r * 1.02, 0), kr, knob);
    c.drawCircle(Offset(r * 1.02, 0), kr * .58, knobHi);
    // A left hand only for letters that join the next one (Unicode joining
    // type, PDF p22): رَ, دَ … have none.
    if (ArabicJoining.joinsNext(l.glyph)) {
      c.drawCircle(Offset(-r * 1.02, 0), kr, knob);
      c.drawCircle(Offset(-r * 1.02, 0), kr * .58, knobHi);
    }
    c.drawRRect(body, Paint()..shader = Gradient.radial(Offset(-r * .3, -r * .4), r * 1.6, <Color>[Color.lerp(l.color, const Color(0xFFFFFFFF), .5)!.withValues(alpha: alpha), l.color.withValues(alpha: alpha), Color.lerp(l.color, l.deep, .4)!.withValues(alpha: alpha)], const <double>[0, .55, 1]));
    c.drawRRect(body, Paint()
      ..color = l.deep.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4);
    // Mossy stone rim at the bottom.
    c.drawArc(Rect.fromCircle(center: Offset(0, r * .1), radius: r * .92), .5, math.pi - 1, false, Paint()
      ..color = Color.fromRGBO(255, 255, 255, .25 * alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5);
    // The letter, then its fatha drawn clear and big (as in step 7).
    final double fs = r * 1.3;
    final Color faceCol = const Color(0xFFFFFFFF).withValues(alpha: alpha);
    final TextPainter edge = word(<PaintLetter>[l], fs, solid: l.deep);
    final TextPainter face = word(<PaintLetter>[l], fs, solid: const Color(0xFFFFFFFF));
    final Offset o = Offset(-face.width / 2, -face.height / 2 + r * .08);
    if (alpha < 1) {
      c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    }
    for (final Offset d in const <Offset>[Offset(-2, 0), Offset(2, 0), Offset(0, -2), Offset(0, 2), Offset(2, 3)]) {
      edge.paint(c, o + d);
    }
    face.paint(c, o);
    if (alpha < 1) {
      c.restore();
    }
    PaintArt.fatha(c, Offset(l.fathaAt.dx * fs, l.fathaAt.dy * fs + r * .08), fs * .26, faceCol, outline: l.deep.withValues(alpha: alpha));
    c.drawOval(Rect.fromCenter(center: Offset(-r * .45, -r * .55), width: r * .5, height: r * .22), Paint()..color = Color.fromRGBO(255, 255, 255, .6 * alpha));
    c.restore();
  }

  /// Where a stone's hand is: [side] −1 = left, +1 = right.
  static Offset knob(Offset p, int side, {double r = JoinLayout.tileR}) => p + Offset(side * r * 1.02, 0);

  /// A floating joined stone (letters that hold hands, fused).
  static void joinedStone(Canvas c, Offset p, List<PaintLetter> letters, double t, {double alpha = 1, double glow = 0, double scale = 1}) {
    final double fs = JoinLayout.tileR * 1.3 * scale;
    final TextPainter tp = word(letters, fs);
    final double w = tp.width + 56 * scale, hh = JoinLayout.tileR * 2 * scale;
    final Rect r = Rect.fromCenter(center: p, width: w, height: hh);
    if (glow > 0) {
      c.drawRRect(RRect.fromRectAndRadius(r.inflate(18), Radius.circular(hh * .5)), Paint()..color = Color.fromRGBO(255, 240, 160, .55 * glow * alpha));
    }
    block(c, r, letters, fs, alpha: alpha);
  }

  // ------------------------------------------------------------ ink

  /// A link of magic ink from [a] to [b]. [grow] 0 → 1 draws it out from
  /// [a]; [solid] makes it glow gold (it holds); [strain] makes it thin and
  /// quiver (about to snap).
  static void inkLink(Canvas c, Offset a, Offset b, double t, {double grow = 1, double solid = 0, double strain = 0, double alpha = 1}) {
    if (grow <= 0 || alpha <= 0) {
      return;
    }
    final Offset e = Offset.lerp(a, b, grow.clamp(0.0, 1.0))!;
    final Offset mid = Offset.lerp(a, e, .5)! + Offset(0, (e - a).distance * .12 * (1 - solid) + math.sin(t * 40) * 6 * strain);
    final Path p = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, e.dx, e.dy);
    final double w = 16 * (1 - strain * .55);
    if (solid > 0) {
      c.drawPath(p, Paint()
        ..color = Color.fromRGBO(255, 226, 122, .55 * solid * alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w + 18
        ..strokeCap = StrokeCap.round);
    }
    c.drawPath(p, Paint()
      ..color = Color.lerp(ink, const Color(0xFF8A5A10), solid * .6)!.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round);
    c.drawPath(p, Paint()
      ..color = Color.lerp(inkHi, const Color(0xFFFFF2B0), solid)!.withValues(alpha: .9 * alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .3
      ..strokeCap = StrokeCap.round);
    // A bright drop at the growing tip.
    if (grow < 1) {
      c.drawCircle(e, w * .7, Paint()..color = ink.withValues(alpha: alpha));
      c.drawCircle(e - const Offset(2, 2), w * .25, Paint()..color = const Color(0xCCFFFFFF));
    }
  }

  /// A snapped link: two curling halves sliding back to their stones and
  /// dripping. [u] 0 → 1 over the snap.
  static void snapped(Canvas c, Offset a, Offset b, double u, double t) {
    final double k = 1 - u;
    if (k <= 0) {
      return;
    }
    final Offset m = Offset.lerp(a, b, .5)!;
    for (final (Offset from, Offset toward) in <(Offset, Offset)>[(a, m), (b, m)]) {
      final Offset end = Offset.lerp(from, toward, .9 * k)! + Offset(0, 40 * u);
      final Path p = Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo((from.dx + end.dx) / 2, from.dy + 20 * u, end.dx, end.dy);
      c.drawPath(p, Paint()
        ..color = ink.withValues(alpha: k)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10 * k + 2
        ..strokeCap = StrokeCap.round);
    }
    // Drips.
    for (int i = 0; i < 5; i++) {
      final double y = m.dy + u * (220 + i * 30);
      c.drawCircle(Offset(m.dx + (i - 2) * 14, y), 6 - i * .6, Paint()..color = ink.withValues(alpha: k));
    }
  }

  // ------------------------------------------------------------ qalam

  /// The glowing reed pen. [at] = its nib; [angle] = pointing direction.
  static void qalam(Canvas c, Offset at, double angle, double t, {double glow = 0, double scale = 1}) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(angle);
    c.scale(scale);
    if (glow > 0) {
      c.drawCircle(const Offset(-50, 0), 70, Paint()..shader = Gradient.radial(const Offset(-50, 0), 70, <Color>[Color.fromRGBO(255, 236, 140, .7 * glow), const Color(0x00FFEC8C)]));
    }
    // Reed body (pointing along +x toward the nib at 0,0).
    final RRect body = RRect.fromRectAndRadius(const Rect.fromLTWH(-110, -7, 92, 14), const Radius.circular(7));
    c.drawRRect(body, Paint()..shader = Gradient.linear(const Offset(0, -7), const Offset(0, 7), const <Color>[Color(0xFFE2B677), Color(0xFFA9763E)]));
    for (final double x in <double>[-90, -62]) {
      c.drawLine(Offset(x, -7), Offset(x, 7), Paint()
        ..color = const Color(0xFF8A5A2C)
        ..strokeWidth = 3);
    }
    // Nib, wet with ink.
    c.drawPath(
        Path()
          ..moveTo(-20, -7)
          ..lineTo(2, 0)
          ..lineTo(-20, 7)
          ..close(),
        Paint()..color = const Color(0xFFF3D9A6));
    c.drawPath(
        Path()
          ..moveTo(-8, -3)
          ..lineTo(2, 0)
          ..lineTo(-8, 3)
          ..close(),
        Paint()..color = ink);
    c.drawLine(const Offset(-18, 0), const Offset(-4, 0), Paint()
      ..color = const Color(0xFF8A5A2C)
      ..strokeWidth = 1.5);
    // A feather-like tassel at the end.
    c.drawPath(
        Path()
          ..moveTo(-110, 0)
          ..quadraticBezierTo(-130, -16 + math.sin(t * 6) * 3, -146, -6)
          ..quadraticBezierTo(-128, 2, -110, 0)
          ..close(),
        Paint()..color = PaintLetter.ra.color);
    c.restore();
    if (glow > .3) {
      final double u = (t * 1.2) % 1;
      c.drawCircle(at, 10 + u * 30, Paint()
        ..color = Color.fromRGBO(255, 236, 140, .6 * (1 - u) * glow)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3);
    }
  }

  /// A splash ring on the water at [p], [u] 0 → 1.
  static void splash(Canvas c, Offset p, double u) {
    final double k = 1 - u;
    c.drawOval(Rect.fromCenter(center: p, width: 40 + u * 120, height: 12 + u * 24), Paint()
      ..color = Color.fromRGBO(255, 255, 255, .8 * k)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4 * k + 1);
    for (int i = 0; i < 6; i++) {
      final double a = -math.pi * (.15 + .7 * i / 5);
      final double d = u * 70;
      final Offset q = p + Offset(math.cos(a) * d, math.sin(a) * d * 1.4 + u * u * 90);
      c.drawCircle(q, 6 * k + 1, Paint()..color = Color.fromRGBO(200, 240, 255, k));
    }
  }

  // ------------------------------------------------------------ HUD

  /// [n] stars on a ribbon, [filled] lit.
  static void stars(Canvas c, Offset p, int n, int filled, double t, {double pop = 0}) {
    const double gap = 48;
    final RRect rib = RRect.fromRectAndRadius(Rect.fromCenter(center: p, width: gap * n + 30, height: 58), const Radius.circular(29));
    c.drawRRect(rib.shift(const Offset(0, 4)), Paint()..color = const Color(0x33000000));
    c.drawRRect(rib, Paint()..color = const Color(0xFFFFFFFF));
    for (int i = 0; i < n; i++) {
      // Filled right to left, as the bridge is built.
      final Offset sp = p + Offset(((n - 1) / 2 - i) * gap, 0);
      final bool on = i < filled;
      final double k = on && i == filled - 1 ? 1 + pop * .5 : 1;
      c.save();
      c.translate(sp.dx, sp.dy);
      c.scale(k);
      c.drawPath(MaArt.star(18), Paint()..color = on ? const Color(0xFFFFC93C) : const Color(0xFFE4E0F0));
      if (on) {
        c.drawPath(MaArt.star(18), Paint()
          ..color = const Color(0xFFE09A12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
      }
      c.restore();
    }
  }

  /// The hint: a glowing ghost finger tracing from [a] to [b].
  static void traceHint(Canvas c, Offset a, Offset b, double t) {
    final double u = (t % 1.6) / 1.2;
    final double k = u.clamp(0.0, 1.0);
    final Offset p = Offset.lerp(a, b, Curves2.easeInOut(k))!;
    inkLink(c, a, b, t, grow: k, alpha: .35);
    PaintArt.hand(c, p, t);
  }

  /// The final word over the bridge.
  static void banner(Canvas c, Offset p, List<PaintLetter> letters, double k, double t) {
    if (k <= 0) {
      return;
    }
    final double s = .6 + .4 * Curves2.easeOutBack(k);
    c.save();
    c.translate(p.dx, p.dy + math.sin(t * 2) * 4);
    c.scale(s);
    final TextPainter tp = word(letters, 100);
    final Rect r = Rect.fromCenter(center: Offset.zero, width: tp.width + 80, height: 146);
    c.drawRRect(RRect.fromRectAndRadius(r.inflate(14), const Radius.circular(46)), Paint()..color = Color.fromRGBO(255, 236, 150, .45 * k));
    block(c, r, letters, 100, alpha: k.clamp(0.0, 1.0));
    c.restore();
  }
}

/// Tiny easing helpers (kept local so the art has no Flutter animation
/// dependency).
abstract final class Curves2 {
  static double easeInOut(double u) => u * u * (3 - 2 * u);
  static double easeOutBack(double u) {
    const double c1 = 1.70158, c3 = c1 + 1;
    final double x = u.clamp(0.0, 1.0) - 1;
    return 1 + c3 * x * x * x + c1 * x * x;
  }
}
