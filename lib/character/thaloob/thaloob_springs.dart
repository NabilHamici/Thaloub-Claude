import 'dart:math' as math;

import 'thaloob_rig.dart';

/// Per-channel spring physics ported from the JS `actor.js` spring system.
///
/// Each channel has independent [freq] (Hz) and [damp] (ratio) so body parts
/// settle at different rates: eyes lead, head follows, torso next, ears and
/// tail last. This overlap is what makes the character feel alive.
class SpringChannel {
  SpringChannel(this.rest, this.freq, this.damp)
      : x = rest,
        v = 0;

  final double rest;
  final double freq;
  final double damp;
  double x;
  double v;

  void step(double target, double dt, [double speed = 1]) {
    final double w = 2 * math.pi * freq * speed;
    final double ww = math.min(w, 75);
    v += (ww * ww * (target - x) - 2 * damp * ww * v) * dt;
    x += v * dt;
  }

  void kick(double impulse) => v += impulse;
}

/// Manages all spring channels mapped to [ThaloobJoints] fields.
///
/// Usage: each frame, set targets on a fresh ThaloobJoints, then call
/// [integrate] to spring the actual joints toward those targets.
class ThaloobSpringSystem {
  ThaloobSpringSystem() {
    // Body springs — ported from JS CH table
    _by = SpringChannel(0, 3.2, 0.52);
    _brot = SpringChannel(0, 2.1, 0.68);
    _squashX = SpringChannel(1, 4, 0.38);
    _squashY = SpringChannel(1, 4, 0.38);

    // Head
    _hr = SpringChannel(0, 2.7, 0.6);
    _hx = SpringChannel(0, 3, 0.65);
    _hy = SpringChannel(0, 3.4, 0.55);

    // Ears — low damping for bouncy secondary motion
    _el = SpringChannel(0, 3.6, 0.36);
    _er = SpringChannel(0, 3.9, 0.34);

    // Tail — low freq for slow settle
    _tr = SpringChannel(0, 1.7, 0.5);

    // Eyes — fast springs for snappy eye movement
    _lx = SpringChannel(0, 9, 0.82);
    _ly = SpringChannel(0, 9, 0.82);
    _blink = SpringChannel(0, 9, 0.85);

    // Mouth — fast for speech
    _mouth = SpringChannel(0, 9, 0.72);

    // Arms
    _aLu = SpringChannel(outArm(1, 7), 2.7, 0.62);
    _aLl = SpringChannel(outArm(1, 3), 2.9, 0.52);
    _aLh = SpringChannel(0, 3.6, 0.38);
    _aRu = SpringChannel(outArm(-1, 7), 2.55, 0.62);
    _aRl = SpringChannel(outArm(-1, 3), 2.75, 0.52);
    _aRh = SpringChannel(0, 3.4, 0.38);

    // Legs
    _lgLh = SpringChannel(0, 5, 0.8);
    _lgLk = SpringChannel(0, 5, 0.75);
    _lgLa = SpringChannel(0, 5, 0.7);
    _lgRh = SpringChannel(0, 5, 0.8);
    _lgRk = SpringChannel(0, 5, 0.75);
    _lgRa = SpringChannel(0, 5, 0.7);

    // Accessories
    _brush = SpringChannel(0, 6, 1);
    _flick = SpringChannel(0, 6, 1);
  }

  // Body
  late final SpringChannel _by, _brot, _squashX, _squashY;
  // Head
  late final SpringChannel _hr, _hx, _hy;
  // Ears
  late final SpringChannel _el, _er;
  // Tail
  late final SpringChannel _tr;
  // Eyes
  late final SpringChannel _lx, _ly, _blink;
  // Mouth
  late final SpringChannel _mouth;
  // Arms
  late final SpringChannel _aLu, _aLl, _aLh, _aRu, _aRl, _aRh;
  // Legs
  late final SpringChannel _lgLh, _lgLk, _lgLa, _lgRh, _lgRk, _lgRa;
  // Accessories
  late final SpringChannel _brush, _flick;

  // Secondary motion tracking (previous frame values)
  double _prevHeadY = 0;
  double _prevHeadA = 0;
  double _prevHeadVy = 0;

  /// Integrate all channels toward [target], writing results into [joints].
  void integrate(ThaloobJoints joints, ThaloobJoints target, double dt,
      [double speed = 1]) {
    if (dt <= 0) {
      _copyTargetToJoints(target, joints);
      return;
    }

    _by.step(target.by, dt, speed);
    _brot.step(target.brot, dt, speed);
    _squashX.step(target.sx, dt, speed);
    _squashY.step(target.sy, dt, speed);

    _hr.step(target.hr, dt, speed);
    _hx.step(target.hx, dt, speed);
    _hy.step(target.hy, dt, speed);

    _el.step(target.el, dt, speed);
    _er.step(target.er, dt, speed);

    _tr.step(target.tr, dt, speed);

    _lx.step(target.lx, dt, speed);
    _ly.step(target.ly, dt, speed);
    _blink.step(target.blink, dt, speed);

    _mouth.step(target.mouth, dt, speed);

    _aLu.step(target.aL.u, dt, speed);
    _aLl.step(target.aL.l, dt, speed);
    _aLh.step(target.aL.h, dt, speed);
    _aRu.step(target.aR.u, dt, speed);
    _aRl.step(target.aR.l, dt, speed);
    _aRh.step(target.aR.h, dt, speed);

    _lgLh.step(target.lgL.h, dt, speed);
    _lgLk.step(target.lgL.k, dt, speed);
    _lgLa.step(target.lgL.a, dt, speed);
    _lgRh.step(target.lgR.h, dt, speed);
    _lgRk.step(target.lgR.k, dt, speed);
    _lgRa.step(target.lgR.a, dt, speed);

    _brush.step(target.brush, dt, speed);
    _flick.step(target.flick, dt, speed);

    _writeToJoints(joints);
  }

  /// Secondary motion: ears and tail react to head/hip acceleration.
  /// Call after [integrate], before rendering.
  void secondaryMotion(ThaloobJoints joints, double dt) {
    if (dt <= 0) return;

    final double headY = joints.by + joints.hy;
    final double headA = joints.hr + joints.brot;

    final double vy = (headY - _prevHeadY) / dt;
    final double ay = ((vy - _prevHeadVy) / dt).clamp(-2500, 2500);
    final double va = ((headA - _prevHeadA) / dt).clamp(-260, 260);

    // Ears react to vertical acceleration and head rotation velocity
    _el.v += (-ay * 0.16 - va * 0.9) * dt * 9;
    _er.v += (-ay * 0.16 + va * 0.9) * dt * 9;

    // Tail reacts to vertical velocity and head rotation
    _tr.v += (vy * 0.55 - va * 0.25) * dt * 9;

    _prevHeadVy = vy;
    _prevHeadY = headY;
    _prevHeadA = headA;

    // Write updated ear/tail values back
    joints.el = _el.x;
    joints.er = _er.x;
    joints.tr = _tr.x;
  }

  /// Kick a spring channel with an impulse velocity for reactive motion.
  void kickEars(double impulse) {
    _el.kick(impulse);
    _er.kick(impulse);
  }

  void kickTail(double impulse) => _tr.kick(impulse);
  void kickBody(double impulse) => _by.kick(impulse);
  void kickHead(double impulse) => _hy.kick(impulse);
  void kickSquash(double impulse) {
    _squashX.kick(-impulse * 0.5);
    _squashY.kick(impulse);
  }

  void kickArms(double impulse) {
    _aLu.kick(impulse);
    _aRu.kick(impulse);
  }

  void _writeToJoints(ThaloobJoints j) {
    j.by = _by.x;
    j.brot = _brot.x;
    j.sx = _squashX.x;
    j.sy = _squashY.x;

    j.hr = _hr.x;
    j.hx = _hx.x;
    j.hy = _hy.x;

    j.el = _el.x;
    j.er = _er.x;
    j.tr = _tr.x;

    j.lx = _lx.x;
    j.ly = _ly.x;
    j.blink = _blink.x;
    j.mouth = _mouth.x;

    j.aL.u = _aLu.x;
    j.aL.l = _aLl.x;
    j.aL.h = _aLh.x;
    j.aR.u = _aRu.x;
    j.aR.l = _aRl.x;
    j.aR.h = _aRh.x;

    j.lgL.h = _lgLh.x;
    j.lgL.k = _lgLk.x;
    j.lgL.a = _lgLa.x;
    j.lgR.h = _lgRh.x;
    j.lgR.k = _lgRk.x;
    j.lgR.a = _lgRa.x;

    j.brush = _brush.x;
    j.flick = _flick.x;
  }

  void _copyTargetToJoints(ThaloobJoints src, ThaloobJoints dst) {
    dst.by = src.by;
    dst.brot = src.brot;
    dst.sx = src.sx;
    dst.sy = src.sy;
    dst.hr = src.hr;
    dst.hx = src.hx;
    dst.hy = src.hy;
    dst.el = src.el;
    dst.er = src.er;
    dst.tr = src.tr;
    dst.lx = src.lx;
    dst.ly = src.ly;
    dst.blink = src.blink;
    dst.mouth = src.mouth;
    dst.aL = src.aL.copy();
    dst.aR = src.aR.copy();
    dst.lgL = src.lgL.copy();
    dst.lgR = src.lgR.copy();
    dst.brush = src.brush;
    dst.flick = src.flick;
  }

  /// Snap all springs to their current target (no blending).
  void snapTo(ThaloobJoints target) {
    _by.x = target.by;
    _by.v = 0;
    _brot.x = target.brot;
    _brot.v = 0;
    _squashX.x = target.sx;
    _squashX.v = 0;
    _squashY.x = target.sy;
    _squashY.v = 0;
    _hr.x = target.hr;
    _hr.v = 0;
    _hx.x = target.hx;
    _hx.v = 0;
    _hy.x = target.hy;
    _hy.v = 0;
    _el.x = target.el;
    _el.v = 0;
    _er.x = target.er;
    _er.v = 0;
    _tr.x = target.tr;
    _tr.v = 0;
    _lx.x = target.lx;
    _lx.v = 0;
    _ly.x = target.ly;
    _ly.v = 0;
    _blink.x = target.blink;
    _blink.v = 0;
    _mouth.x = target.mouth;
    _mouth.v = 0;
    _aLu.x = target.aL.u;
    _aLu.v = 0;
    _aLl.x = target.aL.l;
    _aLl.v = 0;
    _aLh.x = target.aL.h;
    _aLh.v = 0;
    _aRu.x = target.aR.u;
    _aRu.v = 0;
    _aRl.x = target.aR.l;
    _aRl.v = 0;
    _aRh.x = target.aR.h;
    _aRh.v = 0;
    _lgLh.x = target.lgL.h;
    _lgLh.v = 0;
    _lgLk.x = target.lgL.k;
    _lgLk.v = 0;
    _lgLa.x = target.lgL.a;
    _lgLa.v = 0;
    _lgRh.x = target.lgR.h;
    _lgRh.v = 0;
    _lgRk.x = target.lgR.k;
    _lgRk.v = 0;
    _lgRa.x = target.lgR.a;
    _lgRa.v = 0;
    _brush.x = target.brush;
    _brush.v = 0;
    _flick.x = target.flick;
    _flick.v = 0;
    _prevHeadY = target.by + target.hy;
    _prevHeadA = target.hr + target.brot;
    _prevHeadVy = 0;
  }
}

/// Idle life system: breathing, varied blinks, eye saccades, ear flicks.
/// Ported from JS `actor.idleLife()`.
class IdleLife {
  IdleLife([int seed = 7]) : _rand = _Mulberry(seed);

  final _Mulberry _rand;

  double _blinkTimer = 1.6;
  double _blinkPhase = -1; // <0 = not blinking
  bool _doubleBlink = false;

  double _saccTimer = 1.0;
  double _saccX = 0;
  double _saccY = 0;

  double _earTimer = 2.5;

  /// How much idle life influences gaze. 1 = full, 0 = suppressed.
  double calm = 1.0;

  /// Apply idle life on top of the [target] joints.
  void apply(
    ThaloobJoints target,
    double dt,
    double t,
    ThaloobSpringSystem springs,
  ) {
    // Breathing
    final double br = math.sin(t * 2.15);
    target.sy += br * 0.006; // subtle breath expansion
    target.by += br * 0.35;
    target.hy += math.sin(t * 2.15 - 0.7) * 0.45;

    // Arm float with breath
    target.aL.u += br * 1.3;
    target.aR.u += br * 1.3;

    // Blinking with occasional double-blinks
    _blinkTimer -= dt;
    if (_blinkTimer <= 0) {
      _blinkPhase = 0;
      if (_doubleBlink) {
        _doubleBlink = false;
        _blinkTimer = 1.8 + _rand() * 3.4;
      } else if (_rand() < 0.22) {
        _doubleBlink = true;
        _blinkTimer = 0.26;
      } else {
        _blinkTimer = 1.8 + _rand() * 3.4;
      }
    }
    if (_blinkPhase >= 0) {
      _blinkPhase += dt;
      if (_blinkPhase < 0.085) {
        target.blink = math.max(target.blink, 1.0);
      } else {
        _blinkPhase = -1;
      }
    }

    // Eye saccades (small random gaze shifts)
    _saccTimer -= dt;
    if (_saccTimer <= 0) {
      _saccTimer = 0.7 + _rand() * 1.9;
      if (_rand() < 0.4) {
        _saccX = 0;
        _saccY = 0;
      } else {
        _saccX = (_rand() - 0.5) * 0.7;
        _saccY = (_rand() - 0.5) * 0.45;
      }
    }
    target.lx += _saccX * calm;
    target.ly += _saccY * calm;

    // Ear flicks
    _earTimer -= dt;
    if (_earTimer <= 0) {
      _earTimer = 2.2 + _rand() * 4;
      if (_rand() < 0.5) {
        springs.kickEars(260);
      } else {
        // One ear only
        if (_rand() < 0.5) {
          springs._el.kick(260);
        } else {
          springs._er.kick(260);
        }
      }
    }
  }
}

/// Seeded PRNG matching the JS `mulberry32`.
class _Mulberry {
  _Mulberry(this._a);
  int _a;

  double call() {
    _a = (_a + 0x6D2B79F5) & 0xFFFFFFFF;
    int t = ((_a ^ (_a >>> 15)) * (1 | _a)) & 0xFFFFFFFF;
    t = (t + ((t ^ (t >>> 7)) * (61 | t))) & 0xFFFFFFFF;
    return ((t ^ (t >>> 14)) & 0xFFFFFFFF) / 4294967296;
  }
}
