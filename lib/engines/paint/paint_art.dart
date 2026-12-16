import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show TextPainter, TextSpan;

import '../ma_common/ma_art.dart';
import 'paint_voice.dart';

/// Where everything sits (world px; height 720, width follows the screen).
class PaintLayout {
  PaintLayout(this.w, this.h, {this.left = 0, this.right = 0});
  final double w, h, left, right;

  static const double floor = 604;

  double get usable => w - left - right;
  double get x0 => left;

  /// Thaloub's spot, left of the easel.
  double get thaloubX => x0 + math.max(150, usable * .13);

  /// The canvas on its easel.
  Rect get canvas {
    final double cw = math.min(usable * .30, 440);
    final double ch = cw * .74;
    final double cx = x0 + usable * .40;
    return Rect.fromCenter(center: Offset(cx, 300), width: cw, height: ch);
  }

  /// The magic paint pot (centre of its mouth).
  Offset get pot => Offset(x0 + usable * .76, floor - 64);

  /// Where the glowing brush lies in the grass during the intro.
  Offset get brushSpot => Offset(thaloubX + 120, floor - 6);

  /// The region the letter bubbles float in (right of the easel).
  Rect get bubbleArea => Rect.fromLTRB(x0 + usable * .585, 170, x0 + usable - 40, 500);

  static const double bubbleR = 64;

  /// Bubble resting places for [n] choices: well apart, alternating heights.
  List<Offset> slots(int n) {
    final Rect a = bubbleArea;
    if (n == 2) {
      return <Offset>[Offset(a.left + a.width * .27, a.top + 110), Offset(a.left + a.width * .73, a.top + 230)];
    }
    return <Offset>[
      Offset(a.left + a.width * .17, a.top + 90),
      Offset(a.left + a.width * .5, a.top + 245),
      Offset(a.left + a.width * .83, a.top + 90),
    ];
  }

  /// "Listen again" button (above the bubbles).
  Offset get replay => Offset(bubbleArea.center.dx, 92);
  static const double replayR = 46;

  /// The star board over the easel.
  Offset get stars => Offset(canvas.center.dx, 60);

  /// The big arched window of the workshop, behind the bubbles (its bright
  /// sky keeps every bubble colour readable).
  Rect get window {
    final Rect a = bubbleArea;
    return Rect.fromLTRB(a.left - 30, 64, a.right + 20, 540);
  }

  /// Rope ring on the board's stand.
  Offset handle(double boardCx) => Offset(boardCx - canvas.width / 2 - 18, floor - 62);
}

/// The six parts of the painting, in the order the rounds paint them, and
/// the letter whose sound paints each.
enum PaintRegion {
  hills(PaintLetter.sa),
  mountains(PaintLetter.ra),
  sun(PaintLetter.ma),
  tree(PaintLetter.sa),
  flowers(PaintLetter.ra),
  kite(PaintLetter.ma);

  const PaintRegion(this.letter);
  final PaintLetter letter;

  /// Centre in canvas units (0..1), where the paint lands.
  Offset get anchor => switch (this) {
        PaintRegion.hills => const Offset(.5, .82),
        PaintRegion.mountains => const Offset(.55, .45),
        PaintRegion.sun => const Offset(.8, .2),
        PaintRegion.tree => const Offset(.2, .5),
        PaintRegion.flowers => const Offset(.55, .9),
        PaintRegion.kite => const Offset(.42, .2),
      };
}

abstract final class PaintArt {
  static const Color ink = Color(0xFF2E2552);
  static const Color pearl = Color(0xFFF1ECFF);
  static const Color pearlDeep = Color(0xFF3A2D6B);

  // ------------------------------------------------------------------ world

  /// Meadow studio: morning sky, drifting clouds, far hills, swaying grass.
  static void meadow(Canvas c, PaintLayout L, double t, {double magic = 0}) {
    final Rect all = Rect.fromLTWH(0, 0, L.w, L.h);
    c.drawRect(all, Paint()..shader = Gradient.linear(Offset.zero, Offset(0, L.h), const <Color>[Color(0xFF8FD3FF), Color(0xFFD7F1FF), Color(0xFFFFF1D6)], const <double>[0, .55, 1]));
    // Sun glow, top left.
    c.drawCircle(Offset(L.x0 + 120, 90), 160, Paint()..shader = Gradient.radial(Offset(L.x0 + 120, 90), 160, const <Color>[Color(0x88FFF3B0), Color(0x00FFF3B0)]));
    // Clouds drift with time only (wrapping across the width).
    for (int i = 0; i < 5; i++) {
      final double span = L.w + 400;
      final double x = ((t * (10 + i * 3) + i * 380) % span) - 200;
      final double y = 70 + (i % 3) * 46;
      _cloud(c, Offset(x, y), .7 + (i % 2) * .35);
    }
    // Far hills.
    final Path far = Path()..moveTo(0, 470);
    for (double x = 0; x <= L.w + 40; x += 40) {
      far.lineTo(x, 455 - math.sin(x * .006 + 1) * 34 - math.sin(x * .013) * 12);
    }
    far
      ..lineTo(L.w, L.h)
      ..lineTo(0, L.h)
      ..close();
    c.drawPath(far, Paint()..color = const Color(0xFFA9DE8F));
    final Path near = Path()..moveTo(0, 540);
    for (double x = 0; x <= L.w + 40; x += 40) {
      near.lineTo(x, 535 - math.sin(x * .004 + 2.2) * 26);
    }
    near
      ..lineTo(L.w, L.h)
      ..lineTo(0, L.h)
      ..close();
    c.drawPath(near, Paint()..color = const Color(0xFF7CC66A));
    // Grass floor.
    c.drawRect(Rect.fromLTWH(0, PaintLayout.floor, L.w, L.h - PaintLayout.floor), Paint()..color = const Color(0xFF5FAE55));
    // Grass blades sway (phase from a fixed index, not from screen x).
    final Paint blade = Paint()
      ..color = const Color(0xFF4C9A46)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i * 26.0 < L.w + 26; i++) {
      final double x = i * 26.0 + (i % 3) * 7;
      final double sway = math.sin(t * 1.6 + i * .9) * 5;
      c.drawLine(Offset(x, PaintLayout.floor + 6), Offset(x + sway, PaintLayout.floor - 10 - (i % 4) * 4), blade);
    }
    // Little flowers in the grass.
    for (int i = 0; i * 140.0 < L.w; i++) {
      final double x = 60 + i * 140.0 + (i % 2) * 40;
      final double bob = math.sin(t * 2 + i) * 2;
      final Color col = <Color>[const Color(0xFFFF8FB1), const Color(0xFFFFE066), const Color(0xFFFFFFFF)][i % 3];
      for (int k = 0; k < 5; k++) {
        final double a = k * math.pi * 2 / 5;
        c.drawCircle(Offset(x + math.cos(a) * 6, PaintLayout.floor + 22 + bob + math.sin(a) * 6), 5, Paint()..color = col);
      }
      c.drawCircle(Offset(x, PaintLayout.floor + 22 + bob), 4, Paint()..color = const Color(0xFFFFB13B));
    }
    // Magic in the air once the pot is awake: drifting motes.
    if (magic > 0) {
      for (int i = 0; i < 16; i++) {
        final double x = L.x0 + ((i * 97.0 + t * (12 + i % 5 * 4)) % (L.usable + 60)) - 30;
        final double y = 140 + ((i * 53.0 - t * (18 + i % 3 * 6)) % 380 + 380) % 380;
        final double tw = (math.sin(t * 3 + i * 1.7) * .5 + .5);
        c.drawCircle(Offset(x, y), 2.5 + tw * 2, Paint()..color = Color.fromRGBO(255, 244, 190, magic * (.35 + .5 * tw)));
      }
    }
  }

  // -------------------------------------------------------------- workshop

  /// The magical artist's workshop, back to front: the dusk-purple room,
  /// ceiling beams, the great arched window onto a magic sky (aurora,
  /// floating islands, stars), light rays with drifting dust, shelves of
  /// glowing paint jars (one drips), a giant palette and giant brushes, a
  /// paper-star mobile, swaying lanterns throwing coloured light, a plank
  /// floor with a splattered rug. Every motion is driven by time only.
  static void workshop(Canvas c, PaintLayout L, double t) {
    final double w = L.w, h = L.h;
    const double fl = PaintLayout.floor;
    // Wall.
    c.drawRect(Rect.fromLTWH(0, 0, w, fl), Paint()..shader = Gradient.linear(Offset.zero, const Offset(0, fl), const <Color>[Color(0xFF2C1F55), Color(0xFF4B2F72), Color(0xFF6A3F7E)], const <double>[0, .6, 1]));
    // Wallpaper motif: faint painted stars.
    for (int i = 0; i * 120.0 < w + 120; i++) {
      for (int j = 0; j < 4; j++) {
        final Offset p = Offset(i * 120.0 + (j.isOdd ? 60 : 0), 110 + j * 120.0);
        c.save();
        c.translate(p.dx, p.dy);
        c.rotate(.3);
        c.drawPath(MaArt.star(9), Paint()..color = const Color(0x18FFFFFF));
        c.restore();
      }
    }
    // Wainscot.
    c.drawRect(Rect.fromLTWH(0, fl - 120, w, 120), Paint()..color = const Color(0xFF5A3420));
    for (double x = 0; x < w; x += 70) {
      c.drawRect(Rect.fromLTWH(x + 6, fl - 110, 58, 100), Paint()..color = const Color(0xFF6B4029));
    }
    c.drawRect(Rect.fromLTWH(0, fl - 124, w, 8), Paint()..color = const Color(0xFF8A5530));

    final Rect win = L.window;
    _window(c, win, t);

    // Light rays from the window down to the floor, with dust drifting in them.
    final Path rays = Path()
      ..moveTo(win.left + 20, win.top + 120)
      ..lineTo(win.left + win.width * .55, win.top + 80)
      ..lineTo(win.left - win.width * .55, fl + 60)
      ..lineTo(win.left - win.width * 1.25, fl + 60)
      ..close();
    c.drawPath(rays, Paint()
      ..shader = Gradient.linear(Offset(win.left, win.top), Offset(win.left - win.width, fl), const <Color>[Color(0x40FFE4B8), Color(0x00FFE4B8)]));
    for (int i = 0; i < 22; i++) {
      final double u = ((t * (.03 + (i % 5) * .006) + i * .137) % 1);
      final double x = win.left + 20 - u * win.width * 1.1 + math.sin(t * .7 + i) * 18;
      final double y = win.top + 120 + u * (fl - win.top - 60) + math.cos(t * .5 + i * 2) * 10;
      final double tw = math.sin(t * 2 + i * 1.3) * .5 + .5;
      c.drawCircle(Offset(x, y), 1.6 + tw * 1.6, Paint()..color = Color.fromRGBO(255, 240, 200, .25 + .45 * tw * (1 - u)));
    }

    // Left: the giant brushes in their crock at the far edge, then tall
    // shelves of glowing paint jars with a giant palette above (behind
    // Thaloub's spot, so nothing stands where he does).
    _brushCrock(c, Offset(L.x0 + 48, fl - 4), t);
    final double sx = L.x0 + 100;
    _palette(c, Offset(sx + 150, 120), t);
    for (int row = 0; row < 3; row++) {
      final double y = 240 + row * 92.0;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(sx, y, 250, 12), const Radius.circular(4)), Paint()..color = const Color(0xFF8A5530));
      for (int k = 0; k < 5; k++) {
        final int id = row * 5 + k;
        final Color col = <Color>[PaintLetter.ra.color, PaintLetter.sa.color, PaintLetter.ma.color, const Color(0xFFFF6FA8), const Color(0xFFFFE066), const Color(0xFF6FC8FF)][id % 6];
        _jar(c, Offset(sx + 26 + k * 48.0, y), col, 20 + (id % 3) * 6, t + id, drip: id == 7);
      }
    }

    // Ceiling beams.
    c.drawRect(Rect.fromLTWH(0, 0, w, 30), Paint()..color = const Color(0xFF3A2414));
    for (double x = 40; x < w; x += 260) {
      c.drawRect(Rect.fromLTWH(x, 0, 26, 52), Paint()..color = const Color(0xFF4A2E1A));
    }

    // Paper-star mobile, turning slowly.
    final Offset mob = Offset(L.canvas.left - 40, 30);
    c.drawLine(mob, mob + const Offset(0, 40), Paint()
      ..color = const Color(0xFFCFC1E8)
      ..strokeWidth = 2);
    for (int i = 0; i < 4; i++) {
      final double a = t * .5 + i * math.pi / 2;
      final double rx = math.cos(a) * 50, depth = math.sin(a);
      final Offset sp = mob + Offset(rx, 70 + (i % 2) * 22.0);
      c.drawLine(mob + Offset(rx * .9, 40), sp, Paint()
        ..color = const Color(0x88CFC1E8)
        ..strokeWidth = 1.5);
      c.save();
      c.translate(sp.dx, sp.dy);
      c.scale(.7 + .3 * (depth * .5 + .5), 1);
      c.drawPath(MaArt.star(12), Paint()..color = <Color>[const Color(0xFFFFE066), const Color(0xFFFF9CC8), const Color(0xFF9FE3FF), const Color(0xFFC9B6FF)][i]);
      c.restore();
    }

    // Floor: planks in perspective, a splattered rug.
    c.drawRect(Rect.fromLTWH(0, fl, w, h - fl), Paint()..shader = Gradient.linear(const Offset(0, fl), Offset(0, h), const <Color>[Color(0xFF7A4A2A), Color(0xFF5A321A)]));
    final double vx = w * .5;
    final Paint seam = Paint()
      ..color = const Color(0x55301808)
      ..strokeWidth = 2;
    for (int i = -12; i <= 12; i++) {
      final double x0 = vx + i * 70.0, x1 = vx + i * 150.0;
      c.drawLine(Offset(x0, fl), Offset(x1, h), seam);
    }
    for (final double y in <double>[fl + 30, fl + 70]) {
      c.drawLine(Offset(0, y), Offset(w, y), seam);
    }
    c.drawOval(Rect.fromCenter(center: Offset(L.canvas.center.dx, fl + 40), width: L.canvas.width + 260, height: 64), Paint()..color = const Color(0xFF8E3A63));
    c.drawOval(Rect.fromCenter(center: Offset(L.canvas.center.dx, fl + 40), width: L.canvas.width + 220, height: 48), Paint()
      ..color = const Color(0xFFE0A15A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4);
    final math.Random rnd = math.Random(3);
    for (int i = 0; i < 26; i++) {
      final Color col = <Color>[PaintLetter.ra.color, PaintLetter.sa.color, PaintLetter.ma.color, const Color(0xFFFF6FA8), const Color(0xFFFFE066)][i % 5];
      final Offset p = Offset(rnd.nextDouble() * w, fl + 12 + rnd.nextDouble() * (h - fl - 20));
      c.drawCircle(p, 3 + rnd.nextDouble() * 7, Paint()..color = col.withValues(alpha: .7));
    }
  }

  /// The coloured lanterns hanging from the beams and the pools of light
  /// they throw (drawn over the room, under the characters).
  static void lanterns(Canvas c, PaintLayout L, double t) {
    final List<(double, Color)> ls = <(double, Color)>[
      (L.x0 + L.usable * .2, const Color(0xFFFFB347)),
      (L.canvas.center.dx + L.canvas.width * .55, const Color(0xFF6FF0D6)),
      (L.x0 + L.usable * .93, const Color(0xFFFF7EB8)),
    ];
    for (int i = 0; i < ls.length; i++) {
      final double sw = math.sin(t * (1.1 + i * .17) + i * 2) * .09;
      final Offset top = Offset(ls[i].$1, 30);
      final Offset b = top + Offset(math.sin(sw) * 70, math.cos(sw) * 70);
      final Color col = ls[i].$2;
      final double flick = .85 + math.sin(t * 7 + i * 3) * .08 + math.sin(t * 13 + i) * .04;
      // Pool of light on the wall and floor.
      c.drawCircle(b + const Offset(0, 30), 230, Paint()
        ..shader = Gradient.radial(b + const Offset(0, 30), 230, <Color>[col.withValues(alpha: .22 * flick), col.withValues(alpha: 0)])
        ..blendMode = BlendMode.plus);
      c.drawLine(top, b, Paint()
        ..color = const Color(0xFF2A1A0E)
        ..strokeWidth = 3);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: b + const Offset(0, 22), width: 34, height: 44), const Radius.circular(10)), Paint()..color = col.withValues(alpha: .95));
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: b + const Offset(0, 22), width: 34, height: 44), const Radius.circular(10)), Paint()
        ..color = const Color(0xFF3A2414)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4);
      c.drawCircle(b + const Offset(0, 22), 8, Paint()..color = Color.fromRGBO(255, 255, 230, flick));
      c.drawRect(Rect.fromCenter(center: b + const Offset(0, -2), width: 26, height: 8), Paint()..color = const Color(0xFF3A2414));
    }
  }

  /// Foreground props at the bottom corners (depth; never over the play).
  static void workshopFront(Canvas c, PaintLayout L, double t) {
    final double h = L.h;
    // A giant squeezed paint tube, lower left.
    c.save();
    c.translate(L.x0 - 20, h - 24);
    c.rotate(-.12);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(0, -34, 170, 56), const Radius.circular(14)), Paint()..color = const Color(0xFFE8E4F0));
    c.drawRect(const Rect.fromLTWH(30, -34, 90, 56), Paint()..color = PaintLetter.sa.color);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(168, -18, 30, 26), const Radius.circular(6)), Paint()..color = const Color(0xFF3A2414));
    final double ooze = 10 + math.sin(t * 1.4) * 3;
    c.drawCircle(Offset(206 + ooze * .5, -4), ooze, Paint()..color = PaintLetter.sa.color);
    c.restore();
    // Paint tins with dripping lids, lower right.
    for (int i = 0; i < 2; i++) {
      final double x = L.w - L.right - 70 - i * 74.0;
      final Color col = i == 0 ? PaintLetter.ma.color : PaintLetter.ra.color;
      final Rect tin = Rect.fromLTWH(x - 34, h - 70 + i * 10.0, 68, 80);
      c.drawRRect(RRect.fromRectAndRadius(tin, const Radius.circular(8)), Paint()..color = const Color(0xFFB9B3C9));
      c.drawRect(Rect.fromLTWH(tin.left, tin.top + 20, tin.width, 26), Paint()..color = col);
      c.drawOval(Rect.fromLTWH(tin.left - 4, tin.top - 8, tin.width + 8, 18), Paint()..color = col);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(tin.left + 8, tin.top, 10, 18 + math.sin(t * 1.2 + i) * 3), const Radius.circular(5)), Paint()..color = col);
    }
  }

  static void _window(Canvas c, Rect r, double t) {
    final Path arch = Path()
      ..moveTo(r.left, r.bottom)
      ..lineTo(r.left, r.top + r.width / 2)
      ..arcToPoint(Offset(r.right, r.top + r.width / 2), radius: Radius.circular(r.width / 2))
      ..lineTo(r.right, r.bottom)
      ..close();
    c.save();
    c.clipPath(arch);
    // Magic sky.
    c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, const <Color>[Color(0xFF6FA8FF), Color(0xFFB8C7FF), Color(0xFFFFC7E0), Color(0xFFFFE2B0)], const <double>[0, .35, .7, 1]));
    // Stars, twinkling.
    for (int i = 0; i < 24; i++) {
      final Offset p = Offset(r.left + (i * 53.0 % r.width), r.top + (i * 31.0 % (r.height * .45)));
      final double tw = math.sin(t * 2.2 + i * 1.7) * .5 + .5;
      c.drawCircle(p, .8 + tw * 1.6, Paint()..color = Color.fromRGBO(255, 255, 255, .25 + .55 * tw));
    }
    // Aurora ribbons, waving.
    for (int k = 0; k < 3; k++) {
      final Path au = Path();
      final double base = r.top + r.height * (.2 + k * .07);
      for (double x = r.left - 20; x <= r.right + 20; x += 12) {
        final double y = base + math.sin(x * .018 + t * (.5 + k * .15) + k * 2) * 18 + math.sin(x * .041 - t * .7) * 7;
        x == r.left - 20 ? au.moveTo(x, y) : au.lineTo(x, y);
      }
      final Color col = <Color>[const Color(0xFF7CFFC4), const Color(0xFFC59CFF), const Color(0xFFFF9CD6)][k];
      c.drawPath(au, Paint()
        ..color = col.withValues(alpha: .45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    }
    // Floating islands (distant, bobbing), with tiny waterfalls.
    for (int i = 0; i < 3; i++) {
      final double cx = r.left + r.width * (.22 + i * .3);
      final double cy = r.top + r.height * (.55 + (i % 2) * .1) + math.sin(t * .6 + i * 2) * 6;
      final double s = .7 + (i % 2) * .35;
      final Path isl = Path()
        ..moveTo(cx - 40 * s, cy)
        ..quadraticBezierTo(cx, cy - 14 * s, cx + 40 * s, cy)
        ..lineTo(cx + 12 * s, cy + 34 * s)
        ..lineTo(cx - 8 * s, cy + 30 * s)
        ..close();
      c.drawPath(isl, Paint()..color = const Color(0xFF9A7FC7));
      c.drawOval(Rect.fromCenter(center: Offset(cx, cy - 2 * s), width: 84 * s, height: 16 * s), Paint()..color = const Color(0xFF8FE0A0));
      c.drawCircle(Offset(cx - 10 * s, cy - 14 * s), 10 * s, Paint()..color = const Color(0xFF6CC88A));
      final double fall = (t * 30 + i * 13) % 26;
      c.drawLine(Offset(cx + 22 * s, cy + 2), Offset(cx + 22 * s, cy + 2 + 26 * s), Paint()
        ..color = const Color(0x88FFFFFF)
        ..strokeWidth = 3 * s);
      c.drawCircle(Offset(cx + 22 * s, cy + 2 + fall * s), 2.5 * s, Paint()..color = const Color(0xCCFFFFFF));
    }
    // Soft clouds drifting along the horizon.
    for (int i = 0; i < 3; i++) {
      final double x = r.left + ((t * (6 + i * 2) + i * 140) % (r.width + 160)) - 80;
      _cloud(c, Offset(x, r.bottom - 60 - i * 26), .6);
    }
    c.restore();
    // Frame, sill and swaying curtains.
    c.drawPath(arch, Paint()
      ..color = const Color(0xFF8A5530)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left - 20, r.bottom - 6, r.width + 40, 20), const Radius.circular(6)), Paint()..color = const Color(0xFF6E3F1C));
    for (final int side in <int>[-1, 1]) {
      final double x = side < 0 ? r.left - 10 : r.right + 10;
      final double sway = math.sin(t * .9 + side) * 8;
      final Path cur = Path()
        ..moveTo(x - 26 * side, r.top + 20)
        ..quadraticBezierTo(x + side * 6 + sway, r.top + r.height * .5, x - 10 * side + sway * 1.5, r.bottom + 6)
        ..lineTo(x + 30 * side + sway * 1.5, r.bottom + 6)
        ..quadraticBezierTo(x + side * 30 + sway, r.top + r.height * .5, x + 20 * side, r.top + 20)
        ..close();
      c.drawPath(cur, Paint()..color = const Color(0xFFB2286B));
      c.drawPath(cur, Paint()
        ..color = const Color(0x55FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2);
    }
    c.drawRect(Rect.fromLTWH(r.left - 40, r.top + 10, r.width + 80, 10), Paint()..color = const Color(0xFF3A2414));
  }

  static void _jar(Canvas c, Offset base, Color col, double hgt, double t, {bool drip = false}) {
    final Rect body = Rect.fromLTWH(base.dx - 17, base.dy - hgt - 8, 34, hgt + 8);
    c.drawCircle(body.center, 30, Paint()
      ..shader = Gradient.radial(body.center, 30, <Color>[col.withValues(alpha: .35 + .1 * math.sin(t * 1.5)), col.withValues(alpha: 0)]));
    c.drawRRect(RRect.fromRectAndRadius(body, const Radius.circular(7)), Paint()..color = const Color(0x66FFFFFF));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(body.left + 3, body.top + body.height * .35, body.width - 6, body.height * .62), const Radius.circular(5)), Paint()..color = col);
    c.drawRect(Rect.fromLTWH(body.left + 4, body.top - 7, body.width - 8, 8), Paint()..color = const Color(0xFF8A5530));
    if (drip) {
      // A slow drip over the shelf edge, falling and splashing.
      final double u = (t * .35) % 1;
      final Offset d0 = Offset(body.right - 4, base.dy + 6);
      if (u < .6) {
        c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(d0.dx - 3, d0.dy, 6, 6 + u * 22), const Radius.circular(3)), Paint()..color = col);
      } else {
        final double f = (u - .6) / .4;
        c.drawCircle(d0 + Offset(0, 20 + f * f * 160), 4, Paint()..color = col.withValues(alpha: 1 - f * .5));
      }
    }
  }

  static void _palette(Canvas c, Offset p, double t) {
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(-.12 + math.sin(t * .4) * .01);
    final Path pal = Path()..addOval(Rect.fromCenter(center: Offset.zero, width: 220, height: 130));
    final Path hole = Path()..addOval(Rect.fromCenter(center: const Offset(-62, 22), width: 34, height: 26));
    c.drawPath(Path.combine(PathOperation.difference, pal, hole), Paint()..color = const Color(0xFFD99A55));
    final List<Color> dabs = <Color>[PaintLetter.ra.color, PaintLetter.sa.color, PaintLetter.ma.color, const Color(0xFFFF6FA8), const Color(0xFFFFE066), const Color(0xFF6FC8FF)];
    for (int i = 0; i < 6; i++) {
      final double a = -2.6 + i * .62;
      c.drawCircle(Offset(math.cos(a) * 72, math.sin(a) * 38 - 4), 13, Paint()..color = dabs[i]);
      c.drawCircle(Offset(math.cos(a) * 72 - 4, math.sin(a) * 38 - 8), 4, Paint()..color = const Color(0x88FFFFFF));
    }
    c.restore();
  }

  static void _brushCrock(Canvas c, Offset base, double t) {
    final List<(double, double, Color)> bs = <(double, double, Color)>[(-.22, 300, PaintLetter.ra.color), (.05, 340, PaintLetter.ma.color), (.26, 290, PaintLetter.sa.color)];
    for (final (double a, double len, Color col) in bs) {
      c.save();
      c.translate(base.dx, base.dy - 60);
      c.rotate(a + math.sin(t * .8 + a * 10) * .01);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-7, -len, 14, len), const Radius.circular(7)), Paint()..color = const Color(0xFFC0623D));
      c.drawRect(Rect.fromLTWH(-9, -len - 22, 18, 24), Paint()..color = const Color(0xFFC9C9D6));
      final Path tip = Path()
        ..moveTo(-12, -len - 22)
        ..quadraticBezierTo(-14, -len - 70, 0, -len - 92)
        ..quadraticBezierTo(14, -len - 70, 12, -len - 22)
        ..close();
      c.drawPath(tip, Paint()..color = col);
      c.restore();
    }
    final Rect crock = Rect.fromCenter(center: base + const Offset(0, -40), width: 96, height: 84);
    c.drawRRect(RRect.fromRectAndRadius(crock, const Radius.circular(20)), Paint()..color = const Color(0xFF3F7CA8));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(crock.left - 6, crock.top - 6, crock.width + 12, 16), const Radius.circular(8)), Paint()..color = const Color(0xFF2E5F84));
    c.drawCircle(crock.center + const Offset(-18, 4), 9, Paint()..color = const Color(0x55FFFFFF));
  }

  /// The rope from Thaloub's paw to the board's ring (sags when slack).
  static void rope(Canvas c, Offset a, Offset b, double slack) {
    final Offset mid = Offset.lerp(a, b, .5)! + Offset(0, 10 + slack * 50);
    c.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, b.dx, b.dy),
        Paint()
          ..color = const Color(0xFFD9B98A)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round);
  }

  /// The demo's paint comet: a rainbow trail along [p] (oldest first).
  static void comet(Canvas c, List<Offset> p) {
    for (int i = 0; i < p.length; i++) {
      final double k = (i + 1) / p.length;
      final Color col = <Color>[PaintLetter.ra.color, PaintLetter.sa.color, PaintLetter.ma.color, const Color(0xFFFF6FA8), const Color(0xFFFFE066)][i % 5];
      c.drawCircle(p[i], 4 + k * 14, Paint()..color = col.withValues(alpha: .25 + .7 * k));
    }
  }

  static void _cloud(Canvas c, Offset p, double s) {
    final Paint w = Paint()..color = const Color(0xE6FFFFFF);
    c.drawCircle(p, 26 * s, w);
    c.drawCircle(p + Offset(28 * s, -10 * s), 32 * s, w);
    c.drawCircle(p + Offset(60 * s, 0), 24 * s, w);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(p.dx - 10 * s, p.dy, 84 * s, 22 * s), Radius.circular(11 * s)), w);
  }

  /// The wooden easel and its canvas, with the painting so far.
  ///
  /// [outline] 0..1 shows the faint guide of the picture (after the intro
  /// wakes it). [paint] maps each region to its fill progress (0..1).
  /// [glow] pulses the frame. [alive] > 0 animates the finished scene.
  static void easel(Canvas c, PaintLayout L, double t, {double outline = 0, Map<PaintRegion, double> paint = const <PaintRegion, double>{}, double glow = 0, double alive = 0, double wobble = 0, double wheel = 0, double burst = 0}) {
    final Rect r = L.canvas;
    final Paint wood = Paint()
      ..color = const Color(0xFF8A5527)
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    // A wheeled stand: two posts, a base bar, big wooden wheels, a rope ring.
    const double fl = PaintLayout.floor;
    c.drawLine(Offset(r.left + 26, r.bottom), Offset(r.left + 26, fl - 30), wood);
    c.drawLine(Offset(r.right - 26, r.bottom), Offset(r.right - 26, fl - 30), wood);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(r.left - 6, fl - 44, r.right + 6, fl - 26), const Radius.circular(8)), Paint()..color = const Color(0xFF6E3F1C));
    for (final double wx in <double>[r.left + 30, r.right - 30]) {
      final Offset wc = Offset(wx, fl - 22);
      c.drawCircle(wc, 22, Paint()..color = const Color(0xFF4A2A14));
      c.drawCircle(wc, 16, Paint()..color = const Color(0xFFB07A45));
      final Paint spoke = Paint()
        ..color = const Color(0xFF4A2A14)
        ..strokeWidth = 3;
      for (int i = 0; i < 4; i++) {
        final double a = wheel + i * math.pi / 4;
        c.drawLine(wc - Offset(math.cos(a), math.sin(a)) * 15, wc + Offset(math.cos(a), math.sin(a)) * 15, spoke);
      }
      c.drawCircle(wc, 4, Paint()..color = const Color(0xFF4A2A14));
    }
    final Offset ring = L.handle(r.center.dx);
    c.drawCircle(ring, 9, Paint()
      ..color = const Color(0xFFD9B24A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5);
    // Ledge.
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(r.left - 18, r.bottom + 2, r.width + 36, 16), const Radius.circular(6)), Paint()..color = const Color(0xFF8A5527));
    c.save();
    c.translate(r.center.dx, r.center.dy);
    c.rotate(math.sin(t * 18) * .02 * wobble);
    c.translate(-r.center.dx, -r.center.dy);
    if (glow > 0) {
      c.drawRRect(RRect.fromRectAndRadius(r.inflate(18 + glow * 10), const Radius.circular(22)), Paint()
        ..color = Color.fromRGBO(255, 236, 150, .45 * glow)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
    }
    // Frame + paper.
    c.drawRRect(RRect.fromRectAndRadius(r.inflate(10), const Radius.circular(8)), Paint()..color = const Color(0xFFD99A55));
    c.drawRect(r, Paint()..color = const Color(0xFFFFFBF1));
    c.save();
    c.clipRect(r);
    if (burst > 0) {
      // The demo's magic: a rainbow swirl sweeping across the paper.
      c.save();
      c.translate(r.center.dx, r.center.dy);
      c.rotate((1 - burst) * math.pi * 2);
      c.drawCircle(
          Offset.zero,
          r.width,
          Paint()
            ..shader = Gradient.sweep(Offset.zero, <Color>[PaintLetter.ra.color, PaintLetter.sa.color, PaintLetter.ma.color, const Color(0xFFFF6FA8), PaintLetter.ra.color], const <double>[0, .25, .5, .75, 1]));
      c.restore();
      c.drawRect(r, Paint()..color = Color.fromRGBO(255, 251, 241, 1 - burst));
    }
    if (alive > 0) {
      c.drawRect(r, Paint()..shader = Gradient.linear(r.topCenter, r.bottomCenter, <Color>[Color.fromRGBO(143, 211, 255, alive), Color.fromRGBO(255, 241, 214, alive)]));
      for (int i = 0; i < 3; i++) {
        final double x = r.left + ((t * 14 + i * 130) % (r.width + 120)) - 60;
        _cloud(c, Offset(x, r.top + r.height * (.12 + i * .08)), r.width / 900);
      }
    }
    for (final PaintRegion g in PaintRegion.values) {
      final double p = paint[g] ?? 0;
      if (p < 1 && outline > 0) {
        _region(c, r, g, t, outlineOnly: true, alpha: outline);
      }
      if (p > 0) {
        c.save();
        // Brush wipe: the region fills left to right with a soft edge.
        final Rect b = _bounds(r, g);
        c.clipRect(Rect.fromLTRB(b.left - 4, b.top - 4, b.left - 4 + (b.width + 8) * p, b.bottom + 4));
        _region(c, r, g, t, alive: alive);
        c.restore();
      }
    }
    if (alive > 0) {
      // Birds over the living painting.
      for (int i = 0; i < 3; i++) {
        final double u = ((t * .08 + i * .33) % 1);
        final Offset bp = Offset(r.left + r.width * u, r.top + r.height * (.32 + math.sin(t + i) * .04));
        final double f = math.sin(t * 9 + i) * 5;
        final Paint bird = Paint()
          ..color = Color.fromRGBO(46, 37, 82, .8 * alive)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5;
        c.drawPath(
            Path()
              ..moveTo(bp.dx - 9, bp.dy - f * .4)
              ..quadraticBezierTo(bp.dx - 4, bp.dy - 6, bp.dx, bp.dy)
              ..quadraticBezierTo(bp.dx + 4, bp.dy - 6, bp.dx + 9, bp.dy - f * .4),
            bird);
      }
    }
    c.restore();
    c.restore();
  }

  static Rect _bounds(Rect r, PaintRegion g) {
    Rect u(double l, double t, double rr, double b) => Rect.fromLTRB(r.left + r.width * l, r.top + r.height * t, r.left + r.width * rr, r.top + r.height * b);
    return switch (g) {
      PaintRegion.hills => u(0, .6, 1, 1),
      PaintRegion.mountains => u(.05, .22, 1, .74),
      PaintRegion.sun => u(.64, .04, .96, .36),
      PaintRegion.tree => u(.06, .26, .36, .84),
      PaintRegion.flowers => u(.06, .78, .98, .98),
      PaintRegion.kite => u(.26, .05, .56, .46),
    };
  }

  /// One region of the picture, in its letter's colour (the painting keeps
  /// its colours; only the bubbles go neutral in stage 3).
  static void _region(Canvas c, Rect r, PaintRegion g, double t, {bool outlineOnly = false, double alpha = 1, double alive = 0}) {
    Offset p(double x, double y) => Offset(r.left + r.width * x, r.top + r.height * y);
    final double s = r.width / 440;
    final Color col = g.letter.color, deep = g.letter.deep;
    final Paint fill = Paint()..color = col.withValues(alpha: alpha);
    final Paint dark = Paint()..color = deep.withValues(alpha: alpha);
    final Paint guide = Paint()
      ..color = const Color(0xFF9A93B8).withValues(alpha: .55 * alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * s;
    Paint use(Paint f) => outlineOnly ? guide : f;
    switch (g) {
      case PaintRegion.hills:
        final Path h = Path()..moveTo(r.left, r.top + r.height * .74);
        h.quadraticBezierTo(p(.25, .58).dx, p(.25, .58).dy, p(.5, .7).dx, p(.5, .7).dy);
        h.quadraticBezierTo(p(.78, .8).dx, p(.78, .8).dy, r.right, r.top + r.height * .64);
        h
          ..lineTo(r.right, r.bottom)
          ..lineTo(r.left, r.bottom)
          ..close();
        c.drawPath(h, use(fill));
        if (!outlineOnly) {
          c.drawPath(Path()..addOval(Rect.fromCenter(center: p(.3, .86), width: r.width * .3, height: r.height * .06)), Paint()..color = const Color(0x22FFFFFF));
        }
      case PaintRegion.mountains:
        final Path m = Path()
          ..moveTo(p(.05, .72).dx, p(.05, .72).dy)
          ..lineTo(p(.28, .32).dx, p(.28, .32).dy)
          ..lineTo(p(.45, .55).dx, p(.45, .55).dy)
          ..lineTo(p(.62, .24).dx, p(.62, .24).dy)
          ..lineTo(p(.98, .72).dx, p(.98, .72).dy)
          ..close();
        c.drawPath(m, use(fill));
        if (!outlineOnly) {
          // Snow caps.
          c.drawPath(
              Path()
                ..moveTo(p(.28, .32).dx, p(.28, .32).dy)
                ..lineTo(p(.24, .39).dx, p(.24, .39).dy)
                ..lineTo(p(.32, .39).dx, p(.32, .39).dy)
                ..close(),
              Paint()..color = const Color(0xEEFFFFFF));
          c.drawPath(
              Path()
                ..moveTo(p(.62, .24).dx, p(.62, .24).dy)
                ..lineTo(p(.57, .32).dx, p(.57, .32).dy)
                ..lineTo(p(.67, .32).dx, p(.67, .32).dy)
                ..close(),
              Paint()..color = const Color(0xEEFFFFFF));
        }
      case PaintRegion.sun:
        final Offset sc = p(.8, .2);
        final double sr = r.width * .09;
        if (!outlineOnly) {
          final Paint ray = Paint()
            ..color = col.withValues(alpha: .8 * alpha)
            ..strokeWidth = 6 * s
            ..strokeCap = StrokeCap.round;
          for (int i = 0; i < 10; i++) {
            final double a = i * math.pi / 5 + t * .6 * (alive > 0 ? 1 : .15);
            final double len = sr * (1.5 + (alive > 0 ? math.sin(t * 4 + i) * .15 : 0));
            c.drawLine(sc + Offset(math.cos(a), math.sin(a)) * sr * 1.2, sc + Offset(math.cos(a), math.sin(a)) * len, ray);
          }
        }
        c.drawCircle(sc, sr, use(fill));
        if (!outlineOnly) {
          c.drawCircle(sc + Offset(-sr * .3, -sr * .3), sr * .3, Paint()..color = const Color(0x55FFFFFF));
        }
      case PaintRegion.tree:
        final double sway = alive > 0 ? math.sin(t * 1.8) * .03 : 0;
        if (!outlineOnly) {
          c.drawRect(Rect.fromLTRB(p(.18, .6).dx, p(.18, .6).dy, p(.23, .6).dx, p(.23, .84).dy), Paint()..color = Color.fromRGBO(140, 90, 50, alpha));
        }
        for (final (double, double, double) b in <(double, double, double)>[(.2, .42, .11), (.13, .52, .08), (.28, .52, .08), (.2, .32, .07)]) {
          c.drawCircle(p(b.$1 + sway, b.$2), r.width * b.$3, use(b.$2 < .4 ? fill : (outlineOnly ? guide : (Paint()..color = Color.lerp(col, deep, .15)!.withValues(alpha: alpha)))));
        }
      case PaintRegion.flowers:
        for (int i = 0; i < 6; i++) {
          final double x = .1 + i * .16;
          final double bob = alive > 0 ? math.sin(t * 3 + i) * .012 : 0;
          final Offset fc = p(x, .86 + bob);
          if (!outlineOnly) {
            c.drawLine(fc, p(x, .97), Paint()
              ..color = deep.withValues(alpha: alpha)
              ..strokeWidth = 3 * s);
          }
          for (int k = 0; k < 5; k++) {
            final double a = k * math.pi * 2 / 5 + (alive > 0 ? t : 0);
            c.drawCircle(fc + Offset(math.cos(a), math.sin(a)) * 9 * s, 7 * s, use(fill));
          }
          if (!outlineOnly) {
            c.drawCircle(fc, 5 * s, Paint()..color = Color.fromRGBO(255, 225, 110, alpha));
          }
        }
      case PaintRegion.kite:
        final Offset k = p(.42 + (alive > 0 ? math.sin(t * .9) * .04 : 0), .18 + (alive > 0 ? math.sin(t * 1.3) * .03 : 0));
        final double ks = r.width * .07;
        final Path kp = Path()
          ..moveTo(k.dx, k.dy - ks * 1.3)
          ..lineTo(k.dx + ks, k.dy)
          ..lineTo(k.dx, k.dy + ks * 1.3)
          ..lineTo(k.dx - ks, k.dy)
          ..close();
        c.drawPath(kp, use(fill));
        if (!outlineOnly) {
          c.drawLine(Offset(k.dx, k.dy - ks * 1.3), Offset(k.dx, k.dy + ks * 1.3), dark..strokeWidth = 2 * s);
          c.drawLine(Offset(k.dx - ks, k.dy), Offset(k.dx + ks, k.dy), dark);
        }
        // Tail with bows.
        final Path tail = Path()..moveTo(k.dx, k.dy + ks * 1.3);
        for (int i = 1; i <= 6; i++) {
          final double wv = math.sin(t * (alive > 0 ? 5 : .5) + i) * 8 * s;
          tail.lineTo(k.dx + wv + i * 3 * s, k.dy + ks * 1.3 + i * 12 * s);
        }
        c.drawPath(tail, (outlineOnly ? guide : (Paint()..color = deep.withValues(alpha: alpha)))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * s);
    }
  }

  // ------------------------------------------------------------------ props

  /// The magic paint pot. [awake] 0..1 lights it; [puff] kicks it.
  static void pot(Canvas c, Offset m, double t, {double awake = 0, double puff = 0}) {
    final double sq = puff * .08 * math.sin(t * 30);
    c.save();
    c.translate(m.dx, m.dy);
    c.scale(1 + sq, 1 - sq);
    if (awake > 0) {
      c.drawCircle(const Offset(0, -10), 120, Paint()..shader = Gradient.radial(const Offset(0, -10), 120, <Color>[Color.fromRGBO(255, 214, 120, .45 * awake), const Color(0x00FFD678)]));
    }
    // Body.
    final Path body = Path()
      ..moveTo(-70, 0)
      ..cubicTo(-92, 40, -70, 82, 0, 84)
      ..cubicTo(70, 82, 92, 40, 70, 0)
      ..close();
    c.drawPath(body, Paint()..shader = Gradient.linear(const Offset(0, 0), const Offset(0, 84), const <Color>[Color(0xFF5C4BA8), Color(0xFF34286E)]));
    // Rainbow drips (the three letter colours and more).
    final List<Color> drips = <Color>[PaintLetter.ra.color, PaintLetter.sa.color, PaintLetter.ma.color, const Color(0xFFFF6FA8)];
    for (int i = 0; i < 4; i++) {
      final double x = -52 + i * 34.0;
      final double len = 16 + (i % 2) * 14 + (awake > 0 ? math.sin(t * 2 + i) * 3 : 0);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, 2, 14, len), const Radius.circular(7)), Paint()..color = drips[i]);
    }
    // Rim and liquid.
    c.drawOval(Rect.fromCenter(center: Offset.zero, width: 150, height: 34), Paint()..color = const Color(0xFF7B69CF));
    final Color liquid = Color.lerp(const Color(0xFF8C82B5), const Color(0xFFFFD24A), awake)!;
    c.drawOval(Rect.fromCenter(center: const Offset(0, 2), width: 126, height: 22), Paint()..color = liquid);
    if (awake > 0) {
      for (int i = 0; i < 4; i++) {
        final double u = (t * .9 + i * .25) % 1;
        c.drawCircle(Offset(-40 + i * 26.0, 2 - u * 18), 4 + u * 5, Paint()..color = Color.fromRGBO(255, 255, 255, .7 * (1 - u) * awake));
      }
    }
    c.restore();
  }

  /// The magic brush (lying in the grass, or in Thaloub's paw). [tip] tints
  /// its bristles (the last colour it took).
  static void brush(Canvas c, Offset at, double angle, {Color tip = const Color(0xFFFFE27A), double glow = 0}) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(angle);
    if (glow > 0) {
      c.drawCircle(const Offset(52, 0), 34, Paint()..shader = Gradient.radial(const Offset(52, 0), 34, <Color>[Color.fromRGBO(255, 240, 160, .8 * glow), const Color(0x00FFF0A0)]));
    }
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-30, -5, 70, 10), const Radius.circular(5)), Paint()..color = const Color(0xFFE0533D));
    c.drawRect(const Rect.fromLTWH(38, -7, 10, 14), Paint()..color = const Color(0xFFC9C9D6));
    final Path b = Path()
      ..moveTo(48, -7)
      ..quadraticBezierTo(70, -6, 76, 0)
      ..quadraticBezierTo(70, 6, 48, 7)
      ..close();
    c.drawPath(b, Paint()..color = tip);
    c.restore();
  }

  /// A letter bubble. [neutral] = stage 3 (same colour for every letter).
  static void bubble(Canvas c, Offset p, PaintLetter l, {double r = PaintLayout.bubbleR, bool neutral = false, double alpha = 1, double glow = 0, double squash = 0, double rot = 0}) {
    if (alpha <= 0.01) {
      return;
    }
    final Color body = neutral ? pearl : l.color;
    final Color deep = neutral ? pearlDeep : l.deep;
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(rot);
    c.scale(1 + squash, 1 - squash);
    if (glow > 0) {
      c.drawCircle(Offset.zero, r * (1.35 + glow * .15), Paint()..shader = Gradient.radial(Offset.zero, r * 1.5, <Color>[Color.fromRGBO(255, 244, 170, .75 * glow * alpha), const Color(0x00FFF4AA)]));
    }
    c.drawCircle(Offset.zero, r, Paint()..shader = Gradient.radial(Offset(-r * .3, -r * .35), r * 1.3, <Color>[Color.lerp(body, const Color(0xFFFFFFFF), .55)!.withValues(alpha: .95 * alpha), body.withValues(alpha: .9 * alpha), Color.lerp(body, deep, .35)!.withValues(alpha: .95 * alpha)], const <double>[0, .6, 1]));
    c.drawCircle(Offset.zero, r, Paint()
      ..color = Color.fromRGBO(255, 255, 255, .75 * alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3);
    // The bare letter, then a clear, slanted fatha drawn over its start.
    final double fs = r * 1.25;
    final Color faceCol = (neutral ? pearlDeep : const Color(0xFFFFFFFF)).withValues(alpha: alpha);
    final TextPainter shadow = MaArt.text(TextSpan(text: l.base, style: MaArt.cairo(fs, deep.withValues(alpha: .45 * alpha))));
    final TextPainter face = MaArt.text(TextSpan(text: l.base, style: MaArt.cairo(fs, faceCol)));
    final Offset o = Offset(-face.width / 2, -face.height / 2 + r * .08);
    shadow.paint(c, o + const Offset(3, 4));
    if (!neutral) {
      final TextPainter edge = MaArt.text(TextSpan(text: l.base, style: MaArt.cairo(fs, deep.withValues(alpha: alpha))));
      for (final Offset d in const <Offset>[Offset(-2, 0), Offset(2, 0), Offset(0, -2), Offset(0, 2)]) {
        edge.paint(c, o + d);
      }
    }
    face.paint(c, o);
    fatha(c, Offset(l.fathaAt.dx * fs, l.fathaAt.dy * fs + r * .08), fs * .26, faceCol, outline: neutral ? null : deep.withValues(alpha: alpha));
    // Shine.
    c.drawOval(Rect.fromCenter(center: Offset(-r * .38, -r * .45), width: r * .5, height: r * .26), Paint()..color = Color.fromRGBO(255, 255, 255, .7 * alpha));
    c.restore();
  }

  /// A fatha: a short stroke slanting down to the left, round-ended.
  static void fatha(Canvas c, Offset at, double len, Color col, {Color? outline}) {
    final Offset a = at + Offset(len * .5, -len * .22), b = at + Offset(-len * .5, len * .22);
    if (outline != null) {
      c.drawLine(a, b, Paint()
        ..color = outline
        ..strokeWidth = len * .42
        ..strokeCap = StrokeCap.round);
    }
    c.drawLine(a, b, Paint()
      ..color = col
      ..strokeWidth = len * .28
      ..strokeCap = StrokeCap.round);
  }

  /// The "listen again" button: a big ear-speaker that ripples while the
  /// sound plays.
  static void replay(Canvas c, Offset p, double t, {bool playing = false, double nudge = 0}) {
    const double r = PaintLayout.replayR;
    if (playing) {
      for (int i = 0; i < 2; i++) {
        final double u = (t * 1.6 + i * .5) % 1;
        c.drawCircle(p, r + u * 30, Paint()
          ..color = Color.fromRGBO(255, 255, 255, .5 * (1 - u))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
      }
    }
    final double s = 1 + nudge * .12 * math.sin(t * 10).abs();
    c.save();
    c.translate(p.dx, p.dy);
    c.scale(s);
    c.drawCircle(const Offset(0, 5), r, Paint()..color = const Color(0x33000000));
    c.drawCircle(Offset.zero, r, Paint()..color = const Color(0xFFFFFFFF));
    c.drawCircle(Offset.zero, r - 6, Paint()..color = const Color(0xFFFFC23D));
    // Speaker.
    final Paint ink2 = Paint()..color = ink;
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-20, -9, 12, 18), const Radius.circular(3)), ink2);
    c.drawPath(
        Path()
          ..moveTo(-10, -9)
          ..lineTo(4, -20)
          ..lineTo(4, 20)
          ..lineTo(-10, 9)
          ..close(),
        ink2);
    final Paint wave = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    c.drawArc(Rect.fromCircle(center: const Offset(4, 0), radius: 12), -.8, 1.6, false, wave);
    c.drawArc(Rect.fromCircle(center: const Offset(4, 0), radius: 22), -.8, 1.6, false, wave);
    c.restore();
  }

  /// Six stars on a ribbon: one per painted part.
  static void stars(Canvas c, Offset p, int filled, double t, {double pop = 0}) {
    const int n = 6;
    const double gap = 46;
    final RRect rib = RRect.fromRectAndRadius(Rect.fromCenter(center: p, width: gap * n + 30, height: 58), const Radius.circular(29));
    c.drawRRect(rib.shift(const Offset(0, 4)), Paint()..color = const Color(0x33000000));
    c.drawRRect(rib, Paint()..color = const Color(0xFFFFFFFF));
    for (int i = 0; i < n; i++) {
      final Offset sp = p + Offset((i - (n - 1) / 2) * gap, 0);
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

  /// A flying blob of paint (the brush flick to the canvas).
  static void blob(Canvas c, Offset p, Color col, double s) {
    c.drawCircle(p, 12 * s, Paint()..color = col);
    c.drawCircle(p + Offset(-4 * s, -4 * s), 4 * s, Paint()..color = const Color(0x88FFFFFF));
  }

  /// A pointing hand (hint).
  static void hand(Canvas c, Offset tip, double t) {
    final double k = math.sin(t * 6) * .5 + .5;
    final Offset p = tip + Offset(10, 30 + k * 12);
    c.drawCircle(tip, 20 + k * 16, Paint()..color = Color.fromRGBO(255, 255, 255, .55 * (1 - k)));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: p + const Offset(0, 30), width: 40, height: 52), const Radius.circular(16)), Paint()..color = const Color(0xFFFFE0C4));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(p.dx - 9, p.dy - 22, 18, 42), const Radius.circular(9)), Paint()..color = const Color(0xFFFFE0C4));
  }
}
