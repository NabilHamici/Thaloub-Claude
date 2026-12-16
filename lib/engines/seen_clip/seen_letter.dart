import 'dart:math' as math;
import 'dart:ui';

import '../../app/theme/app_colors.dart';

/// Small damped spring, stepped at a fixed 1/120 s so it is stable at any
/// frame rate.
class SeenSpring {
  SeenSpring({this.k = 520, this.d = 15});
  final double k, d;
  double x = 0, v = 0;
  double _acc = 0;

  void step(double dt) {
    _acc += dt;
    while (_acc >= 1 / 120) {
      _acc -= 1 / 120;
      v += (-k * x - d * v) / 120;
      x += v / 120;
    }
  }

  void reset() {
    x = 0;
    v = 0;
    _acc = 0;
  }
}

/// The big green س the child meets: a vector letter (not a font glyph) so
/// each part can act. Its three teeth are real platforms Thaloub stands on
/// (each one springs when he lands), and its bowl is a halfpipe he rides.
///
/// Local space: baseline at y = 0, x to the right, letter units. Reading
/// order is right to left, so tooth 0 is the right-most tooth.
class SeenLetter {
  /// Stroke thickness of the letter body.
  static const double thick = 74;

  /// Tooth centre lines, right to left (reading order).
  static const List<double> teethX = <double>[250, 140, 30];

  /// Centre of each tooth's rounded cap.
  static const double capY = -92;

  /// Top surface of a tooth (where feet stand).
  static const double platformY = capY - thick / 2;

  /// Bowl centre line: from the foot of the last tooth, down and round to
  /// the tip on the left.
  static const Offset b0 = Offset(30, 0);
  static const Offset b1 = Offset(-10, 165);
  static const Offset b2 = Offset(-300, 175);
  static const Offset b3 = Offset(-330, -50);

  /// Fatha stroke (above the teeth, lower-right to upper-left as written).
  static const Offset fathaA = Offset(228, -212);
  static const Offset fathaB = Offset(128, -246);

  static final double bottomLocal = () {
    double m = 0;
    for (int i = 0; i <= 64; i++) {
      m = math.max(m, bowlAt(i / 64).dy);
    }
    return m + thick / 2;
  }();

  /// Local centre used for rings and the "look at the letter" mark.
  static const Offset centreLocal = Offset(-20, 10);

  static Offset bowlAt(double t) {
    final double u = 1 - t;
    return b0 * (u * u * u) +
        b1 * (3 * u * u * t) +
        b2 * (3 * u * t * t) +
        b3 * (t * t * t);
  }

  static Offset bowlTangent(double t) {
    final double u = 1 - t;
    return (b1 - b0) * (3 * u * u) +
        (b2 - b1) * (6 * u * t) +
        (b3 - b2) * (3 * t * t);
  }

  // ------------------------------------------------------------ state

  /// Rest pose: world position of the local origin, and scale.
  Offset rest = Offset.zero;
  double s = 0.9;

  /// Current transform (the director animates these during the reveal).
  Offset pos = Offset.zero;
  double rot = 0;
  double stretch = 0;
  bool visible = false;

  /// When set, only the part above this world y is drawn (under water).
  double? waterline;

  /// Horizontal extent of the water while swimming (null: no limit).
  double? clipLeft, clipRight;

  /// Body squash on landings (springs back).
  final SeenSpring squash = SeenSpring(k: 300, d: 11);

  /// Rotational wobble.
  final SeenSpring wobble = SeenSpring(k: 240, d: 8);

  /// Each tooth's dip (letter units, + is down).
  final List<SeenSpring> teeth =
      List<SeenSpring>.generate(3, (_) => SeenSpring(k: 560, d: 14));

  /// Extra per-tooth offsets (swimming undulation).
  final List<double> teethBob = <double>[0, 0, 0];

  /// Glow per tooth: target and eased value.
  final List<double> litTarget = <double>[0, 0, 0];
  final List<double> lit = <double>[0, 0, 0];

  /// Scale bump from the director's audio pulse.
  double pulse = 0;

  /// Glowing trail along the bowl (0..1 of its length), and its opacity.
  double trail = 0;
  double trailAlpha = 0;

  /// Fatha scale (0 hidden … 1, may overshoot while springing in).
  double fathaK = 1;

  /// Soft halo behind the letter (0..1).
  double halo = 0;


  void placeAtRest() {
    pos = rest;
    rot = 0;
    stretch = 0;
    waterline = null;
    clipLeft = clipRight = null;
    visible = true;
  }

  void strike(int i, {double force = 260}) {
    if (i < 0 || i > 2) {
      return;
    }
    teeth[i].v += force;
    litTarget[i] = 1;
  }

  void land(double impact) {
    squash.v += 9 * impact;
    wobble.v += 2.2 * impact;
    for (int i = 0; i < 3; i++) {
      teeth[i].v += (180 + 60 * i) * impact;
    }
  }

  /// A happy jiggle: teeth bounce one after another.
  void jiggle(double amount) {
    squash.v += 4 * amount;
    wobble.v += 1.4 * amount;
    for (int i = 0; i < 3; i++) {
      teeth[i].v -= (220 - 40 * i) * amount;
    }
  }

  void update(double dt) {
    squash.step(dt);
    wobble.step(dt);
    for (final SeenSpring sp in teeth) {
      sp.step(dt);
    }
    for (int i = 0; i < 3; i++) {
      lit[i] += (litTarget[i] - lit[i]) * (1 - math.exp(-dt * 9));
    }
  }

  // ------------------------------------------------------------ mapping

  double get _sq => squash.x.clamp(-0.35, 0.35);
  double get _pk => 1 + .08 * pulse;
  double get _sx => (1 + _sq * .55) * (1 - stretch * .35) * _pk;
  double get _sy => (1 - _sq) * (1 + stretch) * _pk;
  double get _rot => rot + wobble.x * .03;

  /// Squash / stretch / pulse pivot: the middle of the letter's foot.
  static Offset get _pivot => Offset(centreLocal.dx, bottomLocal);

  /// Local letter point to world (current transform).
  Offset toWorld(Offset p) {
    final Offset pv = _pivot;
    final double x = (pv.dx + (p.dx - pv.dx) * _sx) * s;
    final double y = (pv.dy + (p.dy - pv.dy) * _sy) * s;
    final double c = math.cos(_rot), sn = math.sin(_rot);
    return pos + Offset(x * c - y * sn, x * sn + y * c);
  }

  /// Top of tooth [i] (where Thaloub's feet go), following its dip.
  Offset toothTop(int i) =>
      toWorld(Offset(teethX[i], platformY + teeth[i].x + teethBob[i]));

  /// Top of tooth [i] in the rest pose (for planning a jump).
  Offset toothTopRest(int i) =>
      rest + Offset(teethX[i], platformY) * s;

  Offset get centre => toWorld(centreLocal);

  /// World y of the floor the letter stands on (rest pose).
  double get floorY => rest.dy + bottomLocal * s;

  /// Points along the inside of the bowl (the riding surface), from the
  /// right wall (just left of the last tooth) to the tip. Rest pose, world.
  List<Offset> rideSurface({int n = 90, double t0 = .12}) {
    final List<Offset> out = <Offset>[];
    for (int i = 0; i <= n; i++) {
      final double t = t0 + (1 - t0) * i / n;
      final Offset c = bowlAt(t);
      final Offset tg = bowlTangent(t);
      final double len = tg.distance;
      final Offset nrm = Offset(-tg.dy / len, tg.dx / len);
      out.add(rest + (c + nrm * (thick / 2)) * s);
    }
    return out;
  }

  // ------------------------------------------------------------ painting

  static const Color _deep = AppColors.letterSinDeep;
  static const Color _body = AppColors.letterSin;

  Path _part(int which) {
    switch (which) {
      case 0: // baseline joining the teeth
        return Path()
          ..moveTo(teethX[0], 0)
          ..lineTo(teethX[2], 0);
      case 1:
      case 2:
      case 3:
        final int i = which - 1;
        return Path()
          ..moveTo(teethX[i], 0)
          ..lineTo(teethX[i], capY + teeth[i].x + teethBob[i]);
      default:
        return Path()
          ..moveTo(b0.dx, b0.dy)
          ..cubicTo(b1.dx, b1.dy, b2.dx, b2.dy, b3.dx, b3.dy);
    }
  }

  Path _fatha() {
    final Offset m = (fathaA + fathaB) / 2;
    final double k = fathaK.clamp(0.0, 1.5);
    final Offset a = m + (fathaA - m) * k, b = m + (fathaB - m) * k;
    return Path()
      ..moveTo(a.dx, a.dy + (1 - k.clamp(0.0, 1.0)) * 60)
      ..lineTo(b.dx, b.dy + (1 - k.clamp(0.0, 1.0)) * 60);
  }

  Paint _stroke(double w) => Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = w;

  /// Floor shadow (world space, not transformed with the letter).
  void paintShadow(Canvas canvas, {required double floorY, double k = 1}) {
    if (!visible || k <= 0.01) {
      return;
    }
    final Offset c = toWorld(Offset(-40, bottomLocal));
    final double h = (floorY - c.dy).clamp(0.0, 600.0);
    final double a = (1 - h / 520).clamp(0.15, 1.0) * k;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx, floorY + 4),
        width: 560 * s * a,
        height: 40 * a,
      ),
      Paint()..color = const Color(0xFF0A4A35).withValues(alpha: .18 * a),
    );
  }

  void paint(Canvas canvas) {
    if (!visible) {
      return;
    }
    canvas.save();
    if (waterline != null) {
      canvas.clipRect(Rect.fromLTRB(clipLeft ?? -1e5, -1e5, clipRight ?? 1e5, waterline!));
    }
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(_rot);
    canvas.scale(s);
    final Offset pv = _pivot;
    canvas.translate(pv.dx, pv.dy);
    canvas.scale(_sx, _sy);
    canvas.translate(-pv.dx, -pv.dy);

    final List<Path> parts = <Path>[for (int i = 0; i < 5; i++) _part(i)];
    final Path fatha = fathaK > .02 ? _fatha() : Path();

    // Halo.
    if (halo > 0.01) {
      canvas.drawCircle(
        centreLocal,
        330,
        Paint()
          ..shader = Gradient.radial(
            centreLocal,
            330,
            <Color>[
              const Color(0xFFFFFFFF).withValues(alpha: .75 * halo),
              const Color(0xFFCFFFEF).withValues(alpha: .35 * halo),
              const Color(0x00CFFFEF),
            ],
            <double>[0, .55, 1],
          ),
      );
    }

    // Extrusion (depth).
    canvas.save();
    canvas.translate(8, 13);
    final Paint ex = _stroke(thick + 10)..color = _deep;
    for (final Path p in parts) {
      canvas.drawPath(p, ex);
    }
    canvas.drawPath(fatha, _stroke(34 + 10)..color = _deep);
    canvas.restore();

    // Outline.
    final Paint ol = _stroke(thick + 10)..color = _deep;
    for (final Path p in parts) {
      canvas.drawPath(p, ol);
    }
    canvas.drawPath(fatha, _stroke(34 + 10)..color = _deep);

    // Body (vertical gradient: light mint on top to the deeper green).
    final Paint body = _stroke(thick)
      ..shader = Gradient.linear(
        const Offset(0, -170),
        const Offset(0, 160),
        const <Color>[Color(0xFF7DF7D2), _body, Color(0xFF14B386)],
        const <double>[0, .45, 1],
      );
    for (final Path p in parts) {
      canvas.drawPath(p, body);
    }
    canvas.drawPath(
      fatha,
      _stroke(34)
        ..shader = Gradient.linear(
          const Offset(0, -260),
          const Offset(0, -200),
          const <Color>[Color(0xFF7DF7D2), _body],
        ),
    );

    // Lit teeth (struck): a bright cap and a warm glow.
    for (int i = 0; i < 3; i++) {
      final double l = lit[i];
      if (l < 0.01) {
        continue;
      }
      final Offset cap = Offset(teethX[i], capY + teeth[i].x + teethBob[i]);
      canvas.drawCircle(
        cap,
        thick * 1.25,
        Paint()
          ..shader = Gradient.radial(
            cap,
            thick * 1.25,
            <Color>[
              const Color(0xFFFFE66B).withValues(alpha: .7 * l),
              const Color(0x00FFF6B0),
            ],
          ),
      );
      canvas.drawPath(
        _part(i + 1),
        _stroke(thick)
          ..color = const Color(0xFF5CF0C4).withValues(alpha: .45 * l),
      );
    }

    // Gloss.
    canvas.save();
    canvas.translate(-thick * .14, -thick * .2);
    final Paint gloss = _stroke(thick * .26)
      ..color = const Color(0xFFFFFFFF).withValues(alpha: .38);
    for (final Path p in parts) {
      canvas.drawPath(p, gloss);
    }
    canvas.drawPath(
      fatha,
      _stroke(9)..color = const Color(0xFFFFFFFF).withValues(alpha: .45),
    );
    canvas.restore();

    // Ride trail along the bowl.
    if (trailAlpha > 0.01 && trail > 0.001) {
      final PathMetric m = parts[4].computeMetrics().first;
      final double t0 = m.length * .1;
      final Path seg = m.extractPath(t0, t0 + (m.length - t0) * trail.clamp(0.0, 1.0));
      canvas.drawPath(
        seg,
        _stroke(thick * .72)
          ..color = const Color(0xFFFFF3A6).withValues(alpha: .55 * trailAlpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      canvas.drawPath(
        seg,
        _stroke(thick * .3)
          ..color = const Color(0xFFFFFFFF).withValues(alpha: .9 * trailAlpha),
      );
    }

    canvas.restore();
  }
}
