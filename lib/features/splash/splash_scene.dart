import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../character/thaloob/code_thaloob_controller.dart';
import '../../character/thaloob/thaloob_stage.dart';
import '../../character/thaloub_actor/thaloub_actor_component.dart';
import '../../core/localization/home_strings.dart';
import '../../design_system/tokens/nabil_colors.dart';
import '../../design_system/tokens/nabil_shadows.dart';
import '../../design_system/tokens/nabil_typography.dart';
import '../home/home_screen.dart' show HomeLayout;
import 'splash_timeline.dart';

/// The word, without the first fatha: the golden comet becomes that fatha.
const String kSplashWordBase = 'الفتْحَة';

/// Full word (semantics / reduced motion reads the same).
const String kSplashWord = 'الفَتْحَة';

/// Cairo Black's own fatha above ف in «الفَتْحَة», measured in em from the
/// text box's top-left (pixel diff of the word with / without that fatha at
/// 200 px, height 1.45): a flat bar 0.245 × 0.06 em.
const Rect kFathaEm = Rect.fromLTRB(2.020, 0.140, 2.265, 0.200);

/// Word box (em): width 3.16, ink from the top to the baseline (1.0 em).
const double kWordWidthEm = 3.1596;
const double kWordInkBottomEm = 1.0;

/// Where everything sits, in Home's 1280 × 720 design space, so Thaloub lands
/// exactly on Home's Thaloub and the sky is Home's sky.
@immutable
class SplashGeometry {
  const SplashGeometry({
    required this.stage,
    required this.zoneRight,
    required this.feet,
    required this.foxHeight,
    required this.padRect,
    required this.fontSize,
    required this.wordOrigin,
    required this.fatha,
  });

  factory SplashGeometry.resolve(Size stage, EdgeInsets safe) {
    final HomeLayout l = HomeLayout.resolve(stage, safe);
    final ThaloobStageLayout s = ThaloobStageLayout.resolve(
      stageSize: stage,
      safePadding: safe,
      topBarHeight: l.topBarH,
      bounds: CodeThaloobController.kVisibleBounds,
      feet: CodeThaloobController.kFeetAnchor,
      head: CodeThaloobController.kHeadAnchor,
      contentWidth: l.zoneContentW,
      bottomMargin: l.padBottomMargin,
      headroom: 92,
    );
    final Offset feet = Offset(s.feetInZone.dx, l.topBarH + s.feetInZone.dy);
    final Rect pool = s.poolRect.shift(Offset(0, l.topBarH));
    final Rect pad = Rect.fromCenter(center: pool.center, width: pool.width * 1.12, height: pool.width * 1.12 * 0.42);

    // The title owns the card side of Home.
    final Rect panel = Rect.fromLTRB(l.grid.left, l.topBarH, l.grid.right, stage.height);
    final double fs = math.min(panel.width * 0.80 / kWordWidthEm, stage.height * 0.30);
    final Offset origin = Offset(
      panel.center.dx - fs * kWordWidthEm / 2,
      stage.height * 0.47 - fs * 0.62,
    );
    final Rect fatha = Rect.fromLTRB(
      origin.dx + kFathaEm.left * fs,
      origin.dy + kFathaEm.top * fs,
      origin.dx + kFathaEm.right * fs,
      origin.dy + kFathaEm.bottom * fs,
    );
    return SplashGeometry(
      stage: stage,
      zoneRight: l.zone.right / stage.width,
      feet: feet,
      foxHeight: s.puppetRect.height,
      padRect: pad,
      fontSize: fs,
      wordOrigin: origin,
      fatha: fatha,
    );
  }

  final Size stage;
  final double zoneRight;
  final Offset feet;
  final double foxHeight;
  final Rect padRect;
  final double fontSize;
  final Offset wordOrigin;
  final Rect fatha;

  double get em => fontSize;

  /// The comet starts writing here (right end, RTL) …
  Offset get writeFrom => wordOrigin + Offset(em * 3.12, em * 0.52);

  /// … and finishes here (left end).
  Offset get writeTo => wordOrigin + Offset(em * 0.04, em * 0.60);

  Rect get wordInk => Rect.fromLTWH(wordOrigin.dx, wordOrigin.dy, em * kWordWidthEm, em * kWordInkBottomEm);

  Offset get foxCenter => feet - Offset(0, foxHeight * 0.48);

  /// Studio rig scale so the production rig stands as tall as Home's Thaloub
  /// (the rig is 462 units tall, ears to feet, at worldU 3.1).
  double get rigWorldU => 3.1 * foxHeight / 462;

  /// Radius the reveal ring needs to clear the whole stage (+ feather).
  double get revealMax {
    double m = 0;
    for (final Offset c in <Offset>[Offset.zero, Offset(stage.width, 0), Offset(0, stage.height), Offset(stage.width, stage.height)]) {
      m = math.max(m, (c - fatha.center).distance);
    }
    return m + revealFeather;
  }

  double get revealFeather => 150;

  double revealRadius(double t) => easeInOutCubic(span(t, SplashBeats.revealStart, SplashBeats.revealEnd)) * revealMax;

  /// When the ring reaches Thaloub (his swap to Home's Thaloub happens in
  /// its light, behind a burst of sparkles).
  double get foxSwapTime {
    final double d = (foxCenter - fatha.center).distance - revealFeather * 0.35;
    double lo = SplashBeats.revealStart, hi = SplashBeats.revealEnd;
    for (int i = 0; i < 24; i++) {
      final double mid = (lo + hi) / 2;
      if (revealRadius(mid) < d) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return hi;
  }

  /// The comet's flight (null before launch). [paw] is where it left his paw.
  Offset? comet(double t, Offset paw) {
    if (t < SplashBeats.cometLaunch) {
      return null;
    }
    final Offset wr = writeFrom, wl = writeTo, f = fatha.center;
    if (t <= SplashBeats.arcEnd) {
      final double u = easeInOutSine(span(t, SplashBeats.cometLaunch, SplashBeats.arcEnd));
      return _cubic(paw, paw + Offset(em * 0.6, -stage.height * 0.42), wr + Offset(em * 0.9, -em * 1.15), wr, u);
    }
    if (t <= SplashBeats.writeEnd) {
      final double u = span(t, SplashBeats.arcEnd, SplashBeats.writeEnd);
      final double e = easeInOutSine(u);
      // A pen of light: it bobs gently over the letters as it writes.
      return Offset(ui.lerpDouble(wr.dx, wl.dx, e)!, ui.lerpDouble(wr.dy, wl.dy, e)! + math.sin(u * math.pi * 3) * em * 0.10);
    }
    final double u = easeOutCubic(span(t, SplashBeats.writeEnd, SplashBeats.land));
    return _cubic(wl, wl + Offset(-em * 0.55, -em * 1.25), f + Offset(em * 1.25, -em * 1.05), f, u);
  }

  /// RTL reveal edge: letters right of it are written.
  double revealX(double t, Offset paw) {
    if (t < SplashBeats.arcEnd) {
      return double.infinity;
    }
    if (t >= SplashBeats.writeEnd) {
      return -double.infinity;
    }
    return comet(t, paw)!.dx;
  }

  static Offset _cubic(Offset a, Offset b, Offset c, Offset d, double u) {
    final double v = 1 - u;
    return a * (v * v * v) + b * (3 * v * v * u) + c * (3 * v * u * u) + d * (u * u * u);
  }
}

/// Mutable bits the painter shares with the sequence (rig + paw).
class SplashSceneState {
  SplashSceneState(this.g)
      : rig = ThaloubActorComponent(worldU: g.rigWorldU, groundY: g.feet.dy) {
    rig.place(g.feet.dx);
    rig.shadow = false;
  }

  final SplashGeometry g;
  final ThaloubActorComponent rig;

  /// Where the comet left his paw (fixed at launch).
  Offset? paw;

  /// Live paw tip (updated after each paint), design space.
  Offset livePaw = Offset.zero;

  Offset get launchPaw => paw ?? livePaw;
}

/// Paints the whole opening above Home's sky and launch pad.
class SplashScenePainter extends CustomPainter {
  SplashScenePainter({
    required this.clock,
    required this.scene,
    required this.reduced,
    required this.text,
  }) : super(repaint: clock);

  final ValueListenable<double> clock;
  final SplashSceneState scene;
  final bool reduced;
  final SplashText text;

  SplashGeometry get g => scene.g;

  static const Color _gold = NabilColors.gold;
  static const Color _goldDeep = Color(0xFFFF9A1F);
  static const Color _cream = Color(0xFFFFF3C4);

  @override
  void paint(Canvas canvas, Size size) {
    final double t = reduced ? SplashBeats.glowEnd + 1 : clock.value;
    if (!reduced) {
      _portal(canvas, t);
    }
    _fox(canvas, t);
    _word(canvas, t);
    if (!reduced) {
      _trail(canvas, t);
      _sparkles(canvas, t);
    }
    _fatha(canvas, t);
    if (!reduced) {
      _ring(canvas, t);
      _swapBurst(canvas, t);
    }
  }

  // ------------------------------------------------------------ Thaloub

  /// Light column + motes while he rises out of the pad.
  void _portal(Canvas canvas, double t) {
    final double on = span(t, SplashBeats.padOn, SplashBeats.riseStart + .15) * (1 - span(t, SplashBeats.riseEnd, SplashBeats.riseEnd + .55));
    if (on <= 0) {
      return;
    }
    final Rect pad = g.padRect;
    final double w = pad.width * .42;
    final Rect beam = Rect.fromLTRB(g.feet.dx - w / 2, g.feet.dy - g.foxHeight * 1.35, g.feet.dx + w / 2, g.feet.dy + 4);
    canvas.drawRect(
      beam,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.linear(beam.bottomCenter, beam.topCenter, <Color>[
          const Color(0xFFFFE6A0).withValues(alpha: .55 * on),
          const Color(0xFFB79CFF).withValues(alpha: .22 * on),
          const Color(0x00B79CFF),
        ], <double>[0, .45, 1])
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    final Paint p = Paint()..blendMode = BlendMode.plus;
    for (int i = 0; i < 22; i++) {
      final double born = SplashBeats.padOn + hash01(i, 3) * .7;
      final double age = (t - born) / (.7 + hash01(i, 4) * .5);
      if (age <= 0 || age >= 1) {
        continue;
      }
      final double x = g.feet.dx + (hash01(i, 5) - .5) * w * 1.1 + math.sin(age * 6 + i) * 6;
      final double y = g.feet.dy - age * g.foxHeight * (.6 + hash01(i, 6) * .7);
      final double a = math.sin(age * math.pi) * on;
      _star(canvas, Offset(x, y), 3 + hash01(i, 7) * 4, p..color = Color.lerp(_cream, const Color(0xFFC9B8FF), hash01(i, 8))!.withValues(alpha: a));
    }
  }

  void _fox(Canvas canvas, double t) {
    final double rise = reduced ? 1 : easeOutBack(span(t, SplashBeats.riseStart, SplashBeats.riseEnd), 1.25);
    if (rise <= 0) {
      return;
    }
    double alpha = 1;
    if (!reduced && t > SplashBeats.revealStart) {
      final double ts = g.foxSwapTime;
      alpha = 1 - span(t, ts - .06, ts + .12);
      if (alpha <= 0) {
        return;
      }
    }
    final double lift = (1 - rise) * g.foxHeight * 1.08;
    canvas.save();
    // He comes up through the pad's surface: nothing below it is drawn.
    canvas.clipRect(Rect.fromLTRB(-1e4, -1e4, 1e4, g.feet.dy + g.padRect.height * .18));
    canvas.translate(0, lift);
    if (alpha < 1) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    }
    scene.rig.render(canvas);
    if (alpha < 1) {
      canvas.restore();
    }
    canvas.restore();
    final dynamic a = scene.rig.actor;
    final Map<String, Offset> tips = a.views[a.view]!.handTips as Map<String, Offset>;
    final Offset? tip = tips['L'];
    scene.livePaw = (tip != null ? scene.rig.actor.toStage(tip.dx, tip.dy) * scene.rig.k : scene.rig.actor.headPoint(150, -40) * scene.rig.k) + Offset(0, lift);
  }

  // ------------------------------------------------------------ the word

  void _word(Canvas canvas, double t) {
    final double x = reduced ? -double.infinity : g.revealX(t, scene.launchPaw);
    if (x == double.infinity) {
      return;
    }
    final Rect box = Rect.fromLTWH(g.wordOrigin.dx - g.em, g.wordOrigin.dy - g.em, g.em * (kWordWidthEm + 2), g.em * 3);
    final double feather = g.em * .28;
    final bool full = x == -double.infinity;

    canvas.saveLayer(box, Paint());
    text.word.paint(canvas, g.wordOrigin);
    if (!full) {
      // Written part only (x and to its right), with a soft wet edge.
      canvas.drawRect(
        box,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(Offset(x - feather * .2, 0), Offset(x + feather, 0), <Color>[const Color(0x00000000), const Color(0xFF000000)]),
      );
    }
    canvas.restore();

    // Fresh ink: a gold band that cools behind the comet.
    if (!full) {
      canvas.saveLayer(box, Paint()..blendMode = BlendMode.plus);
      text.wordGold.paint(canvas, g.wordOrigin);
      canvas.drawRect(
        box,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(Offset(x - feather * .2, 0), Offset(x + feather * 3.2, 0), <Color>[
            const Color(0x00000000),
            const Color(0xFF000000),
            const Color(0x00000000),
          ], <double>[0, .12, 1]),
      );
      canvas.restore();
    }

    // Bloom when the fatha lands: the whole word warms to gold and back.
    final double bloom = reduced ? 0 : math.sin(math.pi * span(t, SplashBeats.land, SplashBeats.land + .62));
    if (bloom > 0) {
      canvas.saveLayer(box, Paint()..color = Color.fromRGBO(0, 0, 0, .55 * bloom));
      text.wordGold.paint(canvas, g.wordOrigin);
      canvas.restore();
    }

    // «أُسْرَتُنا» under the word.
    final double sub = reduced ? 1 : easeOutCubic(span(t, SplashBeats.land + .12, SplashBeats.land + .55));
    if (sub > 0) {
      final Offset o = Offset(
        g.wordOrigin.dx + g.em * kWordWidthEm / 2 - text.subtitle.width / 2,
        g.wordOrigin.dy + g.em * 1.18 + (1 - sub) * 14,
      );
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, sub));
      text.subtitle.paint(canvas, o);
      canvas.restore();
    }
  }

  // ------------------------------------------------------------ the comet

  void _trail(Canvas canvas, double t) {
    if (t < SplashBeats.cometLaunch || t > SplashBeats.land + .35) {
      return;
    }
    final Offset paw = scene.launchPaw;
    const int n = 30;
    const double dt = .0115;
    final List<Offset> pts = <Offset>[];
    for (int i = 0; i < n; i++) {
      final double ti = math.min(t, SplashBeats.land) - i * dt;
      if (ti < SplashBeats.cometLaunch) {
        break;
      }
      pts.add(g.comet(ti, paw)!);
    }
    // After landing the tail catches up with the fatha and is gone.
    final double tailFade = 1 - span(t, SplashBeats.land, SplashBeats.land + .3);
    if (pts.length < 2 || tailFade <= 0) {
      return;
    }
    final double headR = g.em * .075;
    final Paint glow = Paint()
      ..blendMode = BlendMode.plus
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    final Paint core = Paint()
      ..blendMode = BlendMode.plus
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (int i = pts.length - 1; i > 0; i--) {
      final double k = 1 - i / pts.length;
      final double a = k * k * tailFade;
      glow
        ..strokeWidth = headR * 3.2 * k + 2
        ..color = _goldDeep.withValues(alpha: .35 * a);
      canvas.drawLine(pts[i], pts[i - 1], glow);
      core
        ..strokeWidth = headR * 1.5 * k + 1
        ..color = Color.lerp(_gold, _cream, k)!.withValues(alpha: .85 * a);
      canvas.drawLine(pts[i], pts[i - 1], core);
    }
    if (t < SplashBeats.land) {
      _cometHead(canvas, pts.first, t, headR);
    }
  }

  void _cometHead(Canvas canvas, Offset c, double t, double r) {
    // Near the landing the round head flattens into the fatha's bar.
    final double m = smooth(span(t, SplashBeats.land - .16, SplashBeats.land));
    final double rx = ui.lerpDouble(r, g.fatha.width / 2, m)!;
    final double ry = ui.lerpDouble(r, g.fatha.height / 2, m)!;
    final Paint halo = Paint()
      ..blendMode = BlendMode.plus
      ..shader = ui.Gradient.radial(c, r * 4.2, <Color>[
        _cream.withValues(alpha: .9),
        _gold.withValues(alpha: .45),
        _goldDeep.withValues(alpha: 0),
      ], <double>[0, .35, 1]);
    canvas.drawCircle(c, r * 4.2, halo);
    // A four-point glint that turns as it flies.
    final double spin = t * 5.5;
    final Paint flare = Paint()
      ..blendMode = BlendMode.plus
      ..color = Colors.white.withValues(alpha: .75)
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 2; i++) {
      final double a = spin + i * math.pi / 2;
      final Offset d = Offset(math.cos(a), math.sin(a)) * r * (3.4 - m * 1.6);
      canvas.drawLine(c - d, c + d, flare..strokeWidth = r * .32);
    }
    canvas.drawOval(Rect.fromCenter(center: c, width: rx * 2, height: ry * 2), Paint()..color = Colors.white);
  }

  void _sparkles(Canvas canvas, double t) {
    if (t < SplashBeats.cometLaunch) {
      return;
    }
    final Offset paw = scene.launchPaw;
    final Paint p = Paint()..blendMode = BlendMode.plus;
    const double every = .012;
    final int last = ((math.min(t, SplashBeats.land) - SplashBeats.cometLaunch) / every).floor();
    final int first = math.max(0, ((t - 1.0 - SplashBeats.cometLaunch) / every).floor());
    for (int i = first; i <= last; i++) {
      final double born = SplashBeats.cometLaunch + i * every;
      final double life = .45 + hash01(i, 1) * .55;
      final double age = (t - born) / life;
      if (age < 0 || age >= 1) {
        continue;
      }
      final Offset o = g.comet(born, paw)!;
      final double ang = hash01(i, 2) * math.pi * 2;
      final double v = 18 + hash01(i, 9) * 46;
      final double tt = age * life;
      final Offset pos = o + Offset(math.cos(ang) * v * tt, math.sin(ang) * v * tt + 34 * tt * tt);
      final double tw = .6 + .4 * math.sin((t + i) * 23);
      final double a = math.pow(1 - age, 1.4).toDouble() * tw;
      _star(canvas, pos, (2.2 + hash01(i, 10) * 4.2) * (1 - age * .5), p..color = Color.lerp(_cream, _gold, hash01(i, 11))!.withValues(alpha: a));
    }
  }

  // ------------------------------------------------------------ the fatha

  void _fatha(Canvas canvas, double t) {
    if (!reduced && t < SplashBeats.land) {
      return;
    }
    final double tau = reduced ? 9 : t - SplashBeats.land;
    final Rect f = g.fatha;
    // Lands stretched and squashed, then springs to the font's exact bar.
    final double wob = reduced ? 0 : math.exp(-6.5 * tau) * math.cos(tau * 2 * math.pi * 3.1);
    final double sx = 1 + .55 * wob, sy = 1 - .45 * wob;
    final Rect bar = Rect.fromCenter(center: f.center, width: f.width * sx, height: f.height * sy);

    if (!reduced) {
      _burst(canvas, tau);
    }
    // Warm halo that stays: the focal point of the whole title.
    final double haloA = reduced ? .5 : .5 + .5 * math.exp(-3 * tau) + .08 * math.sin(t * 5);
    canvas.drawOval(
      Rect.fromCenter(center: f.center, width: f.width * 2.6, height: f.width * 1.25),
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = ui.Gradient.radial(f.center, f.width * 1.3, <Color>[
          _gold.withValues(alpha: .55 * haloA),
          _goldDeep.withValues(alpha: 0),
        ]),
    );
    final RRect rr = RRect.fromRectAndRadius(bar, Radius.circular(f.height * .18));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = ui.Gradient.linear(bar.topCenter, bar.bottomCenter, const <Color>[Color(0xFFFFF6D6), _gold, _goldDeep], const <double>[0, .45, 1]),
    );
    // A sheen that glides along the bar now and then.
    if (!reduced) {
      final double sweep = ((tau - .15) % 1.3) / .55;
      if (sweep >= 0 && sweep <= 1) {
        final double sxp = bar.left + bar.width * (sweep * 1.4 - .2);
        canvas.save();
        canvas.clipRRect(rr);
        canvas.drawRect(
          bar,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = ui.Gradient.linear(Offset(sxp - f.height * 1.2, 0), Offset(sxp + f.height * 1.2, 0), <Color>[
              const Color(0x00FFFFFF),
              const Color(0xCCFFFFFF),
              const Color(0x00FFFFFF),
            ]),
        );
        canvas.restore();
      }
    }
  }

  /// The landing: a flash, a level lens streak (the fatha is a flat bar),
  /// a shock ring and a spray of stars.
  void _burst(Canvas canvas, double tau) {
    if (tau > 1.1) {
      return;
    }
    final Offset c = g.fatha.center;
    final double em = g.em;
    final Paint p = Paint()..blendMode = BlendMode.plus;

    final double fl = 1 - span(tau, 0, .38);
    if (fl > 0) {
      canvas.drawCircle(
        c,
        em * (.35 + 1.1 * span(tau, 0, .38)),
        p
          ..shader = ui.Gradient.radial(c, em * (.35 + 1.1 * span(tau, 0, .38)), <Color>[
            Colors.white.withValues(alpha: .9 * fl),
            _gold.withValues(alpha: .35 * fl),
            _gold.withValues(alpha: 0),
          ], <double>[0, .3, 1]),
      );
      p.shader = null;
      final double sw = em * (1.2 + 4.5 * easeOutCubic(span(tau, 0, .45)));
      canvas.drawOval(
        Rect.fromCenter(center: c, width: sw, height: em * .07 * fl + 1),
        p
          ..shader = ui.Gradient.linear(c - Offset(sw / 2, 0), c + Offset(sw / 2, 0), <Color>[
            const Color(0x00FFFFFF),
            Colors.white.withValues(alpha: .95 * fl),
            const Color(0x00FFFFFF),
          ]),
      );
      p.shader = null;
    }

    final double ru = span(tau, 0, .6);
    if (ru < 1) {
      canvas.drawCircle(
        c,
        em * (.2 + 1.9 * easeOutCubic(ru)),
        Paint()
          ..blendMode = BlendMode.plus
          ..style = PaintingStyle.stroke
          ..strokeWidth = em * .05 * (1 - ru) + .5
          ..color = _cream.withValues(alpha: .8 * (1 - ru)),
      );
    }

    for (int i = 0; i < 26; i++) {
      final double life = .55 + hash01(i, 21) * .5;
      final double age = tau / life;
      if (age >= 1) {
        continue;
      }
      final double ang = (i / 26) * math.pi * 2 + hash01(i, 22) * .4;
      final double v = em * (1.1 + hash01(i, 23) * 1.6);
      final double d = v * easeOutCubic(age) * life;
      final Offset pos = c + Offset(math.cos(ang) * d * 1.25, math.sin(ang) * d * .8 + em * .5 * age * age);
      _star(canvas, pos, em * (.022 + hash01(i, 24) * .03) * (1 - age * .6), p..color = Color.lerp(Colors.white, _gold, hash01(i, 25))!.withValues(alpha: 1 - age));
    }
  }

  // ------------------------------------------------------------ reveal

  /// The amber light ring that opens into Home.
  void _ring(Canvas canvas, double t) {
    if (t < SplashBeats.revealStart || t > SplashBeats.revealEnd) {
      return;
    }
    final double r = g.revealRadius(t) - g.revealFeather * .5;
    if (r <= 0) {
      return;
    }
    final double fade = 1 - span(t, SplashBeats.revealEnd - .2, SplashBeats.revealEnd);
    canvas.drawCircle(
      g.fatha.center,
      r,
      Paint()
        ..blendMode = BlendMode.plus
        ..style = PaintingStyle.stroke
        ..strokeWidth = 26
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14)
        ..color = NabilColors.iris.withValues(alpha: .55 * fade),
    );
    canvas.drawCircle(
      g.fatha.center,
      r,
      Paint()
        ..blendMode = BlendMode.plus
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = _cream.withValues(alpha: .8 * fade),
    );
  }

  /// Sparkles over Thaloub while the ring hands him over to Home.
  void _swapBurst(Canvas canvas, double t) {
    final double ts = g.foxSwapTime;
    final double tau = t - (ts - .08);
    if (tau < 0 || tau > .9) {
      return;
    }
    final Paint p = Paint()..blendMode = BlendMode.plus;
    for (int i = 0; i < 30; i++) {
      final double life = .45 + hash01(i, 31) * .4;
      final double age = tau / life;
      if (age >= 1) {
        continue;
      }
      final Offset o = g.foxCenter + Offset((hash01(i, 32) - .5) * g.foxHeight * .55, (hash01(i, 33) - .5) * g.foxHeight * .85);
      final double ang = hash01(i, 34) * math.pi * 2;
      final Offset pos = o + Offset(math.cos(ang), math.sin(ang) - .6) * (40 * easeOutCubic(age));
      final double a = math.sin(math.pi * age);
      _star(canvas, pos, 3 + hash01(i, 35) * 6, p..color = Color.lerp(_cream, NabilColors.iris, hash01(i, 36))!.withValues(alpha: a));
    }
  }

  // ------------------------------------------------------------ helpers

  static void _star(Canvas canvas, Offset c, double r, Paint p) {
    final Path s = Path()
      ..moveTo(c.dx, c.dy - r * 2)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r * 2, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r * 2)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r * 2, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r * 2)
      ..close();
    canvas.drawPath(s, p);
    canvas.drawCircle(c, r * .55, p);
  }

  @override
  bool shouldRepaint(SplashScenePainter old) => old.scene != scene || old.reduced != reduced || old.text != text;
}

/// Laid-out text for the title (built once per size).
class SplashText {
  SplashText(double em)
      : word = _tp(kSplashWordBase, em, const Color(0xFFFFF8EC), NabilShadows.logoText),
        wordGold = _tp(kSplashWordBase, em, const Color(0xFFFFD45C), null),
        subtitle = _tp(HomeStrings.logo, em * .30, NabilColors.sectionSub, null, spacing: em * .01);

  final TextPainter word;
  final TextPainter wordGold;
  final TextPainter subtitle;

  static TextPainter _tp(String s, double size, Color color, List<Shadow>? shadows, {double spacing = 0}) {
    return TextPainter(
      text: TextSpan(
        text: s,
        style: NabilTypography.sectionTitle.copyWith(fontSize: size, height: 1.45, color: color, shadows: shadows, letterSpacing: spacing),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
  }

  void dispose() {
    word.dispose();
    wordGold.dispose();
    subtitle.dispose();
  }
}
