import 'dart:math' as math;

/// Easing / timeline helpers ported from the Letter س HTML preview.
abstract final class SeenMath {
  static const double end = 15.5;

  /// Pulse times for letter bounce + sound rings (HTML `PUL`).
  static const List<double> pulses = <double>[1.3, 5.4, 6.2, 7.0];

  static double clamp01(double x) => x.clamp(0.0, 1.0);

  static double clamp(double x, double a, double b) =>
      math.max(a, math.min(b, x));

  static double easeOutCubic(double k) => 1 - math.pow(1 - k, 3).toDouble();

  static double easeInCubic(double k) => k * k * k;

  static double easeInOutCubic(double k) =>
      k < 0.5 ? 4 * k * k * k : 1 - math.pow(-2 * k + 2, 3).toDouble() / 2;

  /// HTML `E.b` — back-ish ease for the title drop.
  static double easeBack(double k) =>
      1 + 2.7 * math.pow(k - 1, 3).toDouble() + 1.7 * math.pow(k - 1, 2).toDouble();

  static double seg(
    double t,
    double a,
    double b, [
    double Function(double)? ease,
  ]) {
    final double k = clamp01((t - a) / (b - a));
    return ease != null ? ease(k) : k;
  }

  static double mix(double a, double b, double k) => a + (b - a) * k;

  /// HTML `sp` — spring from rest.
  static double spring(double t, double t0) {
    final double u = t - t0;
    if (u <= 0) {
      return 0;
    }
    return 1 - math.exp(-7 * u) * math.cos(14 * u);
  }

  /// HTML `bp` — damped bounce.
  static double bump(double t, double t0) {
    final double u = t - t0;
    if (u < 0) {
      return 0;
    }
    return math.exp(-6 * u) * math.cos(16 * u);
  }
}

/// Letter س placement at time [t] (HTML `LT`).
class SeenLetterPose {
  const SeenLetterPose({required this.x, required this.y, required this.s});

  final double x;
  final double y;
  final double s;

  static SeenLetterPose at(double t) {
    final double a = SeenMath.seg(t, 7.4, 8.3, SeenMath.easeInOutCubic);
    final double b = SeenMath.seg(t, 10.8, 11.6, SeenMath.easeInOutCubic);
    final double x = SeenMath.mix(SeenMath.mix(420, 300, a), 560, b);
    final double y = SeenMath.mix(SeenMath.mix(380, 400, a), 500, b);
    final double s = SeenMath.mix(SeenMath.mix(1.5, 1, a), 1.7, b);
    return SeenLetterPose(x: x, y: y, s: s);
  }

  /// Tooth tip the fox lands on (HTML `tooth`).
  (double, double) get tooth => (x + (140 - 17) * s, y + (-46 - 40) * s);
}
