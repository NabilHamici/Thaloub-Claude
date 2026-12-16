import 'dart:math' as math;
import 'dart:ui';

import 'fox_actor.dart';
import 'fox_loco.dart';
import 'fox_math.dart';

/// Performances, ported from the studio library
/// (assets/thaloub-source/src/acts.js) plus the Letter ر intro scenes.
///
/// Each is a script: set a pose, wait, set the next; springs do the
/// in-betweens. Pattern used throughout: anticipation -> action ->
/// overshoot/hold -> recovery.
double _sin(double x) => math.sin(x);
double _abs(double x) => x.abs();
double _max(double a, double b) => math.max(a, b);

/// Speech rhythm (syllables) used for talking mouths.
double foxTalkShape(double t) {
  final double syl = _abs(_sin(t * 11.3) * _sin(t * 4.1 + 1.2)) + .25 * _abs(_sin(t * 7.7));
  final double phrase = smooth(-.55, -.2, _sin(t * 1.9) + .35 * _sin(t * 3.3));
  return clamp01(syl * phrase);
}

Pose _p(Map<String, double> m) => m;

Iterable<Object> _forever() sync* {
  for (;;) {
    yield 10.0;
  }
}

// ------------------------------------------------------------ moods

Iterable<Object> _idle(FoxActor a, Object? _) sync* {
  final List<Iterable<Object> Function()> bits = <Iterable<Object> Function()>[
    () sync* {
      a.set(a.face('curious', _p(<String, double>{'headR': 10, 'yaw': -.7, 'lookX': -1, 'bend': -4})));
      yield .9;
      a.pose(_p(<String, double>{'yaw': .8, 'lookX': 1, 'headR': -7, 'bend': 4}));
      yield 1.0;
    },
    () sync* {
      a.set(_p(<String, double>{'pitch': -.8, 'headY': -1.5, 'headR': -4, 'openL': .35, 'openR': .35, 'smile': .5, 'jaw': -.4}));
      a.layer((double t, _) => <String, double>{
            'nose': _abs(_sin(t * 17)) * 1.1,
            'whisk': _sin(t * 17) * 4,
            'headY': -_abs(_sin(t * 8.5)) * .8,
          });
      yield 1.15;
      a.dropLayers();
      a.set(a.face('happy', _p(<String, double>{'headR': 4})));
      yield .5;
    },
    () sync* {
      a.set(_p(<String, double>{'lean': -4, 'bend': -7, 'headR': -11, 'yaw': -1, 'lookX': -1.2, 'lookY': .5, 'tail': 24, 'tailCurl': 20, 'smile': .7}));
      yield .5;
      a.layer((double t, _) => <String, double>{'tail': _sin(t * 8) * 9, 'tailW3': _sin(t * 8 - 1.6) * 14});
      yield 1.1;
      a.dropLayers();
    },
  ];
  int last = -1;
  for (;;) {
    a.set(<String, double>{});
    a.life.calm = 1;
    yield 3.2 + a.rand() * 3;
    int i = (a.rand() * bits.length).floor();
    if (i == last) {
      i = (i + 1) % bits.length;
    }
    last = i;
    a.life.calm = .2;
    yield* bits[i]();
    a.dropLayers();
  }
}

Iterable<Object> _curious(FoxActor a, Object? _) sync* {
  for (;;) {
    a.set(a.face('curious', <String, double>{
      'headR': 13, 'bend': 7, 'lean': 3, 'headX': 1.5, 'yaw': .6, 'lookX': .7, 'hipY': 2, 'tail': 10, 'tailCurl': 24, //
      ...a.hand('L', 122, 62, 15), 'armRU': 12, 'armRL': -42,
    }));
    yield 2.1;
    a.pose(<String, double>{'headQ': -.06, 'headY': 1, 'bend': 11, 'eyeScale': 1.08});
    yield .35;
    a.pose(<String, double>{
      'headR': -12, 'yaw': -.7, 'lookX': -.8, 'bend': -6, 'lean': -2, 'browYL': .4, 'browYR': -2.6, //
      'browAL': 0, 'browAR': -4, 'earL': 12, 'earR': -4, 'perkL': 0, 'perkR': 1,
    });
    yield 2.0;
  }
}

/// Leans in toward the child, ear turned, small encouraging nods.
Iterable<Object> _listening(FoxActor a, Object? _) sync* {
  a.set(a.face('happy', <String, double>{
    'headR': 11, 'bend': 6, 'lean': 3, 'yaw': .45, 'perkL': 1.2, 'earL': -10, 'perkR': .3, //
    'browYL': -1.5, 'browYR': -1.5, 'pupil': 1.15, 'jaw': -.45, 'tailCurl': 12,
  }));
  a.pose(a.hand('L', 128, 34, -20));
  a.pose(<String, double>{'armRU': 10, 'armRL': -38});
  for (;;) {
    yield 1.7;
    a.kick('headY', 38);
    a.kick('headQ', -.5);
    yield .35;
    a.kick('headY', 30);
    yield 1.5;
    a.pose(<String, double>{'headR': 7});
    yield 1.2;
    a.pose(<String, double>{'headR': 12});
  }
}

/// Warm attentive hold facing the child (used between lines).
Iterable<Object> _attentive(FoxActor a, Object? _) sync* {
  for (;;) {
    a.set(a.face('happy', <String, double>{
      'headR': 6, 'bend': 3, 'pupil': 1.12, 'jaw': -.35, 'tailCurl': 14, 'perkL': .6, 'perkR': .4, //
      'armLU': 14, 'armLL': 40, 'armRU': 14, 'armRL': 40,
    }));
    yield 1.4;
    a.kick('headY', 32);
    yield .5;
    a.pose(<String, double>{'headR': -5, 'bend': -2, 'yaw': -.25});
    yield 1.3;
    a.kick('headQ', -.4);
    a.pose(<String, double>{'headR': 8, 'yaw': .2});
    yield 1.1;
  }
}

Iterable<Object> _talking(FoxActor a, Object? _) sync* {
  final List<Pose Function()> gestures = <Pose Function()>[
    () => <String, double>{...a.hand('L', 133, 55, -15), 'armRU': 16, 'armRL': -25, 'headR': 5, 'bend': 3, 'yaw': .3},
    () => <String, double>{...a.hand('R', 53, 55, -15), ...a.hand('L', 133, 55, -15), 'headR': -3, 'bend': -2, 'yaw': -.2, 'browYL': -2, 'browYR': -2},
    () => <String, double>{...a.hand('R', 62, 40, -25), 'armLU': 15, 'armLL': 40, 'headR': -7, 'bend': -4, 'yaw': -.45, 'browYL': -1},
    () => <String, double>{...a.hand('L', 117, 66, 10), ...a.hand('R', 74, 67, 10), 'headR': 7, 'bend': 4, 'happy': .4},
  ];
  a.set(a.face('happy'));
  a.layer((double t, _) => <String, double>{'armLH': _sin(t * 5.2) * 7, 'armRH': _sin(t * 4.4) * 7});
  for (int i = 0;; i++) {
    a.set(a.face('happy', gestures[i % 4]()));
    yield 1.25 + a.rand() * .7;
  }
}

Iterable<Object> _proud(FoxActor a, Object? _) sync* {
  a.set(<String, double>{'hipY': 3, 'squash': -.05, 'headY': 2});
  yield .22;
  a.set(a.face('proud', <String, double>{
    'squash': .035, 'breath': 1.2, 'bend': -3, 'headR': -6, 'pitch': -.75, 'headY': -1, 'frontL': 1, //
    'tail': 24, 'tailCurl': 30, 'footLX': 4, 'footRX': -4,
  }));
  a.pose(a.hand('L', 113, 77, 35));
  a.pose(a.hand('R', 72, 77, 35));
  for (;;) {
    yield 2.0;
    a.pose(<String, double>{'headR': 7, 'yaw': .35, 'openL': 1, 'openR': .05, 'happy': .35});
    yield .55;
    a.pose(<String, double>{'openL': .62, 'openR': .62, 'happy': .65});
    yield 1.6;
    a.pose(<String, double>{'headR': -6, 'yaw': -.3});
  }
}

// ------------------------------------------------------------ moments

/// Notices you, dips, then pops up into a big wave from shoulder to paw.
Iterable<Object> _hello(FoxActor a, Object? _) sync* {
  a.set(a.face('curious', <String, double>{'headR': 8, 'lookX': 0, 'lookY': 0}));
  yield .3;
  yield* _waveIn(a);
  yield 1.4;
  a.set(a.face('joy', <String, double>{'headR': 10, 'bend': 4, 'armLU': 112, 'armLL': 155, 'armRU': 18, 'armRL': 5}));
  yield .8;
  a.dropLayers();
  a.set(a.face('happy', <String, double>{'headR': 3}));
  yield .5;
}

/// Dip, then the big wave (shared by hello / the scene entrances / goodbye).
Iterable<Object> _waveIn(FoxActor a) sync* {
  a.set(<String, double>{'hipY': 8, 'squash': -.09, 'armLU': -5, 'armLL': -25, 'headY': 2, 'openL': .5, 'openR': .5, 'smile': .8}, 1.3);
  yield .2;
  a.set(
      a.face('excited', <String, double>{
        'hipY': -1, 'squash': .05, 'lean': -3, 'bend': -4, 'headR': -9, 'armLU': 118, 'armLL': 168, //
        'armRU': 38, 'armRL': 12, 'tail': 18, 'jaw': .8, 'openL': 1, 'openR': 1, 'blush': .35,
      }),
      1.25);
  a.kick('headY', -40);
  a.layer((double t, _) => <String, double>{
        'armLL': _sin(t * 12) * 24,
        'armLH': _sin(t * 12 - 1.1) * 28,
        'armLU': _sin(t * 12 + .6) * 5,
        'headR': _sin(t * 6) * 2.5,
        'bend': _sin(t * 6 - .4) * 2,
        'tail': _sin(t * 10) * 9,
      });
}

/// Ponders, freezes, then the idea hits him from the toes up.
Iterable<Object> _aha(FoxActor a, Object? _) sync* {
  a.set(a.face('thinking', <String, double>{'headR': -9, 'yaw': -.6, 'bend': -3, 'frontL': 1}));
  a.pose(a.hand('L', 100, 54, -10, true));
  yield 1.15;
  a.pose(a.face('surprised', <String, double>{'lookX': 0, 'lookY': -.2, 'headR': 0, 'yaw': 0, 'jaw': -.6, 'pucker': .2}), 1.4);
  yield .35;
  a.set(<String, double>{
    'hipY': 9, 'squash': -.11, 'headY': 3, 'openL': .2, 'openR': .2, 'smile': .4, 'armLU': 30, 'armLL': 90, //
    'armRU': 30, 'armRL': 90, 'earL': 25, 'earR': 25,
  }, 1.3);
  yield .2;
  final Offset p = a.headPoint(95, -16);
  a.fx?.bulb(p.dx, p.dy - 22);
  a.set(
      a.face('excited', <String, double>{
        'jaw': .95, 'lookY': -1, 'pitch': -.6, 'headR': -5, 'armLU': 150, 'armLL': 183, 'armLH': 0, //
        'armRU': 55, 'armRL': 105, 'tail': 34, 'tailCurl': 26, 'fluff': .12,
      }),
      1.5);
  a.jump(17);
  yield .8;
  yield () => !a.airborne;
  a.pose(<String, double>{'lookX': 0, 'lookY': 0, 'pitch': 0, 'headR': 9, 'smile': 1, 'jaw': .5, 'armLU': 128, 'armLL': 175, 'fluff': 0});
  yield 1.4;
}

/// Wind-up, two rising jumps with confetti, and a proud landing pose.
Iterable<Object> _celebrate(FoxActor a, Object? _) sync* {
  for (final (double h, String f) in <(double, String)>[(22, 'excited'), (40, 'joy')]) {
    a.set(
        a.face('determined', <String, double>{
          'hipY': 13, 'squash': -.13, 'bend': 9, 'headY': 3, 'armLU': -8, 'armLL': -35, 'armRU': -8, //
          'armRL': -35, 'tail': -14, 'earL': 20, 'earR': 20,
        }),
        1.35);
    yield h > 30 ? .34 : .24;
    a.set(
        a.face(f, <String, double>{
          'armLU': 132, 'armLL': 172, 'armRU': 132, 'armRL': 172, 'paw': .6, 'headR': h > 30 ? -8 : 7, //
          'tail': 32, 'tailCurl': 22, 'squash': .03, 'jaw': .9,
        }),
        1.45);
    a.jump(h);
    a.fx?.confetti(a.x - 20, a.ground - 360, h > 30 ? 46 : 20);
    yield .12;
    yield () => !a.airborne;
    yield .08;
  }
  a.set(a.face('joy', <String, double>{
    'bend': -5, 'lean': -3, 'headR': -10, 'armLU': 140, 'armLL': 165, 'armRU': 60, 'armRL': 120, //
    'footLX': 5, 'footRX': -5, 'hipY': 3, 'tail': 25,
  }));
  a.layer((double t, _) => <String, double>{
        'armLL': _sin(t * 13) * 15,
        'armRL': _sin(t * 13 + 1) * 15,
        'tail': _sin(t * 11) * 11,
        'hipY': -_abs(_sin(t * 6.5)) * 2,
      });
  yield 1.5;
}

/// Applause for the child: paws really meet, with a bounce on each clap.
Iterable<Object> _clap(FoxActor a, Object? _) sync* {
  a.set(a.face('excited', <String, double>{'headR': 7, 'frontL': 1}));
  for (int i = 0; i < 4; i++) {
    a.set(a.face('excited', <String, double>{'headR': 7, 'frontL': 1, 'bend': 2, ...a.hand('L', 118, 55, -25), ...a.hand('R', 68, 55, -25)}), 2.1);
    yield .17;
    a.set(a.face('joy', <String, double>{'headR': i.isOdd ? -7 : 8, 'frontL': 1, 'jaw': .55, ...a.hand('L', 95.5, 63, -5), ...a.hand('R', 90.5, 63, -5)}), 2.8);
    yield .14;
    a.kick('hipY', 45);
    a.kick('squash', -.7);
    final Offset p = a.toStage(93, 58);
    a.fx?.spark(p.dx, p.dy, 5);
    yield .06;
  }
  a.set(a.face('proud', <String, double>{'headR': 9, ...a.hand('L', 100, 62, 0), ...a.hand('R', 86, 62, 0), 'frontL': 1}));
  yield 1.0;
}

/// Correct answer: a deep, springy nod and a fist pump.
Iterable<Object> _yes(FoxActor a, Object? _) sync* {
  a.set(a.face('happy', <String, double>{'headR': 0, 'armLU': 55, 'armLL': 150, 'frontL': 0}));
  yield .2;
  for (int i = 0; i < 2; i++) {
    a.set(a.face('excited', <String, double>{'pitch': -.8, 'headY': -2.5, 'headQ': .05, 'squash': .03, 'armLU': 105, 'armLL': 180}), 1.6);
    yield .2;
    a.set(a.face('joy', <String, double>{'pitch': 1, 'headY': 4, 'headQ': -.05, 'hipY': 6, 'squash': -.05, 'armLU': 45, 'armLL': 165, 'bend': 4}), 1.8);
    yield .24;
  }
  final Offset p = a.headPoint(130, 8);
  a.fx?.spark(p.dx, p.dy, 12);
  a.set(a.face('happy', <String, double>{'openL': 0, 'openR': 1, 'headR': 10, 'jaw': .45, 'armLU': 85, 'armLL': 170, 'smile': 1}));
  yield 1.3;
}

// =============================================== Letter ر intro scenes
//
// Stage marks the clip director keeps up to date (actor stage px):
//   'letter' — the letter / word the scene is about.

Offset? _mark(FoxActor a, String k) => a.marks[k];

/// Scene 1 — "Oops!" entrance. Runs in far too eagerly, catches a toe,
/// windmills, belly-slides, sits up dizzy, laughs it off with a sheepish
/// head scratch, notices the child, bounces up and waves. `cue('wave')`
/// fires on the first frame of the wave: that is when the letter and the
/// "This is the letter Ra" line may start.
Iterable<Object> _scene1Entrance(FoxActor a, Object? _) sync* {
  final FoxLoco lo = a.loco;
  final double d = a.dir; // travel direction (-1: entering from the right)
  a.loco.noFace = true;
  a.set(a.face('excited', <String, double>{'jaw': .45}));
  // 1. The run-in. He is in a hurry to meet the child.
  yield* lo.moveTo(a.homeX - d * kScene1TripLead, 'run', true);
  yield .08;
  // 2. Catches a toe.
  lo.coast(900);
  lo.noFace = true;
  final Offset bang = a.headPoint(128, 2);
  a.fx?.bang(bang.dx + 24 * d, bang.dy - 10);
  a.set(
      a.face('surprised', <String, double>{
        'lean': 27, 'bend': 12, 'hipY': 4, 'headR': -14, 'footLX': -15, 'footLY': -3, 'footRX': -22, //
        'footRY': -14, 'footRR': 35, 'fluff': .2, 'tail': 34,
      }),
      1.3);
  a.jump(8, gUp: 700, gDown: 950);
  a.layer((double t, _) => <String, double>{
        'armLU': 80 + _sin(t * 21) * 75,
        'armLL': 105 + _sin(t * 21 - .7) * 85,
        'armRU': 70 + _sin(t * 21 + 2.6) * 70,
        'armRL': 95 + _sin(t * 21 + 1.9) * 80,
      });
  yield () => !a.airborne;
  a.dropLayers();
  // 3. Belly slide.
  a.set(
      a.face('surprised', <String, double>{
        'lean': 34, 'bend': 14, 'hipY': 20, 'squash': -.1, 'headR': -16, 'headY': 8, 'footLX': -17, //
        'footRX': -22, 'footLR': 40, 'footRR': 55, 'armLU': 150, 'armLL': 170, 'armRU': -150, //
        'armRL': -170, 'tail': 40, 'earL': 30, 'earR': 30,
      }),
      1.4);
  yield () => lo.v.abs() < 6;
  lo.release();
  yield .1;
  // 4. Sits up, dazed.
  a.turn('front');
  a.set(
      a.face('surprised', <String, double>{
        'hipY': 26, 'squash': -.12, 'lean': -4, 'headR': 13, 'footLX': 15, 'footRX': -15, 'footLR': -20, //
        'footRR': 20, 'openL': 0, 'openR': 0, 'armLU': 75, 'armLL': 60, 'armRU': 75, 'armRL': 60, //
        'jaw': -.3, 'earL': 45, 'earR': 5, 'tail': -18,
      }),
      1.5);
  a.kick('headY', 80);
  a.fx?.dust(a.x, a.ground, 1);
  yield .4;
  final Offset dz = a.headPoint(95, -6);
  a.fx?.dizzy(dz.dx, dz.dy);
  a.pose(<String, double>{'openL': .8, 'openR': .35, 'jaw': .15, 'browYL': -2, 'browYR': .6, 'pupil': .85}, .8);
  a.layer((double t, _) {
    final double e = _max(0, 1 - t / 1.3);
    return <String, double>{
      'headR': _sin(t * 9) * 11 * e,
      'yaw': _sin(t * 9 + 1.5) * .8 * e,
      'lookX': _sin(t * 13) * e,
      'lookY': math.cos(t * 13) * .8 * e,
    };
  });
  yield .78;
  a.dropLayers();
  // 5. A quick head shake, then he laughs it off, scratching his head.
  a.layer((double t, _) {
    final double e = _max(0, 1 - t / .5);
    return <String, double>{
      'headR': _sin(t * 34) * 9 * e,
      'yaw': _sin(t * 34) * .9 * e,
      'earBendL': _sin(t * 34 - 1) * 26 * e,
      'earBendR': _sin(t * 34 - 1) * 26 * e,
    };
  });
  a.pose(<String, double>{'openL': .15, 'openR': .15, 'jaw': -.2, 'smile': .3}, 1.2);
  yield .4;
  a.dropLayers();
  a.set(
      a.face('joy', <String, double>{
        'hipY': 22, 'squash': -.05, 'footLX': 15, 'footRX': -15, 'footLR': -20, 'footRR': 20, //
        'headR': -9, 'bend': -3, 'jaw': .55, 'blush': 1.1, 'armRU': 30, 'armRL': 50, //
        ...a.hand('L', 118, 18, -30, true),
      }),
      1.2);
  a.layer((double t, _) => <String, double>{
        'headY': -_abs(_sin(t * 13)) * 1.6,
        'jaw': _abs(_sin(t * 13)) * .22,
        'armLH': _sin(t * 19) * 16,
        'armLL': _sin(t * 19 - .6) * 6,
        'tail': _sin(t * 7) * 10,
      });
  yield .75;
  a.dropLayers();
  // 6. Notices the child: a double take, eyes wide, ears up.
  a.set(
      a.face('surprised', <String, double>{
        'hipY': 21, 'footLX': 15, 'footRX': -15, 'footLR': -20, 'footRR': 20, 'headR': 4, //
        'lookX': 0, 'lookY': .05, 'eyeScale': 1.16, 'pupil': 1.25, 'spark': 1, 'jaw': -.1, 'pucker': .35, //
        'armLU': 40, 'armLL': 70, 'armRU': 40, 'armRL': 70, 'blush': .6,
      }),
      1.7);
  a.kick('headY', -34);
  a.kick('earBendL', -200);
  a.kick('earBendR', -200);
  yield .38;
  // 7. Springs to his feet with a happy hop.
  yield* foxLeap(a, style: 'hop', hs: .85);
  // Settle exactly on his mark if the slide fell short or long.
  if ((a.x - a.homeX).abs() > 20) {
    yield* foxWalkTo(a, a.homeX, 'walk');
  }
  // 8. Hello! The dip, then the big wave.
  yield* _waveIn(a);
  a.cue('wave');
  yield 1.0;
  // 9. Presents the letter: turns to it, open paw, then back to the child.
  a.dropLayers();
  a.look = () => _mark(a, 'letter');
  a.set(
      a.face('happy', <String, double>{
        'armRU': 98, 'armRL': 116, 'armRH': -14, 'paw': .35, 'armLU': 28, 'armLL': 66, 'spark': 1, //
        'lean': -2, 'tailCurl': 18,
      }),
      1.2);
  a.kick('headY', -24);
  yield 1.0;
  a.look = null;
  a.set(a.face('happy', <String, double>{'headR': 8, 'bend': 3, 'armRU': 60, 'armRL': 110, 'armRH': -10, 'armLU': 20, 'armLL': 40, 'pupil': 1.12}));
  yield .7;
  a.mood = 'attentive';
}

/// How far before his mark (in travel direction) Thaloub trips, so the slide
/// ends on the mark. Measured with the stepped physics (see tests).
const double kScene1TripLead = 260;

/// Scene 1 present, used when the entrance was skipped (seek / debug).
Iterable<Object> _presentLetter(FoxActor a, Object? _) sync* {
  a.look = () => _mark(a, 'letter');
  a.set(a.face('happy', <String, double>{'armRU': 98, 'armRL': 116, 'armRH': -14, 'paw': .35, 'armLU': 28, 'armLL': 66, 'spark': 1}), 1.2);
  yield 1.2;
  a.look = null;
  a.set(a.face('happy', <String, double>{'headR': 8, 'bend': 3, 'armRU': 60, 'armRL': 110, 'pupil': 1.12}));
  yield .8;
}

/// Scene 2: explains the sound, gesturing between the letter and the child.
Iterable<Object> _explain(FoxActor a, Object? _) sync* {
  a.set(a.face('happy', <String, double>{'armLU': 30, 'armLL': 70}));
  for (int i = 0;; i++) {
    a.look = () => _mark(a, 'letter');
    a.set(
        a.face('happy', <String, double>{
          'armRU': 92, 'armRL': 120, 'armRH': -10, 'paw': .3, ...a.hand('L', 124, 62, -10), //
          'lean': -2, 'browYL': -1.6, 'browYR': -1.6,
        }),
        1.2);
    yield 1.1;
    a.look = null;
    a.set(
        a.face('happy', <String, double>{
          ...a.hand('L', 133, 55, -15), ...a.hand('R', 53, 55, -15), 'headR': i.isEven ? 7 : -5, //
          'bend': i.isEven ? 3 : -2, 'pupil': 1.15, 'spark': .8,
        }),
        1.1);
    yield 1.0;
  }
}

/// Scene 2: one spoken "رَ". [arg] = repetition (0, 1, 2), each acted
/// differently so the three reps never feel copy-pasted.
Iterable<Object> _sayRa(FoxActor a, Object? arg) sync* {
  final int rep = (arg as int?) ?? 0;
  a.mood = 'attentive';
  if (rep == 0) {
    // Presents it: turns to the letter, paw open, a firm nod on the vowel.
    a.look = () => _mark(a, 'letter');
    a.set(a.face('excited', <String, double>{'armRU': 100, 'armRL': 120, 'armRH': -12, 'paw': .4, 'armLU': 24, 'armLL': 60}), 1.3);
    yield .28;
    a.kick('headY', 42);
    a.kick('headQ', -.6);
    yield .5;
    a.look = null;
    a.set(a.face('happy', <String, double>{'headR': 6, 'armRU': 40, 'armRL': 90, 'pupil': 1.15}));
    yield .4;
  } else if (rep == 1) {
    // Says it to the child, then a paw to his ear: "now you!"
    a.set(a.face('excited', <String, double>{'lean': 3, 'bend': 5, 'headR': 6, 'armLU': 20, 'armLL': 50, 'armRU': 20, 'armRL': 50}), 1.3);
    a.kick('headY', 30);
    yield .45;
    a.set(
        a.face('happy', <String, double>{
          'headR': 14, 'bend': 8, 'lean': 4, 'yaw': .5, 'perkL': 1.3, 'earL': -12, 'pupil': 1.2, //
          'jaw': -.5, 'smile': .9, ...a.hand('L', 121, 22, -30, true), 'armRU': 12, 'armRL': -30,
        }),
        1.2);
    yield .8;
  } else {
    // Last one: a joyful bounce with both fists up.
    a.set(a.face('determined', <String, double>{'hipY': 9, 'squash': -.08, 'armLU': 20, 'armLL': 110, 'armRU': 20, 'armRL': 110}), 1.4);
    yield .14;
    a.set(a.face('excited', <String, double>{'hipY': -2, 'squash': .05, 'armLU': 120, 'armLL': 175, 'armRU': 120, 'armRL': 175, 'paw': .5, 'tail': 30, 'tailCurl': 22}), 1.5);
    a.jump(9);
    final Offset p = a.headPoint(95, 4);
    a.fx?.spark(p.dx, p.dy - 30, 9);
    yield .2;
    yield () => !a.airborne;
    a.set(a.face('joy', <String, double>{'headR': 8, 'armLU': 70, 'armLL': 150, 'armRU': 70, 'armRL': 150}));
    yield .6;
  }
}

/// Scene 3 entrance: leans toward the board as it appears, ear perked.
Iterable<Object> _anticipate(FoxActor a, Object? _) sync* {
  a.look = () => _mark(a, 'letter');
  a.set(a.face('curious', <String, double>{'bend': 8, 'lean': 4, 'hipY': 2, 'tail': 10, 'tailCurl': 24, ...a.hand('L', 122, 62, 15), 'armRU': 12, 'armRL': -42}));
  yield .5;
  a.pose(<String, double>{'eyeScale': 1.1, 'headQ': -.05});
  yield* _forever();
}

/// Scene 3: discovers the word — surprise, the idea (bulb + hop), points at
/// the word, then turns back to the child, pleased.
Iterable<Object> _discover(FoxActor a, Object? _) sync* {
  a.look = () => _mark(a, 'letter');
  a.set(
      a.face('surprised', <String, double>{
        'lean': -6, 'bend': -8, 'headY': -2, 'armLU': 105, 'armLL': 148, 'armRU': 105, 'armRL': 148, //
        'paw': .7, 'tail': 38, 'tailCurl': 10, 'fluff': .3,
      }),
      1.8);
  a.kick('headY', -40);
  a.layer((double t, _) => <String, double>{
        'headX': _sin(t * 55) * 1.0 * _max(0, 1 - t / .5),
        'tailW3': _sin(t * 48) * 9 * _max(0, 1 - t / .7),
      });
  yield .4;
  a.dropLayers();
  a.set(<String, double>{'hipY': 9, 'squash': -.11, 'headY': 3, 'openL': .2, 'openR': .2, 'smile': .5, 'armLU': 30, 'armLL': 90, 'armRU': 30, 'armRL': 90, 'earL': 25, 'earR': 25}, 1.3);
  yield .16;
  final Offset p = a.headPoint(95, -16);
  a.fx?.bulb(p.dx, p.dy - 22);
  a.set(a.face('excited', <String, double>{'jaw': .9, 'pitch': -.4, 'headR': -5, 'armLU': 150, 'armLL': 183, 'armRU': 55, 'armRL': 105, 'tail': 34, 'tailCurl': 26, 'fluff': .1}), 1.5);
  a.jump(14);
  yield .3;
  yield () => !a.airborne;
  // Points at the word.
  a.set(a.face('happy', <String, double>{'armRU': 104, 'armRL': 110, 'armRH': -6, 'armLU': 30, 'armLL': 70, 'lean': -3, 'spark': 1, 'fluff': 0}), 1.3);
  yield .85;
  a.look = null;
  a.set(a.face('proud', <String, double>{'headR': 8, 'bend': 3, 'armRU': 70, 'armRL': 112, 'armLU': 20, 'armLL': 40}));
  yield .6;
  a.mood = 'proud';
}

/// Scene 4: "It's your turn!" — leans in to the child with open paws,
/// an encouraging nod and a wink.
Iterable<Object> _yourTurn(FoxActor a, Object? _) sync* {
  a.set(a.face('determined', <String, double>{'hipY': 6, 'squash': -.05, 'armLU': 30, 'armLL': 90, 'armRU': 30, 'armRL': 90}), 1.3);
  yield .2;
  a.set(
      a.face('excited', <String, double>{
        'bend': 6, 'lean': 4, 'headR': 9, 'armLU': 62, 'armLL': 120, 'armLH': -20, 'armRU': 62, //
        'armRL': 120, 'armRH': -20, 'paw': .45, 'jaw': .5, 'smile': 1,
      }),
      1.3);
  a.kick('headY', -32);
  a.layer((double t, _) => <String, double>{'headY': -_abs(_sin(t * 7)) * 1.2 * _max(0, 1 - t / 1.2)});
  yield .75;
  a.pose(<String, double>{'openR': 0, 'openL': 1, 'happy': .3});
  yield .3;
  a.pose(<String, double>{'openR': 1, 'happy': .22});
  yield .4;
  a.mood = 'listening';
}

/// Scene 4: the child's turn — paw cupped to his ear, leaning toward the
/// letter, eyebrows up, listening hard.
Iterable<Object> _earListen(FoxActor a, Object? _) sync* {
  a.look = () => _mark(a, 'letter');
  a.set(
      a.face('happy', <String, double>{
        'bend': 9, 'lean': 4, 'headR': 13, 'perkL': 1.4, 'earL': -14, 'browYL': -2.4, 'browYR': -1.6, //
        'pupil': 1.2, 'jaw': -.5, 'smile': .6, ...a.hand('L', 121, 22, -30, true), 'armRU': 14, 'armRL': -34,
      }),
      1.2);
  yield .9;
  a.look = null;
  a.pose(<String, double>{'headR': 10, 'yaw': .3});
  for (;;) {
    yield .6;
    a.kick('headY', 26);
    yield .7;
  }
}

/// Scene 4: goodbye — the big wave, then a happy hold.
Iterable<Object> _goodbye(FoxActor a, Object? _) sync* {
  a.set(a.face('happy', <String, double>{'headR': 6}));
  yield .1;
  yield* _waveIn(a);
  yield 1.8;
  a.set(a.face('joy', <String, double>{'headR': 10, 'bend': 4, 'armLU': 112, 'armLL': 155, 'armRU': 18, 'armRL': 5}));
  yield .8;
  a.dropLayers();
  a.set(a.face('happy', <String, double>{'headR': 3}));
  yield .5;
}

/// Thaloub Run: the gait (conveyor) does the running; this mood only keeps
/// the act empty so the run cycle, jumps and reactions own the body.
Iterable<Object> _runner(FoxActor a, Object? _) sync* {
  a.set(<String, double>{});
  yield* _forever();
}

/// Thaloub Run finish line: cheering hops until the dock appears.
Iterable<Object> _victory(FoxActor a, Object? _) sync* {
  for (;;) {
    yield* _celebrate(a, null);
    a.set(a.face('joy', <String, double>{'headR': 6, 'armLU': 120, 'armLL': 160, 'armRU': 120, 'armRL': 160}));
    yield .5;
  }
}

// =============================================== Letter س intro scenes
//
// Stage marks the Seen director keeps up to date (actor stage px):
//   'pond'   — where he peers into the water.
//   'letter' — the letter's centre (it follows the letter's leap).
//   'tooth0', 'tooth1', 'tooth2' — top of each tooth, right to left
//            (x, and the y his feet stand on).
//   'fish'   — the leaping fish.
//   'word'   — the word card.

/// Hop from where he stands to stage x [tx], standing on ground [tg] (which
/// may be higher or lower than his current ground). Anticipation, take-off,
/// the style's rise / apex / fall poses on a true ballistic arc, landing.
/// [lift] = apex height above the higher of the two grounds (view units).
Iterable<Object> foxHopTo(
  FoxActor a,
  double tx,
  double tg, {
  String style = 'hop',
  double lift = 22,
  double gUp = 900,
  double gDown = 1150,
  String? landCue,
  bool recover = true,
}) sync* {
  final FoxJumpStyle st = kFoxJumps[style]!;
  final FoxJumpPoses P = a.view == 'side' ? st.side : (st.front ?? st.side);
  a.set(<String, double>{...P.crouch}, 1.35);
  yield st.tAnt;
  a.set(<String, double>{...kFoxFaces[st.face]!});
  a.kick('squash', 2.4);
  a.kick('headY', -45);
  a.kick('earBendL', -260);
  a.kick('earBendR', -260);
  a.kick('tailCurl', 160);
  final double g0 = a.ground, x0 = a.x;
  final double up = _max(0, (g0 - tg) / a.U);
  a.jump(up + lift, gUp: gUp, gDown: gDown, style: st, view: a.view);
  a.fx?.dust(x0, g0, .3);
  // Re-base the arc on the landing ground (same picture this frame).
  a.ground = tg;
  a.air = (tg - g0) / a.U;
  double y = a.air, v = a.vy, T = 0;
  while (T < 4) {
    v -= (v > 0 ? gUp : gDown) * kFoxStep;
    y += v * kFoxStep;
    T += kFoxStep;
    if (y <= 0 && v < 0) {
      break;
    }
  }
  a.airTotal = T;
  double el = 0;
  yield () {
    el += kFoxStep;
    a.x = lerp(x0, tx, clamp01(el / T));
    return !a.airborne;
  };
  a.x = tx;
  a.airStyle = null;
  a.spin = 0;
  if (landCue != null) {
    a.cue(landCue);
  }
  if (!recover) {
    return;
  }
  a.set(<String, double>{...P.land}, 1.5);
  yield st.tLand;
  a.set(<String, double>{...kFoxFaces['happy']!});
  yield .22;
}

/// Path for [_seenRide]: the bowl's riding surface (stage px, entry to tip),
/// the floor y, and where he lands after launching off the tip.
class FoxRide {
  const FoxRide(this.path, this.floor, this.landX);
  final List<Offset> path;
  final double floor, landX;
}

/// Scene 1 — "Something in the pond". Strolls in, stops at the water and
/// peers in (`cue('peek')`), waits for the letter to burst out
/// (`cues: 'leap'`), ducks as it sails over him, whirls round when it lands
/// behind him (`'landed'`), is soaked — a wet-dog shake (`cue('shake')`) —
/// laughs, notices the child and waves (`cue('wave')`), then presents it.
Iterable<Object> _seenArrive(FoxActor a, Object? _) sync* {
  final FoxLoco lo = a.loco;
  a.set(a.face('happy'));
  // 1. Trots in, happy, then slows to the water's edge.
  yield* lo.moveTo(a.homeX, 'run');
  yield () => !lo.on;
  // 2. Peers into the pond: lean, sniff.
  a.look = () => _mark(a, 'pond');
  a.set(
      a.face('curious', <String, double>{
        'lean': 13, 'bend': 11, 'headR': 12, 'hipY': 5, 'tail': 16, 'tailCurl': 22, 'pupil': 1.15, //
        'armLU': 25, 'armLL': 40, 'armRU': -25, 'armRL': -40,
      }),
      1.1);
  a.cue('peek');
  yield .35;
  a.layer((double t, _) => <String, double>{
        'nose': _abs(_sin(t * 17)) * 1.1,
        'whisk': _sin(t * 17) * 4,
        'headY': -_abs(_sin(t * 8.5)) * .8,
      });
  yield () => a.cues.contains('leap');
  a.dropLayers();
  // 3. It bursts out right under his nose: he ducks, paws over his head,
  // eyes following it over the top.
  final Offset bang = a.headPoint(128, 2);
  a.fx?.bang(bang.dx + 20 * a.dir, bang.dy - 16);
  a.look = () => _mark(a, 'letter');
  a.set(
      a.face('surprised', <String, double>{
        'hipY': 24, 'squash': -.15, 'lean': -12, 'bend': -9, 'headR': -10, 'fluff': .45, 'tail': 40, //
        'earL': -14, 'earR': -14, 'armLU': 160, 'armLL': 150, 'armRU': -160, 'armRL': -150,
      }),
      1.9);
  a.kick('headY', 70);
  yield () => a.cues.contains('landed');
  // 4. Whirls round to look at it.
  a.flipDir(-1);
  a.set(
      a.face('surprised', <String, double>{
        'hipY': 6, 'lean': -6, 'bend': -5, 'headR': -6, 'eyeScale': 1.15, 'fluff': .25, 'tail': 30, //
        'armLU': 60, 'armLL': 90, 'armRU': -60, 'armRL': -90,
      }),
      1.5);
  a.kick('headY', -40);
  yield .4;
  // 5. Soaked: droops, then the wet-dog shake from the head to the tail.
  a.turn('front');
  yield .12;
  a.look = null;
  a.set(
      a.face('sad', <String, double>{
        'hipY': 4, 'earL': 44, 'earR': 40, 'tail': -18, 'tailCurl': -10, 'smile': -.3, //
        'armLU': 12, 'armLL': 18, 'armRU': 12, 'armRL': 18, 'openL': .55, 'openR': .55,
      }),
      1.3);
  yield .3;
  a.cue('shake');
  a.set(a.face('determined', <String, double>{'openL': 0, 'openR': 0, 'smile': .2, 'hipY': 6, 'armLU': 20, 'armLL': 30, 'armRU': 20, 'armRL': 30}), 1.6);
  a.layer((double t, _) {
    final double e = _max(0, 1 - t / .8) * smooth(0, .08, t);
    return <String, double>{
      'headR': _sin(t * 38) * 15 * e,
      'yaw': _sin(t * 38) * .95 * e,
      'bend': _sin(t * 38 - .7) * 6 * e,
      'lean': _sin(t * 38 - 1.2) * 4 * e,
      'earBendL': _sin(t * 38 - 1) * 40 * e,
      'earBendR': _sin(t * 38 - 1) * 40 * e,
      'tail': _sin(t * 38 - 2) * 26 * e,
      'tailW3': _sin(t * 38 - 2.5) * 22 * e,
      'fluff': .5 * e,
    };
  });
  yield .8;
  a.dropLayers();
  // 6. Laughs it off.
  a.set(a.face('joy', <String, double>{'headR': -8, 'bend': -3, 'blush': 1.1, 'jaw': .6, 'armLU': 30, 'armLL': 70, ...a.hand('R', 74, 67, 10)}), 1.2);
  a.layer((double t, _) => <String, double>{
        'headY': -_abs(_sin(t * 13)) * 1.6,
        'jaw': _abs(_sin(t * 13)) * .22,
        'tail': _sin(t * 7) * 10,
      });
  yield .5;
  a.dropLayers();
  // 7. Notices the child: eyes wide, ears up — then the big wave.
  a.set(a.face('surprised', <String, double>{'headR': 4, 'eyeScale': 1.14, 'pupil': 1.25, 'spark': 1, 'jaw': -.1, 'pucker': .3, 'blush': .5}), 1.7);
  a.kick('headY', -30);
  yield .22;
  yield* _waveIn(a);
  a.cue('wave');
  yield 1.0;
  // 8. Presents the letter: turns to it, open paw, then back to the child.
  a.dropLayers();
  a.look = () => _mark(a, 'letter');
  a.set(
      a.face('happy', <String, double>{
        'armRU': 98, 'armRL': 116, 'armRH': -14, 'paw': .35, 'armLU': 28, 'armLL': 66, 'spark': 1, 'lean': -2,
      }),
      1.2);
  a.kick('headY', -24);
  yield 1.0;
  a.look = null;
  a.set(a.face('happy', <String, double>{'headR': 8, 'bend': 3, 'armRU': 60, 'armRL': 110, 'armLU': 20, 'armLL': 40, 'pupil': 1.12}));
  yield .5;
  a.mood = 'attentive';
}

/// Scene 3 — one tooth, one sound. [arg] = tooth (0 right … 2 left). Each
/// landing is acted differently; `cue('land<i>')` fires on touch-down, so
/// the tooth's «سَ» rings out the moment his feet hit it.
Iterable<Object> _seenHop(FoxActor a, Object? arg) sync* {
  final int i = (arg as int?) ?? 0;
  a.mood = 'attentive';
  final Offset? m = _mark(a, 'tooth$i');
  if (m == null) {
    return;
  }
  if (a.view != 'front') {
    a.turn('front');
    yield .14;
  }
  if (i == 0) {
    // Sizes up the tall tooth, rubs his paws, then a heroic leap.
    a.look = () => m;
    a.set(a.face('determined', <String, double>{'bend': 5, 'headR': -8, 'hipY': 5, ...a.hand('L', 100, 66, -10), ...a.hand('R', 86, 66, -10)}), 1.2);
    a.layer((double t, _) => <String, double>{'armLH': _sin(t * 22) * 10, 'armRH': -_sin(t * 22) * 10});
    yield .45;
    a.dropLayers();
    a.look = null;
    yield* foxHopTo(a, m.dx, m.dy, style: 'big', lift: 24, gUp: 1300, gDown: 1500, landCue: 'land0', recover: false);
    // Teeters on the narrow top, windmilling, then finds his balance.
    a.set(a.face('surprised', <String, double>{'hipY': 10, 'squash': -.1, 'armLU': 100, 'armLL': 120, 'armRU': 100, 'armRL': 120, 'jaw': .4}), 1.4);
    a.layer((double t, _) {
      final double e = _max(0, 1 - t / .85);
      return <String, double>{
        'lean': _sin(t * 14) * 8 * e,
        'bend': _sin(t * 14 - .5) * 5 * e,
        'armLU': _sin(t * 14 + 1) * 34 * e,
        'armRU': -_sin(t * 14 + 1) * 34 * e,
        'headR': -_sin(t * 14) * 6 * e,
        'tail': _sin(t * 14 - 1) * 18 * e,
      };
    });
    yield .75;
    a.dropLayers();
    a.set(a.face('excited', <String, double>{'headR': 6, 'armLU': 70, 'armLL': 150, 'armRU': 70, 'armRL': 150, 'paw': .4}), 1.3);
  } else if (i == 1) {
    // A neat hop across, landing with one paw thrown up.
    a.look = () => m;
    yield .1;
    a.look = null;
    yield* foxHopTo(a, m.dx, m.dy, style: 'hop', lift: 22, gUp: 1000, gDown: 1300, landCue: 'land1', recover: false);
    a.set(a.face('joy', <String, double>{'hipY': 9, 'squash': -.09, 'headR': -7, 'armLU': 130, 'armLL': 170, 'armRU': 25, 'armRL': 45, 'tail': 26}), 1.4);
    final Offset p = a.headPoint(95, 4);
    a.fx?.spark(p.dx, p.dy - 30, 7);
  } else {
    // The last one: a bigger bounce, both fists up.
    a.look = () => m;
    yield .1;
    a.look = null;
    yield* foxHopTo(a, m.dx, m.dy, style: 'hop', lift: 30, gUp: 1000, gDown: 1300, landCue: 'land2', recover: false);
    a.set(a.face('excited', <String, double>{'hipY': 9, 'squash': -.08, 'armLU': 125, 'armLL': 178, 'armRU': 125, 'armRL': 178, 'paw': .5, 'tail': 32, 'tailCurl': 24}), 1.5);
    final Offset p = a.headPoint(95, 4);
    a.fx?.spark(p.dx, p.dy - 30, 10);
  }
  yield .35;
  // Says it to the child: a firm nod on the vowel.
  a.kick('headY', 40);
  a.kick('headQ', -.5);
  yield .5;
  a.set(a.face('happy', <String, double>{'headR': i.isEven ? 7 : -6, 'bend': i.isEven ? 3 : -2, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90, 'pupil': 1.15}));
  yield* _forever();
}

/// Scene 3 finale — the bowl is a halfpipe. Looks down it, drops in
/// (`cue('ride')`), rides the curve (body tilted to the surface), launches
/// off the tip with a backflip and lands on the floor: "ta-da!"
/// (`cue('tada')`).
Iterable<Object> _seenRide(FoxActor a, Object? arg) sync* {
  final FoxRide r = arg! as FoxRide;
  final List<Offset> p = r.path;
  a.mood = 'attentive';
  a.turn('side', -1);
  yield .16;
  // 1. Peeks over the edge into the bowl, rubbing his paws: wheee time.
  a.look = () => p[p.length ~/ 2];
  a.set(a.face('excited', <String, double>{'bend': 9, 'lean': 9, 'headR': 9, 'hipY': 6, 'tail': 22, 'armLU': 40, 'armLL': 80, 'armRU': -40, 'armRL': -80}), 1.2);
  yield .5;
  a.look = null;
  // 2. Drops in.
  yield* foxHopTo(a, p.first.dx, p.first.dy, style: 'hop', lift: 10, gUp: 1000, gDown: 1400, recover: false);
  a.cue('ride');
  // 3. Rides the curve.
  a.set(
      a.face('joy', <String, double>{
        'hipY': 14, 'squash': -.06, 'lean': 4, 'bend': 3, 'jaw': .85, 'earL': 30, 'earR': 30, //
        'tail': 34, 'tailCurl': -10, 'armLU': 95, 'armLL': 70, 'armRU': -95, 'armRL': -70, 'blush': .5,
      }),
      1.6);
  a.layer((double t, _) => <String, double>{
        'armLL': _sin(t * 9) * 12,
        'armRL': -_sin(t * 9 + 1) * 12,
        'tailW3': _sin(t * 11) * 14,
        'earBendL': 30 + _sin(t * 13) * 12,
        'earBendR': 30 + _sin(t * 13 + .6) * 12,
      });
  final List<double> L = <double>[0];
  for (int i = 1; i < p.length; i++) {
    L.add(L.last + (p[i] - p[i - 1]).distance);
  }
  final double total = L.last;
  final double piv = 55 * a.U;
  const double g = 1500; // stage px/s², along the slope
  double sPos = 0, v = 760, th = 0;
  int seg = 0;
  Offset tan = const Offset(-1, 0);
  void place() {
    while (seg < p.length - 2 && L[seg + 1] < sPos) {
      seg++;
    }
    final double k = clamp01((sPos - L[seg]) / math.max(1e-6, L[seg + 1] - L[seg]));
    final Offset s = Offset.lerp(p[seg], p[seg + 1], k)!;
    final Offset d = p[seg + 1] - p[seg];
    tan = d / math.max(1e-6, d.distance);
    final double want = math.atan2(-tan.dy, -tan.dx) / kRad;
    th += (want - th) * .35;
    final double rr = th * kRad;
    a.spin = th;
    a.x = s.dx + piv * math.sin(rr);
    a.ground = s.dy + piv * (1 - math.cos(rr));
  }

  place();
  yield () {
    v = _max(300, v + g * tan.dy * kFoxStep);
    sPos += v * kFoxStep;
    if (sPos >= total) {
      sPos = total;
      place();
      return true;
    }
    place();
    return false;
  };
  a.dropLayers();
  // 4. Launch off the tip: a backflip, landing on the floor.
  final double th0 = th;
  final double rootY = a.ground;
  a.ground = r.floor;
  a.jump(48, gUp: 900, gDown: 1100);
  a.spin = th0;
  a.air = (r.floor - rootY) / a.U;
  double y = a.air, vy = a.vy, T = 0;
  while (T < 4) {
    vy -= (vy > 0 ? 900 : 1100) * kFoxStep;
    y += vy * kFoxStep;
    T += kFoxStep;
    if (y <= 0 && vy < 0) {
      break;
    }
  }
  final double x0 = a.x;
  a.set(a.face('excited', <String, double>{'hipY': -2, 'squash': .05, 'armLU': 150, 'armLL': 170, 'armRU': -150, 'armRL': -170, 'tail': 36, 'tailCurl': 30, 'jaw': .9}), 1.5);
  double el = 0;
  yield () {
    el += kFoxStep;
    final double k = clamp01(el / (T * .94));
    a.x = lerp(x0, r.landX, clamp01(el / T));
    a.spin = lerp(th0, 360, k * k * (3 - 2 * k));
    return !a.airborne;
  };
  a.spin = 0;
  a.x = r.landX;
  // 5. Sticks the landing: "ta-da!"
  a.set(<String, double>{'squash': -.16, 'hipY': 14, 'lean': 8, 'armLU': 20, 'armLL': 10, 'armRU': -20, 'armRL': -10}, 1.5);
  yield .2;
  a.turn('front');
  a.cue('tada');
  final Offset sp = a.headPoint(95, -10);
  a.fx?.spark(sp.dx, sp.dy - 40, 12);
  a.set(
      a.face('proud', <String, double>{
        'squash': .04, 'headR': -6, 'pitch': -.6, 'armLU': 140, 'armLL': 160, 'armRU': 140, 'armRL': 160, //
        'paw': .6, 'tail': 26, 'tailCurl': 28, 'footLX': 6, 'footRX': -6,
      }),
      1.4);
  a.kick('headY', -36);
  yield 1.0;
  a.set(a.face('happy', <String, double>{'headR': 6, 'armLU': 30, 'armLL': 60, 'armRU': 30, 'armRL': 60}));
  yield .3;
}

/// Scene 4 — the fish. Startled by the splash, follows it up, gets the
/// idea (bulb + hop), then points at the word, delighted.
Iterable<Object> _seenFish(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.look = () => _mark(a, 'fish');
  a.set(
      a.face('surprised', <String, double>{
        'lean': -4, 'bend': -5, 'headY': -2, 'armLU': 60, 'armLL': 100, 'armRU': 60, 'armRL': 100, 'fluff': .25, 'tail': 30,
      }),
      1.7);
  a.kick('headY', -40);
  yield .55;
  a.set(<String, double>{'hipY': 9, 'squash': -.11, 'headY': 3, 'openL': .2, 'openR': .2, 'smile': .5, 'armLU': 30, 'armLL': 90, 'armRU': 30, 'armRL': 90, 'earL': 25, 'earR': 25}, 1.3);
  yield .16;
  final Offset h = a.headPoint(95, -16);
  a.fx?.bulb(h.dx, h.dy - 22);
  a.set(a.face('excited', <String, double>{'jaw': .9, 'pitch': -.4, 'headR': -5, 'armLU': 150, 'armLL': 183, 'armRU': 55, 'armRL': 105, 'tail': 34, 'tailCurl': 26}), 1.5);
  a.jump(14);
  yield .3;
  yield () => !a.airborne;
  // Points at the word.
  a.look = () => _mark(a, 'word');
  a.set(a.face('happy', <String, double>{'lean': -2, 'spark': 1, 'armRU': 20, 'armRL': 40}), 1.3);
  final Offset? w = _mark(a, 'word');
  if (w != null) {
    a.aim('L', w);
  }
  yield 1.2;
  a.aimOn = false;
  a.look = null;
  a.set(a.face('joy', <String, double>{'headR': 8, 'bend': 3, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90}));
  a.layer((double t, _) => <String, double>{'headY': -_abs(_sin(t * 12)) * 1.4 * _max(0, 1 - t / .8)});
  yield .8;
  a.dropLayers();
}

// =============================================== Letter س balloon game
//
// Marks the balloon director keeps up to date (actor stage px):
//   'flyV'   — his flight velocity (x, y), so the body leans into it.
//   'target' — the thing he points at / looks at.

/// Hanging from a bunch of balloons by one paw: legs dangle and swing,
/// tail streams, ears flutter, body leans into the flight. The director
/// moves him (x / ground); this only acts.
Iterable<Object> _balloonFly(FoxActor a, Object? _) sync* {
  a.set(a.face('excited', <String, double>{
    'armLU': 168, 'armLL': 178, 'armLH': -8, 'armRU': 70, 'armRL': 110, 'paw': .3, //
    'hipY': -4, 'squash': .05, 'footLX': 3, 'footRX': -3, 'footLY': -2, 'footRY': -1, 'tail': 22, 'tailCurl': 10,
    'blush': .4, 'jaw': .55,
  }));
  a.layer((double t, FoxActor a) {
    final Offset v = a.marks['flyV'] ?? Offset.zero;
    final double vx = clampTo(v.dx / 300, -1.4, 1.4), vy = clampTo(v.dy / 300, -1.4, 1.4);
    return <String, double>{
      // Leans into the flight, legs trail behind it.
      'lean': -vx * 9,
      'bend': -vx * 5 + _sin(t * 2.1) * 2,
      'footLX': _sin(t * 3.1) * 5 - vx * 6,
      'footRX': _sin(t * 3.1 + 1.3) * 5 - vx * 6,
      'footLR': _sin(t * 3.1 - .6) * 14 + vx * 12,
      'footRR': _sin(t * 3.1 + .7) * 14 + vx * 12,
      'footLY': -_abs(_sin(t * 3.1)) * 3 + vy * 3,
      'footRY': -_abs(_sin(t * 3.1 + 1.3)) * 3 + vy * 3,
      // The free paw waves, the holding paw tugs with the bob.
      'armRU': _sin(t * 6) * 26,
      'armRL': _sin(t * 6 - .8) * 30,
      'armLU': _sin(t * 2.4) * 4,
      'headR': _sin(t * 1.7) * 5 + vx * 4,
      'tail': _sin(t * 4.2) * 14 + vx * 16,
      'tailW3': _sin(t * 5.1) * 16,
      'earBendL': _sin(t * 9) * 18 + vy * 20,
      'earBendR': _sin(t * 9 + .7) * 18 + vy * 20,
    };
  });
  yield* _forever();
}

/// Points out the target with a reaching arm, an eager lean and eyebrows up,
/// then turns back to the child with a nod: "pop the balloons!"
Iterable<Object> _balloonPoint(FoxActor a, Object? arg) sync* {
  // [arg]: which mark to point at ('target' by default, 'swarm' for the
  // whole bunch of balloons).
  final String mk = (arg as String?) ?? 'target';
  a.mood = 'attentive';
  a.look = () => _mark(a, mk);
  a.set(a.face('excited', <String, double>{'lean': -3, 'bend': -4, 'spark': 1, 'browYL': -2.6, 'browYR': -2.6, 'armRU': 30, 'armRL': 60}), 1.3);
  final Offset? m = _mark(a, mk);
  if (m != null) {
    a.aim('L', m);
  }
  a.kick('headY', -30);
  if (mk == 'swarm') {
    // A sweeping "all of these!" over the balloons.
    a.layer((double t, _) => <String, double>{'armLU': _sin(t * 5) * 14, 'armLL': _sin(t * 5 - .6) * 10, 'headR': _sin(t * 2.5) * 4});
    yield 1.2;
    a.dropLayers();
  }
  yield .5;
  a.kick('headY', 30);
  yield .7;
  a.aimOn = false;
  a.look = null;
  a.set(a.face('happy', <String, double>{'headR': 7, 'bend': 3, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90, 'pupil': 1.15}));
  a.kick('headY', 34);
  yield .6;
}

/// The third سَ: a crouch, a big jump with both fists up, sparks.
Iterable<Object> _balloonCheer(FoxActor a, Object? _) sync* {
  a.set(a.face('determined', <String, double>{'hipY': 10, 'squash': -.1, 'armLU': 20, 'armLL': 110, 'armRU': 20, 'armRL': 110}), 1.4);
  yield .16;
  a.set(
      a.face('joy', <String, double>{
        'hipY': -2, 'squash': .05, 'armLU': 130, 'armLL': 178, 'armRU': 130, 'armRL': 178, 'paw': .5, //
        'tail': 32, 'tailCurl': 24, 'jaw': .8, 'blush': .8,
      }),
      1.5);
  a.jump(20);
  final Offset p = a.headPoint(95, 4);
  a.fx?.spark(p.dx, p.dy - 30, 12);
  yield .2;
  yield () => !a.airborne;
  a.set(a.face('proud', <String, double>{'headR': 8, 'armLU': 80, 'armLL': 160, 'armRU': 80, 'armRL': 160}));
  a.layer((double t, _) => <String, double>{'armLL': _sin(t * 13) * 12, 'armRL': _sin(t * 13 + 1) * 12, 'tail': _sin(t * 11) * 10});
  yield .9;
  a.dropLayers();
}

/// The fish is found: a double take (eyes wide, ears up, "!"), then a joyful
/// hop with both paws out to it.
Iterable<Object> _balloonWow(FoxActor a, Object? _) sync* {
  a.look = () => _mark(a, 'target');
  a.set(a.face('surprised', <String, double>{'lean': -4, 'bend': -5, 'eyeScale': 1.18, 'armLU': 70, 'armLL': 100, 'armRU': 70, 'armRL': 100, 'fluff': .3, 'tail': 34}), 1.8);
  a.kick('headY', -44);
  a.kick('earBendL', -220);
  a.kick('earBendR', -220);
  final Offset b = a.headPoint(128, 2);
  a.fx?.bang(b.dx + 20, b.dy - 16);
  yield .45;
  a.set(a.face('joy', <String, double>{'armLU': 120, 'armLL': 150, 'armRU': 120, 'armRL': 150, 'paw': .6, 'jaw': .8, 'blush': .9, 'tail': 30}), 1.5);
  a.jump(16);
  yield .2;
  yield () => !a.airborne;
  a.look = null;
  a.set(a.face('happy', <String, double>{'headR': 7, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90}));
  yield .6;
}

// =============================================== Letter مَ intro + factory
//
// Marks the مَ directors keep up to date (actor stage px):
//   'machine' (its eyes), 'knock' (its side), 'button', 'lever', 'letter',
//   'chimney', 'banana',
//   'door', 'handle' (the cart handle), 'target'.

/// Tiptoes in (sneak gait), stops, and peers at the snoring machine.
Iterable<Object> _maArrive(FoxActor a, Object? _) sync* {
  a.set(a.face('curious'));
  yield* a.loco.moveTo(a.homeX, 'sneak');
  yield () => !a.loco.on;
  a.look = () => _mark(a, 'machine');
  a.set(
      a.face('curious', <String, double>{
        'lean': 6, 'bend': 7, 'headR': 9, 'hipY': 4, 'pupil': 1.18, 'tail': 14, 'tailCurl': 22, //
        'armLU': 20, 'armLL': 40, 'armRU': -20, 'armRL': -40,
      }),
      1.1);
  a.cue('arrived');
  yield .6;
  // A finger to his lips: "shh, it's sleeping!" then a look at the child.
  a.turn('front');
  yield .14;
  a.set(a.face('happy', <String, double>{'headR': -6, 'bend': -2, 'blush': .5, ...a.hand('L', 103, 6, -20, true), 'armRU': 30, 'armRL': 60, 'jaw': -.3}), 1.2);
  yield 1.1;
  a.set(a.face('excited', <String, double>{'headR': 6, 'armLU': 98, 'armLL': 116, 'armLH': -14, 'paw': .35, 'armRU': 28, 'armRL': 66}), 1.2);
  a.look = () => _mark(a, 'machine');
  yield .9;
  a.look = null;
  a.mood = 'attentive';
}

/// Walks up to the machine and knocks three times (`cue('knock')` per
/// knock), waits for it to wake (game `cue('awake')`), leaps back startled,
/// then laughs it off (`cue('ready')`).
Iterable<Object> _maKnock(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  yield* foxWalkTo(a, a.homeX, 'walk', false, true);
  a.look = () => _mark(a, 'machine');
  for (int i = 0; i < 3; i++) {
    final Offset? m = _mark(a, 'knock');
    a.set(a.face('curious', <String, double>{'lean': -3, 'headR': -4}), 1.4);
    if (m != null) {
      a.aim('L', m);
    }
    yield .16;
    a.kick('armLU', -160);
    a.kick('headY', 20);
    a.cue('knock');
    yield .26;
  }
  a.aimOn = false;
  a.set(a.face('curious', <String, double>{'lean': 4, 'bend': 5, 'headR': 10, 'pupil': 1.2}), 1.2);
  yield () => a.cues.contains('awake');
  // Startled backwards hop.
  final Offset bang = a.headPoint(128, 2);
  a.fx?.bang(bang.dx + 20 * a.dir, bang.dy - 10);
  a.set(a.face('surprised', <String, double>{'lean': -14, 'bend': -9, 'fluff': .45, 'tail': 40, 'armLU': 150, 'armLL': 120, 'armRU': -150, 'armRL': -120}), 1.9);
  a.jump(16, gUp: 900, gDown: 1000);
  a.loco.v = -160;
  yield .1;
  yield () => !a.airborne;
  a.loco.v = 0;
  yield .25;
  a.turn('front');
  yield .14;
  a.set(a.face('joy', <String, double>{'headR': -8, 'blush': 1, 'jaw': .6, 'armLU': 40, 'armLL': 90, ...a.hand('R', 74, 67, 10)}), 1.2);
  a.layer((double t, _) => <String, double>{'headY': -_abs(_sin(t * 13)) * 1.6, 'jaw': _abs(_sin(t * 13)) * .2});
  yield .7;
  a.dropLayers();
  a.look = null;
  a.cue('ready');
  a.mood = 'attentive';
}

/// Reaches out and presses the machine's big button (`cue('press')`).
Iterable<Object> _maPress(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.look = () => _mark(a, 'button');
  a.set(a.face('determined', <String, double>{'lean': 3, 'bend': 4, 'headR': 6}), 1.3);
  final Offset? b = _mark(a, 'button');
  if (b != null) {
    a.aim('L', b + const Offset(-30, 0));
  }
  yield .45;
  if (b != null) {
    a.aim('L', b);
  }
  a.kick('lean', 20);
  yield .16;
  a.cue('press');
  a.kick('headY', 30);
  yield .4;
  a.aimOn = false;
  a.look = () => _mark(a, 'machine');
  a.set(a.face('excited', <String, double>{'lean': -4, 'headR': -4, 'armLU': 60, 'armLL': 90, 'armRU': 60, 'armRL': 90}), 1.2);
  yield .8;
  a.look = () => _mark(a, 'letter');
  a.mood = 'attentive';
}

/// One lever pull ([arg] = 0, 1, 2), each acted differently; `cue('pull')`
/// on the pull, `cue('stamp')` is the game's (the press lands).
Iterable<Object> _maLever(FoxActor a, Object? arg) sync* {
  final int i = (arg as int?) ?? 0;
  a.mood = 'attentive';
  a.look = () => _mark(a, 'lever');
  final Offset? l = _mark(a, 'lever');
  if (l != null) {
    a.aim('L', l);
  }
  a.set(a.face('determined', <String, double>{'lean': 2, 'headR': 4, 'hipY': 4}), 1.3);
  yield .35;
  // Pull: weight back, arm down.
  if (l != null) {
    a.aim('L', l + const Offset(-20, 90));
  }
  a.kick('hipY', 60);
  a.kick('lean', -30);
  a.cue('pull');
  yield .3;
  a.aimOn = false;
  a.look = () => _mark(a, 'letter');
  if (i == 0) {
    a.set(a.face('excited', <String, double>{'headR': -6, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90}), 1.2);
    yield .4;
    a.kick('headY', 40);
  } else if (i == 1) {
    a.set(a.face('surprised', <String, double>{'eyeScale': 1.15, 'headR': 8, 'armLU': 70, 'armLL': 110, 'armRU': 70, 'armRL': 110}), 1.4);
    yield .4;
    a.set(a.face('joy', <String, double>{'headR': 6, 'blush': .7}));
  } else {
    a.set(a.face('determined', <String, double>{'hipY': 9, 'squash': -.08, 'armLU': 20, 'armLL': 110, 'armRU': 20, 'armRL': 110}), 1.4);
    yield .14;
    a.set(a.face('excited', <String, double>{'armLU': 125, 'armLL': 178, 'armRU': 125, 'armRL': 178, 'paw': .5, 'tail': 30}), 1.5);
    a.jump(12);
    yield .2;
    yield () => !a.airborne;
  }
  yield .5;
  a.look = null;
  a.mood = 'attentive';
}

/// The banana comes flying out of the chimney: he tracks it, reaches up,
/// catches it (the game's `cue('caught')`), sniffs it, delighted.
Iterable<Object> _maBanana(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.look = () => _mark(a, 'banana');
  a.set(a.face('surprised', <String, double>{'headR': -4, 'armLU': 80, 'armLL': 110, 'armRU': 80, 'armRL': 110, 'pupil': 1.2}), 1.6);
  a.kick('headY', -34);
  yield () => a.cues.contains('catchNow');
  // Both paws up to catch.
  a.set(a.face('excited', <String, double>{'armLU': 135, 'armLL': 165, 'armRU': 135, 'armRL': 165, 'paw': .5, 'jaw': .7}), 1.8);
  yield () => a.cues.contains('caught');
  a.kick('hipY', 90);
  a.kick('squash', -1.2);
  // Holds it up, then a long happy sniff.
  a.set(a.face('joy', <String, double>{...a.hand('L', 118, 48, -20), 'armRU': 40, 'armRL': 80, 'blush': .8}), 1.4);
  yield .5;
  a.look = null;
  a.set(a.face('happy', <String, double>{...a.hand('L', 108, 62, -30), 'pitch': .4, 'headR': 6, 'openL': .3, 'openR': .3, 'smile': .9}), 1.3);
  a.layer((double t, _) => <String, double>{'nose': _abs(_sin(t * 16)) * 1.2, 'whisk': _sin(t * 16) * 5});
  yield 1.0;
  a.dropLayers();
  a.set(a.face('joy', <String, double>{...a.hand('L', 120, 40, -10), 'headR': -6, 'pitch': -.4, 'blush': 1}), 1.3);
  a.kick('headY', -30);
  yield .6;
}

/// Walks off toward the open factory gate, turning back to wave.
Iterable<Object> _maToDoor(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  yield* _waveIn(a);
  yield 1.2;
  a.dropLayers();
  a.look = () => _mark(a, 'door');
  yield* a.loco.moveTo(a.homeX, 'skip');
  yield () => !a.loco.on;
  yield* _forever();
}

/// Factory: pushing the cart. The conveyor gait (driven by the game) moves
/// his legs; this keeps his paws on the handle and an eager face.
/// Pushes the factory cart by its handle. [arg] = direction (1 right, −1
/// left, from the cart's other end). Without it (resuming as the mood after
/// a gesture) he faces the 'handle' mark, so he never turns his back on it.
Iterable<Object> _maPush(FoxActor a, Object? arg) sync* {
  final Offset? hm = _mark(a, 'handle');
  final double dir = arg is num ? (arg < 0 ? -1 : 1) : (hm != null && hm.dx < a.x ? -1 : 1);
  if (a.view != 'side' || a.dir != dir) {
    a.turn('side', dir);
    yield .12;
  }
  a.set(a.face('excited', <String, double>{'lean': 8, 'bend': 4, 'armRU': 60, 'armRL': 40}));
  for (;;) {
    final Offset? h = _mark(a, 'handle');
    if (h != null) {
      a.aim('L', h);
    }
    yield .05;
  }
}

// =============================================== Step 7: the magic painting
//
// Marks the paint director keeps up to date (actor stage px): 'canvas',
// 'brush' (lying in the grass), 'pot', 'region' (where the paint goes),
// 'target' (the bubble to point at).

/// Walks in, stops at the blank canvas and studies it, head tilted
/// (`cue('arrived')` once he stands still).
Iterable<Object> _paintArrive(FoxActor a, Object? _) sync* {
  a.set(a.face('curious'));
  yield* a.loco.moveTo(a.homeX, 'walk');
  yield () => !a.loco.on;
  a.look = () => _mark(a, 'canvas');
  a.set(
      a.face('curious', <String, double>{
        'lean': 4, 'bend': 5, 'headR': 12, 'pupil': 1.15, 'tail': 12, 'tailCurl': 20, //
        'armLU': 20, 'armLL': 40, 'armRU': 25, 'armRL': 50,
      }),
      1.1);
  a.cue('arrived');
  yield .9;
  // A puzzled scratch: "it's empty!"
  a.set(a.face('curious', <String, double>{'headR': -10, ...a.hand('R', 74, 67, 10), 'armLU': 20, 'armLL': 40}), 1.2);
  a.layer((double t, _) => <String, double>{'armRL': _sin(t * 14) * 8});
  yield .9;
  a.dropLayers();
  a.look = null;
  a.mood = 'attentive';
}

/// Spots the glowing brush, crouches, picks it up (`cue('grab')`) and holds
/// it up proudly (`cue('raised')`).
Iterable<Object> _paintPickBrush(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.look = () => _mark(a, 'brush');
  a.set(a.face('surprised', <String, double>{'eyeScale': 1.15, 'lean': 4, 'bend': 6}), 1.6);
  a.kick('headY', -30);
  yield .45;
  final Offset? b = _mark(a, 'brush');
  if (b != null) {
    a.aim('L', b);
  }
  a.set(a.face('excited', <String, double>{'hipY': 18, 'squash': -.08, 'lean': 12, 'bend': 14}), 1.4);
  yield .4;
  a.cue('grab');
  a.aimOn = false;
  a.set(a.face('joy', <String, double>{'hipY': -2, 'armLU': 150, 'armLL': 170, 'armRU': 30, 'armRL': 60, 'jaw': .6, 'spark': 1, 'blush': .6, 'tail': 30}), 1.5);
  a.jump(10);
  yield .2;
  yield () => !a.airborne;
  a.cue('raised');
  a.layer((double t, _) => <String, double>{'armLH': _sin(t * 9) * 14, 'headR': _sin(t * 4) * 4});
  yield 1.0;
  a.dropLayers();
  a.look = null;
  a.set(a.face('happy', <String, double>{'armLU': 60, 'armLL': 100, 'armRU': 30, 'armRL': 60}));
}

/// Points the brush at the paint pot and flicks: magic! (`cue('zap')`).
Iterable<Object> _paintZap(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.look = () => _mark(a, 'pot');
  final Offset? p = _mark(a, 'pot');
  a.set(a.face('determined', <String, double>{'lean': -4, 'bend': -3}), 1.3);
  if (p != null) {
    a.aim('L', p);
  }
  yield .5;
  a.kick('armLU', -220);
  a.kick('headY', 24);
  a.cue('zap');
  yield .35;
  a.aimOn = false;
  a.set(a.face('excited', <String, double>{'eyeScale': 1.12, 'armLU': 120, 'armLL': 140, 'armRU': 60, 'armRL': 90}), 1.4);
  yield .8;
  a.look = null;
}

/// One painting gesture toward the 'region' mark: wind-up, flick
/// (`cue('dab')`), a proud look at the child.
Iterable<Object> _paintDab(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.look = () => _mark(a, 'region');
  final Offset? r = _mark(a, 'region');
  a.set(a.face('determined', <String, double>{'lean': -6, 'bend': -4, 'tailCurl': 16}), 1.4);
  if (r != null) {
    a.aim('L', r);
  }
  a.kick('armLU', 120);
  yield .28;
  a.kick('armLU', -260);
  a.kick('headY', 20);
  a.cue('dab');
  yield .4;
  a.layer((double t, _) => <String, double>{'armLH': _sin(t * 16) * 16});
  yield .5;
  a.dropLayers();
  a.aimOn = false;
  a.look = null;
  a.set(a.face('joy', <String, double>{'headR': 8, 'armLU': 50, 'armLL': 90, 'armRU': 40, 'armRL': 90, 'blush': .5, 'jaw': .4}), 1.3);
  a.kick('headY', -26);
  yield .6;
}

/// Not that one: a kind, puzzled head tilt and a scratch (never sad).
Iterable<Object> _paintOops(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.look = () => _mark(a, 'target');
  a.set(a.face('curious', <String, double>{'headR': 14, 'bend': 4, ...a.hand('R', 74, 67, 10), 'armLU': 30, 'armLL': 60, 'pupil': 1.15}), 1.4);
  a.kick('headY', 20);
  a.layer((double t, _) => <String, double>{'armRL': _sin(t * 15) * 8, 'earBendL': _sin(t * 6) * 10});
  yield .8;
  a.dropLayers();
  a.set(a.face('happy', <String, double>{'headR': -6, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90}), 1.2);
  yield .4;
  a.look = null;
}

/// Hauls the painting board in on a rope (heavy 'trudge', leaning into
/// it, the rope hand stretched back to the 'handle' mark): strains and stalls
/// twice, slips and falls flat (`cue('slip')`), scrambles up, and drags it the
/// rest of the way (`cue('placed')`).
Iterable<Object> _paintDrag(FoxActor a, Object? _) sync* {
  final double x0 = a.x, x1 = a.homeX;
  Offset? h() => _mark(a, 'handle');
  void pull() {
    final Offset? m = h();
    if (m != null) {
      a.aim('L', m);
    }
    a.set(a.face('determined', <String, double>{'lean': 14, 'bend': 10, 'headR': -6, 'tail': -10, 'armRU': 40, 'armRL': 70, 'jaw': -.2}), 1.4);
  }

  pull();
  // First stretch.
  yield* a.loco.moveTo(x0 + (x1 - x0) * .38, 'trudge', true);
  // Stall: it won't budge. Heave!
  a.loco.stop();
  yield () => a.loco.v.abs() < 5;
  a.cue('strain');
  a.set(a.face('determined', <String, double>{'lean': 24, 'bend': 14, 'hipY': 8, 'squash': -.06, 'headR': -10, 'jaw': -.4, 'browYL': -3, 'browYR': -3, 'blush': .8}), 1.6);
  a.layer((double t, _) => <String, double>{'hipX': _sin(t * 22) * 1.2, 'headR': _sin(t * 19) * 2});
  yield .9;
  a.dropLayers();
  a.cue('budge');
  pull();
  yield* a.loco.moveTo(x0 + (x1 - x0) * .66, 'trudge', true);
  // The slip: a foot shoots out, he goes down flat.
  a.loco.stop();
  a.loco.coast(1400);
  final Offset bang = a.headPoint(128, 2);
  a.fx?.bang(bang.dx - 20, bang.dy - 10);
  a.cue('slip');
  a.aimOn = false;
  a.set(a.face('surprised', <String, double>{'lean': -18, 'bend': -8, 'fluff': .5, 'tail': 40, 'armLU': 150, 'armLL': 120, 'armRU': -150, 'armRL': -120, 'footLX': -20, 'footLR': 40}), 1.9);
  a.jump(10, gUp: 1100, gDown: 1300);
  yield .1;
  yield () => !a.airborne;
  a.set(a.face('surprised', <String, double>{'hipY': 26, 'squash': -.14, 'lean': 30, 'bend': 12, 'headY': 8, 'armLU': 160, 'armLL': 170, 'armRU': 140, 'armRL': 160, 'jaw': -.3}), 1.6);
  a.fx?.dust(a.x, a.ground, 1);
  a.loco.release();
  yield .55;
  // Shakes it off, scrambles up.
  a.layer((double t, _) {
    final double e = _max(0, 1 - t / .5);
    return <String, double>{'headR': _sin(t * 34) * 9 * e, 'yaw': _sin(t * 34) * .9 * e};
  });
  yield .5;
  a.dropLayers();
  a.set(a.face('determined', <String, double>{'hipY': 4}), 1.4);
  a.jump(6);
  yield () => !a.airborne;
  a.cue('budge');
  pull();
  yield* a.loco.moveTo(x1, 'trudge');
  yield () => !a.loco.on;
  a.aimOn = false;
  a.cue('placed');
  a.look = null;
  a.mood = 'attentive';
}

/// Completely exhausted: plops down panting, wipes his forehead (sweat flies,
/// `cue('wipe')`), a big sigh, then hops back up (`cue('rested')`).
Iterable<Object> _paintTired(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.turn('front');
  yield .14;
  // Plop.
  a.set(
      a.face('happy', <String, double>{
        'hipY': 24, 'squash': -.1, 'footLX': 15, 'footRX': -15, 'footLR': -20, 'footRR': 20, 'openL': .4, 'openR': .4, //
        'jaw': .7, 'armLU': 30, 'armLL': 20, 'armRU': 30, 'armRL': 20, 'tail': -20, 'earL': 40, 'earR': 40,
      }),
      1.5);
  a.kick('headY', 50);
  a.fx?.dust(a.x, a.ground, .6);
  // Panting.
  a.layer((double t, _) => <String, double>{'jaw': .45 + _abs(_sin(t * 9)) * .4, 'hipY': _sin(t * 9) * 1.2, 'headY': -_abs(_sin(t * 9)) * 1.4});
  a.cue('phew');
  yield 1.2;
  // Wipes his brow.
  a.set(a.face('happy', <String, double>{...a.hand('R', 74, 67, 10), 'openL': .35, 'openR': .35}), 1.3);
  yield .25;
  a.layer((double t, _) => <String, double>{'armRL': _sin(t * 10) * 22, 'jaw': .5 + _abs(_sin(t * 9)) * .3});
  yield .35;
  a.cue('wipe');
  yield .4;
  a.dropLayers();
  // Flicks the sweat away, a long sigh (shoulders drop).
  a.set(a.face('happy', <String, double>{'armRU': 120, 'armRL': 40, 'openL': .5, 'openR': .5, 'jaw': .3, 'headR': 8}), 1.6);
  a.kick('armRU', 160);
  yield .35;
  a.set(a.face('happy', <String, double>{'hipY': 22, 'armLU': 10, 'armLL': 10, 'armRU': 10, 'armRL': 10, 'openL': .25, 'openR': .25, 'jaw': .2, 'earL': 50, 'earR': 50, 'headR': -6}), 1.2);
  a.kick('headY', 30);
  yield .7;
  // Back on his feet.
  a.set(a.face('excited', <String, double>{'hipY': 0, 'squash': .04}), 1.6);
  a.jump(12);
  yield () => !a.airborne;
  a.cue('rested');
  a.set(a.face('happy', <String, double>{'headR': 6, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90}));
  yield .3;
}

/// The demonstration: cups an ear, thinks (paw to chin), "aha!", skips to
/// the 'target' bubble, hops and taps it (`cue('tap')`), lands delighted.
Iterable<Object> _paintDemo(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.turn('front');
  yield .12;
  a.set(a.face('curious', <String, double>{...a.hand('L', 118, 18, -30, true), 'headR': 12, 'pupil': 1.15, 'armRU': 30, 'armRL': 60}), 1.3);
  yield () => a.cues.contains('heard');
  a.set(a.face('curious', <String, double>{...a.hand('R', 60, 95, 20), 'headR': -8, 'browYL': -2, 'pupil': 1.1, 'armLU': 30, 'armLL': 60}), 1.2);
  a.look = () => _mark(a, 'target');
  a.layer((double t, _) => <String, double>{'armRH': _sin(t * 8) * 10});
  yield .9;
  a.dropLayers();
  a.set(a.face('excited', <String, double>{'eyeScale': 1.15, 'armRU': 150, 'armRL': 170, 'armLU': 30, 'armLL': 60, 'spark': 1}), 1.5);
  a.kick('headY', -40);
  final Offset hb = a.headPoint(128, 2);
  a.fx?.bang(hb.dx + 16, hb.dy - 14);
  yield .5;
  yield* foxWalkTo(a, a.homeX, 'skip');
  a.look = () => _mark(a, 'target');
  final Offset? m = _mark(a, 'target');
  if (m != null) {
    a.aim('L', m);
  }
  a.set(a.face('excited', <String, double>{'hipY': 8, 'squash': -.06}), 1.5);
  yield .2;
  a.jump(22);
  yield .16;
  a.cue('tap');
  yield () => !a.airborne;
  a.aimOn = false;
  a.set(a.face('joy', <String, double>{'armLU': 120, 'armLL': 150, 'armRU': 120, 'armRL': 150, 'jaw': .7, 'blush': .7}), 1.4);
  yield .6;
  a.look = null;
}

/// The correct-answer celebration: crouch, launch, a full backflip, a
/// wobbly dizzy landing, then a proud "ta-da!".
Iterable<Object> _paintFlip(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.look = null;
  if (a.view != 'side') {
    a.turn('side', a.dir);
    yield .12;
  }
  // Wind-up.
  a.set(a.face('determined', <String, double>{'hipY': 18, 'squash': -.14, 'lean': 10, 'bend': 8, 'armLU': -40, 'armLL': 20, 'armRU': -40, 'armRL': 20, 'tail': -20}), 1.7);
  yield .24;
  // Launch: arms up, tucked through the air.
  a.set(a.face('joy', <String, double>{'hipY': -4, 'squash': .06, 'armLU': 150, 'armLL': 120, 'armRU': 150, 'armRL': 120, 'tail': 36, 'tailCurl': 40, 'jaw': .6, 'footLX': 10, 'footRX': 10}), 1.8);
  const double up = 1250, down = 1450;
  a.jump(58, gUp: up, gDown: down);
  double y = 0, vy = a.vy, total = 0;
  while (total < 4) {
    vy -= (vy > 0 ? up : down) * kFoxStep;
    y += vy * kFoxStep;
    total += kFoxStep;
    if (y <= 0 && vy < 0) {
      break;
    }
  }
  final double turn = -360 * a.dir;
  double el = 0;
  yield () {
    el += kFoxStep;
    final double k = clamp01(el / (total * .9));
    a.spin = turn * k * k * (3 - 2 * k);
    if (el > total * .45) {
      a.set(a.face('joy', <String, double>{'armLU': 60, 'armLL': 100, 'armRU': 60, 'armRL': 100, 'jaw': .5}), 1.4);
    }
    return !a.airborne;
  };
  a.spin = 0;
  // Funny landing: a squashy thud, a wobble, stars round his head.
  a.set(a.face('surprised', <String, double>{'squash': -.2, 'hipY': 16, 'lean': -8, 'armLU': 120, 'armLL': 60, 'armRU': -110, 'armRL': -60, 'openL': .6, 'openR': .9, 'tail': 30}), 1.9);
  a.fx?.dust(a.x, a.ground, 1);
  final Offset dz = a.headPoint(95, -6);
  a.fx?.dizzy(dz.dx, dz.dy);
  a.layer((double t, _) {
    final double e = _max(0, 1 - t / .9);
    return <String, double>{'headR': _sin(t * 14) * 12 * e, 'lean': _sin(t * 9) * 8 * e, 'armLL': _sin(t * 18) * 30 * e, 'armRL': _sin(t * 18 + 2) * 30 * e};
  });
  yield .8;
  a.dropLayers();
  // Ta-da!
  a.turn('front');
  yield .12;
  a.set(a.face('joy', <String, double>{'armLU': 140, 'armLL': 170, 'armRU': 140, 'armRL': 170, 'paw': .5, 'jaw': .8, 'blush': .9, 'tail': 30, 'spark': 1}), 1.5);
  a.jump(8);
  yield () => !a.airborne;
  final Offset sp = a.headPoint(95, 4);
  a.fx?.spark(sp.dx, sp.dy - 30, 10);
  yield .5;
  a.set(a.face('happy', <String, double>{'headR': 7, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90}));
}

// =============================================== Step 8: the letter bridge
//
// Marks the bridge director keeps up to date (actor stage px): 'edge' (the
// bank's lip), 'river', 'qalam' (the reed pen), 'linkA' / 'linkB' (the two
// ends of the ink link being drawn), 'plank' (the newest bridge block),
// 'far' (where he stops on the far bank), 'target'.

/// Races in, skids to a stop at the old bridge, tiptoes to the edge and
/// tests the first plank (`cue('creak')`); the bridge gives way
/// (`cue('collapse')`), he leaps back in fright (`cue('shocked')`), peeks
/// down at the water shaking his head (`cue('arrived')`).
Iterable<Object> _joinArrive(FoxActor a, Object? _) sync* {
  final double home = a.homeX;
  a.loco.noFace = true;
  a.set(a.face('excited', <String, double>{'jaw': .4}));
  yield* a.loco.moveTo(home, 'run', true);
  // Skid.
  a.loco.stop();
  a.loco.coast(1100);
  a.cue('skid');
  a.set(a.face('surprised', <String, double>{'lean': -16, 'bend': -8, 'hipY': 8, 'armLU': 70, 'armLL': 40, 'armRU': -60, 'armRL': -30, 'tail': 30}), 1.7);
  a.fx?.dust(a.x, a.ground, .9);
  yield () => a.loco.v.abs() < 5;
  a.loco.release();
  a.loco.noFace = false;
  a.look = () => _mark(a, 'river');
  a.set(a.face('curious', <String, double>{'lean': 2, 'headR': 8}), 1.3);
  yield .5;
  // Tiptoes to the edge.
  final Offset? e = _mark(a, 'edge');
  if (e != null) {
    yield* a.loco.moveTo(e.dx, 'sneak');
    yield () => !a.loco.on;
  }
  a.set(a.face('curious', <String, double>{'lean': 8, 'bend': 6, 'footLX': -22, 'footLY': -10, 'footLR': 24, 'armLU': 40, 'armLL': 60, 'armRU': -30, 'armRL': -20, 'pupil': 1.15}), 1.2);
  yield .45;
  a.cue('creak');
  a.layer((double t, _) => <String, double>{'lean': _sin(t * 9) * 2, 'headR': _sin(t * 7) * 3});
  yield .9;
  a.dropLayers();
  a.cue('collapse');
  // Leaps back in fright.
  final Offset hb = a.headPoint(128, 2);
  a.fx?.bang(hb.dx + 10, hb.dy - 20);
  a.set(a.face('surprised', <String, double>{'eyeScale': 1.25, 'fluff': .8, 'lean': -20, 'armLU': 160, 'armLL': 150, 'armRU': 160, 'armRL': 150, 'tail': 50, 'earL': -14, 'earR': -14}), 2);
  a.jump(34, gUp: 1300, gDown: 1500);
  yield .08;
  yield () => !a.airborne;
  yield* a.loco.moveTo(home, 'run');
  yield () => !a.loco.on;
  a.turn('side', -1);
  yield .15;
  a.cue('shocked');
  a.set(a.face('surprised', <String, double>{'lean': -6, 'hipY': 6, ...a.hand('R', 74, 67, 10), 'armLU': 30, 'armLL': 60}), 1.4);
  yield .9;
  // Peeks at the water, shaking his head: "how will we cross?"
  a.set(a.face('sad', <String, double>{'lean': 8, 'bend': 8, 'headR': 10, 'armLU': 20, 'armLL': 30, 'armRU': 20, 'armRL': 30}), 1.2);
  a.layer((double t, _) {
    final double e = _max(0, 1 - t / 1.2);
    return <String, double>{'yaw': _sin(t * 9) * .8 * e, 'headR': _sin(t * 9) * 6 * e};
  });
  yield 1.2;
  a.dropLayers();
  a.look = null;
  a.cue('arrived');
  a.mood = 'attentive';
}

/// Spots the glowing reed pen, skips over, grabs it (`cue('grab')`) and
/// tugs — it's stuck (`cue('tug')` ×2) — one huge heave and it pops out
/// (`cue('pop')`): he lands on his bottom, then bounces up holding it high
/// (`cue('raised')`).
Iterable<Object> _joinPull(FoxActor a, Object? _) sync* {
  // A "hammer from the rock" moment: he spots the pen, walks up, turns to
  // FACE it, grips the handle with his front paw, plants his feet, leans
  // back and heaves (twice in vain, then the big one), the pen pops free,
  // he hops back, steadies, and raises it high, proud.
  // Cues for the game: grab → tug (each heave) → pop → raised.
  a.mood = 'attentive';
  a.look = () => _mark(a, 'qalam');
  a.set(a.face('surprised', <String, double>{'eyeScale': 1.18, 'spark': 1}), 1.6);
  a.kick('headY', -34);
  final Offset hb = a.headPoint(128, 2);
  a.fx?.bulb(hb.dx, hb.dy - 40);
  yield .7;
  yield* foxWalkTo(a, a.homeX, 'skip', false, true);
  // Always face the pen. (A settling step at the end of the walk can leave
  // him facing away, and then the paw reached back to his hip.)
  final Offset? q = _mark(a, 'qalam');
  final double toward = q == null ? a.dir : (q.dx < a.x ? -1.0 : 1.0);
  if (a.view != 'side' || a.dir != toward) {
    a.turn('side', toward);
    yield .22;
  }
  a.look = () => _mark(a, 'qalam');
  // Reach: bends toward it, front paw on the handle (the aim keeps the paw
  // locked on the handle for the whole pull).
  if (q != null) {
    a.aim('L', q);
  }
  a.set(a.face('determined', <String, double>{'hipY': 18, 'squash': -.06, 'lean': 14, 'bend': 14, 'footLX': 8, 'footRX': -12}), 1.4);
  yield .45;
  a.cue('grab');
  // Plants his feet wide: front foot forward, back foot braced.
  a.set(a.face('determined', <String, double>{'hipY': 18, 'lean': -4, 'bend': 0, 'footLX': 18, 'footLR': -12, 'footRX': -24, 'footRR': 18, 'tail': 12}), 1.5);
  yield .3;
  for (int i = 0; i < 2; i++) {
    // Leans back and heaves… nothing. The paw stays on the handle.
    a.set(
        a.face('determined', <String, double>{
          'hipY': 22, 'lean': -18, 'bend': -8, 'headR': -10, 'jaw': -.4, 'browYL': -3, 'browYR': -3, 'blush': .8, //
          'footLX': 20, 'footLR': -16, 'footRX': -26, 'footRR': 20, 'tail': -16,
        }),
        1.6);
    a.layer((double t, _) => <String, double>{'hipX': _sin(t * 24) * 1.4, 'headR': _sin(t * 20) * 2.5});
    a.cue('tug');
    yield .05;
    // The pen moved up a little: the paw follows the handle.
    final Offset? qq = _mark(a, 'qalam');
    if (qq != null) {
      a.aim('L', qq);
    }
    yield .7;
    a.dropLayers();
    // Catches his breath, still gripping, feet still planted.
    a.set(a.face('happy', <String, double>{'hipY': 20, 'lean': -8, 'bend': -2, 'openL': .5, 'openR': .5, 'jaw': .5, 'footLX': 18, 'footLR': -12, 'footRX': -24, 'footRR': 18}), 1.3);
    yield .35;
  }
  // The big one: lower, further back, all his strength.
  a.set(
      a.face('determined', <String, double>{
        'hipY': 26, 'lean': -26, 'bend': -12, 'headR': -14, 'jaw': -.5, 'blush': 1, 'fluff': .5, //
        'footLX': 22, 'footLR': -20, 'footRX': -28, 'footRR': 22, 'tail': -20,
      }),
      1.8);
  a.layer((double t, _) => <String, double>{'hipX': _sin(t * 30) * 2, 'headR': _sin(t * 26) * 3});
  a.cue('tug');
  yield .05;
  final Offset? qb = _mark(a, 'qalam');
  if (qb != null) {
    a.aim('L', qb);
  }
  yield .65;
  a.dropLayers();
  // It comes free! The pen is in his paw now; he pops back with it.
  a.cue('pop');
  a.aimOn = false;
  a.set(a.face('surprised', <String, double>{'lean': -22, 'bend': -8, 'armLU': 120, 'armLL': 140, 'armRU': 110, 'armRL': 120, 'footLX': -10, 'footLR': 30, 'tail': 40}), 2);
  a.jump(10, gUp: 1300, gDown: 1500);
  yield .06;
  yield () => !a.airborne;
  // Wobbly landing — arms out, he steadies himself (on his feet).
  a.set(a.face('surprised', <String, double>{'hipY': 14, 'squash': -.1, 'lean': -6, 'armLU': 120, 'armLL': 140, 'armRU': 90, 'armRL': 50, 'openL': .8, 'openR': .9}), 1.7);
  a.layer((double t, _) {
    final double e = _max(0, 1 - t / .6);
    return <String, double>{'lean': _sin(t * 14) * 10 * e, 'headR': _sin(t * 12) * 6 * e};
  });
  yield .6;
  a.dropLayers();
  // Proud: raises the pen high and bounces.
  a.set(a.face('excited', <String, double>{'hipY': 0, 'squash': .05, 'lean': -4, 'armLU': 165, 'armLL': 178, 'armRU': 40, 'armRL': 70, 'spark': 1, 'jaw': .7, 'tail': 30}), 1.6);
  a.jump(16);
  yield .05;
  a.cue('raised');
  yield () => !a.airborne;
  a.layer((double t, _) => <String, double>{'armLH': _sin(t * 9) * 14, 'headR': _sin(t * 4) * 4});
  yield 1.0;
  a.dropLayers();
  a.look = null;
  a.set(a.face('happy', <String, double>{'armLU': 60, 'armLL': 100, 'armRU': 30, 'armRL': 60}));
}

/// Draws an ink link with the pen: aims at 'linkA' (`cue('inkStart')`),
/// sweeps to 'linkB' as the ink flows, and holds (`cue('inkEnd')`).
Iterable<Object> _joinDraw(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  final Offset? s = _mark(a, 'linkA');
  a.look = () => _mark(a, 'linkA');
  a.set(a.face('determined', <String, double>{'lean': 4, 'bend': 4, 'tailCurl': 16, 'armRU': 30, 'armRL': 70}), 1.4);
  if (s != null) {
    a.aim('L', s);
  }
  a.kick('armLU', 120);
  yield .45;
  a.cue('inkStart');
  const double dur = 1.3;
  double el = 0;
  yield () {
    el += kFoxStep;
    final double k = clamp01(el / dur);
    final Offset? p = _mark(a, 'linkA'), q = _mark(a, 'linkB');
    if (p != null && q != null) {
      final Offset m = Offset.lerp(p, q, k * k * (3 - 2 * k))!;
      a.aim('L', m);
      a.look = () => m;
    }
    return el >= dur;
  };
  a.cue('inkEnd');
  a.set(a.face('curious', <String, double>{'lean': 2, 'pupil': 1.15}), 1.2);
  yield .3;
  a.aimOn = false;
}

/// The demo link snaps and yanks him to the very edge: arms windmilling,
/// tipping over the water… he just saves himself, leans back, wipes his
/// brow (`cue('safe')`) and walks back to his spot.
Iterable<Object> _joinTeeter(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.aimOn = false;
  final Offset? e = _mark(a, 'edge');
  a.set(a.face('surprised', <String, double>{'lean': 20, 'bend': 10, 'armLU': 120, 'armLL': 60}), 1.8);
  if (e != null) {
    yield* a.loco.moveTo(e.dx, 'run');
    yield () => !a.loco.on;
  }
  a.look = () => _mark(a, 'river');
  a.set(a.face('surprised', <String, double>{'eyeScale': 1.25, 'lean': 22, 'bend': 12, 'footLX': -18, 'footLY': -14, 'tail': 40, 'fluff': .6}), 1.8);
  a.layer((double t, _) => <String, double>{
        'armLU': 90 + _sin(t * 13) * 90, 'armLL': 40 + _sin(t * 13 + 1) * 40, //
        'armRU': 90 + _sin(t * 13 + math.pi) * 90, 'armRL': 40 + _sin(t * 13 + 1 + math.pi) * 40,
        'lean': _sin(t * 5) * 8, 'headR': _sin(t * 6) * 6,
      });
  a.cue('teeter');
  yield 1.4;
  a.dropLayers();
  // Saved: flung back upright.
  a.set(a.face('surprised', <String, double>{'lean': -18, 'bend': -8, 'armLU': 30, 'armLL': 40, 'armRU': 30, 'armRL': 40}), 1.8);
  a.kick('headY', 30);
  yield .4;
  a.look = null;
  a.set(a.face('happy', <String, double>{'lean': -4, ...a.hand('R', 74, 67, 10), 'openL': .4, 'openR': .4, 'jaw': .5}), 1.3);
  a.layer((double t, _) => <String, double>{'armRL': _sin(t * 10) * 20});
  yield .5;
  a.dropLayers();
  a.cue('safe');
  final Offset hp = a.headPoint(150, 30);
  a.fx?.spark(hp.dx, hp.dy, 4);
  yield* a.loco.moveTo(a.homeX, 'walk');
  yield () => !a.loco.on;
  a.turn('side', -1);
  yield .12;
}

/// Hops onto the newest bridge stone ('plank': its top, in stage px),
/// bounces on it twice (`cue('bounce')` on each landing) delighted, and
/// hops back to his bank (`cue('back')`).
Iterable<Object> _joinHopOn(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  final double hx = a.x, hg = a.ground;
  final Offset? p = _mark(a, 'plank');
  if (p != null) {
    if (a.view != 'side' || a.dir > 0) {
      a.turn('side', -1);
      yield .12;
    }
    yield* foxHopTo(a, p.dx, p.dy, lift: 26);
  }
  a.turn('front');
  yield .12;
  for (int i = 0; i < 2; i++) {
    a.set(a.face('excited', <String, double>{'hipY': 14, 'squash': -.1}), 1.6);
    yield .16;
    a.set(a.face('joy', <String, double>{'armLU': 140, 'armLL': 160, 'armRU': 140, 'armRL': 160, 'tail': 30}), 1.6);
    a.jump(20 + i * 8);
    yield .05;
    yield () => !a.airborne;
    a.cue('bounce');
    a.fx?.dust(a.x, a.ground, .3);
  }
  a.set(a.face('joy', <String, double>{'armLU': 60, 'armLL': 100, 'armRU': 60, 'armRL': 100, 'blush': .6}), 1.3);
  yield .4;
  a.turn('side', 1);
  yield .12;
  yield* foxHopTo(a, hx, hg, lift: 22);
  a.turn('side', -1);
  yield .12;
  a.cue('back');
}

/// Celebration 1 — the pirouette: a hop, a whirl through every view as if
/// spinning on one toe, the pen drawing a heart in the air.
Iterable<Object> _joinTwirl(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.set(a.face('excited', <String, double>{'hipY': 14, 'squash': -.1}), 1.6);
  yield .16;
  a.set(a.face('joy', <String, double>{'armLU': 165, 'armLL': 175, 'armRU': 165, 'armRL': 175, 'footLX': 8, 'footLY': -14, 'tail': 36, 'tailCurl': 40}), 1.8);
  a.jump(40, gUp: 900, gDown: 1100);
  const List<(String, double)> seq = <(String, double)>[('side', 1), ('front', 1), ('side', -1), ('front', 1), ('side', 1), ('front', 1)];
  for (final (String v, double d) in seq) {
    a.turn(v, d);
    yield .09;
  }
  yield () => !a.airborne;
  final Offset hp = a.headPoint(95, 4);
  a.fx?.hearts(hp.dx, hp.dy - 50, 3);
  a.set(a.face('joy', <String, double>{'armLU': 120, 'armLL': 60, 'armRU': 20, 'armRL': 30, 'paw': .5, 'blush': .8, 'jaw': .6}), 1.5);
  yield .7;
  a.set(a.face('happy', <String, double>{'headR': 6, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90}));
  yield .2;
}

/// Celebration 2 — the happy dance: a quick tap-dance, hips swinging,
/// music notes, a final hop with a proud pose.
Iterable<Object> _joinDance(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.turn('front');
  yield .1;
  a.set(a.face('joy', <String, double>{'armLU': 110, 'armLL': 60, 'armRU': 110, 'armRL': 60, 'jaw': .6}), 1.5);
  a.layer((double t, _) => <String, double>{
        'hipX': _sin(t * 12) * 3, 'hipY': -_abs(_sin(t * 12)) * 5, 'headR': _sin(t * 12) * 7, //
        'footLY': -_max(0, _sin(t * 12)) * 12, 'footRY': -_max(0, -_sin(t * 12)) * 12,
        'armLU': _sin(t * 12) * 30, 'armRU': -_sin(t * 12) * 30, 'tail': _sin(t * 12) * 20,
      });
  for (int i = 0; i < 3; i++) {
    final Offset hp = a.headPoint(150, 0);
    a.fx?.note(hp.dx + (i.isEven ? 40 : -40), hp.dy - 30);
    yield .33;
  }
  a.dropLayers();
  a.set(a.face('proud', <String, double>{'armLU': 150, 'armLL': 170, 'armRU': 20, 'armRL': 140, 'hipX': 2, 'tail': 30, 'spark': 1}), 1.6);
  a.jump(14);
  yield () => !a.airborne;
  final Offset sp = a.headPoint(95, 4);
  a.fx?.spark(sp.dx, sp.dy - 30, 8);
  yield .6;
  a.set(a.face('happy', <String, double>{'headR': 6, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90}));
}

/// Celebration 3 — an aerial cartwheel (facing the child, a full turn in
/// the air), a wobbly landing and a giggle.
Iterable<Object> _joinCartwheel(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.turn('front');
  yield .1;
  a.set(a.face('determined', <String, double>{'hipY': 16, 'squash': -.12, 'armLU': -30, 'armRU': -30}), 1.7);
  yield .22;
  a.set(a.face('joy', <String, double>{'armLU': 170, 'armLL': 178, 'armRU': 170, 'armRL': 178, 'footLX': 24, 'footRX': -24, 'tail': 30, 'jaw': .6}), 1.8);
  const double up = 1150, down = 1350;
  a.jump(56, gUp: up, gDown: down);
  double y = 0, vy = a.vy, total = 0;
  while (total < 4) {
    vy -= (vy > 0 ? up : down) * kFoxStep;
    y += vy * kFoxStep;
    total += kFoxStep;
    if (y <= 0 && vy < 0) {
      break;
    }
  }
  double el = 0;
  yield () {
    el += kFoxStep;
    final double k = clamp01(el / (total * .9));
    a.spin = 360 * k * k * (3 - 2 * k);
    return !a.airborne;
  };
  a.spin = 0;
  a.set(a.face('silly', <String, double>{'squash': -.16, 'hipY': 14, 'armLU': 120, 'armLL': 60, 'armRU': 120, 'armRL': 60}), 1.8);
  a.fx?.dust(a.x, a.ground, .8);
  a.layer((double t, _) {
    final double e = _max(0, 1 - t / .7);
    return <String, double>{'headR': _sin(t * 16) * 10 * e, 'hipX': _sin(t * 12) * 3 * e};
  });
  yield .7;
  a.dropLayers();
  a.set(a.face('joy', <String, double>{...a.hand('R', 74, 95, 10), 'armLU': 40, 'armLL': 90, 'jaw': .5, 'blush': .8}), 1.3);
  a.layer((double t, _) => <String, double>{'headY': -_abs(_sin(t * 14)) * 2});
  yield .6;
  a.dropLayers();
  a.set(a.face('happy', <String, double>{'headR': 6, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90}));
}

/// A link that can't hold: a startled flinch at the snap, then a kind
/// little chuckle and a shrug (never sad).
Iterable<Object> _joinOops(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.look = () => _mark(a, 'target');
  a.set(a.face('surprised', <String, double>{'lean': -8, 'armLU': 60, 'armLL': 90, 'armRU': 60, 'armRL': 90, 'fluff': .4}), 1.8);
  a.kick('headY', 26);
  yield .4;
  a.set(a.face('happy', <String, double>{'armLU': 70, 'armLL': 30, 'armRU': 70, 'armRL': 30, 'headR': 10, 'jaw': .4}), 1.3);
  a.layer((double t, _) => <String, double>{'headY': -_abs(_sin(t * 12)) * 2, 'armLU': _sin(t * 6) * 6});
  yield .7;
  a.dropLayers();
  a.look = null;
  a.set(a.face('happy', <String, double>{'headR': -4, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90}), 1.2);
  yield .2;
}

/// The bridge is whole: he hops across it, stone by stone ('slab0' …
/// 'slab5', each its top in stage px; `cue('hop')` on every landing), onto
/// the far bank ('far'), and turns to the child (`cue('across')`).
Iterable<Object> _joinCross(FoxActor a, Object? _) sync* {
  a.set(a.face('excited', <String, double>{'jaw': .5}));
  if (a.view != 'side' || a.dir > 0) {
    a.turn('side', -1);
    yield .12;
  }
  for (int i = 0; i < 6; i++) {
    final Offset? m = _mark(a, 'slab$i');
    if (m == null) {
      continue;
    }
    yield* foxHopTo(a, m.dx, m.dy, lift: 18, recover: false, landCue: 'hop');
    a.set(a.face('joy', <String, double>{'hipY': 8, 'squash': -.06, 'armLU': 110, 'armLL': 70, 'armRU': 110, 'armRL': 70}), 1.6);
    yield .1;
  }
  final Offset? f = _mark(a, 'far');
  if (f != null) {
    yield* foxHopTo(a, f.dx, f.dy, lift: 26, landCue: 'hop');
  }
  a.homeX = a.x;
  a.turn('front');
  yield .14;
  a.cue('across');
}

/// The finale on the far bank: plants the pen (`cue('plant')`), a double
/// aerial cartwheel, then a huge "ta-da!" (`cue('tada')`).
Iterable<Object> _joinFinale(FoxActor a, Object? _) sync* {
  a.mood = 'attentive';
  a.set(a.face('determined', <String, double>{'hipY': 10, 'armLU': 100, 'armLL': 30}), 1.4);
  yield .3;
  a.kick('armLU', -200);
  a.cue('plant');
  yield .35;
  a.set(a.face('determined', <String, double>{'hipY': 18, 'squash': -.14, 'armLU': -30, 'armRU': -30}), 1.7);
  yield .25;
  a.set(a.face('joy', <String, double>{'armLU': 170, 'armLL': 178, 'armRU': 170, 'armRL': 178, 'footLX': 24, 'footRX': -24, 'tail': 36, 'jaw': .7}), 1.8);
  const double up = 1000, down = 1200;
  a.jump(78, gUp: up, gDown: down);
  double y = 0, vy = a.vy, total = 0;
  while (total < 4) {
    vy -= (vy > 0 ? up : down) * kFoxStep;
    y += vy * kFoxStep;
    total += kFoxStep;
    if (y <= 0 && vy < 0) {
      break;
    }
  }
  double el = 0;
  yield () {
    el += kFoxStep;
    final double k = clamp01(el / (total * .9));
    a.spin = -720 * k * k * (3 - 2 * k);
    return !a.airborne;
  };
  a.spin = 0;
  a.fx?.dust(a.x, a.ground, 1);
  a.set(a.face('joy', <String, double>{'armLU': 150, 'armLL': 175, 'armRU': 150, 'armRL': 175, 'paw': .5, 'jaw': .9, 'blush': 1, 'tail': 40, 'spark': 1}), 1.6);
  a.jump(10);
  yield () => !a.airborne;
  a.cue('tada');
  final Offset sp = a.headPoint(95, 4);
  a.fx?.spark(sp.dx, sp.dy - 30, 12);
  a.fx?.confetti(sp.dx, sp.dy - 60, 30);
  yield .9;
  a.set(a.face('happy', <String, double>{'headR': 6, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90}));
}

// =============================================== Step 9: the sound trail
//
// Marks the trail director keeps up to date (actor stage px): 'canvas'
// (the great canvas on the summit), 'sky', 'w0' 'w1' 'w2' (the word's three
// letters, read right to left), 'target'.

/// Strolls into the meadow, looking around happily (`cue('stop')` when he
/// stands still); then notices the world has no colour: a slow look up at
/// the grey sky (`cue('notice')`), a sad droop and a head shake, then he
/// spots the blank canvas on the hill and brightens (`cue('arrived')`).
Iterable<Object> _trailArrive(FoxActor a, Object? _) sync* {
  a.set(a.face('happy', <String, double>{'jaw': .3}));
  yield* a.loco.moveTo(a.homeX, 'walk');
  yield () => !a.loco.on;
  a.cue('stop');
  a.look = () => _mark(a, 'sky');
  a.set(a.face('curious', <String, double>{'lean': -6, 'headR': -10, 'pupil': 1.15}), 1.1);
  yield .8;
  a.cue('notice');
  a.set(a.face('sad', <String, double>{'lean': 4, 'bend': 6, 'headR': 8, 'armLU': 15, 'armLL': 20, 'armRU': 15, 'armRL': 20, 'tail': -20}), 1.1);
  a.layer((double t, _) {
    final double e = _max(0, 1 - t / 1.4);
    return <String, double>{'yaw': _sin(t * 7) * .7 * e, 'headR': _sin(t * 7) * 5 * e};
  });
  yield 1.4;
  a.dropLayers();
  a.look = () => _mark(a, 'canvas');
  a.set(a.face('surprised', <String, double>{'eyeScale': 1.15, 'spark': 1, 'lean': -4}), 1.5);
  a.kick('headY', -30);
  final Offset hb = a.headPoint(128, 2);
  a.fx?.bulb(hb.dx, hb.dy - 40);
  yield .7;
  a.set(a.face('excited', <String, double>{...a.hand('L', 124, 62, -10), 'armRU': 30, 'armRL': 60}), 1.3);
  yield .6;
  a.look = null;
  a.cue('arrived');
  a.mood = 'attentive';
}

/// Reads the word with his paw: points at its start, then slides under it
/// right to left, a little hop of the paw at each letter
/// (`cue('r0')`, `cue('r1')`, `cue('r2')` as he reaches رَ, سَ, مَ), and a
/// proud flourish at the end (`cue('read')`). [arg] = seconds per letter.
Iterable<Object> _trailRead(FoxActor a, Object? arg) sync* {
  final double per = arg is double ? arg : .9;
  a.mood = 'attentive';
  a.set(a.face('determined', <String, double>{'lean': -2, 'tailCurl': 16, 'armRU': 30, 'armRL': 70}), 1.3);
  final Offset? s = _mark(a, 'w0');
  if (s != null) {
    a.aim('L', s + const Offset(30, 0));
    a.look = () => s;
  }
  yield .5;
  for (int i = 0; i < 3; i++) {
    final Offset? to = _mark(a, 'w$i');
    if (to == null) {
      continue;
    }
    final Offset? from = i == 0 ? (s == null ? null : s + const Offset(30, 0)) : _mark(a, 'w${i - 1}');
    double el = 0;
    yield () {
      el += kFoxStep;
      final double k = clamp01(el / (per * .55));
      if (from != null) {
        final Offset m = Offset.lerp(from, to, k * k * (3 - 2 * k))!;
        a.aim('L', m);
        a.look = () => m;
      }
      return el >= per * .55;
    };
    a.cue('r$i');
    a.kick('armLU', 60);
    a.kick('headY', -14);
    yield per * .45;
  }
  a.aimOn = false;
  a.look = null;
  a.cue('read');
  a.set(a.face('joy', <String, double>{'armLU': 150, 'armLL': 170, 'armRU': 40, 'armRL': 80, 'jaw': .6, 'spark': 1}), 1.5);
  a.jump(10);
  yield () => !a.airborne;
  yield .4;
  a.set(a.face('happy', <String, double>{'headR': 6, 'armLU': 40, 'armLL': 90, 'armRU': 40, 'armRL': 90}));
}

final Map<String, FoxPerf> kFoxPerfs = <String, FoxPerf>{
  'runner': const FoxPerf(_runner, mood: true, calm: .2, side: true, anywhere: true, keepMomentum: true),
  'victory': const FoxPerf(_victory, mood: true, anywhere: true),
  'idle': const FoxPerf(_idle, mood: true, calm: 1),
  'curious': const FoxPerf(_curious, mood: true),
  'listening': const FoxPerf(_listening, mood: true),
  'attentive': const FoxPerf(_attentive, mood: true, calm: .8),
  'talking': const FoxPerf(_talking, mood: true),
  'proud': const FoxPerf(_proud, mood: true),
  'hello': const FoxPerf(_hello),
  'aha': const FoxPerf(_aha),
  'celebrate': const FoxPerf(_celebrate, anywhere: true),
  'clap': const FoxPerf(_clap),
  'yes': const FoxPerf(_yes),
  // Letter ر intro.
  'scene1Entrance': const FoxPerf(_scene1Entrance, side: true, anywhere: true, keepMomentum: true),
  'presentLetter': const FoxPerf(_presentLetter, anywhere: true),
  'explain': const FoxPerf(_explain, mood: true, anywhere: true),
  'sayRa': const FoxPerf(_sayRa, anywhere: true),
  'anticipate': const FoxPerf(_anticipate, mood: true, anywhere: true),
  'discover': const FoxPerf(_discover, anywhere: true),
  'yourTurn': const FoxPerf(_yourTurn, anywhere: true),
  'earListen': const FoxPerf(_earListen, mood: true, anywhere: true),
  'goodbye': const FoxPerf(_goodbye, anywhere: true),
  // Letter س intro.
  'seenArrive': const FoxPerf(_seenArrive, side: true, anywhere: true, keepMomentum: true),
  'seenHop': const FoxPerf(_seenHop, anywhere: true),
  'seenRide': const FoxPerf(_seenRide, side: true, anywhere: true),
  'seenFish': const FoxPerf(_seenFish, anywhere: true),
  // Letter س balloon game.
  'balloonFly': const FoxPerf(_balloonFly, mood: true, anywhere: true, calm: .3),
  'balloonPoint': const FoxPerf(_balloonPoint, anywhere: true),
  'balloonCheer': const FoxPerf(_balloonCheer, anywhere: true),
  'balloonWow': const FoxPerf(_balloonWow, anywhere: true),
  // Letter مَ intro + factory.
  'maArrive': const FoxPerf(_maArrive, side: true, anywhere: true, keepMomentum: true),
  'maKnock': const FoxPerf(_maKnock, side: true, anywhere: true),
  'maPress': const FoxPerf(_maPress, side: true, anywhere: true),
  'maLever': const FoxPerf(_maLever, side: true, anywhere: true),
  'maBanana': const FoxPerf(_maBanana, anywhere: true),
  'maToDoor': const FoxPerf(_maToDoor, anywhere: true),
  'maPush': const FoxPerf(_maPush, mood: true, side: true, anywhere: true, keepMomentum: true, calm: .2),
  // Step 7: the magic painting.
  'paintArrive': const FoxPerf(_paintArrive, side: true, anywhere: true, keepMomentum: true),
  'paintPickBrush': const FoxPerf(_paintPickBrush, anywhere: true),
  'paintZap': const FoxPerf(_paintZap, anywhere: true),
  'paintDab': const FoxPerf(_paintDab, anywhere: true),
  'paintOops': const FoxPerf(_paintOops, anywhere: true),
  'paintDrag': const FoxPerf(_paintDrag, side: true, anywhere: true, keepMomentum: true),
  'paintTired': const FoxPerf(_paintTired, anywhere: true),
  'paintDemo': const FoxPerf(_paintDemo, anywhere: true),
  'paintFlip': const FoxPerf(_paintFlip, side: true, anywhere: true),
  // Step 8: the letter bridge.
  'joinArrive': const FoxPerf(_joinArrive, side: true, anywhere: true, keepMomentum: true),
  'joinPull': const FoxPerf(_joinPull, side: true, anywhere: true),
  'joinDraw': const FoxPerf(_joinDraw, side: true, anywhere: true),
  'joinTeeter': const FoxPerf(_joinTeeter, side: true, anywhere: true),
  'joinHopOn': const FoxPerf(_joinHopOn, side: true, anywhere: true),
  'joinTwirl': const FoxPerf(_joinTwirl, anywhere: true),
  'joinDance': const FoxPerf(_joinDance, anywhere: true),
  'joinCartwheel': const FoxPerf(_joinCartwheel, anywhere: true),
  'joinOops': const FoxPerf(_joinOops, side: true, anywhere: true),
  'joinCross': const FoxPerf(_joinCross, side: true, anywhere: true),
  'joinFinale': const FoxPerf(_joinFinale, anywhere: true),
  // Step 9: the sound trail.
  'trailArrive': const FoxPerf(_trailArrive, side: true, anywhere: true, keepMomentum: true),
  'trailRead': const FoxPerf(_trailRead, anywhere: true),
};
