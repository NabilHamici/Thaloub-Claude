import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'thaloob_controller.dart';
import 'thaloob_rig.dart';

/// Code puppet driven by Claude's hierarchical SVG rig (`thaloob_rig.dart`).
class CodeThaloobController extends ChangeNotifier
    implements ThaloobController {
  CodeThaloobController({
    required TickerProvider vsync,
    this.reduceMotion = false,
  }) {
    _ticker = vsync.createTicker(_onTick)..start();
    joints = ThaloobJoints();
    scene = ThaloobScene();
    if (reduceMotion) {
      _ticker.stop();
    }
  }

  final bool reduceMotion;
  late final Ticker _ticker;
  late ThaloobJoints joints;
  late ThaloobScene scene;

  ThaloobState _state = ThaloobState.idle;
  ThaloobProp _prop = ThaloobProp.none;
  Offset? _lookPoint;
  final StreamController<ThaloobEvent> _events =
      StreamController<ThaloobEvent>.broadcast();

  int _gen = 0;
  Duration _lastElapsed = Duration.zero;
  double _viewFade = 1; // opacity of active view
  String _fadeFrom = 'front';

  /// Matrices for the active view (updated each tick).
  Map<String, Matrix4> parts = <String, Matrix4>{};

  double get viewFade => _viewFade;
  String get fadeFrom => _fadeFrom;

  @override
  ThaloobState get state => _state;

  @override
  ThaloobProp get prop => _prop;

  @override
  Offset? get lookPoint => _lookPoint;

  @override
  Stream<ThaloobEvent> get events => _events.stream;

  /// Idle path extents plus wave-arm / wag-tail overhang (art units).
  /// Right edge stays tight so empty viewBox margin does not push him into cards.
  static final Rect kVisibleBounds = Rect.fromLTRB(-10, -6, 152, 152);

  static const Offset kFeetAnchor = Offset(94, 150);
  static const Offset kHeadAnchor = Offset(95, 28);

  @override
  Rect get visibleBounds => kVisibleBounds;

  @override
  Offset get feetAnchor => kFeetAnchor;

  @override
  Offset get headAnchor => kHeadAnchor;

  void _onTick(Duration elapsed) {
    final double dt = reduceMotion
        ? 0
        : math.min(0.05, (elapsed - _lastElapsed).inMicroseconds / 1e6);
    _lastElapsed = elapsed;
    if (dt <= 0 && !reduceMotion) {
      return;
    }
    scene.t += dt;

    final ThaloobJoints target = ThaloobJoints();
    applyPose(scene.pose, scene.t, target, scene);

    // Auto blink pulse (~every 3.8s)
    if (!reduceMotion) {
      final double bt = (scene.t % 3.8);
      final double ab = bt < 0.16 ? math.sin(bt / 0.16 * math.pi) : 0;
      target.blink = math.max(target.blink, ab);
    }

    if (scene.look != 0) {
      target.lx = scene.look;
      target.hr += scene.look * 5;
    }

    final double blendK = reduceMotion ? 1 : (1 - math.exp(-dt * 18));
    joints.blendFrom(target, blendK);

    // Desired view from pose. Home locks the front face so a pointer
    // on the cards cannot turn him into a side-on tail.
    final String want = scene.lockFront
        ? 'front'
        : (kPoseView[scene.pose] ?? 'front');
    if (want != scene.view && _viewFade >= 1) {
      _fadeFrom = scene.view;
      scene.view = want;
      if (want == 'side' && scene.facing == 0) {
        scene.facing = 1;
      }
      if (want == 'front') {
        scene.facing = 1;
      }
      _viewFade = 0;
    }
    if (_viewFade < 1) {
      _viewFade = math.min(1, _viewFade + dt / 0.12);
    }

    parts = renderParts(scene.view, joints, scene);
    notifyListeners();
  }

  String _poseName(ThaloobState s) {
    return switch (s) {
      ThaloobState.idle => 'idle',
      ThaloobState.enter => 'wave',
      ThaloobState.wave => 'wave',
      ThaloobState.talk => 'talk',
      ThaloobState.run => 'run',
      ThaloobState.jump => 'jumpUp',
      ThaloobState.stumble => 'stumble',
      ThaloobState.cheer => 'cheer',
      ThaloobState.hmm => 'hmm',
      ThaloobState.point => 'point',
      ThaloobState.paint => 'paint',
      ThaloobState.giggle => 'giggle',
    };
  }

  @override
  void play(ThaloobState s, {double? lookAngle, bool loop = false}) {
    _state = s;
    if (lookAngle != null) {
      scene.look = math.cos(lookAngle).sign;
    }
    final String pose = _poseName(s);
    scene.pose = pose;
    if (kPoseView[pose] == 'side') {
      scene.facing = scene.look != 0 ? scene.look : 1;
    }
    if (s == ThaloobState.idle) {
      notifyListeners();
      return;
    }
    if (reduceMotion) {
      if (loop) {
        notifyListeners();
        return;
      }
      _events.add(ThaloobEvent(ThaloobEventKind.finished, state: s));
      _state = ThaloobState.idle;
      scene.pose = 'idle';
      notifyListeners();
      return;
    }
    final int my = ++_gen;
    if (loop) {
      // Hold pose (e.g. Home looping wave) until another play() bumps _gen.
      notifyListeners();
      return;
    }
    final Duration hold = switch (s) {
      ThaloobState.wave ||
      ThaloobState.enter => const Duration(milliseconds: 2200),
      ThaloobState.giggle => const Duration(milliseconds: 1000),
      ThaloobState.talk => const Duration(milliseconds: 1600),
      ThaloobState.cheer => const Duration(milliseconds: 1200),
      ThaloobState.hmm => const Duration(milliseconds: 900),
      ThaloobState.point ||
      ThaloobState.paint => const Duration(milliseconds: 1100),
      _ => const Duration(milliseconds: 800),
    };
    Future<void>.delayed(hold, () {
      if (my != _gen) {
        return;
      }
      _events.add(ThaloobEvent(ThaloobEventKind.finished, state: s));
      _state = ThaloobState.idle;
      scene.pose = 'idle';
      scene.look = 0;
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  Future<void> reactToTarget(Offset target, {double radius = 24}) async {
    // target in hero-local widget space (same as fitSize).
    final int my = ++_gen;
    scene.busy = true;
    final double dir = target.dx >= scene.fitSize.width / 2 ? 1 : -1;
    final bool side = (target.dx - scene.fitSize.width / 2).abs() > 55;
    final String view = side ? 'side' : 'front';
    final String arm = side ? 'L' : (dir > 0 ? 'L' : 'R');

    scene.look = dir;
    scene.facing = side ? dir : 1;
    if (view != scene.view) {
      _fadeFrom = scene.view;
      scene.view = view;
      _viewFade = 0;
    }
    scene.pose = 'idle';
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (my != _gen) {
      return;
    }

    final ViewPivots d = pivotsFor(view);
    final double u =
        math.min(
          scene.fitSize.width / (scene.view == 'side' ? 142.05 : 143.76),
          scene.fitSize.height / d.fy,
        ) *
        0.96;
    final ArmChain a = arm == 'L' ? d.armL : d.armR;
    final double fac = side ? dir : 1;
    final double sx = scene.fitSize.width / 2 + (a.s.dx - d.fx) * u * fac;
    final double sy = scene.fitSize.height - (d.fy - a.s.dy) * u;
    final double reach = (a.l1 + a.l2 + kHandLen) * u * 0.96;
    final double dx = target.dx - sx;
    final double dy = target.dy - sy;
    final double vd = math.max(1e-3, math.sqrt(dx * dx + dy * dy));
    final Offset contact = Offset(
      target.dx - dx / vd * radius * 0.82,
      target.dy - dy / vd * radius * 0.82,
    );
    final double vc = sy - contact.dy;
    final bool jump = vc > reach * 0.8;

    scene.ik = IkTarget(arm: arm, x: contact.dx, y: contact.dy, w: 0);
    scene.pose = jump ? 'jumpUp' : 'point';
    _state = jump ? ThaloobState.jump : ThaloobState.point;

    const int steps = 12;
    for (int i = 1; i <= steps; i++) {
      if (my != _gen) {
        return;
      }
      scene.ik!.w = i / steps;
      if (jump) {
        final double e = i / steps;
        scene.jy = 40 * e;
        scene.asy = 0.82 + 0.3 * e;
        scene.asx = 1.1 - 0.16 * e;
        scene.tuck = 0.7 + 0.1 * e;
      }
      await Future<void>.delayed(const Duration(milliseconds: 22));
    }
    if (my != _gen) {
      return;
    }
    _events.add(const ThaloobEvent(ThaloobEventKind.contact));
    scene.flick = -20;
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (my != _gen) {
      return;
    }
    for (int i = steps; i >= 0; i--) {
      if (my != _gen) {
        return;
      }
      scene.ik!.w = i / steps;
      if (jump) {
        final double e = 1 - i / steps;
        scene.jy = 40 * (1 - e);
        scene.tuck = 0.8 * (1 - e);
      }
      scene.flick *= 0.7;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    scene.ik = null;
    scene.jy = 0;
    scene.asx = 1;
    scene.asy = 1;
    scene.tuck = 0;
    scene.flick = 0;
    scene.busy = false;
    scene.look = 0;
    scene.pose = 'idle';
    scene.view = 'front';
    scene.facing = 1;
    _state = ThaloobState.idle;
    _events.add(const ThaloobEvent(ThaloobEventKind.landed));
    _events.add(
      const ThaloobEvent(ThaloobEventKind.finished, state: ThaloobState.point),
    );
    notifyListeners();
  }

  @override
  void lookAt(Offset p) {
    // p normalized −1‥1 in hero space, or widget-local — Home passes norm.
    _lookPoint = p;
    scene.look = p.dx.clamp(-1.0, 1.0);
    if (scene.lockFront) {
      notifyListeners();
      return;
    }
    if (scene.look.abs() > 0.55 && scene.pose == 'idle') {
      const String want = 'side';
      if (scene.view != want) {
        _fadeFrom = scene.view;
        scene.view = want;
        _viewFade = 0;
      }
      scene.facing = scene.look >= 0 ? 1 : -1;
    } else if (scene.look.abs() < 0.35 && scene.view == 'side' && !scene.busy) {
      _fadeFrom = scene.view;
      scene.view = 'front';
      scene.facing = 1;
      _viewFade = 0;
    }
    notifyListeners();
  }

  @override
  void clearLook() {
    _lookPoint = null;
    scene.look = 0;
    if (scene.view != 'front' && !scene.busy) {
      _fadeFrom = scene.view;
      scene.view = 'front';
      scene.facing = 1;
      _viewFade = 0;
    }
    notifyListeners();
  }

  @override
  void setProp(ThaloobProp p) {
    _prop = p;
    joints.brush = p == ThaloobProp.brush ? 1 : 0;
    notifyListeners();
  }

  void setFitSize(Size size, {Rect? bounds, Offset? feet}) {
    scene.fitSize = size;
    scene.heroFit = true;
    scene.fitBounds = bounds ?? seatingBounds;
    scene.fitFeet = feet ?? feetAnchor;
  }

  /// Art box from visibleBounds.top → feet (matches [ThaloobStageLayout]).
  Rect get seatingBounds => Rect.fromLTRB(
        visibleBounds.left,
        visibleBounds.top,
        visibleBounds.right,
        feetAnchor.dy,
      );

  /// Home / ThaloobStage: fit [seatingBounds] into [size] with feet at the
  /// bounds-relative point (same formula as [ThaloobStageLayout.resolve]).
  void setStageFit(Size size) {
    setFitSize(size, bounds: seatingBounds, feet: feetAnchor);
  }

  @override
  void dispose() {
    _gen++;
    _ticker.dispose();
    _events.close();
    super.dispose();
  }
}
