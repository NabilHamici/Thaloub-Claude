import 'dart:math' as math;
import 'dart:ui';

import 'fox_acts.dart';
import 'fox_loco.dart';
import 'fox_math.dart';
import 'fox_rig.dart';

/// Dart port of the studio actor (assets/thaloub-source/src/actor.js):
/// springs, weight, secondary motion, idle life and the performance runner.
///
/// Fixed 120 Hz step + seeded random: the same inputs always give the same
/// animation, at any frame rate (the old Flutter springs used the raw frame
/// dt and blew up on slow frames).
const double kFoxStep = 1 / 120;

/// channel: [rest value, spring frequency Hz, damping ratio]. Different
/// speeds per body part create overlap for free: eyes lead, head follows,
/// torso and arms next, tail and ears settle last.
const Map<String, List<double>> kFoxChannels = <String, List<double>>{
  'hipX': <double>[0, 2.2, .75], 'hipY': <double>[0, 3.2, .52], 'lean': <double>[0, 2.1, .68],
  'bend': <double>[0, 1.9, .55], 'squash': <double>[0, 4, .38], 'breath': <double>[0, 3, 1],
  'headR': <double>[0, 2.7, .6], 'headX': <double>[0, 3, .65], 'headY': <double>[0, 3.4, .55],
  'headQ': <double>[0, 4.5, .4], 'yaw': <double>[0, 3.6, .78], 'pitch': <double>[0, 3.6, .75],
  'earL': <double>[0, 3.6, .36], 'earR': <double>[0, 3.9, .34], 'earBendL': <double>[0, 3, .28],
  'earBendR': <double>[0, 3.2, .28], 'perkL': <double>[0, 4, .5], 'perkR': <double>[0, 4, .5],
  'tail': <double>[0, 1.7, .5], 'tailCurl': <double>[0, 1.35, .4], 'fluff': <double>[0, 3, .45],
  'tailW1': <double>[0, 6, 1], 'tailW2': <double>[0, 6, 1], 'tailW3': <double>[0, 6, 1],
  'armLU': <double>[22, 2.7, .62], 'armLL': <double>[18, 2.9, .52], 'armLH': <double>[0, 3.6, .38],
  'armLS': <double>[0, 4, .5], 'shL': <double>[0, 4, .8], 'shR': <double>[0, 4, .8],
  'armRU': <double>[22, 2.55, .62], 'armRL': <double>[18, 2.75, .52], 'armRH': <double>[0, 3.4, .38],
  'armRS': <double>[0, 4, .5], 'paw': <double>[0, 4, .5],
  'footLX': <double>[0, 5, .8], 'footLY': <double>[0, 5, .75], 'footLR': <double>[0, 5, .7],
  'footRX': <double>[0, 5, .8], 'footRY': <double>[0, 5, .75], 'footRR': <double>[0, 5, .7],
  'openL': <double>[1, 9, .85], 'openR': <double>[1, 9, .85], 'happy': <double>[0, 6, .8],
  'lidTilt': <double>[0, 5, .8], 'eyeScale': <double>[1, 5, .45], 'pupil': <double>[1, 5, .55],
  'spark': <double>[0, 4, .8], 'lookX': <double>[0, 9, .82], 'lookY': <double>[0, 9, .82],
  'cross': <double>[0, 4, .7], 'browYL': <double>[0, 5, .5], 'browYR': <double>[0, 5, .5],
  'browAL': <double>[0, 5, .6], 'browAR': <double>[0, 5, .6], 'jaw': <double>[0, 9, .72],
  'smile': <double>[.15, 5, .7], 'pucker': <double>[0, 6, .6], 'blush': <double>[0, 3, 1],
  'nose': <double>[0, 8, .5], 'whisk': <double>[0, 5, .3], 'frontL': <double>[0, 12, 1],
  'frontR': <double>[1, 12, 1], 'brush': <double>[0, 6, 1],
};

typedef Pose = Map<String, double>;

/// Named expressions, reused by performances.
const Map<String, Pose> kFoxFaces = <String, Pose>{
  'neutral': <String, double>{},
  'happy': <String, double>{'smile': .8, 'happy': .22, 'browYL': -.8, 'browYR': -.8, 'spark': .5},
  'joy': <String, double>{'smile': 1, 'happy': .85, 'openL': 0, 'openR': 0, 'jaw': .75, 'browYL': -2, 'browYR': -2, 'blush': .7},
  'excited': <String, double>{'smile': .9, 'jaw': .55, 'eyeScale': 1.09, 'pupil': 1.18, 'spark': 1, 'browYL': -2.4, 'browYR': -2.4, 'perkL': .8, 'perkR': .8},
  'curious': <String, double>{'browYL': -2.6, 'browYR': .4, 'browAL': -4, 'openR': .86, 'pupil': 1.12, 'spark': .6, 'smile': .3, 'perkL': 1, 'earR': 12, 'perkR': -.1},
  'surprised': <String, double>{'eyeScale': 1.17, 'pupil': .68, 'browYL': -3.2, 'browYR': -3.2, 'jaw': .62, 'pucker': .75, 'smile': -.1, 'perkL': 1, 'perkR': 1, 'earL': -8, 'earR': -8},
  'thinking': <String, double>{'openL': .8, 'openR': .72, 'browYL': -2, 'browYR': .8, 'browAR': 7, 'smile': -.15, 'pucker': .55, 'jaw': -.7, 'lookX': -.8, 'lookY': -.9},
  'proud': <String, double>{'happy': .65, 'openL': .62, 'openR': .62, 'smile': 1, 'browYL': -1.6, 'browYR': -1.6, 'jaw': -.15},
  'shy': <String, double>{'openL': .7, 'openR': .7, 'smile': .35, 'blush': 1, 'jaw': -.55, 'browAL': 9, 'browAR': 9, 'pupil': 1.12, 'earL': 22, 'earR': 22},
  'sad': <String, double>{'openL': .68, 'openR': .68, 'browAL': 17, 'browAR': 17, 'browYL': .5, 'browYR': .5, 'smile': -1, 'jaw': -.75, 'lidTilt': -.55, 'earL': 38, 'earR': 34, 'pupil': 1.2, 'spark': .8},
  'determined': <String, double>{'browAL': -13, 'browAR': -13, 'browYL': 1.4, 'browYR': 1.4, 'lidTilt': .6, 'openL': .84, 'openR': .84, 'smile': .55, 'jaw': -.2},
  'sleepy': <String, double>{'openL': .34, 'openR': .3, 'browYL': .8, 'browYR': 1, 'smile': 0, 'jaw': -.65, 'earL': 24, 'earR': 26, 'lidTilt': -.2},
  'silly': <String, double>{'openL': 0, 'openR': 1, 'happy': .1, 'smile': 1, 'jaw': .8, 'browYL': .5, 'browYR': -2.8},
};

/// A performance step yields either seconds to wait (`double`) or a
/// `bool Function()` to wait on.
typedef FoxScript = Iterable<Object> Function(FoxActor a, Object? arg);

class FoxPerf {
  const FoxPerf(this.run,
      {this.mood = false,
      this.calm,
      this.side = false,
      this.anywhere = false,
      this.keepMomentum = false});
  final FoxScript run;
  final bool mood;
  final double? calm;

  /// May play in side view (otherwise turns to the front first).
  final bool side;

  /// May play away from home (otherwise walks home first).
  final bool anywhere;

  /// Starts without halting the gait (an entrance that is already running).
  final bool keepMomentum;
}

/// Additive oscillation layer (waves, laughs, talking) that fades in and out
/// so nothing ever pops.
class FoxLayer {
  FoxLayer(this.fn, this.t0);
  final Pose Function(double t, FoxActor a) fn;
  final double t0;
  double env = 0;
  bool on = true;
}

/// Stage effects hook (dust, sparks, stars...). Coordinates in actor stage px.
abstract class FoxFxSink {
  void dust(double x, double y, double p);
  void spark(double x, double y, int count);
  void confetti(double x, double y, int count);
  void bang(double x, double y);
  void bulb(double x, double y);
  void dizzy(double x, double y);
  void puff(double x, double y);
  void hearts(double x, double y, int count);
  void note(double x, double y);
}

class FoxSpring {
  FoxSpring(this.x, this.f, this.z, this.isFace);
  double x;
  double v = 0;
  final double f, z;
  final bool isFace;
}

class FoxLife {
  double blink = 1.6, blinkT = -1, sacc = 1, sx = 0, sy = 0, ear = 2.5, fidget = 5;
  bool dbl = false;
  double calm = 1;
}

class FoxActor {
  FoxActor({this.homeX = 560, this.ground = 628, this.U = 3.1, this.fx}) {
    reset();
  }

  /// Views are created lazily (pure data + paths; no assets).
  final Map<String, FoxView> views = <String, FoxView>{
    'front': FoxView('front'),
    'side': FoxView('side'),
  };
  FoxFxSink? fx;
  double homeX, ground, U;

  /// Extra margin used by [foxStageSpan].
  double edge = 0;

  double t = 0, acc = 0, x = 0, air = 0, vy = 0, vy0 = 0, turnT = 0;
  String view = 'front';
  double dir = 1;
  bool airborne = false;
  late Map<String, FoxSpring> ch;
  final Pose target = <String, double>{};
  Pose act = <String, double>{};
  final Pose J = <String, double>{};
  String? faceLayer;
  double speed = 1;
  List<FoxLayer> layers = <FoxLayer>[];
  Iterator<Object>? script;
  Object wait = 0.0;
  String mood = 'idle', name = 'idle';
  late Mulberry rand;
  Offset? gaze;
  Offset? Function()? look;

  /// Stage marks the scene keeps up to date (e.g. 'letter'), in stage px.
  final Map<String, Offset> marks = <String, Offset>{};

  /// True while a voice line plays: the mouth follows a speech rhythm on
  /// top of whatever the performance is doing.
  bool speaking = false;

  /// Optional real lip-sync: the recording's loudness right now (0 closed …
  /// 1 wide). When set while [speaking], it replaces the synthetic syllable
  /// rhythm on the jaw. Games that don't set it are unaffected.
  double? mouth;
  double _speechEnv = 0, _speechT = 0;
  double lookT = 0;
  late FoxLife life;
  double? _physHy;
  double _physHvy = 0, _physHa = 0, _physTx = 0;
  late FoxLoco loco;
  double spin = 0;
  FoxJumpStyle? airStyle;
  String airView = 'front';
  double flip = 0, airT = 0, airTotal = 0, gUp = 520, gDown = 520, hang = 0;
  double tailPh = 0;
  void Function()? cleanup;

  /// Named moments a scene script has reached (`cue('wave')`). The clip
  /// director reads these to start voice lines on the right frame.
  final Set<String> cues = <String>{};
  void Function(String cue)? onCue;

  /// Physical moments for sound (null = silent, the default): `jump`
  /// (value: height), `flip` (a jump with a flip) and `land` (value: impact
  /// 0…1.2). Hosts that want foley set this (see `ThaloubFoley`).
  void Function(String event, double value)? onFoley;

  void cue(String c) {
    cues.add(c);
    onCue?.call(c);
  }

  void reset() {
    t = 0;
    acc = 0;
    x = homeX;
    view = 'front';
    dir = 1;
    air = 0;
    vy = 0;
    airborne = false;
    turnT = 0;
    ch = <String, FoxSpring>{
      for (final MapEntry<String, List<double>> e in kFoxChannels.entries)
        e.key: FoxSpring(e.value[0], e.value[1], e.value[2],
            RegExp('open|look|jaw|brow|smile|happy').hasMatch(e.key)),
    };
    target.clear();
    act = <String, double>{};
    faceLayer = null;
    speed = 1;
    layers = <FoxLayer>[];
    script = null;
    wait = 0.0;
    mood = 'idle';
    name = 'idle';
    rand = Mulberry(7);
    gaze = null;
    look = null;
    lookT = 0;
    life = FoxLife();
    _physHy = null;
    _physHvy = 0;
    _physHa = 0;
    _physTx = x;
    loco = FoxLoco(this);
    spin = 0;
    airStyle = null;
    aimSide = null;
    aimOn = false;
    aimW = 0;
    externalAir = false;
    tailPh = 0;
    cleanup?.call();
    cleanup = null;
    cues.clear();
    marks.clear();
    speaking = false;
    _speechEnv = 0;
    _speechT = 0;
    J.clear();
    for (final MapEntry<String, List<double>> e in kFoxChannels.entries) {
      J[e.key] = e.value[0];
    }
  }

  // ------------------------------------------------------ performance API

  void pose(Pose p, [double speed = 1]) {
    act.addAll(p);
    this.speed = speed;
  }

  void set(Pose p, [double speed = 1]) {
    act = Map<String, double>.of(p);
    this.speed = speed;
  }

  Pose face(String name, [Pose? extra]) =>
      <String, double>{...?kFoxFaces[name], ...?extra};

  void layer(Pose Function(double t, FoxActor a) fn) {
    dropLayers();
    layers.add(FoxLayer(fn, t));
  }

  /// Adds a layer without dropping the others.
  void addLayer(Pose Function(double t, FoxActor a) fn) => layers.add(FoxLayer(fn, t));

  void dropLayers() {
    for (final FoxLayer l in layers) {
      l.on = false;
    }
  }

  /// Channel targets that put the middle of a paw at (x, y) in view units.
  Pose hand(String side, double x, double y, [double wrist = 0, bool onHead = false]) {
    if (onHead) {
      final Offset N = foxViewData(view).neck;
      final double a = act['headR'] ?? 0;
      final Offset r = rot(x, y, N.dx, N.dy, a);
      x = r.dx + (act['headX'] ?? 0);
      y = r.dy + (act['headY'] ?? 0);
    }
    final int sg = side == 'L' ? 1 : -1;
    ({double u, double l}) r = foxArmIK(view, side, x, y);
    double wx = x, wy = y;
    for (int i = 0; i < 12; i++) {
      final double a = toScreen(sg, r.l) * kRad;
      wx = lerp(wx, x - math.cos(a) * 8, .5);
      wy = lerp(wy, y - math.sin(a) * 8, .5);
      r = foxArmIK(view, side, wx, wy);
    }
    return <String, double>{'arm${side}U': r.u, 'arm${side}L': r.l, 'arm${side}H': wrist};
  }

  void kick(String c, double v) => ch[c]!.v += v;

  /// h = height in view units. gUp / gDown gravity, hang = speed band around
  /// the apex where gravity eases (apex float).
  void jump(double h,
      {double? gUp,
      double? gDown,
      double hang = 0,
      FoxJumpStyle? style,
      String? view,
      double flip = 0}) {
    if (airborne) {
      return;
    }
    airborne = true;
    this.gUp = gUp ?? 520;
    this.gDown = gDown ?? this.gUp;
    this.hang = hang;
    vy = vy0 = math.sqrt(2 * this.gUp * h);
    airStyle = style;
    airView = view ?? this.view;
    this.flip = flip;
    airT = 0;
    spin = 0;
    double y = 0, v = vy, tt = 0;
    while (tt < 4) {
      final double g = v > 0 ? this.gUp : this.gDown;
      v -= g * (this.hang > 0 && v.abs() < this.hang ? .55 : 1) * kFoxStep;
      y += v * kFoxStep;
      tt += kFoxStep;
      if (y <= 0 && v < 0) {
        break;
      }
    }
    airTotal = tt;
    onFoley?.call(flip != 0 ? 'flip' : 'jump', h);
  }

  void flipDir(double d) {
    dir = d;
    turnT = .16;
    kick('squash', -.35);
    kick('tailCurl', -90);
    kick('earBendL', 90);
    kick('earBendR', 90);
  }

  /// Stage position of a point given in head coordinates (last drawn frame).
  Offset headPoint(double x, double y) {
    final FoxView v = views[view]!;
    final Offset p = v.H(x, y);
    return toStage(p.dx, p.dy);
  }

  Offset toStage(double px, double py) {
    final FoxViewData D = foxViewData(view);
    return Offset(x + (px - D.fx) * U * dir, ground - air * U + (py - D.fy) * U);
  }

  Offset fromStage(double px, double py) {
    final FoxViewData D = foxViewData(view);
    return Offset((px - x) / (U * dir) + D.fx, (py - ground + air * U) / U + D.fy);
  }

  /// Aimed arm (studio `aim`): reaches one paw for a stage point, measured
  /// from where the shoulder really is. [aimOn] fades it in and out.
  String? aimSide;
  Offset aimTarget = Offset.zero;
  bool aimOn = false;
  double aimW = 0;

  /// Distance (view units) still missing between the paw and the target.
  double aimGap = 0;

  /// When true the host game owns [air] / [vy] / [airborne] (its physics is
  /// the authority); the actor only poses the body for that arc.
  bool externalAir = false;

  void aim(String side, Offset stagePoint) {
    if (aimSide != side) {
      aimW = 0;
    }
    aimSide = side;
    aimTarget = stagePoint;
    aimOn = true;
  }

  /// Host-physics landing: the same impact kicks as a scripted jump.
  void landExternal(double impactVy) {
    vy = impactVy;
    _land();
  }

  void _land() {
    final double mv = clamp01(loco.v.abs() / 300);
    final double hit = clampTo(-vy / 190, 0, 1.2) *
        (airStyle != null ? .7 * airStyle!.landK : 1) *
        (1 - .4 * mv);
    air = 0;
    vy = 0;
    airborne = false;
    spin = 0;
    airStyle = null;
    kick('squash', -3.6 * hit);
    kick('hipY', 190 * hit);
    kick('headY', 75 * hit);
    kick('earBendL', 420 * hit);
    kick('earBendR', 420 * hit);
    kick('tailCurl', -150 * hit);
    kick('armLU', -170 * hit);
    kick('armRU', -170 * hit);
    if (hit > .35) {
      fx?.dust(x, ground, hit);
    }
    onFoley?.call('land', hit);
  }

  void release() {
    final String? s = aimSide;
    if (s == null) {
      return;
    }
    for (final String k in <String>['U', 'L', 'S', 'H']) {
      final String n = 'arm$s$k';
      ch[n]!
        ..x = J[n]!
        ..v = 0;
    }
    aimSide = null;
  }

  bool turn(String view, [double dir = 1]) {
    if (this.view == view && this.dir == (view == 'front' ? 1 : dir)) {
      return false;
    }
    this.view = view;
    this.dir = view == 'front' ? 1 : dir;
    turnT = .22;
    kick('squash', -.55);
    kick('earBendL', 160);
    kick('earBendR', 160);
    kick('tailCurl', -120);
    return true;
  }

  void play(String perfName, [Object? arg]) {
    final FoxPerf? P = kFoxPerfs[perfName];
    if (P == null) {
      return;
    }
    if (P.mood) {
      mood = perfName;
    }
    cleanup?.call();
    cleanup = null;
    release();
    name = perfName;
    act = <String, double>{};
    speed = 1;
    dropLayers();
    look = null;
    loco.noFace = false;
    life.calm = P.calm ?? .35;
    script = _wrap(P, arg).iterator;
    wait = 0.0;
  }

  Iterable<Object> _wrap(FoxPerf P, Object? arg) sync* {
    loco.release();
    if (!P.keepMomentum) {
      yield* loco.halt();
    }
    if (!P.side && view != 'front') {
      turn('front');
      yield .12;
    }
    if (!P.anywhere && (x - homeX).abs() > 24) {
      yield* foxWalkTo(this, homeX, 'walk');
    }
    life.calm = P.calm ?? .35;
    yield* P.run(this, arg);
    if (!P.mood) {
      name = mood;
      act = <String, double>{};
      speed = 1;
      dropLayers();
      final FoxPerf M = kFoxPerfs[mood]!;
      life.calm = M.calm ?? .35;
      yield* M.run(this, null);
    }
  }

  /// True while a non-mood performance is still running.
  bool get busy => name != mood;

  void update(double dt) {
    acc += math.min(dt, .1);
    while (acc >= kFoxStep) {
      acc -= kFoxStep;
      tick();
    }
  }

  void tick() {
    const double dt = kFoxStep;
    t += dt;
    // Run the script.
    if (script != null) {
      final Object w = wait;
      if (w is bool Function()) {
        if (w()) {
          wait = 0.0;
        }
      } else {
        wait = (w as double) - dt;
      }
      int guard = 0;
      while (script != null && wait is double && (wait as double) <= 0 && guard++ < 20) {
        if (!script!.moveNext()) {
          script = null;
          break;
        }
        final Object r = script!.current;
        wait = r;
        if (r is num) {
          wait = r <= 0 ? dt / 2 : r.toDouble();
        }
      }
    }
    // Targets: rest <- performance <- chosen face.
    final Pose T = target;
    for (final MapEntry<String, List<double>> e in kFoxChannels.entries) {
      T[e.key] = e.value[0];
    }
    T.addAll(act);
    if (faceLayer != null) {
      T.addAll(kFoxFaces[faceLayer]!);
    }
    if (view == 'side') {
      final double lx = T['lookX'] ?? 0;
      T['lookX'] = lx != 0 ? lx : .25;
    }
    _idleLife(T, dt);
    loco.update(T, dt);
    // Weight in the air.
    if (airborne) {
      airT += dt;
      if (!externalAir) {
        final double g = vy > 0 ? gUp : gDown;
        final double ge = hang > 0 && vy.abs() < hang ? g * .55 : g;
        vy -= ge * dt;
        air += vy * dt;
      }
      final double sp = vy;
      if (airStyle != null) {
        foxAirPose(this, T);
      } else {
        T['squash'] = T['squash']! + clampTo(sp.abs() / 190, 0, 1) * .13;
        T['footLY'] = (T['footLY'] ?? 0) - clamp01(air / 18) * 9;
        T['footRY'] = (T['footRY'] ?? 0) - clamp01(air / 18) * 5;
        T['footLR'] = T['footLR']! + clampTo(sp / 130, -1, 1) * -14;
        T['footRR'] = T['footRR']! + clampTo(sp / 130, -1, 1) * 14;
      }
      if (!externalAir && air <= 0 && vy < 0) {
        _land();
      }
    }
    // Springs.
    for (final MapEntry<String, FoxSpring> e in ch.entries) {
      final FoxSpring c = e.value;
      final double w = 2 * math.pi * c.f * (c.isFace ? math.max(1, speed) : speed);
      final double ww = math.min(w, 75);
      c.v += (ww * ww * (T[e.key]! - c.x) - 2 * c.z * ww * c.v) * dt;
      c.x += c.v * dt;
    }
    for (final MapEntry<String, FoxSpring> e in ch.entries) {
      J[e.key] = e.value.x;
    }
    // Locomotion writes on top of the springs, so planted feet never lag.
    loco.direct(J, airborne);
    // Additive layers fade in and out.
    for (final FoxLayer l in layers) {
      l.env = clamp01(l.env + (l.on ? dt / .16 : -dt / .2));
      final Pose add = l.fn(t - l.t0, this);
      for (final MapEntry<String, double> e in add.entries) {
        J[e.key] = (J[e.key] ?? 0) + e.value * l.env;
      }
    }
    layers = layers.where((FoxLayer l) => l.on || l.env > 0).toList();
    _aimArm(J, dt);
    // Speech: syllable rhythm on the jaw, with small head and brow beats.
    _speechEnv = clamp01(_speechEnv + (speaking ? dt / .07 : -dt / .14));
    _speechT = speaking ? _speechT + dt : 0;
    if (_speechEnv > 0) {
      final double st = _speechT + .12;
      final double m = mouth != null
          ? clamp01(mouth!)
          : clamp01((math.sin(st * 11.3) * math.sin(st * 4.1 + 1.2)).abs() + .25 * math.sin(st * 7.7).abs());
      final double e = _speechEnv;
      J['jaw'] = lerp(J['jaw']!, m * .78 - .12, e);
      J['pucker'] = J['pucker']! + math.max(0, math.sin(st * 3.7)) * .3 * m * e;
      J['headY'] = J['headY']! - m * 1.0 * e;
      J['headQ'] = J['headQ']! + m * .02 * e;
      J['browYL'] = J['browYL']! - m * .8 * e;
      J['browYR'] = J['browYR']! - m * .8 * e;
    }
    // Secondary motion: ears and tail react to how the head and hips move.
    final double headY = -air + J['hipY']! + J['headY']!;
    final double headA = J['headR']! + J['lean']! + J['bend']!;
    if (_physHy != null) {
      final double vY = (headY - _physHy!) / dt;
      final double ay = clampTo((vY - _physHvy) / dt, -2500, 2500);
      final double va = clampTo((headA - _physHa) / dt, -260, 260);
      final double vx = clampTo((x - _physTx) / dt / U * dir, -90, 90);
      ch['earBendL']!.v += (-ay * .16 - va * .9) * dt * 9;
      ch['earBendR']!.v += (-ay * .16 + va * .9) * dt * 9;
      ch['tailCurl']!.v += (vY * .55 + vx * .35 - va * .25) * dt * 9;
      ch['tail']!.v += (vY * .22) * dt * 9;
      _physHvy = vY;
    }
    _physHy = headY;
    _physHa = headA;
    _physTx = x;
    // The tail is never fully still: a slow travelling wave, faster when
    // he is pleased.
    final double joy = clamp01(J['smile']!) * .5 + clamp01(J['spark']!) * .5;
    tailPh += dt * (1.5 + joy * 1.6);
    final double amp = 2.2 + joy * 1.8;
    J['tailW1'] = J['tailW1']! + math.sin(tailPh) * amp * .55;
    J['tailW2'] = J['tailW2']! + math.sin(tailPh - .9) * amp;
    J['tailW3'] = J['tailW3']! + math.sin(tailPh - 1.8) * amp * 1.35;
    if (turnT > 0) {
      turnT -= dt;
    }
  }

  /// Studio `aimArm`: point one paw at [aimTarget], measured from where the
  /// shoulder really is this frame; stretches up to 38 % when it must.
  void _aimArm(Pose J, double dt) {
    final String? side = aimSide;
    if (side == null) {
      return;
    }
    aimW = clamp01(aimW + (aimOn ? dt / .2 : -dt / .25));
    if (aimW <= 0) {
      aimSide = null;
      return;
    }
    final double w = aimW * aimW * (3 - 2 * aimW);
    final int sg = side == 'L' ? 1 : -1;
    final FoxViewData D = foxViewData(view);
    final ArmData A = D.arm(side);
    final Offset S = views[view]!.T(A.s.dx + (J['sh$side'] ?? 0), A.s.dy);
    final Offset t = fromStage(aimTarget.dx, aimTarget.dy);
    final double dx = t.dx - S.dx, dy = t.dy - S.dy;
    final double d = math.sqrt(dx * dx + dy * dy);
    final double need = d - 8, full = A.l1 + A.l2;
    final double bend = math.acos(clamp01(need / full)) / kRad;
    final double dirA = math.atan2(dy, dx) / kRad -
        J['lean']! -
        J['bend']! * clampTo((104 - A.s.dy) / 60, 0, 1.4);
    double an = sg > 0 ? 90 - dirA : dirA - 90;
    while (an > 240) {
      an -= 360;
    }
    while (an <= -120) {
      an += 360;
    }
    J['arm${side}U'] = lerp(J['arm${side}U']!, an - bend, w);
    J['arm${side}L'] = lerp(J['arm${side}L']!, an + bend, w);
    J['arm${side}S'] = lerp(J['arm${side}S']!, clampTo(need / full - 1, 0, .38), w);
    J['arm${side}H'] = J['arm${side}H']! * (1 - w);
    J['paw'] = lerp(J['paw']!, .5, w);
    aimGap = math.max(0, need - full * (1 + J['arm${side}S']!));
  }

  void _idleLife(Pose T, double dt) {
    final FoxLife L = life;
    final bool asleep = name == 'sleep';
    final double br = math.sin(t * (asleep ? 1.45 : 2.15));
    T['breath'] = T['breath']! + br * (asleep ? 1.15 : .6);
    T['hipY'] = T['hipY']! + br * (asleep ? .8 : .35);
    T['headY'] = T['headY']! + math.sin(t * (asleep ? 1.45 : 2.15) - .7) * (asleep ? 1 : .45);
    T['armLU'] = T['armLU']! + br * 1.3;
    T['armRU'] = T['armRU']! + br * 1.3;
    // Blinking, with the odd double blink.
    L.blink -= dt;
    if (L.blink <= 0) {
      L.blinkT = 0;
      if (L.dbl) {
        L.dbl = false;
        L.blink = 1.8 + rand() * 3.4;
      } else if (rand() < .22) {
        L.dbl = true;
        L.blink = .26;
      } else {
        L.blink = 1.8 + rand() * 3.4;
      }
    }
    if (L.blinkT >= 0) {
      L.blinkT += dt;
      if (L.blinkT < .085) {
        T['openL'] = math.min(T['openL']!, 0);
        T['openR'] = math.min(T['openR']!, 0);
        T['browYL'] = T['browYL']! + .6;
        T['browYR'] = T['browYR']! + .6;
      } else {
        L.blinkT = -1;
      }
    }
    // Small eye darts.
    L.sacc -= dt;
    if (L.sacc <= 0) {
      L.sacc = .7 + rand() * 1.9;
      final bool still = rand() < .4;
      L.sx = still ? 0 : (rand() - .5) * .7;
      L.sy = still ? 0 : (rand() - .5) * .45;
    }
    if (!asleep) {
      T['lookX'] = T['lookX']! + L.sx * L.calm;
      T['lookY'] = T['lookY']! + L.sy * L.calm;
    }
    // Ear flicks.
    L.ear -= dt;
    if (L.ear <= 0) {
      L.ear = 2.2 + rand() * 4;
      final String side = rand() < .5 ? 'L' : 'R';
      kick('ear$side', asleep ? 140 : 260);
      kick('earBend$side', -180);
    }
    // Attention: a scripted look target wins, otherwise follow the gaze.
    Offset? g = look?.call();
    double w = 1;
    if (g == null && gaze != null && t - lookT < 2.6 && L.calm > .6) {
      g = gaze;
      w = .85;
    }
    if (g != null && view == 'front' && !asleep) {
      final Offset p = fromStage(g.dx, g.dy);
      final double dx = clampTo((p.dx - 95) / 55, -1, 1), dy = clampTo((p.dy - 26) / 45, -1, 1);
      T['lookX'] = dx * w;
      T['lookY'] = dy * w;
      T['yaw'] = T['yaw']! + dx * .85 * w;
      T['pitch'] = T['pitch']! + dy * .7 * w;
      T['headR'] = T['headR']! + dx * 4.5 * w;
      T['bend'] = T['bend']! + dx * 2.5 * w;
    }
  }

  /// Paints the character at its stage position. The canvas is in stage px.
  void paint(Canvas canvas) {
    final FoxView v = views[view]!;
    final FoxViewData D = foxViewData(view);
    final double tk = turnT > 0 ? 1 - math.sin(math.pi * clamp01(turnT / .22)) * .22 : 1;
    canvas.save();
    canvas.translate(x, ground - air * U);
    if (spin != 0) {
      canvas.translate(0, -55 * U);
      canvas.rotate(spin * kRad);
      canvas.translate(0, 55 * U);
    }
    canvas.scale(U * dir * tk, U);
    canvas.translate(-D.fx, -D.fy);
    v.draw(canvas, J);
    canvas.restore();
  }

  /// Ground shadow under the actor, in stage px.
  void paintShadow(Canvas canvas) {
    final double k = clampTo(1 - air / 70, .35, 1);
    final double s = U / 3.1;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x - 6 * dir * s, ground),
        width: 2 * 112 * k * s,
        height: 2 * 15 * k * s,
      ),
      Paint()..color = Color.fromRGBO(60, 30, 80, .22 * k),
    );
  }
}
