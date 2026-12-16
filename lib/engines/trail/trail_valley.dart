import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui';

import 'trail_art.dart';

/// The painted ancient valley, alive (assets/games/trail/, made from the
/// project's reference painting; see docs/m9_trail_evidence/valley_layers):
///
/// * the base: the painting with every rune asleep (unlit carvings);
/// * clouds and mist drifting through the sky and the far valley only
///   (clipped by the painting's own sky mask, so they pass behind the
///   mountains and the trees);
/// * the two tree canopies and the foreground plants swaying about their
///   trunks / roots (their own cut-outs, a few pixels of motion);
/// * the four rune monuments and the circle, each with its glow layer — the
///   painting's own light — that awakens as the child reads: a band of
///   energy rising through the runes, a halo, then a calm pulse;
/// * twilight that lifts as monuments awaken, fireflies, drifting motes.
///
/// All motion is keyed to time only, so every device sees the same thing.
class TrailValley {
  final Map<String, ui.Image> images = <String, ui.Image>{};

  static const List<String> files = <String>[
    'trail_valley_bg.jpg',
    'trail_sky_mask.png',
    'trail_canopy_right.png',
    'trail_canopy_left.png',
    'trail_grass_left.png',
    'trail_grass_right.png',
    'trail_glow_rune1.png',
    'trail_glow_rune2.png',
    'trail_glow_rune3.png',
    'trail_glow_rune4.png',
    'trail_glow_circle.png',
  ];

  bool get ready => images.containsKey('trail_valley_bg.jpg');

  ui.Image? _i(String n) => images[n];

  static double _h(int i) {
    final double v = math.sin(i * 127.1 + 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  void _drawLayer(Canvas c, TrailLayout L, String file, String name, {double rot = 0, double skew = 0, double opacity = 1, BlendMode? blend, double dusk = 0}) {
    final ui.Image? im = _i(file);
    if (im == null) {
      return;
    }
    final Rect dst = L.layer(name);
    final Paint p = Paint()..filterQuality = FilterQuality.medium;
    if (opacity < 1) {
      p.color = Color.fromRGBO(255, 255, 255, opacity);
    }
    if (blend != null) {
      p.blendMode = blend;
    }
    if (dusk > .005) {
      // The same twilight as the scene behind it.
      p.colorFilter = ColorFilter.mode(Color.fromRGBO(18, 26, 70, dusk), BlendMode.srcATop);
    }
    if (rot != 0 || skew != 0) {
      final Offset pv = TrailLayout.pivots.containsKey(name) ? L.pivot(name) : dst.bottomCenter;
      c.save();
      c.translate(pv.dx, pv.dy);
      if (rot != 0) {
        c.rotate(rot);
      }
      if (skew != 0) {
        c.skew(skew, 0);
      }
      c.translate(-pv.dx, -pv.dy);
      c.drawImageRect(im, Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), dst, p);
      c.restore();
    } else {
      c.drawImageRect(im, Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble()), dst, p);
    }
  }

  /// Everything behind Thaloub. [awake] per monument (0 → 1, in
  /// [TrailLayout.monuments] order) and for the circle; [charge] lights the
  /// current monument a little with each sound heard; [dawn] 0 → 1 lifts
  /// the twilight.
  void back(Canvas c, TrailLayout L, double t, {required List<double> awake, double circle = 0, double charge = 0, int current = -1, double dawn = 0}) {
    final ui.Image? bg = _i('trail_valley_bg.jpg');
    final Rect full = Rect.fromLTWH(L.ox, L.oy, TrailLayout.imgW * L.s, TrailLayout.imgH * L.s);
    if (bg == null) {
      c.drawRect(Rect.fromLTWH(0, 0, L.w, L.h), Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, L.h), const <Color>[Color(0xFF6E8FC8), Color(0xFF4E8A4E)]));
      return;
    }
    c.drawImageRect(bg, Rect.fromLTWH(0, 0, bg.width.toDouble(), bg.height.toDouble()), full, Paint()..filterQuality = FilterQuality.medium);
    _sky(c, L, t, full);
    // The great tree and the left tree breathing in the wind.
    _drawLayer(c, L, 'trail_canopy_left.png', 'canopy_left', rot: .006 * math.sin(t * .8 + 1.1) + .002 * math.sin(t * 2.1));
    _drawLayer(c, L, 'trail_canopy_right.png', 'canopy_right', rot: .0045 * math.sin(t * .7) + .0015 * math.sin(t * 1.9 + .5));
    // The runes: asleep they glint faintly; awake, the painting's own light.
    for (int i = 0; i < TrailLayout.monuments.length; i++) {
      final double a = awake[i].clamp(0.0, 1.0);
      final double pre = i == current ? charge : 0;
      _rune(c, L, t, TrailLayout.monuments[i], math.max(a, pre * .45), i, rising: a > 0 && a < 1 ? a : -1);
    }
    _circle(c, L, t, circle);
    // Twilight lifts as the valley awakens.
    final double dusk = .36 * (1 - dawn);
    if (dusk > .005) {
      c.drawRect(Rect.fromLTWH(0, 0, L.w, L.h), Paint()..color = Color.fromRGBO(18, 26, 70, dusk));
    }
    // Glows read through the twilight (drawn again, additively, on top).
    for (int i = 0; i < TrailLayout.monuments.length; i++) {
      final double a = awake[i].clamp(0.0, 1.0);
      if (a > 0) {
        final Offset m = L.monument(i);
        final double r = L.layer(TrailLayout.monuments[i]).height * .9;
        c.drawCircle(m, r, Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(m, r, <Color>[Color.fromRGBO(70, 170, 255, .28 * a * (.8 + .2 * math.sin(t * 2 + i))), const Color(0x0046AAFF)]));
      }
    }
  }

  /// Clouds and mist drifting, only where the painting shows sky / mist.
  void _sky(Canvas c, TrailLayout L, double t, Rect full) {
    final ui.Image? mask = _i('trail_sky_mask.png');
    if (mask == null) {
      return;
    }
    c.saveLayer(Rect.fromLTWH(0, 0, L.w, L.h), Paint());
    for (int i = 0; i < 7; i++) {
      final double sp = 5 + _h(i) * 6;
      final double span = L.w + 700;
      final double x = ((_h(i + 9) * span + t * sp) % span) - 350;
      final double y = L.img(0, 120 + _h(i + 3) * 560).dy;
      final double w = (260 + _h(i + 5) * 260) * L.s * 1.4, hh = w * .28;
      final Rect r = Rect.fromCenter(center: Offset(x, y), width: w, height: hh);
      c.drawOval(r, Paint()..shader = ui.Gradient.radial(r.center, w * .5, <Color>[Color.fromRGBO(255, 255, 255, .34 - (i % 3) * .06), const Color(0x00FFFFFF)]));
    }
    // A low band of mist creeping along the valley floor.
    for (int i = 0; i < 3; i++) {
      final double span = L.w + 900;
      final double x = ((_h(i + 30) * span + t * (3 + i)) % span) - 450;
      final Offset p = Offset(x, L.img(0, 560 + i * 40).dy);
      final Rect r = Rect.fromCenter(center: p, width: 620 * L.s * 1.4, height: 90 * L.s * 1.4);
      c.drawOval(r, Paint()..shader = ui.Gradient.radial(p, r.width * .5, const <Color>[Color(0x55F2FAFF), Color(0x00F2FAFF)]));
    }
    c.drawImageRect(mask, Rect.fromLTWH(0, 0, mask.width.toDouble(), mask.height.toDouble()), full, Paint()..blendMode = BlendMode.dstIn);
    c.restore();
  }

  /// One monument's runes. [a] 0 asleep … 1 awake; [rising] ≥ 0 while it is
  /// waking (energy climbing up through the carving).
  void _rune(Canvas c, TrailLayout L, double t, String name, double a, int i, {double rising = -1}) {
    final ui.Image? im = _i('trail_glow_$name.png');
    if (im == null) {
      return;
    }
    final Rect dst = L.layer(name);
    final Rect src = Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble());
    // Asleep: the faintest glint now and then (something is in there).
    final double sleepGlint = .05 + .05 * math.max(0, math.sin(t * .9 + i * 1.7));
    final double op = math.max(sleepGlint, a * (.82 + .18 * math.sin(t * 2.2 + i)));
    c.drawImageRect(im, src, dst, Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(255, 255, 255, op.clamp(0.0, 1.0)));
    // Energy travelling up through the carving (always while awake, a
    // bright surge while waking).
    if (a > .05) {
      final double u = rising >= 0 ? rising : (t * .45 + i * .3) % 1;
      final double y = dst.bottom - (dst.height * 1.3) * u + dst.height * .15;
      c.saveLayer(dst.inflate(4), Paint()..blendMode = BlendMode.plus);
      c.drawImageRect(im, src, dst, Paint()..filterQuality = FilterQuality.medium);
      c.drawRect(
          dst.inflate(4),
          Paint()
            ..blendMode = BlendMode.dstIn
            ..shader = ui.Gradient.linear(Offset(0, y - dst.height * .22), Offset(0, y + dst.height * .22), <Color>[const Color(0x00FFFFFF), Color.fromRGBO(255, 255, 255, rising >= 0 ? 1 : .55 * a), const Color(0x00FFFFFF)], const <double>[0, .5, 1]));
      c.restore();
    }
  }

  /// The circle: breathing faintly while asleep; awake, it blazes, with
  /// rings of light running outward.
  void _circle(Canvas c, TrailLayout L, double t, double a) {
    final ui.Image? im = _i('trail_glow_circle.png');
    if (im == null) {
      return;
    }
    final Rect dst = L.layer('circle');
    final Rect src = Rect.fromLTWH(0, 0, im.width.toDouble(), im.height.toDouble());
    final double breathe = .08 + .07 * (.5 + .5 * math.sin(t * 1.3));
    c.drawImageRect(im, src, dst, Paint()
      ..filterQuality = FilterQuality.medium
      ..color = Color.fromRGBO(255, 255, 255, math.max(breathe, a * (.85 + .15 * math.sin(t * 2.4))).clamp(0.0, 1.0)));
    if (a > .05) {
      final Offset cc = L.circle;
      for (int k = 0; k < 2; k++) {
        final double u = (t * .5 + k * .5) % 1;
        c.saveLayer(dst.inflate(6), Paint()..blendMode = BlendMode.plus);
        c.drawImageRect(im, src, dst, Paint()..filterQuality = FilterQuality.medium);
        c.save();
        c.translate(cc.dx, cc.dy);
        c.scale(1, L.circleRy / L.circleRx);
        final double r0 = L.circleRx * (.15 + 1.0 * u);
        c.drawCircle(
            Offset.zero,
            L.circleRx * 1.3,
            Paint()
              ..blendMode = BlendMode.dstIn
              ..shader = ui.Gradient.radial(Offset.zero, L.circleRx * 1.3, <Color>[const Color(0x00FFFFFF), const Color(0x00FFFFFF), Color.fromRGBO(255, 255, 255, .8 * a * (1 - u)), const Color(0x00FFFFFF)], <double>[0, (r0 / (L.circleRx * 1.3) - .12).clamp(0.0, .98), (r0 / (L.circleRx * 1.3)).clamp(.01, .99), ((r0 / (L.circleRx * 1.3)) + .1).clamp(.02, 1)]));
        c.restore();
        c.restore();
      }
      c.drawOval(Rect.fromCenter(center: L.circle, width: L.circleRx * 2.3, height: L.circleRy * 2.6), Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(L.circle, L.circleRx * 1.15, <Color>[Color.fromRGBO(60, 160, 255, .22 * a), const Color(0x003CA0FF)]));
    }
  }

  /// In front of Thaloub: the foreground plants swaying, fireflies and
  /// motes (more as the valley wakes: [life] 0 → 1).
  void front(Canvas c, TrailLayout L, double t, {double life = 0, double dawn = 0}) {
    final double dusk = .36 * (1 - dawn);
    _drawLayer(c, L, 'trail_grass_left.png', 'grass_left', skew: .025 * math.sin(t * 1.2) + .01 * math.sin(t * 2.7), dusk: dusk);
    _drawLayer(c, L, 'trail_grass_right.png', 'grass_right', skew: .02 * math.sin(t * 1.1 + 1) + .008 * math.sin(t * 3.1), dusk: dusk);
    final int n = 8 + (life * 14).round();
    for (int i = 0; i < n; i++) {
      final double ph = _h(i + 100) * 6.28;
      final Offset base = L.img(150 + _h(i + 101) * 1850, 560 + _h(i + 102) * 520);
      final Offset p = base + Offset(math.sin(t * (.25 + _h(i + 103) * .3) + ph) * 46, math.sin(t * (.4 + _h(i + 104) * .3) + ph * 1.3) * 26);
      final double b = .35 + .65 * math.pow(.5 + .5 * math.sin(t * 2 + ph * 2), 3).toDouble();
      c.drawCircle(p, 10, Paint()..shader = ui.Gradient.radial(p, 10, <Color>[Color.fromRGBO(140, 220, 255, .55 * b), const Color(0x008CDCFF)]));
      c.drawCircle(p, 2, Paint()..color = Color.fromRGBO(220, 250, 255, b));
    }
    // Motes rising from the circle.
    for (int i = 0; i < 6 + (life * 8).round(); i++) {
      final double u = (t * .07 + i / 10) % 1;
      final Offset p = L.circle + Offset((_h(i + 200) - .5) * L.circleRx * 1.6 + math.sin(t + i) * 12, -u * 320);
      c.drawCircle(p, 1.8 + life, Paint()..color = Color.fromRGBO(190, 240, 255, .7 * math.sin(u * math.pi)));
    }
  }
}
