import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart'
    show FontWeight, InlineSpan, TextAlign, TextDirection, TextPainter, TextSpan, TextStyle;

import '../../app/theme/app_colors.dart';
import '../paint/paint_voice.dart' show PaintLetter;
import '../seen_clip/seen_stage_paint.dart' show SeenStagePaint;

/// Balloon palette: warm and bright against the dusk, never green (green
/// belongs to the letter).
const List<Color> kBalloonColors = <Color>[
  Color(0xFFFF6B6B), // coral
  Color(0xFFFFC93C), // sun yellow
  Color(0xFF4FC3F7), // sky blue
  Color(0xFFFF8FC7), // pink
  Color(0xFF9B7BFF), // lilac
  Color(0xFFFF9F43), // orange
];

/// One floating balloon. Physical: it rises, bobs, sways, is pushed by its
/// neighbours and by nearby pops, and springs back toward where it wants
/// to be. A "cover" balloon belongs to a hidden target and travels with it.
class Balloon {
  Balloon({
    required this.pos,
    required this.r,
    required this.color,
    required this.phase,
    this.coverOf = -1,
    this.coverOffset = Offset.zero,
  });

  Offset pos;
  Offset vel = Offset.zero;
  final double r;
  final Color color;
  final double phase;

  /// Index of the target this balloon hides (−1: free balloon).
  int coverOf;
  Offset coverOffset;

  /// Free balloons drift up at this speed and come back from below.
  double rise = 18;

  /// Where a free balloon hovers in the swarm (null: it just drifts).
  Offset? home;

  /// Squash spring (pokes, pops) and tilt.
  double squash = 0, squashV = 0, tilt = 0;

  /// Draw order (higher is in front).
  double z = 0;

  bool get isCover => coverOf >= 0;

  bool hit(Offset p) {
    final Offset d = p - pos;
    return (d.dx * d.dx) / (r * r * 1.25) + (d.dy * d.dy) / (r * r * 1.5) <= 1;
  }
}

/// A hidden token: the green سَ the child is looking for, or a decoy
/// letter (an introduced letter that is not سَ, PDF p10 G01 distractors).
/// The سمكة card kind is kept dormant (VOCAB-01: no vocabulary round).
class BalloonTarget {
  BalloonTarget({required this.anchor, required this.kind, required this.phase, this.decoy}) : pos = anchor;

  Offset anchor, pos;
  final TargetKind kind;
  final double phase;

  /// Set for a decoy: the letter it shows. Null for the round's target.
  final PaintLetter? decoy;
  bool get isDecoy => decoy != null;

  /// 0 hidden … 1 caught.
  bool revealed = false, caught = false;
  double revealT = -1;

  /// A decoy that was tapped: it wobbles, then drifts away (no reward).
  bool dismissed = false;
  double dismissT = -1;

  /// Glint for hints.
  double glint = 0;

  double get radius => kind == TargetKind.seen || isDecoy ? 52 : 78;

  bool hit(Offset p) => (p - pos).distance <= radius + 8;
}

enum TargetKind { seen, samaka }

/// Shards, rings, sparkles, confetti and fireworks for the balloon game.
class BalloonFx {
  final List<_Fx> _items = <_Fx>[];
  final math.Random _r = math.Random(5);
  bool reduce = false;

  void clear() => _items.clear();

  double _rand(double a, double b) => a + (b - a) * _r.nextDouble();

  void pop(Offset p, Color c, double r) {
    _items.add(_Fx.ring(p, r * .8, r * 2.1, const Color(0xFFFFFFFF), .4));
    final int n = reduce ? 5 : 9;
    for (int i = 0; i < n; i++) {
      final double a = i / n * math.pi * 2 + _rand(-.2, .2);
      final double sp = _rand(260, 460);
      _items.add(_Fx.shard(p + Offset(math.cos(a), math.sin(a)) * r * .5, Offset(math.cos(a), math.sin(a)) * sp, c, _rand(0, 6.28)));
    }
    // A falling string.
    _items.add(_Fx.string(p + Offset(0, r * 1.05)));
  }

  void sparkle(Offset p, int n, {Color color = const Color(0xFFFFE27A), double speed = 220}) {
    for (int i = 0; i < (reduce ? (n / 2).ceil() : n); i++) {
      final double a = _rand(0, math.pi * 2);
      final double sp = _rand(.4, 1) * speed;
      _items.add(_Fx.star(p, Offset(math.cos(a), math.sin(a)) * sp, color, _rand(9, 17)));
    }
  }

  void ring(Offset p, double r0, double r1, Color c) => _items.add(_Fx.ring(p, r0, r1, c, .7));

  void confetti(Offset p, int n) {
    for (int i = 0; i < (reduce ? n ~/ 2 : n); i++) {
      final double a = -math.pi / 2 + _rand(-1.3, 1.3);
      final double sp = _rand(380, 900);
      _items.add(_Fx.confetti(p + Offset(_rand(-160, 160), 0), Offset(math.cos(a), math.sin(a)) * sp,
          kBalloonColors[i % kBalloonColors.length], _rand(0, 360)));
    }
  }

  /// A lantern-coloured firework.
  void firework(Offset p) {
    final Color c = kBalloonColors[_r.nextInt(kBalloonColors.length)];
    final int n = reduce ? 10 : 22;
    for (int i = 0; i < n; i++) {
      final double a = i / n * math.pi * 2;
      _items.add(_Fx.spark(p, Offset(math.cos(a), math.sin(a)) * _rand(220, 320), c));
    }
    _items.add(_Fx.ring(p, 10, 150, c, .6));
  }

  void update(double dt) {
    for (final _Fx f in _items) {
      f.t += dt;
      switch (f.kind) {
        case _FxKind.shard:
          f.vel = Offset(f.vel.dx * math.exp(-dt * 2.5), f.vel.dy * math.exp(-dt * 2.5) + 900 * dt);
          f.pos += f.vel * dt;
          f.rot += dt * 9;
        case _FxKind.string:
          f.vel = Offset(0, f.vel.dy + 700 * dt);
          f.pos += f.vel * dt;
        case _FxKind.star:
        case _FxKind.spark:
          f.vel *= math.exp(-dt * (f.kind == _FxKind.spark ? 1.8 : 3));
          f.vel += Offset(0, (f.kind == _FxKind.spark ? 140 : 0) * dt);
          f.pos += f.vel * dt;
        case _FxKind.confetti:
          f.vel = Offset(f.vel.dx * math.exp(-dt * 1.6), math.min(240, f.vel.dy + 1000 * dt));
          f.pos += f.vel * dt + Offset(math.sin(f.t * 7 + f.rot) * 40 * dt, 0);
          f.rot += 5 * dt;
        case _FxKind.ring:
          break;
      }
    }
    _items.removeWhere((_Fx f) => f.t >= f.life);
  }

  void render(Canvas canvas) {
    final Paint fill = Paint()..isAntiAlias = true;
    final Paint stroke = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final _Fx f in _items) {
      final double k = (f.t / f.life).clamp(0.0, 1.0);
      final double o = 1 - k * k;
      switch (f.kind) {
        case _FxKind.shard:
          canvas.save();
          canvas.translate(f.pos.dx, f.pos.dy);
          canvas.rotate(f.rot);
          fill.color = f.color.withValues(alpha: o);
          canvas.drawPath(
            Path()
              ..moveTo(-9, -6)
              ..quadraticBezierTo(0, -12, 10, -4)
              ..lineTo(4, 8)
              ..close(),
            fill,
          );
          canvas.restore();
        case _FxKind.string:
          stroke
            ..color = const Color(0xFFFFFFFF).withValues(alpha: .7 * o)
            ..strokeWidth = 2;
          final Path s = Path()..moveTo(f.pos.dx, f.pos.dy);
          s.cubicTo(f.pos.dx + 10, f.pos.dy + 20, f.pos.dx - 10, f.pos.dy + 40, f.pos.dx + 4, f.pos.dy + 64);
          canvas.drawPath(s, stroke);
        case _FxKind.star:
          canvas.save();
          canvas.translate(f.pos.dx, f.pos.dy);
          canvas.rotate(f.t * 4);
          fill.color = f.color.withValues(alpha: o);
          final double s = f.size * (k < .15 ? k / .15 : 1);
          canvas.drawPath(_star(s), fill);
          canvas.restore();
        case _FxKind.spark:
          fill.color = f.color.withValues(alpha: o);
          canvas.drawCircle(f.pos, 4.5 * (1 - k * .5), fill);
        case _FxKind.ring:
          final double e = 1 - math.pow(1 - k, 3).toDouble();
          stroke
            ..color = f.color.withValues(alpha: .8 * (1 - k))
            ..strokeWidth = 8 * (1 - k) + 1;
          canvas.drawCircle(f.pos, f.r0 + (f.r1 - f.r0) * e, stroke);
        case _FxKind.confetti:
          canvas.save();
          canvas.translate(f.pos.dx, f.pos.dy);
          canvas.rotate(f.rot);
          fill.color = f.color.withValues(alpha: 1 - balloonSmooth(.8, 1, k));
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

double balloonSmooth(double a, double b, double x) {
  final double t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

enum _FxKind { shard, string, star, spark, ring, confetti }

class _Fx {
  _Fx.shard(this.pos, this.vel, this.color, this.rot) : kind = _FxKind.shard, life = .7;
  _Fx.string(this.pos) : kind = _FxKind.string, life = 1, color = const Color(0xFFFFFFFF), vel = Offset.zero;
  _Fx.star(this.pos, this.vel, this.color, this.size) : kind = _FxKind.star, life = .8;
  _Fx.spark(this.pos, this.vel, this.color) : kind = _FxKind.spark, life = 1.2;
  _Fx.ring(this.pos, this.r0, this.r1, this.color, this.life) : kind = _FxKind.ring, vel = Offset.zero;
  _Fx.confetti(this.pos, this.vel, this.color, this.rot) : kind = _FxKind.confetti, life = 2.8;

  final _FxKind kind;
  Offset pos, vel = Offset.zero;
  Color color;
  double life, t = 0, rot = 0, size = 10, r0 = 0, r1 = 0;
}

/// Painting for balloons and targets.
abstract final class BalloonPaint {
  static void balloon(Canvas canvas, Balloon b, {double alpha = 1}) {
    final double sq = b.squash.clamp(-.4, .4);
    canvas.save();
    canvas.translate(b.pos.dx, b.pos.dy);
    // String first (behind the body): a lazy curl that sways.
    final double sway = math.sin(b.phase * 3 + b.tilt * 4) * 8;
    final Path s = Path()..moveTo(0, b.r * 1.08);
    s.cubicTo(sway, b.r * 1.5, -sway, b.r * 1.9, sway * .6, b.r * 2.4);
    canvas.drawPath(
      s,
      Paint()
        ..color = const Color(0xFFFFF4E6).withValues(alpha: .75 * alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.rotate(b.tilt);
    canvas.scale(1 + sq * .5, 1 - sq);
    final double r = b.r;
    final Rect body = Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 2.25);
    canvas.drawOval(
      body.shift(const Offset(0, 6)),
      Paint()..color = const Color(0xFF1B1040).withValues(alpha: .16 * alpha),
    );
    canvas.drawOval(
      body,
      Paint()
        ..shader = Gradient.radial(
          Offset(-r * .35, -r * .45),
          r * 1.6,
          <Color>[
            Color.lerp(b.color, const Color(0xFFFFFFFF), .45)!.withValues(alpha: alpha),
            b.color.withValues(alpha: alpha),
            Color.lerp(b.color, const Color(0xFF2A1240), .35)!.withValues(alpha: alpha),
          ],
          <double>[0, .5, 1],
        ),
    );
    // Knot.
    canvas.drawPath(
      Path()
        ..moveTo(-7, r * 1.1)
        ..lineTo(7, r * 1.1)
        ..lineTo(0, r * 1.0)
        ..close(),
      Paint()..color = Color.lerp(b.color, const Color(0xFF2A1240), .25)!.withValues(alpha: alpha),
    );
    // Gloss.
    canvas.save();
    canvas.translate(-r * .38, -r * .5);
    canvas.rotate(-.5);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * .32, height: r * .62),
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: .55 * alpha),
    );
    canvas.restore();
    canvas.drawCircle(Offset(r * .32, r * .42), r * .07, Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: .35 * alpha));
    canvas.restore();
  }

  static TextStyle _cairo(double size, Color c) =>
      TextStyle(fontFamily: 'Cairo', fontSize: size, fontWeight: FontWeight.w900, color: c, height: 1.2);

  static void _text(Canvas canvas, InlineSpan span, Offset c) {
    final TextPainter tp = TextPainter(text: span, textDirection: TextDirection.rtl, textAlign: TextAlign.center)..layout();
    tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
  }

  /// The green سَ token. [scale] around its centre; [glow] 0..1.
  static void seenToken(Canvas canvas, Offset c, {double scale = 1, double glow = 0, double alpha = 1}) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(scale);
    if (glow > 0.01) {
      canvas.drawCircle(
        Offset.zero,
        92,
        Paint()..shader = Gradient.radial(Offset.zero, 92, <Color>[const Color(0xFFB9FFE6).withValues(alpha: .8 * glow * alpha), const Color(0x00B9FFE6)]),
      );
    }
    canvas.drawCircle(const Offset(0, 5), 52, Paint()..color = const Color(0xFF0A2E25).withValues(alpha: .25 * alpha));
    canvas.drawCircle(Offset.zero, 52, Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: alpha));
    canvas.drawCircle(
      Offset.zero,
      47,
      Paint()
        ..color = AppColors.letterSin.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    _text(canvas, TextSpan(text: 'سَ', style: _cairo(58, AppColors.letterSinDeep.withValues(alpha: alpha))), const Offset(0, 4));
    _text(canvas, TextSpan(text: 'سَ', style: _cairo(58, AppColors.letterSin.withValues(alpha: alpha))), const Offset(-1.5, 1));
    canvas.restore();
  }

  /// The سمكة card: the fish from the Letter س intro, and the word with
  /// its green س.
  static void samakaCard(Canvas canvas, Offset c, {double scale = 1, double glow = 0, double t = 0, double alpha = 1}) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(scale);
    final RRect card = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: 150, height: 160), const Radius.circular(30));
    if (glow > 0.01) {
      canvas.drawRRect(
        card.inflate(18),
        Paint()
          ..color = const Color(0xFFB9FFE6).withValues(alpha: .6 * glow * alpha)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      );
    }
    canvas.drawRRect(card.shift(const Offset(0, 6)), Paint()..color = const Color(0xFF0A2E25).withValues(alpha: .25 * alpha));
    canvas.drawRRect(card, Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: alpha));
    canvas.drawRRect(
      card,
      Paint()
        ..color = AppColors.letterSin.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    SeenStagePaint.fish(canvas, const Offset(4, -28), 0, t * 10, s: .82);
    _text(
      canvas,
      TextSpan(
        style: _cairo(44, const Color(0xFF2A1B54).withValues(alpha: alpha)),
        children: <InlineSpan>[
          TextSpan(text: 'س', style: TextStyle(color: AppColors.letterSin.withValues(alpha: alpha))),
          const TextSpan(text: 'مكة'),
        ],
      ),
      const Offset(0, 44),
    );
    canvas.restore();
  }

  /// A decoy letter token: same shape as the سَ token, in the letter's own
  /// colours (an introduced letter only).
  static void letterToken(Canvas canvas, Offset c, PaintLetter l, {double scale = 1, double alpha = 1, double angle = 0}) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    canvas.scale(scale);
    canvas.drawCircle(const Offset(0, 5), 52, Paint()..color = const Color(0xFF0A2E25).withValues(alpha: .25 * alpha));
    canvas.drawCircle(Offset.zero, 52, Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: alpha));
    canvas.drawCircle(
      Offset.zero,
      47,
      Paint()
        ..color = l.color.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    _text(canvas, TextSpan(text: l.glyph, style: _cairo(58, l.deep.withValues(alpha: alpha))), const Offset(0, 4));
    _text(canvas, TextSpan(text: l.glyph, style: _cairo(58, l.color.withValues(alpha: alpha))), const Offset(-1.5, 1));
    canvas.restore();
  }

  static void target(Canvas canvas, BalloonTarget tg, double t, {double glow = 0, double scale = 1}) {
    if (tg.isDecoy) {
      // Tapped: a quick head-shake wobble, then it floats off and fades.
      final double since = tg.dismissed ? t - tg.dismissT : -1;
      final double wob = since >= 0 && since < .6 ? math.sin(since * 40) * .22 * (1 - since / .6) : 0;
      final double alpha = since < .6 ? 1 : (1 - (since - .6) / 1.2).clamp(0.0, 1.0);
      if (alpha > 0) {
        letterToken(canvas, tg.pos, tg.decoy!, scale: scale, alpha: alpha, angle: wob);
      }
      return;
    }
    if (tg.kind == TargetKind.seen) {
      seenToken(canvas, tg.pos, glow: glow, scale: scale);
    } else {
      samakaCard(canvas, tg.pos, glow: glow, t: t, scale: scale);
    }
  }
}
