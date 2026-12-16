import 'dart:math' as math;

import 'seen_anim_driver.dart';
import 'seen_math.dart';

/// Production Thaloub cue derived from the HTML motion driver.
class SeenThaloobCue {
  const SeenThaloobCue({
    required this.pose,
    required this.facing,
    required this.x,
    required this.y,
    required this.jy,
    required this.u,
    required this.asx,
    required this.asy,
    required this.worldRotDeg,
    required this.visible,
    required this.vyUp,
    this.lookX = 0,
  });

  final String pose;
  final double facing;
  final double x;
  final double y;
  final double jy;
  final double u;
  final double asx;
  final double asy;
  final double worldRotDeg;
  final bool visible;
  final bool vyUp;

  /// Eye look bias (−1…1) mapped from HTML `px`.
  final double lookX;
}

/// Maps Claude Letter س fox motion onto the shared SVG Thaloub rig.
///
/// Character appearance comes from [ThaloobFlameComponent] / Fox_parts.
/// Timing and placement come from [SeenAnimDriver].
abstract final class SeenThaloobMap {
  /// HTML F≈1.35 → production world scale (clip uses ~1.85; Seen stage is denser).
  static const double groundU = 1.55;

  static SeenThaloobCue at(double t, {required double originX}) {
    final SeenLetterPose letter = SeenLetterPose.at(t);
    final SeenAnimDriver d = SeenAnimDriver.at(t, letter);
    if (!d.vis) {
      return SeenThaloobCue(
        pose: 'idle',
        facing: 1,
        x: originX + d.x,
        y: d.gy,
        jy: 0,
        u: groundU,
        asx: 1,
        asy: 1,
        worldRotDeg: 0,
        visible: false,
        vyUp: false,
      );
    }

    final String pose = _poseFor(t, d);
    final double facing = d.dir >= 0 ? 1.0 : -1.0;
    // Airborne height: HTML `y` rises (decreases) above ground `gy`.
    final double jy = math.max(0.0, d.gy - d.y) + math.max(0.0, -d.by);
    final double u = groundU * (d.f / 1.35);
    // Flip / squash from HTML sx/sy — preserve sign of sx via facing*asx.
    final double asx = d.sx.abs().clamp(0.05, 1.8);
    final double asy = d.sy.clamp(0.5, 1.4);
    double face = facing;
    if (d.sx < 0) {
      face = -face;
    }

    return SeenThaloobCue(
      pose: pose,
      facing: face,
      x: originX + d.x,
      y: d.gy,
      jy: jy,
      u: u,
      asx: asx,
      asy: asy,
      worldRotDeg: d.rot,
      visible: true,
      vyUp: d.y < d.gy - 2,
      lookX: (d.px / 4).clamp(-1.0, 1.0),
    );
  }

  static String _poseFor(double t, SeenAnimDriver d) {
    if (t < 3.1) {
      return 'run';
    }
    if (t < 3.7) {
      return 'stumble'; // skid / stop
    }
    if (t < 5) {
      return 'wave';
    }
    if (t < 7.4) {
      return 'hmm'; // listen / look at letter
    }
    if (t < 8.3) {
      return 'run';
    }
    if (t < 9.5) {
      return 'jumpUp'; // hop at the splash
    }
    if (t < 10.2) {
      return 'point'; // watch the fish / word
    }
    if (t < 11.8) {
      return 'cheer'; // celebrate / dance
    }
    if (t < 12.0) {
      return 'idle'; // squash prep
    }
    if (t < 12.75) {
      return 'leap'; // leap onto the tooth
    }
    if (t < 14.4) {
      return 'hmm'; // settle on the letter
    }
    return 'cheer';
  }
}
