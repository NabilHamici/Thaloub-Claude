import 'dart:math' as math;

import 'fox_actor.dart';
import 'fox_math.dart';

/// Dart port of the studio locomotion (assets/thaloub-source/src/loco.js).
///
/// One continuous controller: speed is physical (stage px/s at U = 3.1) with
/// limited, smoothed acceleration; cadence, stride, foot lift, bob, lean, arm
/// swing, ears and tail all follow speed. Planted feet are anchored in world
/// space so they cannot slide. Jumps keep momentum and hand control back to
/// the gait on landing.
const double kVWalk = 206, kVRun = 440;

class FoxGait {
  const FoxGait(this.vmax, this.acc, this.dec, this.cad, this.lift, this.bob,
      this.crouch, this.lean, this.arm, this.hop, this.head, this.face);
  final double vmax, acc, dec, cad, lift, bob, crouch, lean, arm, hop, head;
  final String face;
}

const Map<String, FoxGait> kFoxGaits = <String, FoxGait>{
  'walk': FoxGait(206, 640, 780, 1, 1, 1, 0, 0, 1, 0, 0, 'happy'),
  'run': FoxGait(440, 800, 1000, 1, 1, 1, 0, 0, 1, 0, 0, 'excited'),
  'skip': FoxGait(250, 700, 800, .88, 1.5, 1.5, 0, -1, 1.6, 4.4, -3, 'joy'),
  'sneak': FoxGait(100, 420, 600, .95, 1.7, .5, 7, 9, 0, 0, -4, 'curious'),
  'trudge': FoxGait(118, 300, 520, .8, .45, .5, 3, 6, .3, 0, 11, 'sad'),
};

double _cadence(double s) => s <= kVWalk
    ? .85 + .6 * (s / kVWalk)
    : lerp(1.45, 2.3, clampTo((s - kVWalk) / (kVRun - kVWalk), 0, 1.35));

const Map<String, double> _kFeet = <String, double>{'L': 0, 'R': .5};

/// Smooth curve through keyframes [q, x, y, rot] (Catmull-Rom tangents).
List<double> _keyed(List<List<double>> K, double q) {
  int i = 0;
  while (i < K.length - 2 && q > K[i + 1][0]) {
    i++;
  }
  final List<double> a = K[i], b = K[i + 1];
  final double h = b[0] - a[0], t = clamp01((q - a[0]) / h);
  final List<double>? p = i > 0 ? K[i - 1] : null;
  final List<double>? n = i + 2 < K.length ? K[i + 2] : null;
  final double t2 = t * t, t3 = t2 * t;
  final double h00 = 2 * t3 - 3 * t2 + 1, h10 = t3 - 2 * t2 + t, h01 = -2 * t3 + 3 * t2, h11 = t3 - t2;
  final List<double> out = <double>[];
  for (int j = 1; j < 4; j++) {
    final double ma = p != null ? (b[j] - p[j]) / (b[0] - p[0]) : (b[j] - a[j]) / h;
    final double mb = n != null ? (n[j] - a[j]) / (n[0] - a[0]) : (b[j] - a[j]) / h;
    out.add(h00 * a[j] + h10 * h * ma + h01 * b[j] + h11 * h * mb);
  }
  return out;
}

class FoxFoot {
  double x = 0, y = 0, r = 0, ax = 0, sx = 0;
  bool st = true;
}

class FoxGoal {
  FoxGoal(this.x, this.pass, this.vmax, this.dir);
  final double x, vmax, dir;
  final bool pass;
}

class FoxLoco {
  FoxLoco(this.a);
  final FoxActor a;
  double v = 0, vT = 0, acc = 0, w = 0, ph = 0, hold = 0, skid = 0, peak = 0, dustT = 0, decOverride = 0, r = 0, rk = 0;
  double duty = .5;
  bool on = false, settling = false, arrived = true, disabled = false, noFace = false;
  FoxGoal? goal;
  String style = 'walk', lead = 'L';
  final Map<String, FoxFoot> f = <String, FoxFoot>{'L': FoxFoot(), 'R': FoxFoot()};
  Map<String, double> arm = <String, double>{};
  Map<String, double>? feet;
  Map<String, double>? bob;

  /// Conveyor mode (side-scrolling games): when set, the gait runs at exactly
  /// this speed (stage px/s) instead of its own acceleration model, so the
  /// planted feet stay locked to a ground that the game scrolls.
  double? forcedV;

  /// Called on every foot plant (footstep sounds).
  void Function(String foot)? onPlant;

  void setStyle(String n) {
    if (kFoxGaits.containsKey(n)) {
      style = n;
    }
  }

  bool pushReady() {
    if (!on) {
      lead = 'L';
      return true;
    }
    final double d = duty;
    for (final String k in <String>['L', 'R']) {
      final double p = (ph + _kFeet[k]!) % 1;
      if (p < d && p / d > .3 && p / d < .85) {
        lead = k == 'L' ? 'R' : 'L';
        return true;
      }
    }
    return false;
  }

  // ---- commands
  void drive(double dir, [String? gait]) {
    if (gait != null) {
      setStyle(gait);
    }
    goal = null;
    vT = dir * kFoxGaits[style]!.vmax;
  }

  void stop() {
    goal = null;
    vT = 0;
  }

  void coast(double dec) {
    goal = null;
    vT = 0;
    disabled = true;
    decOverride = dec;
  }

  void release() {
    disabled = false;
    decOverride = 0;
  }

  Iterable<Object> halt() sync* {
    stop();
    while (a.airborne || on || v.abs() > 1 || hold > 0) {
      yield .03;
    }
  }

  Iterable<Object> moveTo(double x, [String gait = 'walk', bool pass = false]) sync* {
    release();
    if ((x - a.x).abs() < 6 && !pass) {
      return;
    }
    setStyle(gait);
    final double dir = (x - a.x).sign == 0 ? 1 : (x - a.x).sign;
    if (!(a.view == 'side' && on && v.abs() > 30) && (a.view != 'side' || a.dir != dir)) {
      a.turn('side', dir);
      yield .1;
    }
    goal = FoxGoal(x, pass, kFoxGaits[gait]!.vmax, dir);
    arrived = false;
    yield () => arrived;
  }

  // ---- gait life cycle
  void begin() {
    final double U = a.U;
    on = true;
    settling = false;
    for (final String k in <String>['L', 'R']) {
      final FoxFoot ft = f[k]!;
      ft
        ..x = a.J['foot${k}X']!
        ..y = a.J['foot${k}Y']!
        ..r = a.J['foot${k}R']!
        ..st = true
        ..ax = a.x + ft.x * U * a.dir
        ..sx = ft.x;
    }
    const double d = .62;
    ph = v.abs() > 160 ? (lead == 'R' ? .515 : .015) : (d - .52 + 1) % 1;
    if (v.abs() < 25) {
      a.kick('squash', -1.1);
      a.kick('hipY', 55);
      a.kick('lean', -48);
      a.kick('headY', 26);
      a.kick('earBendL', 110);
      a.kick('earBendR', 110);
      a.kick('tailCurl', 90);
    }
  }

  void end() {
    on = false;
    settling = false;
    final double k = clampTo(peak / kVRun, 0, 1.2);
    a.kick('squash', -.9 - 1.1 * k);
    a.kick('hipY', 30 + 60 * k);
    a.kick('headY', 18 + 30 * k);
    a.kick('earBendL', 140 + 160 * k);
    a.kick('earBendR', 140 + 160 * k);
    a.kick('tailCurl', -90 - 150 * k);
    a.kick('tail', 40 * k);
    peak = 0;
  }

  void touch(double s) {
    if (s > 280) {
      a.fx?.dust(a.x - a.dir * 20 * a.U / 3.1, a.ground, .2 + (s - 280) / 500);
    }
  }

  void update(Map<String, double> T, double dt) {
    final double U = a.U;
    final FoxGait st = kFoxGaits[style]!;
    if (forcedV != null) {
      final double nv = forcedV!;
      acc += ((nv - v) / dt - acc) * (1 - math.exp(-dt * 12));
      acc = clampTo(acc, -2400, 2400);
      v = nv;
    } else {
      _moveModel(st, dt);
    }
    a.x += v * dt;
    _afterMove(T, dt, st, U);
  }

  void _moveModel(FoxGait st, double dt) {
    double vT = this.vT;
    final double dec = decOverride > 0 ? decOverride : st.dec;
    if (hold > 0) {
      hold -= dt;
      vT = 0;
    }
    final FoxGoal? g = goal;
    if (g != null) {
      final double d = g.x - a.x, ad = d.abs(), sg = d.sign == 0 ? 1 : d.sign;
      if (g.pass) {
        if ((a.x - g.x) * g.dir >= 0) {
          goal = null;
          arrived = true;
          vT = g.dir * g.vmax;
          this.vT = vT;
        } else {
          vT = g.dir * g.vmax;
        }
      } else if (ad < 2 && v.abs() < 40) {
        goal = null;
        arrived = true;
        vT = 0;
        this.vT = 0;
      } else {
        vT = v * sg < -20 ? 0 : sg * math.min(g.vmax, math.min(math.sqrt(2 * .68 * dec * ad), ad * 5));
      }
    }
    if (a.view != 'side' && vT != 0 && !a.airborne && hold <= 0 && !disabled) {
      a.turn('side', vT.sign);
      hold = .1;
      vT = 0;
    }
    final bool braking = vT.abs() < v.abs() || v * vT < 0;
    double lim = braking ? dec : st.acc;
    if (a.airborne) {
      lim *= .3;
    }
    final double diff = vT - v, want = clampTo(diff / .12, -lim, lim);
    acc += (want - acc) * (1 - math.exp(-dt * 12));
    final double v0 = v;
    v += acc * dt;
    if ((vT - v) * (vT - v0) < 0) {
      v = vT;
      acc *= .5;
    }
    if (this.vT == 0 && goal == null && v.abs() < 1.5) {
      v = 0;
      acc = 0;
    }
  }

  void _afterMove(Map<String, double> T, double dt, FoxGait st, double U) {
    final double s = v.abs();
    if (s > peak) {
      peak = s;
    }
    if (s > 6 && a.view == 'side' && v.sign != a.dir && !a.airborne) {
      a.flipDir(v.sign);
    }
    final bool wantOn = !disabled && !a.airborne && (this.vT != 0 || goal != null || s > 2);
    if (a.airborne || disabled) {
      on = false;
      settling = false;
    } else if (wantOn && !on) {
      begin();
    } else if (!wantOn && on) {
      settling = true;
    }
    if (on && settling && f['L']!.x.abs() < 1.6 && f['R']!.x.abs() < 1.6 && f['L']!.st && f['R']!.st) {
      end();
    }
    w += ((on ? 1 : 0) - w) * (1 - math.exp(-dt * (on ? 14 : 9)));
    if (!on && w < .002) {
      w = 0;
    }
    if (on) {
      _gait(T, dt, s, st);
    }
    if (!on) {
      skid = 0;
      final Map<String, double>? b = bob;
      if (b != null) {
        for (final String k in b.keys.toList()) {
          b[k] = b[k]! * math.exp(-dt * 10);
        }
      }
    }
    if (disabled && !a.airborne && s > 120) {
      dustT -= dt;
      if (dustT <= 0) {
        dustT = .06;
        a.fx?.dust(a.x, a.ground, .3 + s / 700);
      }
    }
    // Keep U referenced for clarity of units.
    assert(U > 0);
  }

  void _gait(Map<String, double> T, double dt, double s, FoxGait st) {
    final double U = a.U, dir = a.dir, acc = this.acc;
    final double r = smooth(.88 * kVWalk, .86 * kVRun, s);
    this.r = r;
    final double rk = (style == 'run' || style == 'walk') ? r : 0;
    this.rk = rk;
    double c = lerp(_cadence(s), lerp(1.45, 1.8, clampTo((s - kVWalk) / (kVRun - kVWalk), 0, 1.2)), rk) * st.cad;
    if (settling) {
      c = math.max(c, 1.7);
    }
    final double d = lerp(.62, lerp(.4, .34, rk), r);
    duty = d;
    ph = (ph + c * dt) % 1;
    final double tr = s * d / (c * U), xt = tr * lerp(.5, lerp(.64, .6, rk), r);
    final double lift = (2.5 + 5.5 * smooth(0, kVWalk, s)) * (1 + r) * st.lift, rl = 33 * st.lift;
    final double sk = clamp01((-acc - 520) / 520) * smooth(140, 330, s);
    skid += (sk - skid) * (1 - math.exp(-dt * 16));
    for (final String k in <String>['L', 'R']) {
      final FoxFoot ft = f[k]!;
      final double p = (ph + _kFeet[k]!) % 1;
      if (p < d) {
        if (!ft.st) {
          ft.st = true;
          ft.ax = a.x + ft.x * U * dir;
          touch(s);
          onPlant?.call(k);
        }
        ft.x = (ft.ax - a.x) / (U * dir);
        if (ft.x < -17) {
          ft.x = -17;
          ft.ax = a.x - 17 * U * dir;
        }
        final double u = p / d, th = lerp(-8, 0, smooth(0, .3, u)) + 24 * smooth(.62, 1, u);
        ft.r = th;
        ft.y = -12 * math.sin(math.max(0, th) * kRad);
      } else {
        if (ft.st) {
          ft.st = false;
          ft.sx = ft.x;
        }
        final double q = (p - d) / (1 - d), e = q * q * (3 - 2 * q);
        ft.x = lerp(ft.sx, xt, e);
        ft.y = -lift * math.sin(math.pi * math.pow(q, .8));
        ft.r = 24 * (1 - smooth(0, .5, q)) -
            14 * smooth(.55, 1, q) +
            r * 26 * math.sin(math.pi * clampTo(q * 1.6, 0, 1)) * (1 - q);
        if (rk > 0) {
          final List<List<double>> K = <List<double>>[
            <double>[0, ft.sx, 0, 30],
            <double>[.24, ft.sx - 9, -rl * .9, 104],
            <double>[.4, lerp(ft.sx, xt, .12) - 9, -rl, 100],
            <double>[.64, lerp(ft.sx, xt, .62) + 6, -rl * .72, 16],
            <double>[.85, xt + 2, -rl * .26, -10],
            <double>[1, xt, 0, -6],
          ];
          final List<double> kk = _keyed(K, q);
          ft.x = lerp(ft.x, kk[0], rk);
          ft.y = lerp(ft.y, kk[1], rk);
          ft.r = lerp(ft.r, kk[2], rk);
        }
      }
    }
    final double kk = skid;
    dustT -= dt;
    if (kk > .3 && dustT <= 0) {
      dustT = .07;
      a.fx?.dust(a.x + a.dir * 16 * U / 3.1, a.ground, .3 + kk * .5);
    }
    // Body.
    final double sc = smooth(0, 50, s);
    final double c4 = math.cos(4 * math.pi * (ph - lerp(.31, .45, r)));
    final double c2 = math.cos(2 * math.pi * ph), s2 = math.sin(2 * math.pi * ph);
    final double A = lerp(1.4, lerp(3.4, 4.6, rk), r) * st.bob * sc, off = lerp(1.4, 3.8, r) * sc;
    final double hop = st.hop != 0 ? -st.hop * math.sin(2 * math.pi * (ph - .1)).abs() * sc : 0;
    final double lean = lerp(2.5, lerp(15, 13, rk), r) * sc +
        st.lean * (.3 + .7 * sc) +
        clampTo(acc * .0055, -14, 16) -
        kk * 22;
    final double bend = lean * .3 + s2 * (1 + 2.2 * r) * sc * st.bob;
    void mix(String k, double val) => T[k] = lerp(T[k] ?? 0, val, w);
    final double bobY = -A * c4, bobS = c4 * (.015 + lerp(.03, .045, rk) * r) * sc * st.bob;
    bob = <String, double>{'hipY': bobY * rk * w, 'squash': bobS * rk * w};
    mix('hipY', off + st.crouch * (.4 + .6 * sc) + bobY * (1 - rk) + hop + kk * 6);
    mix('squash', bobS * (1 - rk) - kk * .05);
    mix('lean', lean);
    mix('bend', bend);
    mix('shR', 14 * rk * sc);
    mix('headR', -(lean + bend) * .78 + st.head + math.sin(4 * math.pi * ph - .9) * (1 + 1.4 * r) * sc);
    mix('headY', .6 * c4 * sc * st.bob);
    mix('pitch', r * -.15 + (st.head > 5 ? .5 : 0));
    mix('yaw', 0);
    mix('lookX', .3 + .5 * r);
    mix('lookY', st.head > 5 ? .6 : 0);
    final double eb = (3 + 15 * smooth(0, kVRun, s)) * (1 - .6 * clampTo(-acc / 900, 0, 1));
    mix('earL', -eb);
    mix('earR', eb);
    mix('tail', -(4 + 14 * r) + clampTo(-acc * .012, -12, 22) + kk * 20);
    mix('tailCurl', math.sin(2 * math.pi * ph - 1) * (4 + 10 * r) * sc);
    final Map<String, double>? face = kFoxFaces[st.face];
    if (face != null && a.faceLayer == null && !noFace) {
      for (final MapEntry<String, double> e in face.entries) {
        mix(e.key, e.value);
      }
    }
    if (st.face == 'excited' && !noFace) {
      mix('jaw', lerp(.35 + .25 * math.sin(2 * math.pi * ph * 2), .32 + .08 * c4, rk));
    }
    // Arms: opposite to the leg on the same side, forearm lagging.
    final double aS = lerp(24, 52, r) * st.arm * sc;
    final double b0 = 8 + 20 * r + (style == 'skip' ? 30 : 0);
    final double el = lerp(12, 75, r) + (style == 'skip' ? 30 : 0);
    double fuL, flL, fuR, flR;
    if (style == 'sneak') {
      fuL = 38 + c2 * 3;
      flL = 118;
      fuR = 34 - c2 * 3;
      flR = 112;
    } else {
      final double cc = math.cos(2 * math.pi * (ph - .07));
      fuL = b0 - aS * c2;
      flL = fuL + el + aS * .5 * cc * -1 + aS * .3;
      fuR = b0 + aS * c2;
      flR = fuR + el - aS * .5 * cc * -1 + aS * .3;
    }
    if (rk > 0) {
      final double cA = math.cos(2 * math.pi * (ph - .03)), cF = math.cos(2 * math.pi * (ph - .09)), k = rk * sc;
      final double uL = 4 - 64 * cA, lL = uL + 52 + 16 * cF, uR = 4 + 64 * cA, lR = uR + 52 - 16 * cF;
      fuL = lerp(fuL, uL, k);
      flL = lerp(flL, lL, k);
      fuR = lerp(fuR, uR, k);
      flR = lerp(flR, lR, k);
    }
    fuL += kk * 70;
    fuR += kk * 70;
    flL += kk * 50;
    flR += kk * 50;
    arm = <String, double>{
      'armLU': fuL, 'armLL': flL, 'armRU': -fuR, 'armRL': -flR, //
      'armLH': -aS * .25 * c2, 'armRH': aS * .25 * c2, 'armLS': 0, 'armRS': 0,
    };
    final Map<String, double> ftp = <String, double>{
      'footLX': f['L']!.x, 'footLY': f['L']!.y, 'footLR': f['L']!.r, //
      'footRX': f['R']!.x, 'footRY': f['R']!.y, 'footRR': f['R']!.r,
    };
    if (kk > .05) {
      for (final String k in <String>['L', 'R']) {
        ftp['foot${k}X'] = lerp(ftp['foot${k}X']!, 10 + (k == 'R' ? -4 : 0), kk);
        ftp['foot${k}Y'] = lerp(ftp['foot${k}Y']!, 0, kk);
        ftp['foot${k}R'] = lerp(ftp['foot${k}R']!, -16, kk);
      }
    }
    feet = ftp;
  }

  /// After the springs: planted feet and swinging arms are written directly,
  /// and the springs are re-seeded from them so hand-overs never pop.
  void direct(Map<String, double> J, bool air) {
    final Map<String, double>? b = bob;
    if (b != null) {
      for (final MapEntry<String, double> e in b.entries) {
        J[e.key] = J[e.key]! + e.value;
      }
    }
    if (air || w <= 0 || feet == null) {
      return;
    }
    for (final Map<String, double> o in <Map<String, double>>[feet!, arm]) {
      for (final MapEntry<String, double> e in o.entries) {
        J[e.key] = lerp(J[e.key]!, e.value, w);
        a.ch[e.key]!
          ..x = J[e.key]!
          ..v = 0;
      }
    }
  }
}

/// Walk (or run / skip / sneak) to stage x; turns to the front afterwards
/// unless [keepSide].
Iterable<Object> foxWalkTo(FoxActor a, double x,
    [String style = 'walk', bool pass = false, bool keepSide = false, bool keepFace = false]) sync* {
  if ((x - a.x).abs() < 8 && !pass) {
    return;
  }
  a.loco.noFace = keepFace;
  yield* a.loco.moveTo(x, style, pass);
  if (pass) {
    return;
  }
  yield () => !a.loco.on;
  if (!keepSide) {
    a.turn('front');
    yield .18;
  }
}

// ===================================================== Jumping

Map<String, double> _armsF(double u, [double? l]) =>
    <String, double>{'armLU': u, 'armLL': l ?? u, 'armRU': u, 'armRL': l ?? u};
Map<String, double> _armsS(double u, [double? l, double? u2, double? l2]) => <String, double>{
      'armLU': u,
      'armLL': l ?? u,
      'armRU': -(u2 ?? u),
      'armRL': -(l2 ?? l ?? u),
    };
Map<String, double> _legsF(double out, double up, [double rot = 0]) => <String, double>{
      'footLX': out, 'footRX': -out, 'footLY': up, 'footRY': up, 'footLR': rot, 'footRR': -rot, //
    };
Map<String, double> _legsS(double fx, double fy, double fr, double bx, double by, double br) =>
    <String, double>{'footLX': fx, 'footLY': fy, 'footLR': fr, 'footRX': bx, 'footRY': by, 'footRR': br};

class FoxJumpPoses {
  const FoxJumpPoses(this.crouch, this.rise, this.apex, this.fall, this.land);
  final Map<String, double> crouch, rise, apex, fall, land;
}

class FoxJumpStyle {
  const FoxJumpStyle({
    required this.view,
    required this.h,
    required this.gUp,
    required this.gDown,
    required this.hang,
    required this.tAnt,
    required this.tLand,
    required this.face,
    required this.landK,
    this.flip = 0,
    this.front,
    required this.side,
  });
  final String view, face;
  final double h, gUp, gDown, hang, tAnt, tLand, landK, flip;
  final FoxJumpPoses? front;
  final FoxJumpPoses side;
}

final Map<String, FoxJumpStyle> kFoxJumps = <String, FoxJumpStyle>{
  'hop': FoxJumpStyle(
    view: 'front', h: 22, gUp: 600, gDown: 850, hang: 40, tAnt: .17, tLand: .22, face: 'joy', landK: 1,
    front: FoxJumpPoses(
      <String, double>{...kFoxFaces['determined']!, 'squash': -.1, 'hipY': 9, 'headY': 2, 'tail': -14, ..._armsF(6, -10)},
      <String, double>{'squash': .07, 'hipY': -2, 'headR': -4, 'tail': 20, 'tailCurl': 20, ..._armsF(122, 165), ..._legsF(3, -5, 8)},
      <String, double>{'squash': .02, 'headR': 4, 'tail': 10, ..._armsF(100, 120), ..._legsF(6, -13, 0)},
      <String, double>{'squash': .04, 'headR': 0, 'tail': 26, 'tailCurl': -10, ..._armsF(62, 84), ..._legsF(3, -3, -8)},
      <String, double>{'squash': -.13, 'hipY': 11, 'headY': 3, ..._armsF(38, 30), ..._legsF(0, 0, 0)},
    ),
    side: FoxJumpPoses(
      <String, double>{...kFoxFaces['determined']!, 'squash': -.1, 'hipY': 9, 'lean': 9, 'bend': 4, ..._armsS(-30, -20)},
      <String, double>{'squash': .07, 'lean': 4, ..._armsS(125, 158), ..._legsS(7, -4, 12, -9, -10, 22)},
      <String, double>{'squash': .02, 'lean': 2, ..._armsS(85, 100), ..._legsS(7, -13, 8, -2, -12, 12)},
      <String, double>{'squash': .04, 'lean': 2, ..._armsS(55, 70), ..._legsS(8, -3, -8, -4, -4, -4)},
      <String, double>{'squash': -.13, 'hipY': 11, 'lean': 8, ..._armsS(10, 0)},
    ),
  ),
  'big': FoxJumpStyle(
    view: 'front', h: 36, gUp: 650, gDown: 950, hang: 45, tAnt: .3, tLand: .42, face: 'excited', landK: 1.4,
    front: FoxJumpPoses(
      <String, double>{...kFoxFaces['determined']!, 'squash': -.17, 'hipY': 15, 'headY': 4, 'bend': 0, 'tail': -22, 'earL': 22, 'earR': 22, ..._armsF(-4, -26)},
      <String, double>{'squash': .12, 'hipY': -3, 'headR': -6, 'tail': 30, 'tailCurl': 30, ..._armsF(172, 182), ..._legsF(2, -7, 14)},
      <String, double>{'squash': .04, 'tail': 18, 'tailCurl': 24, ..._armsF(150, 168), ..._legsF(8, -16, 0)},
      <String, double>{'squash': .08, 'tail': 34, 'tailCurl': -14, 'earL': -16, 'earR': -16, ..._armsF(108, 125), ..._legsF(4, -2, -10)},
      <String, double>{'squash': -.2, 'hipY': 15, 'headY': 5, ..._armsF(28, 10)},
    ),
    side: FoxJumpPoses(
      <String, double>{...kFoxFaces['determined']!, 'squash': -.17, 'hipY': 15, 'lean': 13, 'bend': 6, ..._armsS(-42, -30)},
      <String, double>{'squash': .12, 'lean': 6, ..._armsS(170, 180), ..._legsS(7, -5, 14, -11, -12, 26)},
      <String, double>{'squash': .04, ..._armsS(140, 160), ..._legsS(8, -16, 8, -3, -15, 12)},
      <String, double>{'squash': .08, 'lean': 3, ..._armsS(100, 120), ..._legsS(9, -3, -10, -5, -5, -4)},
      <String, double>{'squash': -.2, 'hipY': 15, 'lean': 12, ..._armsS(14, 0)},
    ),
  ),
  'scared': FoxJumpStyle(
    view: 'front', h: 20, gUp: 850, gDown: 700, hang: 30, tAnt: .04, tLand: .5, face: 'surprised', landK: 1.2,
    front: FoxJumpPoses(
      <String, double>{...kFoxFaces['surprised']!, 'squash': -.05, 'hipY': 4, ..._armsF(30, 90)},
      <String, double>{'squash': .1, 'hipY': -3, 'headR': -9, 'tail': 40, 'tailCurl': 26, 'fluff': .35, 'earL': -12, 'earR': -12, ..._armsF(142, 100), ..._legsF(5, -9, 18)},
      <String, double>{'squash': .02, 'headR': -4, 'tail': 34, 'fluff': .35, ..._armsF(128, 92), ..._legsF(7, -15, 0)},
      <String, double>{'squash': .03, 'tail': 36, 'fluff': .3, ..._armsF(122, 88), ..._legsF(5, -9, -4)},
      <String, double>{'squash': -.12, 'hipY': 12, 'headY': 2, 'headR': 8, 'fluff': .3, ..._armsF(86, 52)},
    ),
    side: FoxJumpPoses(
      <String, double>{...kFoxFaces['surprised']!, 'squash': -.05, 'hipY': 4, 'lean': -6, ..._armsS(30, 90)},
      <String, double>{'squash': .1, 'lean': -6, ..._armsS(132, 100), ..._legsS(5, -10, 18, -8, -11, 22)},
      <String, double>{'squash': .02, 'lean': -8, ..._armsS(120, 92), ..._legsS(6, -15, 6, -4, -14, 6)},
      <String, double>{'squash': .03, 'lean': -4, ..._armsS(112, 88), ..._legsS(7, -9, 0, -3, -8, 0)},
      <String, double>{'squash': -.12, 'hipY': 12, 'lean': 4, ..._armsS(80, 50)},
    ),
  ),
  'runleap': FoxJumpStyle(
    view: 'side', h: 30, gUp: 820, gDown: 1100, hang: 70, tAnt: .1, tLand: .12, face: 'excited', landK: .9,
    side: FoxJumpPoses(
      <String, double>{'squash': -.08, 'hipY': 7, 'lean': 14, ..._armsS(-30, -10)},
      <String, double>{'squash': .08, 'lean': 17, 'bend': 3, 'headR': -4, 'tail': -16, 'tailCurl': -24, 'earL': -10, 'earR': -10, ..._armsS(-44, -14, 104, 150), ..._legsS(14, -20, -6, -18, -10, 58)},
      <String, double>{'squash': .03, 'lean': 13, 'bend': 1, 'tail': -8, 'tailCurl': -8, ..._armsS(-26, 10, 88, 136), ..._legsS(16, -18, -12, -17, -20, 86)},
      <String, double>{'squash': .05, 'lean': 10, 'headR': 3, 'tail': 6, 'tailCurl': 16, 'earL': -18, 'earR': -18, ..._armsS(20, 58, 64, 108), ..._legsS(15, -5, -14, -6, -14, 46)},
      <String, double>{'squash': -.1, 'hipY': 8, 'lean': 14, ..._armsS(40, 40)},
    ),
  ),
};

/// The pose for the current moment of a jump: blend rise / apex / fall by
/// vertical velocity.
void foxAirPose(FoxActor a, Map<String, double> T) {
  final FoxJumpStyle st = a.airStyle!;
  final FoxJumpPoses P = (a.airView == 'side' ? st.side : (st.front ?? st.side));
  final double u = clampTo(a.vy / a.vy0, -1.3, 1);
  final double wr = smooth(.1, .62, u), wf = smooth(.1, .62, -u), wa = math.max(0, 1 - wr - wf);
  final Set<String> keys = <String>{...P.rise.keys, ...P.apex.keys, ...P.fall.keys};
  final Map<String, double> v = <String, double>{};
  for (final String k in keys) {
    final double b = T[k] ?? kFoxChannels[k]![0];
    v[k] = wr * (P.rise[k] ?? b) + wa * (P.apex[k] ?? b) + wf * (P.fall[k] ?? b);
  }
  if (a.airView == 'side' && a.loco.lead == 'R') {
    final RegExp re = RegExp(r'^(foot|arm)([LR])(.*)$');
    for (final String k in v.keys.toList()) {
      final RegExpMatch? m = re.firstMatch(k);
      if (m == null || m.group(2) == 'R') {
        continue;
      }
      final String o = '${m.group(1)}R${m.group(3)}';
      if (!v.containsKey(o)) {
        continue;
      }
      final double x = v[k]!, y = v[o]!;
      if (m.group(1) == 'arm') {
        v[k] = -y;
        v[o] = -x;
      } else {
        v[k] = y;
        v[o] = x;
      }
    }
  }
  T.addAll(v);
  if (a.flip != 0) {
    final double k = clamp01(a.airT / (a.airTotal * .92));
    a.spin = a.flip * 360 * k * k * (3 - 2 * k);
  }
}

/// A full jump: anticipation, take-off, air poses, landing, recovery.
Iterable<Object> foxLeap(FoxActor a, {String style = 'hop', String? view, double dir = 1, double hs = 1}) sync* {
  final FoxJumpStyle st = kFoxJumps[style]!;
  final FoxLoco lo = a.loco;
  final bool moving = !a.airborne && lo.v.abs() > 70 && lo.on;
  String vw = moving ? 'side' : (view ?? st.view);
  if (st.front == null) {
    vw = 'side';
  }
  lo.lead = 'L';
  if (!moving) {
    if (vw == 'side' && a.view != 'side') {
      a.turn('side', dir);
      yield .16;
    } else if (vw == 'front' && a.view != 'front') {
      yield* lo.halt();
      a.turn('front');
      yield .16;
    }
  }
  final FoxJumpPoses P = vw == 'side' ? st.side : st.front!;
  if (!moving) {
    a.set(<String, double>{...P.crouch}, 1.35);
    yield st.tAnt;
  } else {
    double tw = 0;
    yield () => (tw += kFoxStep) > .16 || lo.pushReady();
    a.kick('squash', -1.2);
    a.kick('hipY', 50);
    a.kick('lean', 24);
    yield .035;
  }
  a.set(<String, double>{...kFoxFaces[st.face]!});
  a.kick('squash', 2.4);
  a.kick('headY', -45);
  a.kick('earBendL', -260);
  a.kick('earBendR', -260);
  a.kick('tailCurl', 160);
  a.jump(st.h * hs, gUp: st.gUp, gDown: st.gDown, hang: st.hang, style: st, view: vw, flip: st.flip * a.dir);
  if (!moving) {
    a.fx?.dust(a.x, a.ground, .35);
  }
  yield .08;
  yield () => !a.airborne;
  a.airStyle = null;
  a.spin = 0;
  if (moving || lo.vT != 0 || lo.goal != null) {
    a.set(<String, double>{});
    return;
  }
  a.set(<String, double>{...P.land}, 1.5);
  yield st.tLand;
  a.set(<String, double>{...kFoxFaces['happy']!});
  yield .22;
}
