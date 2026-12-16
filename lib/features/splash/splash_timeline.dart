import 'dart:math' as math;

/// Beats of the opening (seconds from the first frame).
///
///  icon   0.00–0.40  the native launch tile breathes and blinks
///  push   0.40–0.95  the camera dives through the tile into Thaloub's night
///  rise   0.62–1.12  the launch pad lights; Thaloub rises out of it, waving
///  comet  1.32–1.80  a golden comet leaves his paw and arcs to the word
///  write  1.80–2.38  it writes «الفتحة» right to left like a pen of light
///  land   2.38–2.82  it loops up and lands on فَ as the fatha (focal beat)
///  glow   2.82–3.30  the word blooms; «أُسْرَتُنا» appears
///  reveal 3.30–3.95  the fatha's light ring opens into Home
abstract final class SplashBeats {
  static const double blinkAt = 0.20;
  static const double pushStart = 0.40;
  static const double pushEnd = 0.95;
  static const double padOn = 0.55;
  static const double riseStart = 0.62;
  static const double riseEnd = 1.12;
  static const double cometLaunch = 1.32;
  static const double arcEnd = 1.80;
  static const double writeEnd = 2.38;
  static const double land = 2.82;
  static const double glowEnd = 3.30;
  static const double revealStart = 3.30;
  static const double revealEnd = 3.95;
  static const double total = revealEnd;

  /// Tap to skip: a quick dissolve into Home.
  static const double skipFade = 0.40;

  /// Reduced motion: still tile → still composed title → Home.
  static const double reducedTileHold = 0.35;
  static const double reducedCross = 0.28;
  static const double reducedHold = 0.70;
  static const double reducedTotal = reducedTileHold + reducedCross + reducedHold + reducedCross;
}

double clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

/// 0 → 1 as [t] goes from [a] to [b].
double span(double t, double a, double b) => clamp01((t - a) / (b - a));

double smooth(double x) {
  final double v = clamp01(x);
  return v * v * (3 - 2 * v);
}

double easeOutCubic(double x) {
  final double v = 1 - clamp01(x);
  return 1 - v * v * v;
}

double easeInCubic(double x) {
  final double v = clamp01(x);
  return v * v * v;
}

double easeInOutCubic(double x) {
  final double v = clamp01(x);
  return v < .5 ? 4 * v * v * v : 1 - math.pow(-2 * v + 2, 3) / 2;
}

double easeInOutSine(double x) => -(math.cos(math.pi * clamp01(x)) - 1) / 2;

/// Overshooting ease (back-out) for pops.
double easeOutBack(double x, [double s = 1.70158]) {
  final double v = clamp01(x) - 1;
  return v * v * ((s + 1) * v + s) + 1;
}

/// Damped spring 0 → 1 (settles by ~1).
double springOut(double x, {double freq = 3.2, double damp = 5.5}) {
  if (x <= 0) {
    return 0;
  }
  return 1 - math.exp(-damp * x) * math.cos(freq * 2 * math.pi * x);
}

/// Stable per-index random in [0, 1).
double hash01(int i, [int salt = 0]) {
  int h = (i * 374761393 + salt * 668265263) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  h = h ^ (h >> 16);
  return (h & 0xffffff) / 0x1000000;
}
