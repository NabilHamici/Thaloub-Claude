import 'dart:math' as math;
import 'dart:ui';

/// Clip particle system — HTML `PF` / `burst` / `pfStep`.
class ClipParticles {
  final List<_P> _items = <_P>[];
  final math.Random _rng = math.Random();

  void clear() => _items.clear();

  void burst(
    double x,
    double y,
    List<Color> cols,
    int n,
    double spd, {
    String kind = 'dot',
  }) {
    for (int i = 0; i < n; i++) {
      final double a = _rng.nextDouble() * math.pi * 2;
      final double s = spd * (0.35 + _rng.nextDouble());
      final bool big = kind == 'puff';
      final bool conf = kind == 'conf';
      _items.add(
        _P(
          x: x,
          y: y,
          vx: math.cos(a) * s,
          vy: math.sin(a) * s - (big ? 20 : 160),
          life: big ? 0.7 : 0.7 + _rng.nextDouble() * 0.6,
          max: big ? 0.7 : 1.3,
          g: big ? -30 : 600,
          rot: _rng.nextDouble() * 360,
          vr: (_rng.nextDouble() - 0.5) * 600,
          kind: kind,
          rad: conf
              ? 0
              : (big
                  ? 10 + _rng.nextDouble() * 10
                  : 4 + _rng.nextDouble() * 7),
          w: conf ? 12 : 0,
          h: conf ? 18 : 0,
          color: cols[i % cols.length],
        ),
      );
    }
  }

  void update(double dt) {
    for (int i = _items.length - 1; i >= 0; i--) {
      final _P p = _items[i];
      p.life -= dt;
      if (p.life <= 0) {
        _items.removeAt(i);
        continue;
      }
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += p.g * dt;
      p.rot += p.vr * dt;
    }
  }

  void render(Canvas canvas) {
    for (final _P p in _items) {
      final double k = (p.life / p.max).clamp(0.0, 1.0);
      final double opacity =
          p.kind == 'puff' ? k * 0.7 : math.min(1.0, k * 1.6);
      final double scale =
          p.kind == 'puff' ? (1.6 - k * 0.9) : (k * 0.9 + 0.1);
      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rot * math.pi / 180);
      canvas.scale(scale);
      final Paint paint = Paint()
        ..color = p.color.withValues(alpha: opacity.clamp(0.0, 1.0));
      if (p.kind == 'conf') {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.w, height: p.h),
            const Radius.circular(3),
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, p.rad, paint);
      }
      canvas.restore();
    }
  }
}

class _P {
  _P({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.max,
    required this.g,
    required this.rot,
    required this.vr,
    required this.kind,
    required this.rad,
    required this.w,
    required this.h,
    required this.color,
  });

  double x, y, vx, vy, life, max, g, rot, vr, rad, w, h;
  String kind;
  Color color;
}
