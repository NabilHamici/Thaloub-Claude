import 'dart:math' as math;

import 'seen_math.dart';

/// HTML `fox(t, L)` motion driver — timing and placement only.
///
/// Does **not** define character art. The production Thaloub SVG rig consumes
/// these cues via [SeenThaloobMap].
class SeenAnimDriver {
  SeenAnimDriver({
    this.x = 0,
    this.y = 620,
    this.gy = 620,
    this.f = 1.35,
    this.by = 0,
    this.rot = 0,
    this.sx = 1,
    this.sy = 1,
    this.aL = 6,
    this.aR = 6,
    this.lL = 0,
    this.lR = 0,
    this.hr = 0,
    this.mo = 0.15,
    this.eye = 1,
    this.px = 0,
    this.tail = 0,
    this.vis = true,
    this.dir = 1,
  });

  double x, y, gy, f, by, rot, sx, sy;
  double aL, aR, lL, lR, hr, mo, eye, px, tail;
  bool vis;
  double dir;

  void runGait(double ph) {
    lL = 38 * math.sin(ph);
    lR = -lL;
    aL = 28 - 32 * math.sin(ph);
    aR = 28 + 32 * math.sin(ph);
    by = -math.sin(ph).abs() * 12;
    rot = 7 * dir;
    mo = 0.55;
  }

  /// Exact HTML `fox(t, L)` segment boundaries and mixes.
  static SeenAnimDriver at(double t, SeenLetterPose letter) {
    final SeenAnimDriver p = SeenAnimDriver(
      tail: 8 * math.sin(t * 3),
    );
    if (t < 1.6) {
      p.vis = false;
      return p;
    }
    if (t < 3.1) {
      final double k = SeenMath.seg(t, 1.6, 3.1, SeenMath.easeOutCubic);
      p.x = SeenMath.mix(-140, 880, k);
      p.runGait(t * 17);
      return p;
    }
    if (t < 3.7) {
      final double k = SeenMath.seg(t, 3.1, 3.7, SeenMath.easeOutCubic);
      p.x = SeenMath.mix(880, 950, k);
      p.rot = -16 * (1 - k);
      p.lL = -22;
      p.lR = 26;
      p.aL = 75;
      p.aR = 75;
      p.eye = 1.3;
      p.mo = 1;
      p.sy = 1 - 0.06 * math.sin(k * 3.1);
      return p;
    }
    if (t < 5) {
      p.x = 950;
      p.aL = 140 + 28 * math.sin(t * 10);
      p.hr = 5;
      p.mo = 0.5 + 0.4 * math.sin(t * 9);
      p.by = -math.sin(t * 3).abs() * 5;
      p.sy = 1 + 0.05 * math.sin(t * 12) * math.exp(-(t - 3.7) * 2);
      return p;
    }
    if (t < 7.4) {
      p.x = 950;
      p.aL = 138;
      p.hr = -11;
      p.px = -4;
      p.mo = 0.1;
      p.eye = 1.1;
      double bounce = 0;
      for (final double q in SeenMath.pulses) {
        bounce += math.max(0.0, SeenMath.bump(t, q) * 7);
      }
      p.by = -bounce;
      return p;
    }
    if (t < 8.3) {
      final double k = SeenMath.seg(t, 7.4, 8.3, SeenMath.easeInOutCubic);
      p.x = SeenMath.mix(950, 620, k);
      p.dir = -1;
      p.runGait(t * 12);
      p.rot = -7;
      return p;
    }
    if (t < 9.5) {
      final double u = t - 8.5;
      p.x = 620;
      if (u >= 0) {
        p.by = -math.max(0.0, math.sin(u * 9)) * 34 * math.exp(-u * 2.5);
        p.eye = 1.35;
        p.mo = 1;
        p.aL = 105;
        p.aR = 105;
        p.sy = 1 + 0.05 * math.sin(u * 9);
      }
      return p;
    }
    if (t < 10.2) {
      p.x = 620;
      p.aR = 158;
      p.aL = 8;
      p.hr = -7;
      p.mo = 0.4 + 0.4 * math.sin(t * 9);
      p.px = 4;
      return p;
    }
    if (t < 11.8) {
      p.x = 620;
      final double u = t - 10.2;
      final double ph = u * 11;
      p.by = -math.sin(ph).abs() * 18;
      p.rot = 9 * math.sin(ph);
      p.aL = 95 + 60 * math.sin(ph);
      p.aR = 95 - 60 * math.sin(ph);
      p.lL = 20 * math.sin(ph);
      p.lR = -p.lL;
      p.mo = 1;
      p.eye = 0.5;
      if (t > 11) {
        final double flip = SeenMath.seg(t, 11, 11.7);
        p.sx = math.cos(flip * math.pi * 2);
        p.by = -math.sin(flip * math.pi) * 36;
      }
      return p;
    }

    final (double tx, double ty) = letter.tooth;
    if (t < 12.0) {
      p.x = 620;
      final double k = SeenMath.seg(t, 11.8, 12.0, SeenMath.easeOutCubic);
      p.sy = 1 - 0.2 * k;
      p.sx = 1 + 0.12 * k;
      p.aL = -10;
      p.aR = -10;
      return p;
    }
    if (t < 12.75) {
      final double k = SeenMath.seg(t, 12, 12.75);
      final double e = SeenMath.easeInOutCubic(k);
      p.x = SeenMath.mix(620, tx, e);
      p.y = SeenMath.mix(620, ty, e) - math.sin(k * math.pi) * 190;
      p.gy = SeenMath.mix(620, ty, k);
      p.f = SeenMath.mix(1.35, 1.1, k);
      p.rot = 360 * e * -1;
      p.aL = 150;
      p.aR = 150;
      p.lL = -50;
      p.lR = 50;
      p.mo = 1;
      p.sx = 1;
      return p;
    }

    p.x = tx;
    p.y = ty;
    p.gy = ty;
    p.f = 1.1;
    final double u = t - 12.75;
    p.sy = 1 - 0.14 * math.exp(-u * 7) * math.cos(u * 18);
    p.sx = 1 + 0.1 * math.exp(-u * 7) * math.cos(u * 18);
    if (t < 14.4) {
      p.aL = 135;
      p.hr = -9;
      p.mo = 0.1;
      p.px = -4;
    } else {
      final double v = t - 14.4;
      p.aL = 150 + 10 * math.sin(v * 12);
      p.aR = 150 + 10 * math.sin(v * 12);
      p.mo = 1;
      p.eye = 0.5;
      p.by = -math.sin(v * 8).abs() * 26 * math.exp(-v * 0.6);
      p.rot = 8 * math.sin(v * 10);
    }
    return p;
  }
}
