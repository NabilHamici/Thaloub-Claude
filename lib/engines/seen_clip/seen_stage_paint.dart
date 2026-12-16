import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart'
    show
        FontWeight,
        InlineSpan,
        TextAlign,
        TextDirection,
        TextPainter,
        TextSpan,
        TextStyle;

import '../../app/theme/app_colors.dart';

/// Where everything sits on the Letter س stage. Laid out on the 1280-wide
/// design and centred in the full-bleed world (wider phones get more
/// sky and pond, never a cropped scene).
class SeenLayout {
  SeenLayout(this.width, this.height);
  final double width, height;

  double get cx0 => (width - 1280) / 2;

  /// The letter and pond sit a little left of centre on wide screens, so
  /// Thaloub's walk-in from the left stays short.
  double get ox => cx0 * .5;

  /// The floor Thaloub stands on.
  static const double floor = 600;

  double get pondX => ox + 1060 + (width - 1280) * .18;
  static const double pondY = 640;
  double get pondRX => 215 + (width - 1280) * .08;
  static const double pondRY = 48;

  /// Water surface line (for clipping what swims).
  static const double waterline = pondY - 6;

  /// Letter rest pose (baseline origin) and scale.
  double get letterX => ox + 550;
  static const double letterS = .9;

  /// Where he stops to peer into the pond.
  double get pondEdgeX => pondX - pondRX - 10;

  double get wordX => ox + 1010;
  static const double wordY = 190;
}

/// Soft particles for the Seen intro (droplets, bubbles, ripples, sparkles,
/// confetti, sound rings). Seeded, stepped with the game.
class SeenFx {
  final List<_P> _items = <_P>[];
  final math.Random _r = math.Random(7);

  bool reduce = false;

  void clear() => _items.clear();

  int get length => _items.length;

  double _rand(double a, double b) => a + (b - a) * _r.nextDouble();

  int _n(int n) => reduce ? math.max(1, n ~/ 2) : n;

  /// Water droplets thrown up from [x],[y].
  void splash(double x, double y, int count, {double power = 1, double spread = 1}) {
    for (int i = 0; i < _n(count); i++) {
      final double a = -math.pi / 2 + _rand(-1.1, 1.1) * spread;
      final double sp = _rand(260, 620) * power;
      _items.add(_P.drop(x + _rand(-30, 30) * spread, y, math.cos(a) * sp,
          math.sin(a) * sp, _rand(5, 11), _rand(.7, 1.2)));
    }
  }

  /// Spray flung outward from a point (wet-dog shake).
  void spray(double x, double y, int count) {
    for (int i = 0; i < _n(count); i++) {
      final double a = _rand(0, math.pi * 2);
      final double sp = _rand(250, 520);
      _items.add(_P.drop(x + math.cos(a) * 40, y + math.sin(a) * 50,
          math.cos(a) * sp, math.sin(a) * sp - 120, _rand(4, 8), _rand(.5, .9)));
    }
  }

  void bubble(double x, double y) {
    _items.add(_P.bubble(x, y, _rand(5, 12), _rand(.6, 1.0)));
  }

  void ripple(double x, double y, {double size = 1}) {
    _items.add(_P.ripple(x, y, size));
  }

  void sparkle(double x, double y, int count, {Color color = const Color(0xFFFFE066)}) {
    for (int i = 0; i < _n(count); i++) {
      final double a = _rand(0, math.pi * 2);
      final double sp = _rand(80, 260);
      _items.add(_P.star(x, y, math.cos(a) * sp, math.sin(a) * sp, _rand(10, 20), color));
    }
  }

  void ring(double x, double y, {Color color = AppColors.letterSin, double r0 = 70, double r1 = 260}) {
    _items.add(_P.ring(x, y, color, r0, r1));
  }

  void confetti(double x, double y, int count) {
    const List<Color> cols = <Color>[
      Color(0xFFFFC93C),
      AppColors.letterSin,
      Color(0xFF7B3FE4),
      Color(0xFFFF7A18),
      Color(0xFFFF6FA8),
      Color(0xFF52C8FF),
    ];
    for (int i = 0; i < _n(count); i++) {
      final double a = -math.pi / 2 + _rand(-1.2, 1.2);
      final double sp = _rand(420, 900);
      _items.add(_P.confetti(x + _rand(-200, 200), y, math.cos(a) * sp,
          math.sin(a) * sp, cols[i % cols.length], _rand(0, 360)));
    }
  }

  void update(double dt) {
    for (final _P p in _items) {
      p.t += dt;
      switch (p.kind) {
        case _K.drop:
          p.vy += 1500 * dt;
          p.x += p.vx * dt;
          p.y += p.vy * dt;
        case _K.bubble:
          p.y -= 60 * dt;
          p.x += math.sin(p.t * 9 + p.r0) * 20 * dt;
        case _K.star:
          p.vx *= math.exp(-dt * 3);
          p.vy *= math.exp(-dt * 3);
          p.x += p.vx * dt;
          p.y += p.vy * dt;
        case _K.confetti:
          p.vy += 1100 * dt;
          p.vx *= math.exp(-dt * 1.6);
          p.vy = math.min(p.vy, 260);
          p.x += p.vx * dt + math.sin(p.t * 7 + p.r0) * 40 * dt;
          p.y += p.vy * dt;
          p.r0 += 300 * dt;
        case _K.ripple:
        case _K.ring:
          break;
      }
    }
    _items.removeWhere((_P p) => p.t >= p.life || (p.kind == _K.drop && p.y > 760));
  }

  void render(Canvas canvas) {
    final Paint fill = Paint()..isAntiAlias = true;
    final Paint stroke = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final _P p in _items) {
      final double k = (p.t / p.life).clamp(0.0, 1.0);
      switch (p.kind) {
        case _K.drop:
          final double o = 1 - smoothK(.7, 1, k);
          final double ang = math.atan2(p.vy, p.vx);
          canvas.save();
          canvas.translate(p.x, p.y);
          canvas.rotate(ang);
          fill.color = const Color(0xFF7FD4FF).withValues(alpha: .95 * o);
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: p.size * 2.2, height: p.size * 1.5), fill);
          fill.color = const Color(0xFFFFFFFF).withValues(alpha: .8 * o);
          canvas.drawCircle(Offset(p.size * .3, -p.size * .25), p.size * .3, fill);
          canvas.restore();
        case _K.bubble:
          final double o = 1 - smoothK(.75, 1, k);
          stroke
            ..color = const Color(0xFFFFFFFF).withValues(alpha: .85 * o)
            ..strokeWidth = 2.5;
          canvas.drawCircle(Offset(p.x, p.y), p.size * (.6 + .4 * k), stroke);
        case _K.ripple:
          final double o = 1 - k;
          stroke
            ..color = const Color(0xFFFFFFFF).withValues(alpha: .75 * o)
            ..strokeWidth = 4;
          canvas.drawOval(
              Rect.fromCenter(center: Offset(p.x, p.y), width: (40 + 220 * k) * p.size, height: (10 + 44 * k) * p.size),
              stroke);
        case _K.star:
          final double o = 1 - smoothK(.55, 1, k);
          final double sz = p.size * (k < .2 ? k / .2 : 1);
          canvas.save();
          canvas.translate(p.x, p.y);
          canvas.rotate(p.t * 3);
          fill.color = p.color.withValues(alpha: o);
          canvas.drawPath(_star(sz), fill);
          canvas.restore();
        case _K.ring:
          final double e = 1 - math.pow(1 - k, 3).toDouble();
          stroke
            ..color = p.color.withValues(alpha: .6 * (1 - k))
            ..strokeWidth = 10 * (1 - k * .6);
          canvas.drawCircle(Offset(p.x, p.y), p.r0 + (p.r1 - p.r0) * e, stroke);
        case _K.confetti:
          canvas.save();
          canvas.translate(p.x, p.y);
          canvas.rotate(p.r0 * math.pi / 180);
          fill.color = p.color.withValues(alpha: 1 - smoothK(.8, 1, k));
          canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-6, -9, 12, 18), const Radius.circular(3)), fill);
          canvas.restore();
      }
    }
  }

  static Path _star(double s) => Path()
    ..moveTo(0, -s)
    ..lineTo(s * .28, -s * .28)
    ..lineTo(s, 0)
    ..lineTo(s * .28, s * .28)
    ..lineTo(0, s)
    ..lineTo(-s * .28, s * .28)
    ..lineTo(-s, 0)
    ..lineTo(-s * .28, -s * .28)
    ..close();
}

double smoothK(double a, double b, double x) {
  final double t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

enum _K { drop, bubble, ripple, star, ring, confetti }

class _P {
  _P(this.kind, this.x, this.y, this.life);
  _P.drop(this.x, this.y, this.vx, this.vy, this.size, this.life) : kind = _K.drop;
  _P.bubble(this.x, this.y, this.size, this.life) : kind = _K.bubble, r0 = x;
  _P.ripple(this.x, this.y, this.size) : kind = _K.ripple, life = .9;
  _P.star(this.x, this.y, this.vx, this.vy, this.size, this.color) : kind = _K.star, life = .8;
  _P.ring(this.x, this.y, this.color, this.r0, this.r1) : kind = _K.ring, life = .9;
  _P.confetti(this.x, this.y, this.vx, this.vy, this.color, this.r0) : kind = _K.confetti, life = 2.6;

  final _K kind;
  double x, y, life;
  double vx = 0, vy = 0, size = 1, t = 0, r0 = 0, r1 = 0;
  Color color = const Color(0xFFFFFFFF);
}

/// Static scenery + pond + fish + on-screen text for the Seen intro.
abstract final class SeenStagePaint {
  static const Color ink = Color(0xFF2A1B54);

  // ------------------------------------------------------------ backdrop

  static void sky(Canvas canvas, Size size, double t) {
    final Rect r = Offset.zero & size;
    canvas.drawRect(
      r,
      Paint()
        ..shader = Gradient.linear(
          Offset.zero,
          Offset(0, size.height),
          const <Color>[Color(0xFFBFE8FF), Color(0xFFE6F6FF), Color(0xFFFFF4DE)],
          const <double>[0, .38, .66],
        ),
    );
    // Sun.
    final Offset sun = Offset(size.width * .14, 112);
    canvas.drawCircle(
      sun,
      150,
      Paint()
        ..shader = Gradient.radial(sun, 150, const <Color>[Color(0x88FFF1B0), Color(0x00FFF1B0)]),
    );
    canvas.drawCircle(sun, 52, Paint()..color = const Color(0xFFFFE27A));
    // Clouds drift slowly.
    for (int i = 0; i < 4; i++) {
      final double w = size.width + 400;
      final double x = ((i * 430 + t * (10 + i * 3)) % w) - 200;
      final double y = 70.0 + (i * 53) % 120;
      _cloud(canvas, Offset(x, y), .7 + (i % 3) * .2);
    }
  }

  static void _cloud(Canvas canvas, Offset c, double s) {
    final Paint p = Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: .85);
    canvas.drawCircle(c + Offset(-38 * s, 6 * s), 26 * s, p);
    canvas.drawCircle(c + Offset(0, -6 * s), 36 * s, p);
    canvas.drawCircle(c + Offset(40 * s, 6 * s), 26 * s, p);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, 14 * s), width: 120 * s, height: 30 * s), Radius.circular(15 * s)),
      p,
    );
  }

  static void land(Canvas canvas, Size size, SeenLayout L) {
    final double w = size.width;
    // Distant hills (cool pastels so the green letter pops).
    final Path h1 = Path()..moveTo(0, 500);
    h1.cubicTo(w * .15, 380, w * .32, 400, w * .45, 470);
    h1.cubicTo(w * .58, 520, w * .7, 390, w * .86, 410);
    h1.cubicTo(w * .94, 420, w, 450, w, 470);
    h1
      ..lineTo(w, 560)
      ..lineTo(0, 560)
      ..close();
    canvas.drawPath(h1, Paint()..color = const Color(0xFFDCD3FA));
    final Path h2 = Path()..moveTo(0, 530);
    h2.cubicTo(w * .2, 470, w * .38, 500, w * .55, 520);
    h2.cubicTo(w * .7, 540, w * .85, 480, w, 505);
    h2
      ..lineTo(w, 580)
      ..lineTo(0, 580)
      ..close();
    canvas.drawPath(h2, Paint()..color = const Color(0xFFFFE0C4));
    // Ground.
    final Rect g = Rect.fromLTRB(0, 548, w, size.height);
    canvas.drawRect(
      g,
      Paint()
        ..shader = Gradient.linear(
          Offset(0, g.top),
          Offset(0, g.bottom),
          const <Color>[Color(0xFFFFEBC6), Color(0xFFFADBA3)],
        ),
    );
    canvas.drawRect(Rect.fromLTRB(0, 546, w, 552), Paint()..color = const Color(0xFFF6D69C));
    // Tufts and little flowers for depth.
    final Paint grass = Paint()
      ..color = const Color(0xFF8FD9B0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 14; i++) {
      final double x = (i * 211.0 + 60) % w;
      final double y = 590 + (i * 37) % 90;
      if ((x - L.pondX).abs() < L.pondRX + 30 && (y - SeenLayout.pondY).abs() < 70) {
        continue;
      }
      for (int j = -1; j <= 1; j++) {
        canvas.drawLine(Offset(x + j * 6, y), Offset(x + j * 10, y - 16 + j.abs() * 4), grass);
      }
      if (i % 3 == 0) {
        canvas.drawCircle(Offset(x + 14, y - 10), 5, Paint()..color = const Color(0xFFFFB5CF));
        canvas.drawCircle(Offset(x + 14, y - 10), 2, Paint()..color = const Color(0xFFFFE066));
      }
    }
  }

  /// The pond (behind anything that swims in it).
  static void pond(Canvas canvas, SeenLayout L, double t, {double churn = 0}) {
    final Offset c = Offset(L.pondX, SeenLayout.pondY);
    final double rx = L.pondRX, ry = SeenLayout.pondRY;
    // Reeds behind.
    final Paint reed = Paint()
      ..color = const Color(0xFF5FC79A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 5; i++) {
      final double x = c.dx + rx * (.35 + i * .12);
      final double sway = math.sin(t * 1.6 + i) * 6;
      canvas.drawLine(Offset(x, c.dy - ry * .4), Offset(x + sway, c.dy - 110 - (i % 2) * 30), reed);
      if (i.isEven) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(x + sway * .9, c.dy - 110 - (i % 2) * 30 + 10), width: 14, height: 34),
            const Radius.circular(7),
          ),
          Paint()..color = const Color(0xFFB0703C),
        );
      }
    }
    // Bank.
    canvas.drawOval(Rect.fromCenter(center: c + const Offset(0, 8), width: rx * 2 + 26, height: ry * 2 + 22), Paint()..color = const Color(0xFFE9C58A));
    // Water.
    final Rect wr = Rect.fromCenter(center: c, width: rx * 2, height: ry * 2);
    canvas.drawOval(
      wr,
      Paint()
        ..shader = Gradient.linear(
          Offset(0, wr.top),
          Offset(0, wr.bottom),
          const <Color>[Color(0xFF6CCBFF), Color(0xFF2E9BE6)],
        ),
    );
    // Gentle surface shimmer.
    final Paint sh = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: .55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final double x = c.dx - rx * .55 + i * rx * .45 + math.sin(t * 1.3 + i * 2) * 12;
      final double y = c.dy - ry * .25 + i * 12;
      final double amp = 4 + churn * 6;
      final Path w = Path()..moveTo(x - 34, y);
      w.quadraticBezierTo(x - 17, y - amp, x, y);
      w.quadraticBezierTo(x + 17, y + amp, x + 34, y);
      canvas.drawPath(w, sh);
    }
    // Lily pads.
    _lily(canvas, c + Offset(rx * .55, ry * .25), 1, t);
    _lily(canvas, c + Offset(-rx * .62, ry * .35), .8, t + 1);
  }

  static void _lily(Canvas canvas, Offset c, double s, double t) {
    final double bob = math.sin(t * 1.8) * 2;
    canvas.save();
    canvas.translate(c.dx, c.dy + bob);
    canvas.scale(s, s * .45);
    final Path pad = Path()
      ..moveTo(0, 0)
      ..arcTo(Rect.fromCircle(center: Offset.zero, radius: 30), -1.25, 5.6, false)
      ..close();
    canvas.drawPath(pad, Paint()..color = const Color(0xFF3FB97E));
    canvas.restore();
    if (s > .9) {
      canvas.drawCircle(Offset(c.dx + 6, c.dy + bob - 8), 7, Paint()..color = const Color(0xFFFFB5CF));
      canvas.drawCircle(Offset(c.dx + 6, c.dy + bob - 8), 3, Paint()..color = const Color(0xFFFFE066));
    }
  }

  /// A friendly fish. [a] = heading (radians), [wag] tail phase.
  static void fish(Canvas canvas, Offset p, double a, double wag, {double s = 1}) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(a);
    canvas.scale(s);
    final double tw = math.sin(wag) * .35;
    // Tail.
    canvas.save();
    canvas.translate(-46, 0);
    canvas.rotate(tw);
    final Path tail = Path()
      ..moveTo(4, 0)
      ..quadraticBezierTo(-30, -34, -40, -26)
      ..quadraticBezierTo(-26, 0, -40, 26)
      ..quadraticBezierTo(-30, 34, 4, 0)
      ..close();
    canvas.drawPath(tail, Paint()..color = const Color(0xFFFFB13D));
    canvas.restore();
    // Fins.
    final Path fin = Path()
      ..moveTo(-14, -26)
      ..quadraticBezierTo(0, -54, 24, -28)
      ..close();
    canvas.drawPath(fin, Paint()..color = const Color(0xFFFFB13D));
    // Body.
    final Rect body = Rect.fromCenter(center: Offset.zero, width: 116, height: 66);
    canvas.drawOval(
      body,
      Paint()
        ..shader = Gradient.linear(
          Offset(0, body.top),
          Offset(0, body.bottom),
          const <Color>[Color(0xFFFF9A4D), Color(0xFFFF6A3D)],
        ),
    );
    canvas.drawOval(Rect.fromCenter(center: const Offset(4, 14), width: 76, height: 26), Paint()..color = const Color(0xFFFFD7A8));
    // Stripes.
    final Paint stripe = Paint()
      ..color = const Color(0xFFFFFFFF).withValues(alpha: .85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCenter(center: const Offset(-8, 0), width: 40, height: 60), -1.2, 2.4, false, stripe);
    // Eye + smile.
    canvas.drawCircle(const Offset(28, -8), 11, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(const Offset(31, -8), 6, Paint()..color = ink);
    canvas.drawCircle(const Offset(33, -10), 2, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawPath(
      Path()
        ..moveTo(40, 12)
        ..quadraticBezierTo(48, 18, 54, 9),
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  // ------------------------------------------------------------ text

  static TextPainter _tp(InlineSpan span) => TextPainter(
        text: span,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.center,
      )..layout();

  static TextStyle cairo(double size, Color color) => TextStyle(
        fontFamily: 'Cairo',
        fontSize: size,
        fontWeight: FontWeight.w900,
        color: color,
        height: 1.25,
      );

  /// A rounded pill with centred Arabic text; [k] = spring scale.
  static void pill(Canvas canvas, Offset c, String text, double k,
      {Color fill = AppColors.letterSinDeep, double size = 50, Color textColor = const Color(0xFFFFFFFF)}) {
    if (k < 0.01) {
      return;
    }
    final TextPainter tp = _tp(TextSpan(text: text, style: cairo(size, textColor)));
    final double w = tp.width + size * 1.4, h = size * 1.75;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(k);
    final RRect rr = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: h), Radius.circular(h / 2));
    canvas.drawRRect(rr.shift(const Offset(0, 6)), Paint()..color = const Color(0xFF1B1040).withValues(alpha: .18));
    canvas.drawRRect(rr, Paint()..color = fill);
    canvas.drawRRect(
      rr.deflate(5),
      Paint()
        ..color = const Color(0xFFFFFFFF).withValues(alpha: .22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  /// Word card «سمكة» with its س in the letter's green.
  static void word(Canvas canvas, Offset c, double k, {double glow = 0}) {
    if (k < 0.01) {
      return;
    }
    final TextPainter tp = _tp(TextSpan(
      style: cairo(118, ink),
      children: const <InlineSpan>[
        TextSpan(text: 'س', style: TextStyle(color: AppColors.letterSin)),
        TextSpan(text: 'مكة'),
      ],
    ));
    final double w = tp.width + 90, h = tp.height + 10;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(k);
    final RRect rr = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: h), const Radius.circular(40));
    if (glow > 0.01) {
      canvas.drawRRect(
        rr.inflate(14),
        Paint()
          ..color = const Color(0xFFFFF3A6).withValues(alpha: .7 * glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }
    canvas.drawRRect(rr.shift(const Offset(0, 8)), Paint()..color = const Color(0xFF1B1040).withValues(alpha: .16));
    canvas.drawRRect(rr, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawRRect(
      rr,
      Paint()
        ..color = AppColors.letterSin
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2 + 4));
    canvas.restore();
  }

  /// Microphone badge with a listening ring ([fill] 0..1) and a tick when ok.
  static void mic(Canvas canvas, Offset c, double k, double fill, bool ok) {
    if (k < 0.01) {
      return;
    }
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(k);
    canvas.drawCircle(const Offset(0, 6), 62, Paint()..color = const Color(0xFF1B1040).withValues(alpha: .15));
    canvas.drawCircle(Offset.zero, 62, Paint()..color = const Color(0xFFFFFFFF));
    final Paint ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(Offset.zero, 46, ring..color = const Color(0xFFD3F7EA));
    canvas.drawArc(Rect.fromCircle(center: Offset.zero, radius: 46), -math.pi / 2, 2 * math.pi * fill, false,
        ring..color = AppColors.letterSin);
    const Color deep = AppColors.letterSinDeep;
    if (ok) {
      canvas.drawPath(
        Path()
          ..moveTo(-22, 2)
          ..lineTo(-7, 17)
          ..lineTo(23, -15),
        Paint()
          ..color = AppColors.letterSin
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    } else {
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-10, -28, 20, 36), const Radius.circular(10)), Paint()..color = deep);
      final Paint line = Paint()
        ..color = deep
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(Rect.fromCenter(center: const Offset(0, -2), width: 40, height: 40), .15, math.pi - .3, false, line);
      canvas.drawLine(const Offset(0, 18), const Offset(0, 28), line);
    }
    canvas.restore();
  }

  static void homeButton(Canvas canvas, Offset c, double r) {
    canvas.drawCircle(c, r, Paint()..color = AppColors.letterSinDeep);
    final Path home = Path()
      ..moveTo(c.dx, c.dy - r * 0.35)
      ..lineTo(c.dx - r * 0.38, c.dy - r * 0.05)
      ..lineTo(c.dx - r * 0.38, c.dy + r * 0.35)
      ..lineTo(c.dx + r * 0.38, c.dy + r * 0.35)
      ..lineTo(c.dx + r * 0.38, c.dy - r * 0.05)
      ..close();
    canvas.drawPath(
      home,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeJoin = StrokeJoin.round,
    );
  }
}

/// Spring-in (0 → 1 with overshoot) from time [t0]; 0 before.
double seenSpringIn(double t, double t0) {
  final double u = t - t0;
  if (u <= 0) {
    return 0;
  }
  return 1 - math.exp(-7 * u) * math.cos(14 * u);
}
