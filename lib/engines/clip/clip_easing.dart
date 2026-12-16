import 'dart:math' as math;

/// HTML clip easing helpers (`E`, `seg`, `spring`, `bump`, `clamp`).
double clipClamp(double v, [double lo = 0, double hi = 1]) =>
    v < lo ? lo : (v > hi ? hi : v);

abstract final class ClipE {
  static double lin(double k) => k;
  static double easeIn(double k) => k * k * k;
  static double easeOut(double k) => 1 - math.pow(1 - k, 3).toDouble();
  static double io(double k) =>
      k < 0.5 ? 4 * k * k * k : 1 - math.pow(-2 * k + 2, 3) / 2;
  static double back(double k) {
    const double c = 2.70158;
    return 1 + c * math.pow(k - 1, 3) + 1.70158 * math.pow(k - 1, 2);
  }
}

double seg(
  double t,
  double a,
  double b, [
  double Function(double) ease = ClipE.lin,
]) {
  if (b <= a) {
    return t >= b ? 1 : 0;
  }
  return ease(clipClamp((t - a) / (b - a)));
}

/// HTML `spring(t,t0,f,d)` → `1 - exp(-d*u)*cos(f*u)`.
double spring(double t, double t0, [double f = 14, double d = 7]) {
  final double u = t - t0;
  if (u <= 0) {
    return 0;
  }
  return 1 - math.exp(-d * u) * math.cos(f * u);
}

/// HTML `bump(t,t0)` → `exp(-6u)*cos(u*16)`.
double bump(double t, double t0) {
  final double u = t - t0;
  if (u < 0) {
    return 0;
  }
  return math.exp(-6 * u) * math.cos(u * 16);
}

/// HTML letter "says" scale.
///
/// Hero letter (`renderClip`): `sc2 *= 1 + 0.12 * pulse`, `pulse = Σ bump(t, p)`.
/// Example-word letter: `1 + 0.18 * bump(t, 9.5)`.
/// One function, the HTML gain at the call site. Not a sine tween.
double htmlLetterPulseScale(double t, double t0, [double gain = 0.12]) =>
    1 + gain * bump(t, t0);

/// HTML scene-4 success wiggle, `t > 14.4`:
/// `sin(u*14) * 8 * exp(-3*u)` degrees. It decays. It is not looped.
double htmlSuccessLetterRotation(double u) {
  if (u <= 0) {
    return 0;
  }
  return math.sin(u * 14) * 8 * math.exp(-3 * u);
}

/// HTML cheer hop from the success beat until 1.2 s later (`t < 15.6`):
/// `abs(sin(u*7)) * 60`, then 0. It does not restart.
double htmlSuccessJump(double u) {
  if (u < 0 || u >= 1.2) {
    return 0;
  }
  return math.sin(u * 7).abs() * 60;
}

/// HTML success caption, `1 + 0.1 * bump(t, 14.4)`.
double htmlSuccessCaptionScale(double u) => 1 + 0.1 * bump(u, 0);

/// HTML `stg` colour-band wipe (the intro's horizontal slide).
///
/// `q` advances at `1/0.6` per second and is visible on `(0, 1.2)`.
/// Each band: `p = clamp((q - i*0.07) / 0.86)`, `X = span * (1 - 2*E.io(p))`,
/// `skewX(-10deg)`. The picture underneath changes at `q = 0.5`
/// (the HTML cut, while the bands cover the stage).
abstract final class HtmlStinger {
  static const double qPerSec = 1 / 0.6;
  static const double qEnd = 1.2;
  static const double swapQ = 0.5;
  static const double duration = qEnd / qPerSec;
  static const double skewDegrees = -10;

  static double bandX(double q, int index, double span) {
    final double p = clipClamp((q - index * 0.07) / 0.86);
    return span * (1 - 2 * ClipE.io(p));
  }

  static double skewTan() => math.tan(skewDegrees * math.pi / 180);
}
