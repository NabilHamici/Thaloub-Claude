import 'dart:math' as math;
import 'dart:ui';

import 'fox_actor.dart';
import 'fox_math.dart';

/// Stage effects that support the acting (port of the studio fx.js):
/// dust, sparks, confetti, the "!" bang, the idea bulb, dizzy stars, puffs.
/// Seeded and stepped, so they replay identically. Coordinates are actor
/// stage px (sizes authored for U = 3.1, the studio scale).
class FoxFx implements FoxFxSink {
  FoxFx({this.size = 1});

  /// Extra scale for the props (the studio sized them for a large stage;
  /// on a phone they need to read from arm's length).
  double size;

  final List<_Item> _items = <_Item>[];

  /// Each visible effect as it starts, for sound (null = silent): `bang`,
  /// `dizzy`, `puff`, `spark`, `confetti`, `hearts`, `bulb`.
  void Function(String kind)? onEvent;
  final Mulberry _rand = Mulberry(99);

  void clear() => _items.clear();

  bool get isEmpty => _items.isEmpty;

  void update(double dt) {
    for (final _Item i in _items) {
      i.t += dt;
      i.step(i, clamp01(i.t / i.life), dt);
    }
    _items.removeWhere((_Item i) => i.t >= i.life);
  }

  void render(Canvas canvas) {
    for (final _Item i in _items) {
      if (i.o <= 0) {
        continue;
      }
      canvas.save();
      canvas.translate(i.x, i.y);
      canvas.rotate(i.r * kRad);
      canvas.scale(i.s * size, i.s * size);
      i.draw(canvas, i);
      canvas.restore();
    }
  }

  void _add(double life, void Function(_Item i, double k, double dt) step,
      void Function(Canvas c, _Item i) draw) {
    final _Item it = _Item(life, step, draw);
    step(it, 0, 0);
    _items.add(it);
  }

  double _pop(double k) =>
      k < .18 ? 1.25 * smooth(0, .18, k) : 1 + .25 * (1 - smooth(.18, .34, k));

  static final Paint _fill = Paint()..isAntiAlias = true;
  static final Paint _stroke = Paint()
    ..isAntiAlias = true
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  static void _paintOutlined(Canvas c, Path p, Color fill, double o,
      {double stroke = 3}) {
    _stroke
      ..color = const Color(0xFFFFFFFF).withValues(alpha: o)
      ..strokeWidth = stroke;
    c.drawPath(p, _stroke);
    _fill.color = fill.withValues(alpha: fill.a * o);
    c.drawPath(p, _fill);
  }

  static Path _star4() => Path()
    ..moveTo(0, -9)
    ..lineTo(2.5, -2.5)
    ..lineTo(9, 0)
    ..lineTo(2.5, 2.5)
    ..lineTo(0, 9)
    ..lineTo(-2.5, 2.5)
    ..lineTo(-9, 0)
    ..lineTo(-2.5, -2.5)
    ..close();

  static Path _star5() => Path()
    ..moveTo(0, -10)
    ..lineTo(3, -3)
    ..lineTo(10, -2)
    ..lineTo(5, 3)
    ..lineTo(6, 10)
    ..lineTo(0, 6)
    ..lineTo(-6, 10)
    ..lineTo(-5, 3)
    ..lineTo(-10, -2)
    ..lineTo(-3, -3)
    ..close();

  @override
  void hearts(double x, double y, int count) {
    onEvent?.call('hearts');
    for (int j = 0; j < count; j++) {
      final double x0 = x + (_rand() - .5) * 60, y0 = y + _rand() * 30;
      final double life = 1.2 + _rand() * .6, vx = (_rand() - .5) * 40, vy = -55 - _rand() * 30;
      final double size = .8 + _rand() * .5;
      final Path heart = Path()
        ..moveTo(0, 9)
        ..cubicTo(-18, -3, -12, -18, 0, -8)
        ..cubicTo(12, -18, 18, -3, 0, 9)
        ..close();
      _add(life, (_Item i, double k, _) {
        i
          ..x = x0 + vx * i.t + math.sin(i.t * 5) * 7
          ..y = y0 + vy * i.t
          ..s = _pop(k) * size
          ..r = math.sin(i.t * 4) * 12
          ..o = 1 - smooth(.7, 1, k);
      }, (Canvas c, _Item i) => _paintOutlined(c, heart, const Color(0xFFFF5D8F), i.o));
    }
  }

  @override
  void note(double x, double y) {
    _add(1.6, (_Item i, double k, _) {
      i
        ..x = x + 14 * i.t + math.sin(i.t * 5) * 7
        ..y = y - 48 * i.t
        ..s = _pop(k) * 1.1
        ..r = math.sin(i.t * 4) * 12
        ..o = 1 - smooth(.7, 1, k);
    }, (Canvas c, _Item i) {
      final Path p = Path()
        ..addOval(Rect.fromCenter(center: const Offset(-4, 5), width: 12, height: 10))
        ..addRect(const Rect.fromLTRB(0, -20, 3, 5))
        ..addRect(const Rect.fromLTRB(0, -22, 12, -16));
      _paintOutlined(c, p, const Color(0xFF7BE0FF), i.o);
    });
  }

  @override
  void bang(double x, double y) {
    onEvent?.call('bang');
    _add(1, (_Item i, double k, _) {
      i
        ..x = x
        ..y = y - 16 * (size - 1)
        ..s = _pop(k) * 1.15
        ..r = 14
        ..o = 1 - smooth(.75, 1, k);
    }, (Canvas c, _Item i) {
      final Path bar = Path()
        ..moveTo(-6, -30)
        ..lineTo(8, -30)
        ..lineTo(4, 5)
        ..lineTo(-3, 5)
        ..close();
      final Path dot = Path()..addOval(Rect.fromCircle(center: const Offset(.5, 18), radius: 6.5));
      _paintOutlined(c, bar, const Color(0xFFFFD34D), i.o);
      _paintOutlined(c, dot, const Color(0xFFFFD34D), i.o);
    });
  }

  @override
  void bulb(double x, double y) {
    onEvent?.call('bulb');
    _add(2.2, (_Item i, double k, _) {
      i
        ..x = x
        ..y = y - smooth(0, .3, k) * 8 - 26 * (size - 1)
        ..s = _pop(k)
        ..r = 0
        ..o = 1 - smooth(.8, 1, k);
    }, (Canvas c, _Item i) {
      c.save();
      c.rotate(i.t * 40 * kRad);
      final double rs = 1 + math.sin(i.t * 12) * .07;
      c.scale(rs, rs);
      _stroke
        ..color = const Color(0xFFFFE27A).withValues(alpha: i.o)
        ..strokeWidth = 5;
      for (int a = 0; a < 8; a++) {
        final double an = a * 45 * kRad;
        c.drawLine(Offset(math.sin(an) * 36, -math.cos(an) * 36),
            Offset(math.sin(an) * 48, -math.cos(an) * 48), _stroke);
      }
      c.restore();
      final Path glass = Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 25));
      _paintOutlined(c, glass, const Color(0xFFFFE27A), i.o);
      _fill.color = const Color(0xFF8D93C9).withValues(alpha: i.o);
      c.drawPath(
          Path()
            ..moveTo(-11, 20)
            ..lineTo(11, 20)
            ..lineTo(11, 32)
            ..quadraticBezierTo(0, 41, -11, 32)
            ..close(),
          _fill);
      _stroke
        ..color = const Color(0xFFD98A1F).withValues(alpha: i.o)
        ..strokeWidth = 2.5;
      c.drawPath(
          Path()
            ..moveTo(-9, 8)
            ..lineTo(-4, -6)
            ..lineTo(0, 4)
            ..lineTo(4, -6)
            ..lineTo(9, 8),
          _stroke);
    });
  }

  @override
  void spark(double x, double y, int count) {
    onEvent?.call('spark');
    final Path star = _star4();
    for (int j = 0; j < count; j++) {
      final double a = j / count * math.pi * 2 + _rand() * .5, v = 90 + _rand() * 120;
      final double life = .55 + _rand() * .3;
      final Color col = j % 3 != 0 ? const Color(0xFFFFE27A) : const Color(0xFFFFFFFF);
      _add(life, (_Item i, double k, _) {
        final double d = v * (1 - math.pow(1 - k, 3)) * i.life;
        i
          ..x = x + math.cos(a) * d
          ..y = y + math.sin(a) * d + 40 * k * k
          ..s = 1.2 - k * .9
          ..r = k * 120
          ..o = 1 - k * k;
      }, (Canvas c, _Item i) {
        _fill.color = col.withValues(alpha: i.o);
        c.drawPath(star, _fill);
      });
    }
  }

  @override
  void confetti(double x, double y, int count) {
    onEvent?.call('confetti');
    const List<Color> col = <Color>[
      Color(0xFFFFD34D),
      Color(0xFF4FE0B5),
      Color(0xFFFF5D8F),
      Color(0xFF8FA2FF),
      Color(0xFFFFFFFF),
    ];
    for (int j = 0; j < count; j++) {
      double px = x, py = y, vx = (_rand() - .5) * 520, vy = -120 - _rand() * 300;
      final double s = _rand() * 6, spin = (_rand() - .5) * 700;
      final Color cc = col[j % 5];
      _add(1.7 + _rand(), (_Item i, double k, double dt) {
        vx *= 1 - 1.8 * dt;
        vy = vy * (1 - 1.8 * dt) + 460 * dt;
        px += vx * dt;
        py += vy * dt;
        i
          ..x = px + math.sin(i.t * 6 + s) * 9
          ..y = py
          ..s = 1
          ..r = i.t * spin
          ..o = 1 - smooth(.75, 1, k);
      }, (Canvas c, _Item i) {
        c.save();
        c.scale(1, math.cos(i.t * 9 + s));
        _fill.color = cc.withValues(alpha: i.o);
        c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-5, -3, 10, 6), const Radius.circular(1.5)), _fill);
        c.restore();
      });
    }
  }

  @override
  void dust(double x, double y, double p) {
    for (int j = 0; j < 8; j++) {
      final double d = (j < 4 ? -1 : 1) * (40 + _rand() * 80) * (.4 + p);
      final double r = 6 + _rand() * 9 * (.4 + p);
      final double rise = _rand();
      _add(.55, (_Item i, double k, _) {
        i
          ..x = x + d * (.35 + .65 * (1 - math.pow(1 - k, 2)))
          ..y = y - 4 - k * 18 * rise
          ..s = .5 + k
          ..r = 0
          ..o = .5 * (1 - k);
      }, (Canvas c, _Item i) {
        _fill.color = const Color(0xFFE9D6B8).withValues(alpha: i.o);
        c.drawCircle(Offset.zero, r, _fill);
      });
    }
  }

  @override
  void puff(double x, double y) {
    onEvent?.call('puff');
    for (int j = 0; j < 16; j++) {
      final double a = .25 + (_rand() - .5) * 1.2, v = 120 + _rand() * 220, r = 3 + _rand() * 9;
      final Color col = j % 4 != 0 ? const Color(0xFFE8F4FF) : const Color(0xFF9FD8FF);
      _add(.6 + _rand() * .35, (_Item i, double k, _) {
        final double d = v * (1 - math.pow(1 - k, 2)) * .8;
        i
          ..x = x + math.cos(a) * d
          ..y = y + math.sin(a) * d
          ..s = .6 + k * .8
          ..r = 0
          ..o = .8 * (1 - k);
      }, (Canvas c, _Item i) {
        _fill.color = col.withValues(alpha: i.o);
        c.drawCircle(Offset.zero, r, _fill);
      });
    }
  }

  @override
  void dizzy(double x, double y) {
    onEvent?.call('dizzy');
    final Path star = _star5();
    for (int j = 0; j < 3; j++) {
      _add(1.6, (_Item i, double k, _) {
        final double a = i.t * 7 + j * 2.1;
        i
          ..x = x + math.cos(a) * 62 * size
          ..y = y - 10 * (size - 1) + math.sin(a) * 17 * size
          ..s = .8 + math.sin(a) * .25
          ..r = i.t * 90
          ..o = smooth(0, .1, k) * (1 - smooth(.75, 1, k));
      }, (Canvas c, _Item i) => _paintOutlined(c, star, const Color(0xFFFFD34D), i.o, stroke: 2));
    }
  }
}

class _Item {
  _Item(this.life, this.step, this.draw);
  final double life;
  final void Function(_Item i, double k, double dt) step;
  final void Function(Canvas c, _Item i) draw;
  double t = 0, x = 0, y = 0, s = 1, r = 0, o = 1;
}
