import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'fox_art.dart';
import 'fox_math.dart';

/// Dart port of the studio rig (assets/thaloub-source/src/rig.js).
///
/// Turns a flat set of channel values into paint. The artwork is the client
/// path data, unchanged; what the rig adds is how it deforms: the torso and
/// tail bend along their length, arms and legs are single flexible curves
/// with planted feet, the head is skinned into the neck, and the face has
/// real lids, pupils, brows, blush and an opening mouth.

class ArmData {
  ArmData(this.s, this.e, this.w)
      : l1 = (e - s).distance,
        l2 = (w - e).distance,
        rest = math.atan2(w.dy - e.dy, w.dx - e.dx) / kRad;
  final Offset s, e, w;
  final double l1, l2, rest;
}

class LegData {
  const LegData(this.h, this.a, this.bow);
  final Offset h, a;
  final double bow;
}

class EyeData {
  const EyeData(this.cx, this.cy, this.w, this.h, this.inward);
  final double cx, cy, w, h;
  final int inward;
}

class FoxViewData {
  FoxViewData({
    required this.fx,
    required this.fy,
    required this.cx,
    required this.neck,
    required this.earL,
    required this.earR,
    required this.tailRoot,
    required this.mc,
    required this.spine,
    required this.armL,
    required this.armR,
    required this.legL,
    required this.legR,
    required this.lip,
    required this.mouthSpan,
    required this.eyeR,
    required this.eyeL,
    required this.browR,
    required this.browL,
  });

  final double fx, fy, cx, mc;
  final Offset neck, earL, earR, tailRoot, browR, browL;
  final List<Offset> spine, lip;
  final ArmData armL, armR;
  final LegData legL, legR;
  final (double, double) mouthSpan;
  final EyeData eyeR, eyeL;

  ArmData arm(String k) => k == 'L' ? armL : armR;
}

final FoxViewData kFoxFront = FoxViewData(
  fx: 94,
  fy: 150,
  cx: 93,
  neck: const Offset(94.5, 48),
  earL: const Offset(104, 14),
  earR: const Offset(78.5, 20),
  tailRoot: const Offset(78, 101),
  mc: 96.5,
  spine: const <Offset>[
    Offset(79, 101.5),
    Offset(62, 105.5),
    Offset(41, 103),
    Offset(22, 89),
    Offset(10, 67),
    Offset(5.5, 37),
  ],
  armL: ArmData(
      const Offset(111, 48.5), const Offset(121, 66), const Offset(130, 81)),
  armR: ArmData(
      const Offset(75.5, 49), const Offset(65.5, 66), const Offset(55, 82)),
  legL: const LegData(Offset(99.1, 104.8), Offset(99.5, 146.5), 1),
  legR: const LegData(Offset(89.1, 104.8), Offset(89, 146.5), -1),
  lip: const <Offset>[
    Offset(87.3, 35.9),
    Offset(89.6, 40),
    Offset(94, 42.4),
    Offset(99, 43.4),
    Offset(104.2, 42.2),
  ],
  mouthSpan: (85.5, 107),
  eyeR: const EyeData(82.9, 23.7, 6.9, 6.9, 1),
  eyeL: const EyeData(107.3, 23.7, 6.8, 6.9, -1),
  browR: const Offset(84.5, 12.6),
  browL: const Offset(106.2, 13),
);

final FoxViewData kFoxSide = FoxViewData(
  fx: 108,
  fy: 150,
  cx: 101.5,
  neck: const Offset(105, 49),
  earL: const Offset(111.5, 14),
  earR: const Offset(91, 19),
  tailRoot: const Offset(83, 102),
  mc: 118,
  spine: const <Offset>[
    Offset(83, 102.5),
    Offset(64, 107),
    Offset(42, 104.5),
    Offset(22, 90.5),
    Offset(10, 68.5),
    Offset(5.5, 38.5),
  ],
  armL: ArmData(const Offset(116.3, 51), const Offset(123.2, 69.5),
      const Offset(130.5, 88)),
  armR: ArmData(
      const Offset(85, 52), const Offset(76, 68.5), const Offset(67.5, 86)),
  legL: const LegData(Offset(106, 105.6), Offset(106.4, 147.5), 1),
  legR: const LegData(Offset(98.2, 105.6), Offset(98.2, 148.5), 1),
  lip: const <Offset>[
    Offset(108.6, 36.9),
    Offset(110.6, 40.8),
    Offset(115.4, 44),
    Offset(119.8, 45.3),
    Offset(123.5, 45.6),
  ],
  mouthSpan: (107, 127),
  eyeR: const EyeData(105.3, 25.4, 6.8, 7.2, 1),
  eyeL: const EyeData(124, 25, 4.4, 5.6, -1),
  browR: const Offset(106.5, 14.6),
  browL: const Offset(123.8, 15.2),
);

FoxViewData foxViewData(String view) => view == 'side' ? kFoxSide : kFoxFront;

/// Arm IK in view space: returns the upper/lower arm angles (rig convention)
/// that put the wrist at (tx, ty).
({double u, double l}) foxArmIK(String view, String side, double tx, double ty) {
  final ArmData a = foxViewData(view).arm(side);
  final int sg = side == 'L' ? 1 : -1;
  final double sx = a.s.dx, sy = a.s.dy;
  final double dx = tx - sx, dy = ty - sy;
  final double d = clampTo(
      math.sqrt(dx * dx + dy * dy), (a.l1 - a.l2).abs() + .5, a.l1 + a.l2 - .05);
  final double a0 = math.atan2(dy, dx);
  final double bend = math.acos(
      clampTo((a.l1 * a.l1 + d * d - a.l2 * a.l2) / (2 * a.l1 * d), -1, 1));
  double bestScore = -1e18, bu = 0, bex = 0, bey = 0;
  for (final int k in <int>[1, -1]) {
    final double u = a0 + k * bend;
    final double ex = sx + a.l1 * math.cos(u), ey = sy + a.l1 * math.sin(u);
    final double score = ey * 1 + sg * ex * .45;
    if (score > bestScore) {
      bestScore = score;
      bu = u;
      bex = ex;
      bey = ey;
    }
  }
  final double wx = sx + math.cos(a0) * d, wy = sy + math.sin(a0) * d;
  double wrap(double s) {
    double v = sg > 0 ? 90 - s : s - 90;
    while (v > 240) {
      v -= 360;
    }
    while (v <= -120) {
      v += 360;
    }
    return v;
  }

  return (
    u: wrap(bu / kRad),
    l: wrap(math.atan2(wy - bey, wx - bex) / kRad),
  );
}

// ---------------------------------------------------------------- paths

class _Cmd {
  _Cmd(this.c, this.v);
  final String c;
  final List<double> v;
}

final RegExp _cmdRe = RegExp(r'([MCLZ])([^MCLZ]*)');
final RegExp _numRe = RegExp(r'-?\d*\.?\d+');

List<_Cmd> _parse(String d) {
  final List<_Cmd> out = <_Cmd>[];
  for (final RegExpMatch m in _cmdRe.allMatches(d)) {
    out.add(_Cmd(
      m.group(1)!,
      _numRe
          .allMatches(m.group(2)!)
          .map((RegExpMatch n) => double.parse(n.group(0)!))
          .toList(growable: false),
    ));
  }
  return out;
}

typedef _PtFn = Offset Function(double x, double y, int ci, int pi);

Path _write(List<_Cmd> cmds, _PtFn fn) {
  final Path p = Path()..fillType = PathFillType.evenOdd;
  for (int ci = 0; ci < cmds.length; ci++) {
    final _Cmd c = cmds[ci];
    final List<double> v = c.v;
    switch (c.c) {
      case 'M':
        for (int i = 0; i + 1 < v.length; i += 2) {
          final Offset q = fn(v[i], v[i + 1], ci, i >> 1);
          if (i == 0) {
            p.moveTo(q.dx, q.dy);
          } else {
            p.lineTo(q.dx, q.dy);
          }
        }
      case 'L':
        for (int i = 0; i + 1 < v.length; i += 2) {
          final Offset q = fn(v[i], v[i + 1], ci, i >> 1);
          p.lineTo(q.dx, q.dy);
        }
      case 'C':
        for (int i = 0; i + 5 < v.length; i += 6) {
          final Offset a = fn(v[i], v[i + 1], ci, i >> 1);
          final Offset b = fn(v[i + 2], v[i + 3], ci, (i >> 1) + 1);
          final Offset e = fn(v[i + 4], v[i + 5], ci, (i >> 1) + 2);
          p.cubicTo(a.dx, a.dy, b.dx, b.dy, e.dx, e.dy);
        }
      case 'Z':
        p.close();
    }
  }
  return p;
}

Rect _bounds(String d) {
  double a = 1e9, b = 1e9, c = -1e9, e = -1e9;
  for (final _Cmd cmd in _parse(d)) {
    for (int i = 0; i + 1 < cmd.v.length; i += 2) {
      a = math.min(a, cmd.v[i]);
      c = math.max(c, cmd.v[i]);
      b = math.min(b, cmd.v[i + 1]);
      e = math.max(e, cmd.v[i + 1]);
    }
  }
  return Rect.fromLTRB(a, b, c, e);
}

class _Part {
  _Part(this.s) : cmds = _parse(s.d);
  final FoxShape s;
  final List<_Cmd> cmds;

  /// Static path (no deformation), built lazily.
  late final Path still = _write(cmds, (double x, double y, _, _) => Offset(x, y));

  /// Tail skin: per control point, the arclength `s` and nearest spine point.
  List<List<(double, Offset)>>? w;
}

List<_Part> _parts(List<FoxShape> l) => l.map(_Part.new).toList(growable: false);

class _EyeParts {
  _EyeParts(this.art)
      : socket = _Part(art.socket),
        rim = _Part(art.rim),
        white = _Part(art.white);
  final FoxEyeArt art;
  final _Part socket, rim, white;
}

Float64List _m(double a, double b, double c, double d, double e, double f) =>
    Float64List.fromList(<double>[a, b, 0, 0, c, d, 0, 0, 0, 0, 1, 0, e, f, 0, 1]);

/// One view (front or side) of Thaloub.
class FoxView {
  FoxView(this.name)
      : D = foxViewData(name),
        A = name == 'side' ? foxSideArt : foxFrontArt {
    _tail = _parts(A.tail);
    _body = _parts(A.body);
    _bodyLine = _body[0].cmds.sublist(0, _body[0].cmds.length - 2);
    _feet = <String, List<_Part>>{'L': _parts(A.footL), 'R': _parts(A.footR)};
    _hands = <String, List<_Part>>{'L': _parts(A.handL), 'R': _parts(A.handR)};
    _ears = <String, List<_Part>>{'L': _parts(A.earL), 'R': _parts(A.earR)};
    _headFill = _Part(A.headFill);
    _headLine = _Part(A.headLine);
    _cheeks = <String, List<_Part>>{
      'R': _parts(A.cheekR),
      'L': _parts(A.cheekL),
    };
    _cheekBounds = <String, Rect>{
      'R': _bounds(A.cheekR[0].d),
      'L': _bounds(A.cheekL[0].d),
    };
    _brows = <String, _Part>{'R': _Part(A.browR), 'L': _Part(A.browL)};
    _eyes = <String, _EyeParts>{'R': _EyeParts(A.eyeR), 'L': _EyeParts(A.eyeL)};
    final FoxMouthArt M = A.mouth;
    _ring = <_Part>[_Part(M.ring)];
    _top = _parts(M.top);
    _muzzle = _parts(M.muzzle);
    _teeth = _parts(M.teeth);
    _lipParts = _parts(M.lip);
    _whisk = <String, List<_Part>>{'R': _parts(M.whiskR), 'L': _parts(M.whiskL)};
    _line = _parts(M.line);
    _nose = _parts(M.nose);

    // Tail skin weights, computed once.
    final List<Offset> sp = D.spine;
    final List<double> len = <double>[0];
    for (int i = 1; i < sp.length; i++) {
      len.add(len[i - 1] + (sp[i] - sp[i - 1]).distance);
    }
    final double total = len.last;
    Offset at(double s) {
      int i = 1;
      while (i < sp.length - 1 && len[i] < s * total) {
        i++;
      }
      final double t = clamp01((s * total - len[i - 1]) / (len[i] - len[i - 1]));
      return Offset(lerp(sp[i - 1].dx, sp[i].dx, t), lerp(sp[i - 1].dy, sp[i].dy, t));
    }

    jointS = const <double>[0, .24, .48, .72];
    joints = jointS.map(at).toList(growable: false);
    final List<(double, Offset)> samples = List<(double, Offset)>.generate(
        81, (int i) => (i / 80, at(i / 80)));
    for (final _Part part in _tail) {
      part.w = part.cmds.map((_Cmd c) {
        final List<(double, Offset)> r = <(double, Offset)>[];
        for (int i = 0; i + 1 < c.v.length; i += 2) {
          (double, Offset) b = samples.first;
          double bd = 1e18;
          for (final (double, Offset) q in samples) {
            final double dx = c.v[i] - q.$2.dx, dy = c.v[i + 1] - q.$2.dy;
            final double dd = dx * dx + dy * dy;
            if (dd < bd) {
              bd = dd;
              b = q;
            }
          }
          r.add(b);
        }
        return r;
      }).toList(growable: false);
    }
  }

  final String name;
  final FoxViewData D;
  final FoxArt A;

  // Parsed artwork (private: paths are rebuilt every frame from these).
  late final List<_Part> _tail, _body;
  late final List<_Cmd> _bodyLine;
  late final Map<String, List<_Part>> _feet, _hands, _ears, _cheeks, _whisk;
  late final _Part _headFill, _headLine;
  late final Map<String, Rect> _cheekBounds;
  late final Map<String, _Part> _brows;
  late final Map<String, _EyeParts> _eyes;
  late final List<_Part> _ring, _top, _muzzle, _teeth, _lipParts, _line, _nose;
  late final List<double> jointS;
  late final List<Offset> joints;

  /// Arm front/back state and paint order (same rules as the studio DOM).
  final Map<String, bool> front = <String, bool>{'L': false, 'R': true};
  final List<String> order = <String>[
    'tail', 'armL', 'body', 'legR', 'legL', 'earL', 'earR', 'head', 'face', 'armR', //
  ];

  /// Last-drawn transforms (stage code asks for head points and paw tips).
  Offset Function(double x, double y) H = Offset.new;
  Offset Function(double x, double y) T = Offset.new;
  final Map<String, Offset> handTips = <String, Offset>{};

  final Paint _p = Paint()..isAntiAlias = true;

  // ------------------------------------------------------------ painting

  void _fill(Canvas c, Path path, int? color, [double opacity = 1]) {
    if (color == null || opacity <= 0) {
      return;
    }
    _p
      ..style = PaintingStyle.fill
      ..color = Color(color).withValues(alpha: opacity);
    c.drawPath(path, _p);
  }

  void _stroke(Canvas c, Path path, int? color, double width,
      {StrokeCap cap = StrokeCap.butt,
      StrokeJoin join = StrokeJoin.miter,
      double opacity = 1}) {
    if (color == null || width <= 0 || opacity <= 0) {
      return;
    }
    _p
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = cap
      ..strokeJoin = join
      ..color = Color(color).withValues(alpha: opacity);
    c.drawPath(path, _p);
  }

  void _shape(Canvas c, FoxShape s, Path path, [double opacity = 1]) {
    _fill(c, path, s.fill, opacity);
    _stroke(c, path, s.stroke, s.strokeWidth, opacity: opacity);
  }

  void _shapes(Canvas c, List<_Part> parts, [_PtFn? fn, double opacity = 1]) {
    for (final _Part p in parts) {
      _shape(c, p.s, fn == null ? p.still : _write(p.cmds, fn), opacity);
    }
  }

  void _oval(Canvas c, double cx, double cy, double rx, double ry, int color,
      [double opacity = 1]) {
    if (opacity <= 0) {
      return;
    }
    _p
      ..style = PaintingStyle.fill
      ..color = Color(color).withValues(alpha: opacity);
    c.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2), _p);
  }

  /// Draws the whole character in view units (art space). [J] holds every
  /// channel value (see `kFoxChannels`).
  void draw(Canvas canvas, Map<String, double> J) {
    double v(String k) => J[k] ?? 0;
    final FoxViewData D = this.D;

    // Arm front/back reordering (studio: appendChild / insertBefore _body).
    for (final String k in <String>['L', 'R']) {
      final bool f = v('front$k') > .5;
      if (f != front[k]) {
        front[k] = f;
        order.remove('arm$k');
        if (f) {
          order.add('arm$k');
        } else {
          order.insert(order.indexOf('body'), 'arm$k');
        }
      }
    }

    // Torso deformation shared by _body, neck, shoulders, hips and tail root.
    final double cx = D.cx;
    const double P = 104;
    final double breath = v('breath'), squash = v('squash');
    final double lean = v('lean'), bend = v('bend');
    final double hipX = v('hipX'), hipY = v('hipY');
    Offset T(double x, double y) {
      final double bump = math.max(0, 1 - math.pow((y - 78) / 30, 2).toDouble());
      x = cx + (x - cx) * (1 + breath * .05 * bump) * (1 - squash * .65);
      y = P + (y - P) * (1 + squash);
      final double h = clampTo((P - y) / 60, 0, 1.4);
      final Offset p = rot(x, y, cx, P, lean + bend * h);
      return Offset(p.dx + hipX, p.dy + hipY);
    }

    this.T = T;

    // Head transform.
    final Offset N = D.neck, n2 = T(N.dx, N.dy);
    final double torsoA = lean + bend * clampTo((104 - N.dy) / 60, 0, 1.4);
    final double ha = torsoA + v('headR');
    final double hsx = 1 - v('headQ') * .6, hsy = 1 + v('headQ');
    final double ox = n2.dx + v('headX'), oy = n2.dy + v('headY');
    final double hc = math.cos(ha * kRad), hs = math.sin(ha * kRad);
    Offset H(double x, double y) {
      final double dx = (x - N.dx) * hsx, dy = (y - N.dy) * hsy;
      return Offset(ox + dx * hc - dy * hs, oy + dx * hs + dy * hc);
    }

    this.H = H;
    final Offset o0 = H(0, 0);
    final Float64List headMat =
        _m(hc * hsx, hs * hsx, -hs * hsy, hc * hsy, o0.dx, o0.dy);
    final double yaw = v('yaw'), pit = v('pitch');

    for (final String layer in order) {
      switch (layer) {
        case 'tail':
          _drawTail(canvas, v, T);
        case 'armL':
          _drawArm(canvas, 'L', v, T, torsoA);
        case 'armR':
          _drawArm(canvas, 'R', v, T, torsoA);
        case 'body':
          Offset bf(double x, double y, int _, int _) =>
              T(y < 47 ? cx + (x - cx) * .9 : x, y);
          // The outline closes with a dome hidden under the head: _body[0]
          // is filled only and its outline is redrawn without that dome.
          _fill(canvas, _write(_body[0].cmds, bf), _body[0].s.fill);
          for (int i = 1; i < _body.length; i++) {
            _shape(canvas, _body[i].s, _write(_body[i].cmds, bf));
          }
          _stroke(canvas, _write(_bodyLine, (double x, double y, _, _) => T(x, y)),
              0xFFD23834, .85);
        case 'legR':
          _drawLeg(canvas, 'R', v, T);
        case 'legL':
          _drawLeg(canvas, 'L', v, T);
        case 'earL':
        case 'earR':
          final String k = layer == 'earL' ? 'L' : 'R';
          final int sg = k == 'L' ? 1 : -1;
          final Offset pe = k == 'L' ? D.earL : D.earR;
          final double r = v('ear$k') * sg, b = v('earBend$k') * sg, perk = v('perk$k');
          _shapes(canvas, _ears[k]!, (double x, double y, _, _) {
            final double t = clamp01(math.sqrt((x - pe.dx) * (x - pe.dx) + (y - pe.dy) * (y - pe.dy)) / 17);
            final Offset q = rot(pe.dx + (x - pe.dx) * (1 + perk * .12 * t),
                pe.dy + (y - pe.dy) * (1 + perk * .2 * t), pe.dx, pe.dy, r + b * t * t);
            return H(q.dx - yaw * 2.2, q.dy - pit * 1.2);
          });
        case 'head':
          Offset hp(double x, double y, int _, int _) {
            final double w = smooth(34, 50, y), top = 1 - smooth(8, 46, y);
            final Offset a = H(x + yaw * 1.1 * (1 - w), y + pit * .9 * (1 - w) + pit * top * .4);
            final Offset b = T(x, y);
            return Offset(lerp(a.dx, b.dx, w), lerp(a.dy, b.dy, w));
          }
          _shapes(canvas, <_Part>[_headFill, _headLine], hp);
        case 'face':
          canvas.save();
          canvas.transform(headMat);
          _drawFace(canvas, v, yaw, pit);
          canvas.restore();
      }
    }
  }

  void _drawTail(Canvas canvas, double Function(String) v, Offset Function(double, double) T) {
    final Offset R = D.tailRoot, r2 = T(R.dx, R.dy);
    final double tc = v('tailCurl');
    final List<double> bendA = <double>[
      v('tail'),
      tc * .8 + v('tailW1'),
      tc + v('tailW2'),
      tc * 1.2 + v('tailW3'),
    ];
    final double fluff = v('fluff'), lean = v('lean');
    for (final _Part part in _tail) {
      final List<List<(double, Offset)>> w = part.w!;
      _shape(
          canvas,
          part.s,
          _write(part.cmds, (double x, double y, int ci, int pi) {
            final (double, Offset) q = w[ci][pi];
            final double s = q.$1;
            final Offset qp = q.$2;
            final double f = 1 + fluff * math.sin(math.pi * clamp01(s * .9 + .08));
            x = qp.dx + (x - qp.dx) * f;
            y = qp.dy + (y - qp.dy) * f;
            for (int j = 3; j >= 0; j--) {
              final double ww = j > 0
                  ? smooth(jointS[j] - .16, jointS[j] + .16, s)
                  : smooth(0, .16, s);
              if (ww > 0) {
                final Offset r = rot(x, y, joints[j].dx, joints[j].dy, bendA[j] * ww);
                x = r.dx;
                y = r.dy;
              }
            }
            final Offset p = rot(x, y, R.dx, R.dy, lean);
            return Offset(p.dx + r2.dx - R.dx, p.dy + r2.dy - R.dy);
          }));
    }
  }

  void _curveLimb(Canvas canvas, Offset S, Offset C, Offset W, double t) {
    final Path fill = Path()
      ..moveTo(S.dx, S.dy)
      ..quadraticBezierTo(C.dx, C.dy, W.dx, W.dy);
    final Offset a = Offset.lerp(S, C, t)!, b = Offset.lerp(C, W, t)!;
    final Offset st = Offset.lerp(a, b, t)!;
    final Path ln = Path()
      ..moveTo(st.dx, st.dy)
      ..quadraticBezierTo(b.dx, b.dy, W.dx, W.dy);
    _stroke(canvas, ln, 0xFFD23834, 5.9);
    _stroke(canvas, fill, 0xFFFF6844, 4.95, cap: StrokeCap.round);
  }

  void _drawArm(Canvas canvas, String k, double Function(String) v,
      Offset Function(double, double) T, double torsoA) {
    final ArmData A = D.arm(k);
    final int sg = k == 'L' ? 1 : -1;
    final Offset S = T(A.s.dx + v('sh$k'), A.s.dy);
    final double u = (toScreen(sg, v('arm${k}U')) + torsoA) * kRad;
    final double l = (toScreen(sg, v('arm${k}L')) + torsoA) * kRad;
    final double st = 1 + v('arm${k}S');
    final Offset E = Offset(S.dx + math.cos(u) * A.l1 * st, S.dy + math.sin(u) * A.l1 * st);
    final Offset W = Offset(E.dx + math.cos(l) * A.l2 * st, E.dy + math.sin(l) * A.l2 * st);
    final Offset C = Offset(E.dx + (E.dx - (S.dx + W.dx) / 2) * .72,
        E.dy + (E.dy - (S.dy + W.dy) / 2) * .72);
    _curveLimb(canvas, S, C, W, .2);
    final double ang = l / kRad - A.rest + v('arm${k}H') * sg;
    canvas.save();
    canvas.translate(W.dx, W.dy);
    canvas.rotate(ang * kRad);
    final double ps = 1 + v('paw') * .18;
    canvas.scale(ps, ps);
    canvas.translate(-A.w.dx, -A.w.dy);
    _shapes(canvas, _hands[k]!);
    if (k == 'L') {
      final double br = clamp01(v('brush'));
      if (br > 0) {
        final Offset w = D.armL.w;
        _stroke(
            canvas,
            Path()
              ..moveTo(w.dx + 3, w.dy)
              ..lineTo(w.dx + 13, w.dy + 16),
            0xFF9A6A32,
            2.6,
            cap: StrokeCap.round,
            opacity: br);
        final Offset p0 = Offset(w.dx + 12, w.dy + 14), p1 = p0 + const Offset(5, 6);
        _fill(
            canvas,
            Path()
              ..moveTo(p0.dx, p0.dy)
              ..quadraticBezierTo(p0.dx + 4, p0.dy + 1, p1.dx, p1.dy)
              ..quadraticBezierTo(p1.dx - 6, p1.dy + 1, p1.dx - 8, p1.dy - 3)
              ..close(),
            0xFFFF5B9A,
            br);
      }
    }
    canvas.restore();
    handTips[k] = Offset(W.dx + math.cos(l) * 8, W.dy + math.sin(l) * 8);
  }

  void _drawLeg(Canvas canvas, String k, double Function(String) v,
      Offset Function(double, double) T) {
    final LegData G = k == 'L' ? D.legL : D.legR;
    final Offset h = T(G.h.dx, G.h.dy);
    double ax = G.a.dx + v('foot${k}X'), ay = G.a.dy + v('foot${k}Y');
    final double L = G.a.dy - G.h.dy + .5;
    double dx = ax - h.dx, dy = ay - h.dy;
    double d = math.sqrt(dx * dx + dy * dy);
    if (d == 0) {
      d = 1;
    }
    if (d > L * 1.06) {
      ax = h.dx + dx / d * L * 1.06;
      ay = h.dy + dy / d * L * 1.06;
      dx = ax - h.dx;
      dy = ay - h.dy;
      d = L * 1.06;
    }
    final double bow =
        math.min(15, math.sqrt(math.max(0, L - d - .7) * L / 2) * .85) * G.bow;
    final double nx = dy / d, ny = -dx / d;
    final Offset C = Offset((h.dx + ax) / 2 + nx * bow * 1.55, (h.dy + ay) / 2 + ny * bow * 1.55);
    _curveLimb(canvas, h, C, Offset(ax, ay - .4), .1);
    canvas.save();
    canvas.translate(ax, ay);
    canvas.rotate(v('foot${k}R') * kRad);
    canvas.translate(-G.a.dx, -G.a.dy);
    _shapes(canvas, _feet[k]!);
    canvas.restore();
  }

  void _drawFace(Canvas canvas, double Function(String) v, double yaw, double pit) {
    final FoxViewData D = this.D;
    void shift(double kx, double ky) => canvas.translate(yaw * kx, pit * ky);
    final double happy = v('happy'), smileV = v('smile');

    // Cheeks with blush.
    for (final String k in <String>['R', 'L']) {
      canvas.save();
      shift(2.6, 2);
      canvas.translate(0, -happy * 1.1 - math.max(0, smileV) * .5);
      _shapes(canvas, _cheeks[k]!);
      final Rect bb = _cheekBounds[k]!;
      _oval(canvas, bb.center.dx, bb.center.dy, bb.width * .52, 3.1, 0xFFFF3F6C,
          clamp01(v('blush')) * .55);
      canvas.restore();
    }
    // Brows.
    for (final String k in <String>['R', 'L']) {
      final Offset b = k == 'R' ? D.browR : D.browL;
      final int sg = k == 'L' ? 1 : -1;
      canvas.save();
      shift(3.2, 2.4);
      canvas.translate(0, v('browY$k'));
      canvas.translate(b.dx, b.dy);
      canvas.rotate(sg * v('browA$k') * kRad);
      canvas.translate(-b.dx, -b.dy);
      final _Part bp = _brows[k]!;
      _shape(canvas, bp.s, bp.still);
      canvas.restore();
    }
    // Eyes.
    for (final String k in <String>['R', 'L']) {
      final _EyeParts e = _eyes[k]!;
      final EyeData G = k == 'R' ? D.eyeR : D.eyeL;
      final FoxEyeArt E = e.art;
      final int sg = G.inward;
      final double sc = v('eyeScale');
      canvas.save();
      shift(3, 2.3);
      canvas.translate(G.cx, G.cy);
      canvas.scale(sc, sc);
      canvas.translate(-G.cx, -G.cy);
      _shape(canvas, e.socket.s, e.socket.still);
      _shape(canvas, e.rim.s, e.rim.still);
      _shape(canvas, e.white.s, e.white.still);

      final double lx = clampTo(v('lookX') + v('cross') * sg, -1.25, 1.25) * G.w * .27;
      final double ly = clampTo(v('lookY'), -1.2, 1.2) * G.h * .24;
      final double pk = v('pupil'), spark = v('spark');
      canvas.save();
      canvas.clipPath(e.white.still);
      void put(List<double> q, double mx, double k2, int color) {
        final double ry = q.length > 3 ? q[3] : q[2];
        _oval(canvas, q[0] + lx * mx, q[1] + ly * mx, q[2] * k2, ry * k2, color);
      }

      put(E.iris, 1, lerp(1, pk, .6), 0xFF6D2C31);
      put(E.pupil, 1, pk, 0xFF2B2225);
      put(E.glint, .65, 1 + spark * .25, 0xFFFFFFFF);
      final double iry = E.iris.length > 3 ? E.iris[3] : E.iris[2];
      _oval(canvas, E.iris[0] - E.iris[2] * .42 + lx, E.iris[1] + iry * .42 + ly,
          E.glint[2] * .45, E.glint[2] * .45, 0xFFFFFFFF, clamp01(spark));
      canvas.restore();

      final double open = clampTo(v('open$k'), 0, 1.15), hap = clamp01(happy);
      final double top = G.cy - G.h, bot = G.cy + G.h;
      final double x0 = G.cx - G.w - 4, x1 = G.cx + G.w + 4;
      final double lidTilt = v('lidTilt');
      final double lidY = top - 5.5 + (1 - open) * (G.h * 2 + 5.5), tilt = lidTilt * 3.2 * sg;
      canvas.save();
      canvas.clipPath(e.socket.still);
      if (!(open > .97 && lidTilt.abs() < .05)) {
        final Path up = Path()
          ..moveTo(x0, top - 12)
          ..lineTo(x1, top - 12)
          ..lineTo(x1, lidY + tilt)
          ..quadraticBezierTo(G.cx, lidY + 3, x0, lidY - tilt)
          ..close();
        _fill(canvas, up, 0xFFF55E3C);
        _stroke(canvas, up, 0xFF2B2225, 1.1);
      }
      final double low = bot + 5 - hap * (G.h * .95 + 4.5);
      if (hap >= .03) {
        final Path lo = Path()
          ..moveTo(x0, bot + 12)
          ..lineTo(x0, low + 2.5)
          ..quadraticBezierTo(G.cx, low - 4, x1, low + 2.5)
          ..lineTo(x1, bot + 12)
          ..close();
        _fill(canvas, lo, 0xFFF55E3C);
        _stroke(canvas, lo, 0xFF8D2C27, .9);
      }
      canvas.restore();

      final double shut = 1 - smooth(.07, .2, open);
      if (shut > 0.001) {
        final double bendA = lerp(3.6, -5.2, smooth(.25, .7, hap));
        final double my = G.cy + 1.2 - bendA * .25;
        canvas.saveLayer(e.socket.still.getBounds().inflate(3),
            Paint()..color = Color.fromRGBO(0, 0, 0, shut));
        _fill(canvas, e.socket.still, 0xFFF55E3C);
        _stroke(
            canvas,
            Path()
              ..moveTo(G.cx - G.w * .78, my)
              ..quadraticBezierTo(G.cx, my + bendA, G.cx + G.w * .78, my),
            0xFF2B2225,
            1.7,
            cap: StrokeCap.round);
        canvas.restore();
      }
      canvas.restore();
    }

    // Mouth.
    canvas.save();
    shift(4, 2.8);
    final double jaw = clampTo(v('jaw'), -1, 1.15);
    final double smile = clampTo(smileV, -1.2, 1.2);
    final double pk = clampTo(v('pucker'), -.4, 1);
    final double mc = D.mc, m0 = D.mouthSpan.$1, m1 = D.mouthSpan.$2;
    final List<Offset> lip = D.lip;
    double lipY(double x) {
      if (x <= lip[0].dx) {
        return lip[0].dy;
      }
      for (int i = 1; i < lip.length; i++) {
        if (x <= lip[i].dx) {
          return lerp(lip[i - 1].dy, lip[i].dy, (x - lip[i - 1].dx) / (lip[i].dx - lip[i - 1].dx));
        }
      }
      return lip.last.dy;
    }

    double prof(double x) =>
        math.pow(math.max(0, math.sin(math.pi * clamp01((x - m0) / (m1 - m0)))), .75).toDouble();
    final double drop = jaw > 0 ? jaw * 9.5 : jaw * 3.6;
    Offset shape(double x, double y, bool chin) {
      if (chin) {
        y += smooth(-.6, 2.6, y - lipY(x)) * drop * prof(x);
      }
      final double u = clampTo((x - mc) / 12, -1.2, 1.2), k = smooth(29, 37, y);
      y -= smile * 3.4 * (u * u - .3) * k * (smile < 0 ? 1.35 : .8);
      x = mc + (x - mc) * (1 - .3 * pk * k);
      return Offset(x, y);
    }

    Offset chinFn(double x, double y, int _, int _) => shape(x, y, true);
    Offset flatFn(double x, double y, int _, int _) => shape(x, y, false);
    _shapes(canvas, _ring, chinFn);
    _shapes(canvas, _top, flatFn);
    _shapes(canvas, _muzzle, chinFn);
    if (jaw > .04) {
      final List<Offset> up = lip.map((Offset p) => shape(p.dx, p.dy, false)).toList();
      final List<Offset> dn = lip
          .map((Offset p) => shape(p.dx, p.dy + jaw * 9.5 * prof(p.dx) * .93, false))
          .toList()
          .reversed
          .toList();
      final Path inside = Path();
      void curve(List<Offset> pts, bool first) {
        if (first) {
          inside.moveTo(pts[0].dx, pts[0].dy);
        } else {
          inside.lineTo(pts[0].dx, pts[0].dy);
        }
        for (int i = 1; i < pts.length - 1; i++) {
          inside.quadraticBezierTo(pts[i].dx, pts[i].dy, (pts[i].dx + pts[i + 1].dx) / 2,
              (pts[i].dy + pts[i + 1].dy) / 2);
        }
        inside.lineTo(pts.last.dx, pts.last.dy);
      }

      curve(up, true);
      curve(dn, false);
      inside.close();
      _fill(canvas, inside, 0xFF6D1F2A);
      _stroke(canvas, inside, 0xFF8D2C27, .7, join: StrokeJoin.round);
      final Offset mid = shape(lip[2].dx + 1.5, lip[2].dy + jaw * 9.5 * .95, false);
      canvas.save();
      canvas.clipPath(inside);
      _oval(canvas, mid.dx, mid.dy + 1.2, 6.4 * (1 - .25 * pk), .8 + jaw * 3.2, 0xFFFF6F72);
      canvas.restore();
    }
    _shapes(canvas, _teeth, flatFn, clamp01(1 + jaw * 1.5));
    _shapes(canvas, _lipParts, flatFn);
    for (final String k in <String>['R', 'L']) {
      final int sg = k == 'L' ? 1 : -1;
      canvas.save();
      final double px = mc + sg * 10;
      canvas.translate(px, 34);
      canvas.rotate(-sg * (v('whisk') + smile * 2.5) * kRad);
      canvas.translate(-px, -34);
      _shapes(canvas, _whisk[k]!);
      canvas.restore();
    }
    _shapes(canvas, _line);
    final double nz = v('nose');
    canvas.save();
    canvas.translate(0, -nz * 1.6);
    canvas.translate(mc + 6, 33);
    canvas.scale(1 + nz * .07, 1 + nz * .07);
    canvas.translate(-mc - 6, -33);
    _shapes(canvas, _nose);
    canvas.restore();
    canvas.restore();
  }
}
