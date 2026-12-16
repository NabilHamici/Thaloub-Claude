import 'dart:math' as math;
import 'dart:ui';

/// Small helpers shared by the Thaloub actor port (same meaning as the
/// studio source in assets/thaloub-source/src/rig.js).
const double kRad = math.pi / 180;

double clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

double clampTo(double v, double a, double b) => v < a ? a : (v > b ? b : v);

double smooth(double a, double b, double x) {
  final double t = clamp01((x - a) / (b - a));
  return t * t * (3 - 2 * t);
}

double lerp(double a, double b, double t) => a + (b - a) * t;

Offset rot(double x, double y, double cx, double cy, double deg) {
  final double c = math.cos(deg * kRad);
  final double s = math.sin(deg * kRad);
  final double dx = x - cx;
  final double dy = y - cy;
  return Offset(cx + dx * c - dy * s, cy + dx * s + dy * c);
}

/// Arm angle convention: 0 = hanging, 90 = straight out, 180 = up.
/// [sg] = +1 for the L arm (screen right in front view), -1 for R.
double toScreen(int sg, double a) => sg > 0 ? 90 - a : 90 + a;

/// Seeded PRNG identical to the studio `mulberry32`, so performances
/// replay the same way every time.
class Mulberry {
  Mulberry(int seed) : _a = seed;
  int _a;

  double call() {
    _a = (_a + 0x6D2B79F5) & 0xFFFFFFFF;
    int t = _imul(_a ^ (_a >>> 15), 1 | _a);
    t = ((t + _imul(t ^ (t >>> 7), 61 | t)) & 0xFFFFFFFF) ^ t;
    return ((t ^ (t >>> 14)) & 0xFFFFFFFF) / 4294967296;
  }

  static int _imul(int a, int b) {
    a &= 0xFFFFFFFF;
    b &= 0xFFFFFFFF;
    final int ah = (a >>> 16) & 0xFFFF;
    final int al = a & 0xFFFF;
    final int bh = (b >>> 16) & 0xFFFF;
    final int bl = b & 0xFFFF;
    return ((al * bl) + ((((ah * bl) + (al * bh)) << 16) & 0xFFFFFFFF)) &
        0xFFFFFFFF;
  }
}
