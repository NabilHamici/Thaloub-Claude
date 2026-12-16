import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Port of Claude's `thaloob_rig_core.js` — SVG-unit hierarchical puppet math.
/// Artwork unchanged; pivots match the HTML reference.

const double kThaloobU = 2.35;
const double kHandLen = 12;
const double _rad = math.pi / 180;
const double _deg = 180 / math.pi;

double _norm(double a) => ((a + 180) % 360 + 360) % 360 - 180;

double _ang(Offset p, Offset q) => math.atan2(q.dy - p.dy, q.dx - p.dx) * _deg;

double _dist(Offset p, Offset q) => (q - p).distance;

/// Arm angle: 0 = hanging, 90 = horizontal outward, 180 = up (screen y-down).
double outArm(int sg, double a) => sg > 0 ? 90 - a : 90 + a;

/// Side view facing right: forward = +x.
double fwArm(double a) => 90 - a;

class ArmChain {
  ArmChain({required this.s, required this.e, required this.w})
    : rU = _ang(s, e),
      rL = _ang(e, w),
      l1 = _dist(s, e),
      l2 = _dist(e, w);

  final Offset s, e, w;
  final double rU, rL, l1, l2;
}

class LegChain {
  const LegChain({required this.h, required this.k, required this.a});
  final Offset h, k, a;
}

class ViewPivots {
  ViewPivots({
    required this.fx,
    required this.fy,
    required this.neck,
    required this.earL,
    required this.earR,
    required this.tail,
    required this.eyesY,
    required this.mouthY,
    required this.armL,
    required this.armR,
    required this.legL,
    required this.legR,
  });

  final double fx, fy;
  final Offset neck, earL, earR, tail;
  final double eyesY, mouthY;
  final ArmChain armL, armR;
  final LegChain legL, legR;
}

final ViewPivots kFrontPivots = ViewPivots(
  fx: 94,
  fy: 150,
  neck: const Offset(94.5, 48),
  earL: const Offset(103, 15.5),
  earR: const Offset(79, 24),
  tail: const Offset(76, 102),
  eyesY: 22,
  mouthY: 34,
  armL: ArmChain(
    s: const Offset(111, 48),
    e: const Offset(121, 66),
    w: const Offset(130, 81),
  ),
  armR: ArmChain(
    s: const Offset(75, 48.5),
    e: const Offset(65.5, 66),
    w: const Offset(55, 82),
  ),
  legL: const LegChain(
    h: Offset(99, 104),
    k: Offset(99, 125),
    a: Offset(99.5, 146),
  ),
  legR: const LegChain(
    h: Offset(89, 104),
    k: Offset(89, 125),
    a: Offset(89, 146),
  ),
);

final ViewPivots kSidePivots = ViewPivots(
  fx: 108,
  fy: 150,
  neck: const Offset(105, 50),
  earL: const Offset(111, 15.5),
  earR: const Offset(92, 24),
  tail: const Offset(84, 103),
  eyesY: 22,
  mouthY: 38,
  armL: ArmChain(
    s: const Offset(116, 50.5),
    e: const Offset(123, 68.5),
    w: const Offset(131, 88),
  ),
  armR: ArmChain(
    s: const Offset(85, 51.5),
    e: const Offset(76, 68),
    w: const Offset(67, 86),
  ),
  legL: const LegChain(
    h: Offset(106, 105),
    k: Offset(106, 127),
    a: Offset(106, 148),
  ),
  legR: const LegChain(
    h: Offset(98, 105),
    k: Offset(98.5, 127),
    a: Offset(98.5, 148),
  ),
);

ViewPivots pivotsFor(String view) =>
    view == 'side' ? kSidePivots : kFrontPivots;

class ArmAngles {
  ArmAngles({required this.u, required this.l, this.h = 0});
  double u, l, h;
  ArmAngles copy() => ArmAngles(u: u, l: l, h: h);
}

class LegAngles {
  LegAngles({this.h = 0, this.k = 0, this.a = 0});
  double h, k, a;
  LegAngles copy() => LegAngles(h: h, k: k, a: a);
}

/// Joint set (Claude `base()` / `J`).
class ThaloobJoints {
  ThaloobJoints();

  double by = 0, brot = 0, sx = 1, sy = 1;
  double hr = 0, hx = 0, hy = 0, el = 0, er = 0, tr = 0;
  double blink = 0, mouth = 0, lx = 0, ly = 0, brush = 0, flick = 0;
  late ArmAngles aL = ArmAngles(u: outArm(1, 7), l: outArm(1, 3));
  late ArmAngles aR = ArmAngles(u: outArm(-1, 7), l: outArm(-1, 3));
  LegAngles lgL = LegAngles();
  LegAngles lgR = LegAngles();

  ThaloobJoints copy() {
    final ThaloobJoints o = ThaloobJoints()
      ..by = by
      ..brot = brot
      ..sx = sx
      ..sy = sy
      ..hr = hr
      ..hx = hx
      ..hy = hy
      ..el = el
      ..er = er
      ..tr = tr
      ..blink = blink
      ..mouth = mouth
      ..lx = lx
      ..ly = ly
      ..brush = brush
      ..flick = flick
      ..aL = aL.copy()
      ..aR = aR.copy()
      ..lgL = lgL.copy()
      ..lgR = lgR.copy();
    return o;
  }

  void reset() {
    final ThaloobJoints b = ThaloobJoints();
    blendFrom(b, 1);
  }

  void blendFrom(ThaloobJoints t, double k) {
    by += (t.by - by) * k;
    brot += (t.brot - brot) * k;
    sx += (t.sx - sx) * k;
    sy += (t.sy - sy) * k;
    hr += (t.hr - hr) * k;
    hx += (t.hx - hx) * k;
    hy += (t.hy - hy) * k;
    el += (t.el - el) * k;
    er += (t.er - er) * k;
    tr += (t.tr - tr) * k;
    blink += (t.blink - blink) * k;
    mouth += (t.mouth - mouth) * k;
    lx += (t.lx - lx) * k;
    ly += (t.ly - ly) * k;
    brush += (t.brush - brush) * k;
    flick += (t.flick - flick) * k;
    aL.u += (t.aL.u - aL.u) * k;
    aL.l += (t.aL.l - aL.l) * k;
    aL.h += (t.aL.h - aL.h) * k;
    aR.u += (t.aR.u - aR.u) * k;
    aR.l += (t.aR.l - aR.l) * k;
    aR.h += (t.aR.h - aR.h) * k;
    lgL.h += (t.lgL.h - lgL.h) * k;
    lgL.k += (t.lgL.k - lgL.k) * k;
    lgL.a += (t.lgL.a - lgL.a) * k;
    lgR.h += (t.lgR.h - lgR.h) * k;
    lgR.k += (t.lgR.k - lgR.k) * k;
    lgR.a += (t.lgR.a - lgR.a) * k;
  }
}

ArmAngles armPose(int sg, double a, double b, [double h = 0]) =>
    ArmAngles(u: outArm(sg, a), l: outArm(sg, b), h: h);

class IkTarget {
  IkTarget({required this.arm, required this.x, required this.y, this.w = 0});
  String arm; // 'L' | 'R'
  double x, y, w;
}

/// Scene state (Claude `S0` / `S`).
class ThaloobScene {
  double x = 0;
  double y = 0;
  double jy = 0;
  double asx = 1;
  double asy = 1;
  double facing = 1;
  double tuck = 0;
  double k = 0;
  double flick = 0;
  double look = 0;
  double t = 0;
  double tScale = 1;

  /// World scale when [heroFit] is false (HTML `S.U`; clip ~2, run 1.5).
  double u = kThaloobU;

  /// Leap pose: true while ascending (HTML `S.vyUp`).
  bool vyUp = false;

  /// Whole-body rotation in degrees about the feet (Letter س leap spin).
  /// Letter ر / runner leave this at 0.
  double worldRotDeg = 0;

  /// When false, Flame host skips painting (Letter س entrance delay).
  bool visible = true;

  String view = 'front';
  String pose = 'idle';
  bool busy = false;
  IkTarget? ik;

  /// When true, [x]/[y] are ignored and the puppet is fitted into [fitSize].
  bool heroFit = true;
  Size fitSize = const Size(230, 300);

  /// When set with [heroFit], [fitSize] maps this art rect (not the raw
  /// viewBox) so feet/head anchors stay exact under layout.
  Rect? fitBounds;

  /// Feet / head in art units used with [fitBounds].
  Offset fitFeet = const Offset(94, 150);

  /// Home keeps the face toward the child. Eyes still follow the pointer.
  bool lockFront = false;
}

const Map<String, String> kPoseView = <String, String>{
  'idle': 'front',
  'wave': 'front',
  'talk': 'front',
  'hmm': 'front',
  'point': 'front',
  'paint': 'front',
  'giggle': 'front',
  'cheer': 'front',
  'jumpUp': 'front',
  'run': 'side',
  'stumble': 'side',
  'leap': 'side',
  // New poses for the intro redesign
  'curious': 'front',
  'listening': 'front',
  'talking': 'front',
  'proud': 'front',
  'surprised': 'front',
  'excited': 'front',
  'celebrate': 'front',
  'hello': 'front',
  'nod': 'front',
  'hopUp': 'front',
  'hopLand': 'front',
  'skipRun': 'side',
};

void applyPose(String name, double t, ThaloobJoints j, ThaloobScene s) {
  switch (name) {
    case 'idle':
      final double b = math.sin(t * 2.4);
      j.sy = 1 + 0.012 * b;
      j.sx = 1 - 0.006 * b;
      j.tr = 6 * math.sin(t * 1.7);
      j.hr = 1.5 * math.sin(t * 1.1);
      final double erPulse =
          math.pow(math.max(0, math.sin(t * 0.8)), 24) * 10.0;
      final double elPulse =
          math.pow(math.max(0, math.sin(t * 0.8 + 2)), 24) * 8.0;
      j.er = erPulse.toDouble();
      j.el = -elPulse.toDouble();
      j.aL.u = outArm(1, 7 + 2 * b);
      j.aR.u = outArm(-1, 7 + 2 * math.sin(t * 2.4 + 1));
    case 'wave':
      j.aL = armPose(1, 128, 160 + 22 * math.sin(t * 9), 12 * math.sin(t * 9));
      j.hr = 5;
      j.brot = 2 * math.sin(t * 3);
      j.mouth = 0.5;
      j.tr = 14 * math.sin(t * 5);
      j.by = -math.sin(t * 3).abs() * 0.8;
      j.lx = 1;
    case 'talk':
      j.mouth = 0.15 + 0.85 * (math.sin(t * 8.5) * math.cos(t * 2.1)).abs();
      j.hy = -0.5 * math.sin(t * 4.2).abs();
      j.hr = 2 * math.sin(t * 2.6);
      j.aL = armPose(
        1,
        24 + 10 * math.sin(t * 3),
        52 + 14 * math.sin(t * 3 + 1),
      );
      j.aR = armPose(
        -1,
        16 + 6 * math.sin(t * 2.2),
        40 + 8 * math.sin(t * 2.2),
      );
      j.tr = 8 * math.sin(t * 2);
    case 'hmm':
      j.hr = -9;
      j.hx = -0.8;
      j.ly = -1;
      j.lx = -1;
      j.aL = armPose(1, 38, 150 + 4 * math.sin(t * 2), 10);
      j.mouth = 0.1;
      j.tr = 3 * math.sin(t * 1.2);
      j.brot = -2;
    case 'point':
      j.aL = armPose(1, 88, 92);
      j.hr = -6;
      j.lx = 1;
      j.brot = 3;
      j.mouth = 0.35;
      j.tr = 6 * math.sin(t * 3);
      j.aL.u = outArm(1, 86 + 2 * math.sin(t * 4));
    case 'paint':
      j.aL = armPose(
        1,
        66,
        112 + 16 * math.sin(t * 5),
        14 * math.sin(t * 5 + 1),
      );
      j.brush = 1;
      j.brot = 3 * math.sin(t * 2.5);
      j.hr = 5 + 2 * math.sin(t * 2.5);
      j.mouth = 0.3;
      j.lx = 1;
      j.ly = -0.5;
      j.tr = 10 * math.sin(t * 2.5);
    case 'giggle':
      j.by = -math.sin(t * 14).abs() * 1.6;
      j.brot = 4 * math.sin(t * 28);
      j.blink = 0.85;
      j.mouth = 1;
      j.aL = armPose(1, 30, 128);
      j.aR = armPose(-1, 30, 128);
      j.tr = 20 * math.sin(t * 14);
    case 'cheer':
      j.aL = armPose(1, 150, 166 + 10 * math.sin(t * 10));
      j.aR = armPose(-1, 150, 166 + 10 * math.sin(t * 10 + 1.5));
      j.mouth = 1;
      j.blink = 0.7;
      j.tr = 20 * math.sin(t * 9);
    case 'jumpUp':
      j.aL = armPose(1, 142, 162);
      j.aR = armPose(-1, 142, 162);
      j.mouth = 0.9;
      j.blink = 0.5;
      j.tr = -12;
    case 'run':
      final double p = t * 10;
      final double a = math.sin(p);
      final double b = -a;
      void leg(String key, double s) {
        final double h = -40 * s;
        final bool useP = (s >= 0) == (key == 'lgL');
        final double kn =
            8 + 44 * math.max(0.0, math.cos(useP ? p : p + math.pi));
        final LegAngles g = key == 'lgL' ? j.lgL : j.lgR;
        g.h = h;
        g.k = kn;
        g.a = -(h + kn) * 0.6;
      }
      leg('lgL', a);
      leg('lgR', b);
      j.aL = ArmAngles(u: fwArm(-42 * a), l: fwArm(-42 * a) - 55);
      j.aR = ArmAngles(u: fwArm(42 * a), l: fwArm(42 * a) - 55);
      j.by = -math.sin(p).abs() * 2.2;
      j.brot = 7;
      j.hr = -3;
      j.tr = 10 + 6 * math.sin(p);
      j.mouth = 0.5;
      j.lx = 1;
    case 'leap':
      // HTML POSE.leap — side-view airborne (runner jump).
      j.aL = ArmAngles(u: fwArm(125), l: fwArm(150));
      j.aR = ArmAngles(u: fwArm(95), l: fwArm(125));
      j.lgL = LegAngles(h: -52, k: 46, a: -14);
      j.lgR = LegAngles(h: 28, k: 74, a: -30);
      j.brot = s.vyUp ? -3 : 9;
      j.hr = -4;
      j.mouth = 0.9;
      j.blink = 0.3;
      j.tr = -14;
      j.lx = 1;
    case 'stumble':
      final double k = s.k;
      final double lean =
          28 *
          math.sin(math.min(1, k * 1.6) * math.pi / 2) *
          (1 - math.max(0, (k - 0.6) / 0.4));
      j.brot = lean;
      j.hr = k > 0 ? -8 : 0;
      j.mouth = 0.7;
      j.blink = 0;
      j.aL = ArmAngles(
        u: fwArm(70 + 60 * math.sin(t * 18)),
        l: fwArm(70 + 60 * math.sin(t * 18)) - 30,
      );
      j.aR = ArmAngles(
        u: fwArm(-20 - 50 * math.sin(t * 18)),
        l: fwArm(-20 - 50 * math.sin(t * 18)) - 30,
      );
      j.lgL = LegAngles(h: -34, k: 10);
      j.lgR = LegAngles(h: 24 * (1 - k), k: 30);
      j.tr = 24 + 14 * math.sin(t * 18);
    // ---- New intro poses ported from acts.js ----
    case 'curious':
      // Head tilt, wide eyes, one ear up, weight forward
      j.hr = 13;
      j.hx = 1.5;
      j.hy = -0.5;
      j.brot = 7;
      j.el = -10;
      j.er = 5;
      j.blink = 0;
      j.lx = 0.7;
      j.ly = -0.2;
      j.mouth = 0.1;
      j.tr = 10 + 6 * math.sin(t * 1.5);
      j.aL = armPose(1, 30, 60, 15);
      j.aR = armPose(-1, 12, -42);
      j.by = 2;
    case 'listening':
      // Leans in, ear forward, attentive
      j.hr = 11;
      j.brot = 6;
      j.hy = -0.5;
      j.el = -10;
      j.er = 3;
      j.blink = 0;
      j.lx = 0.5;
      j.mouth = 0;
      j.tr = 12 + 4 * math.sin(t * 1.2);
      j.aL = armPose(1, 20, 50);
      j.aR = armPose(-1, 10, -38);
      // Subtle encouraging nods
      j.hy += math.max(0, math.sin(t * 2.5)) * 1.5;
    case 'talking':
      // Animated speech with gestures — ported from JS talking mood
      final double syl = (math.sin(t * 11.3) * math.sin(t * 4.1 + 1.2)).abs() +
          0.25 * math.sin(t * 7.7).abs();
      j.mouth = (syl * 0.72 - 0.22).clamp(0.0, 1.0);
      j.hy = -syl * 1.1;
      j.hr = 5 + math.sin(t * 2.6) * 4;
      j.brot = 3 + math.sin(t * 2.5) * 2;
      j.lx = 0.3;
      j.blink = 0;
      j.tr = 8 + math.sin(t * 2) * 6;
      // Gestural arms
      j.aL = armPose(
        1,
        24 + 10 * math.sin(t * 3),
        52 + 14 * math.sin(t * 3 + 1),
      );
      j.aR = armPose(
        -1,
        16 + 6 * math.sin(t * 2.2),
        40 + 8 * math.sin(t * 2.2),
      );
    case 'proud':
      // Chest out, chin up, satisfied
      j.sy = 1.035;
      j.brot = -3;
      j.hr = -6;
      j.hy = -1;
      j.blink = 0.38;
      j.mouth = 0.35;
      j.lx = 0;
      j.tr = 24 + 6 * math.sin(t * 1.4);
      j.aL = armPose(1, 40, 80, 35);
      j.aR = armPose(-1, 40, 80, 35);
      // Occasional wink
      final double wink = math.pow(math.max(0, math.sin(t * 0.4 + 1)), 24) * 1.0;
      j.blink = math.max(j.blink, wink);
    case 'surprised':
      // Wide eyes, ears up, startled
      j.blink = 0;
      j.el = -8;
      j.er = -8;
      j.hy = -2;
      j.hr = -5;
      j.mouth = 0.5;
      j.brot = -6;
      j.tr = 38;
      j.aL = armPose(1, 105, 148);
      j.aR = armPose(-1, 105, 148);
    case 'excited':
      // Happy, bouncy, big eyes
      j.blink = 0.3;
      j.mouth = 0.9;
      j.hr = -5 + math.sin(t * 4) * 3;
      j.by = -2;
      j.sy = 1.03;
      j.el = -4;
      j.er = -4;
      j.lx = 0;
      j.ly = -0.3;
      j.tr = 32 + math.sin(t * 5) * 8;
      j.aL = armPose(1, 132, 172);
      j.aR = armPose(-1, 132, 172);
    case 'celebrate':
      // Victory: arms up, bouncing, joy — ported from JS celebrate
      j.aL = armPose(1, 140, 165 + 10 * math.sin(t * 13));
      j.aR = armPose(-1, 60, 120 + 10 * math.sin(t * 13 + 1));
      j.mouth = 1;
      j.blink = 0.7;
      j.hr = -10 + math.sin(t * 6.5) * 4;
      j.brot = -5;
      j.by = -(math.sin(t * 6.5).abs()) * 2;
      j.tr = 25 + math.sin(t * 11) * 11;
    case 'hello':
      // Big wave with shoulder-to-paw motion — ported from JS hello
      j.sy = 1.05;
      j.hr = -9;
      j.brot = -4;
      j.blink = 0;
      j.mouth = 0.8;
      j.lx = 0;
      j.el = -4;
      j.er = -4;
      j.tr = 18 + math.sin(t * 10) * 9;
      j.aL = armPose(1, 118, 168 + 24 * math.sin(t * 12), 28 * math.sin(t * 12 - 1.1));
      j.aR = armPose(-1, 38, 12);
      j.by = -1;
    case 'nod':
      // Affirmative nod — quick pitch down then up
      final double phase = (t * 8).clamp(0.0, math.pi);
      j.hy = math.sin(phase) * 4;
      j.hr = math.sin(phase - 0.3) * 3;
      j.mouth = 0.3;
      j.blink = 0;
      j.lx = 0;
      j.tr = 6 * math.sin(t * 3);
    case 'hopUp':
      // Preparing to jump / in-air happy hop
      j.aL = armPose(1, 142, 162);
      j.aR = armPose(-1, 142, 162);
      j.mouth = 0.9;
      j.blink = 0.5;
      j.tr = -12;
      j.sy = 0.92;
      j.sx = 1.06;
    case 'hopLand':
      // Landing squash
      j.sy = 1.12;
      j.sx = 0.92;
      j.by = 8;
      j.hy = 3;
      j.blink = 0.5;
      j.mouth = 0.3;
      j.el = 20;
      j.er = 20;
      j.tr = -14;
      j.aL = armPose(1, -8, -35);
      j.aR = armPose(-1, -8, -35);
    case 'skipRun':
      // Joyful skip — ported from JS skip gait style
      final double p = t * 7;
      final double a = math.sin(p);
      j.by = -math.sin(p).abs() * 4;
      j.brot = 5 + a * 3;
      j.hr = -3 + a * 2;
      j.mouth = 0.6;
      j.lx = 1;
      j.tr = 14 + math.sin(p) * 10;
      j.aL = ArmAngles(u: fwArm(-30 * a), l: fwArm(-30 * a) - 45);
      j.aR = ArmAngles(u: fwArm(30 * a), l: fwArm(30 * a) - 45);
      void skipLeg(String key, double s) {
        final double h = -35 * s;
        final bool useP = (s >= 0) == (key == 'lgL');
        final double kn =
            10 + 50 * math.max(0.0, math.cos(useP ? p : p + math.pi));
        final LegAngles g = key == 'lgL' ? j.lgL : j.lgR;
        g.h = h;
        g.k = kn;
        g.a = -(h + kn) * 0.6;
      }
      skipLeg('lgL', a);
      skipLeg('lgR', -a);
    default:
      applyPose('idle', t, j, s);
  }
}

({double u, double l}) twoBoneIk(ArmChain a, int sg, Offset t) {
  final Offset s = a.s;
  final double dx = t.dx - s.dx;
  final double dy = t.dy - s.dy;
  final double d0 = math.max(1e-3, math.sqrt(dx * dx + dy * dy));
  final double d = math.min(
    a.l1 + a.l2 - 0.01,
    math.max((a.l1 - a.l2).abs() + 0.01, d0),
  );
  final double a0 = math.atan2(dy, dx);
  final double A = math.acos(
    ((a.l1 * a.l1 + d * d - a.l2 * a.l2) / (2 * a.l1 * d)).clamp(-1.0, 1.0),
  );
  ({double sc, double au, double ex, double ey})? best;
  for (final int sig in <int>[1, -1]) {
    final double au = a0 + sig * A;
    final double ex = s.dx + a.l1 * math.cos(au);
    final double ey = s.dy + a.l1 * math.sin(au);
    final double sc = ey + sg * ex * 0.6;
    if (best == null || sc > best.sc) {
      best = (sc: sc, au: au, ex: ex, ey: ey);
    }
  }
  final double wx = s.dx + dx / d0 * d;
  final double wy = s.dy + dy / d0 * d;
  return (u: best!.au * _deg, l: math.atan2(wy - best.ey, wx - best.ex) * _deg);
}

Matrix4 _rotAt(Offset p, double deg) {
  return Matrix4.translationValues(p.dx, p.dy, 0)
      .multiplied(Matrix4.rotationZ(deg * _rad))
      .multiplied(Matrix4.translationValues(-p.dx, -p.dy, 0));
}

Matrix4 _sclY(double py, double k) {
  return Matrix4.translationValues(0, py, 0)
      .multiplied(Matrix4.diagonal3Values(1, k, 1))
      .multiplied(Matrix4.translationValues(0, -py, 0));
}

Offset _xform(Matrix4 m, Offset p) {
  final Offset o = MatrixUtils.transformPoint(m, p);
  return o;
}

/// Part name → local matrix in SVG units (before optional view fit).
/// Returns maps for one view. Body-local matrices; caller multiplies view.
Map<String, Matrix4> renderParts(String view, ThaloobJoints j, ThaloobScene s) {
  final ViewPivots d = pivotsFor(view);
  final Offset f = Offset(d.fx, d.fy);
  final double artW = view == 'side' ? 142.05 : 143.76;
  final double artH = view == 'side' ? 151.92 : 150.10;
  final double u;
  final double ox;
  final double oy;
  final Offset feetPivot;
  if (s.heroFit) {
    final Rect b = s.fitBounds ?? Rect.fromLTWH(0, 0, artW, artH);
    feetPivot = s.fitBounds != null ? s.fitFeet : Offset(d.fx, d.fy);
    u = math.min(s.fitSize.width / b.width, s.fitSize.height / b.height);
    // Feet land at the same point ThaloobStageLayout.resolve computes:
    // offset of feet within the real art bounds, scaled into fitSize.
    ox = (feetPivot.dx - b.left) * u;
    oy = (feetPivot.dy - b.top) * u;
  } else {
    feetPivot = f;
    u = s.u;
    ox = s.x;
    oy = s.y;
  }

  Matrix4 vm = Matrix4.translationValues(ox, oy - s.jy, 0);
  if (s.worldRotDeg.abs() > 0.01) {
    vm = vm.multiplied(Matrix4.rotationZ(s.worldRotDeg * _rad));
  }
  vm = vm
      .multiplied(Matrix4.diagonal3Values(s.facing * u, u, 1))
      .multiplied(Matrix4.translationValues(-feetPivot.dx, -feetPivot.dy, 0));

  final Matrix4 brot = Matrix4.translationValues(f.dx, f.dy, 0)
      .multiplied(Matrix4.rotationZ(j.brot * _rad))
      .multiplied(Matrix4.diagonal3Values(j.sx * s.asx, j.sy * s.asy, 1))
      .multiplied(Matrix4.translationValues(-f.dx, -f.dy, 0));
  final Matrix4 br = Matrix4.translationValues(0, j.by, 0).multiplied(brot);

  final Map<String, Matrix4> out = <String, Matrix4>{
    '__view': vm,
    'Body': vm.multiplied(br),
    'Tail': vm.multiplied(br).multiplied(_rotAt(d.tail, j.tr)),
  };

  final Matrix4 h = br
      .multiplied(_rotAt(d.neck, j.hr))
      .multiplied(Matrix4.translationValues(j.hx, j.hy, 0));
  out['Head'] = vm.multiplied(h);
  out['Ear_Left'] = vm.multiplied(h).multiplied(_rotAt(d.earL, j.el));
  out['Ear_Right'] = vm.multiplied(h).multiplied(_rotAt(d.earR, j.er));
  out['Eyes'] = vm
      .multiplied(h)
      .multiplied(Matrix4.translationValues(j.lx * 1.1, j.ly * 0.8, 0))
      .multiplied(_sclY(d.eyesY, 1 - 0.9 * j.blink));
  out['Mouth'] = vm
      .multiplied(h)
      .multiplied(_sclY(d.mouthY, 1 + j.mouth * 0.14))
      .multiplied(Matrix4.translationValues(0, j.mouth * 0.7, 0));

  for (final String k in <String>['L', 'R']) {
    final int sg = k == 'L' ? 1 : -1;
    final ArmChain a = k == 'L' ? d.armL : d.armR;
    final ArmAngles A = k == 'L' ? j.aL : j.aR;
    final String nm = k == 'L' ? 'Left' : 'Right';
    double au = A.u;
    double al = A.l;
    final double hh = A.h + (k == 'L' ? j.flick + s.flick : 0);

    final IkTarget? ik = s.ik;
    if (ik != null && ik.arm == k && ik.w > 0) {
      final Matrix4 inv = Matrix4.inverted(vm.multiplied(br));
      final Offset t = _xform(inv, Offset(ik.x, ik.y));
      final double dd = math.max(1e-3, (t - a.s).distance);
      final Offset w = Offset(
        t.dx - (t.dx - a.s.dx) / dd * kHandLen,
        t.dy - (t.dy - a.s.dy) / dd * kHandLen,
      );
      final ({double u, double l}) r = twoBoneIk(a, sg, w);
      au += _norm(r.u - au) * ik.w;
      al += _norm(r.l - al) * ik.w;
    }

    final double ru = _norm(au - a.rU);
    final double rl = _norm(_norm(al - a.rL) - ru);
    final Matrix4 us = br.multiplied(_rotAt(a.s, ru));
    final Matrix4 lo = us.multiplied(_rotAt(a.e, rl));
    final Matrix4 ha = lo.multiplied(_rotAt(a.w, hh));
    out['Arm_${nm}_Upper'] = vm.multiplied(us);
    out['Arm_${nm}_Lower'] = vm.multiplied(lo);
    out['Arm_${nm}_Hand'] = vm.multiplied(ha);
  }

  final double tk = s.tuck;
  for (final String k in <String>['L', 'R']) {
    final LegChain d2 = k == 'L' ? d.legL : d.legR;
    final LegAngles g = k == 'L' ? j.lgL : j.lgR;
    final String nm = k == 'L' ? 'Left' : 'Right';
    final int sg = k == 'L' ? -1 : 1;
    final double hh = g.h + sg * 26 * tk;
    final double kk = g.k + (k == 'L' ? 60 : 40) * tk;
    final double aa = g.a - sg * 8 * tk;
    final Matrix4 up = br.multiplied(_rotAt(d2.h, hh));
    final Matrix4 lo = up.multiplied(_rotAt(d2.k, kk));
    final Matrix4 fo = lo.multiplied(_rotAt(d2.a, aa));
    out['Leg_${nm}_Upper'] = vm.multiplied(up);
    out['Leg_${nm}_Lower'] = vm.multiplied(lo);
    out['Leg_${nm}_Foot'] = vm.multiplied(fo);
  }

  return out;
}

/// Paint order (back → front), matching Claude HTML stacking.
const List<String> kPaintOrder = <String>[
  'Tail',
  'Arm_Left_Lower',
  'Arm_Left_Upper',
  'Arm_Left_Hand',
  'Body',
  'Leg_Right_Lower',
  'Leg_Right_Upper',
  'Leg_Right_Foot',
  'Leg_Left_Lower',
  'Leg_Left_Upper',
  'Leg_Left_Foot',
  'Ear_Left',
  'Ear_Right',
  'Head',
  'Eyes',
  'Mouth',
  'Arm_Right_Lower',
  'Arm_Right_Upper',
  'Arm_Right_Hand',
];
