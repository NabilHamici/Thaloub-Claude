import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart'
    show FontWeight, InlineSpan, TextAlign, TextDirection, TextPainter, TextSpan, TextStyle;

import '../../app/theme/app_colors.dart';

/// Shared art for the Letter مَ intro and factory game. Everything is drawn
/// in code; مَ keeps its app identity colour (orange).
abstract final class MaArt {
  static const Color ma = AppColors.letterMim;
  static const Color maDeep = AppColors.letterMimDeep;
  static const Color ink = Color(0xFF2A1B54);

  static TextStyle cairo(double size, Color c) =>
      TextStyle(fontFamily: 'Cairo', fontSize: size, fontWeight: FontWeight.w900, color: c, height: 1.0);

  static TextPainter text(InlineSpan span) =>
      TextPainter(text: span, textDirection: TextDirection.rtl, textAlign: TextAlign.center)..layout();

  // ------------------------------------------------------------ the letter

  /// The big letter: «م» in Cairo with a soft 3D extrusion, and its fatha
  /// drawn as its own piece so it can fly in and land on the letter.
  ///
  /// [fatha]: 0 hidden … 1 in place. [fathaFrom]: where the flying fatha is
  /// (relative to [c], in letter units) while [fatha] < 1. [squash] / [glow]
  /// for the stamp and pulse.
  static void letter(
    Canvas canvas,
    Offset c, {
    double size = 300,
    double fatha = 1,
    Offset? fathaFlight,
    double fathaRot = 0,
    double squash = 0,
    double glow = 0,
    double alpha = 1,
  }) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    // Squash toward the floor (pivot at the letter's foot).
    final double foot = size * .42;
    canvas.translate(0, foot);
    canvas.scale(1 + squash * .5, 1 - squash);
    canvas.translate(0, -foot);
    if (glow > .01) {
      canvas.drawCircle(
        Offset(0, -size * .05),
        size * .85,
        Paint()
          ..shader = Gradient.radial(Offset(0, -size * .05), size * .85, <Color>[
            const Color(0xFFFFE3B0).withValues(alpha: .8 * glow * alpha),
            const Color(0x00FFE3B0),
          ]),
      );
    }
    final TextPainter back = text(TextSpan(text: 'م', style: cairo(size, maDeep.withValues(alpha: alpha))));
    final TextPainter face = text(TextSpan(text: 'م', style: cairo(size, ma.withValues(alpha: alpha))));
    final TextPainter hi = text(TextSpan(text: 'م', style: cairo(size, const Color(0xFFFFD08A).withValues(alpha: .7 * alpha))));
    final Offset o = Offset(-face.width / 2, -face.height / 2);
    for (int i = 6; i >= 1; i--) {
      back.paint(canvas, o + Offset(i * size * .008, i * size * .012));
    }
    face.paint(canvas, o);
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(o.dx, o.dy, face.width, face.height * .52));
    hi.paint(canvas, o + Offset(-size * .006, -size * .01));
    canvas.restore();
    // The fatha sits over the head of the letter (its loop, on the right).
    if (fatha > .001) {
      final Offset home = fathaHome(size);
      final Offset at = fathaFlight != null && fatha < 1 ? fathaFlight : home;
      fathaMark(canvas, at, size: size, rot: fathaRot, alpha: alpha * fatha.clamp(0.0, 1.0));
    }
    canvas.restore();
  }

  /// Where the fatha rests, relative to the letter centre (letter units).
  static Offset fathaHome(double size) => Offset(size * .035, -size * .405);

  /// The fatha: a short slanted stroke, same orange, with depth.
  static void fathaMark(Canvas canvas, Offset at, {double size = 300, double rot = 0, double alpha = 1}) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(rot);
    final double w = size * .2, th = size * .065;
    final Offset a = Offset(-w / 2, w * .2), b = Offset(w / 2, -w * .2);
    Paint p(Color c, double sw) => Paint()
      ..color = c.withValues(alpha: alpha)
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(a + Offset(th * .25, th * .35), b + Offset(th * .25, th * .35), p(maDeep, th));
    canvas.drawLine(a, b, p(ma, th));
    canvas.drawLine(a + Offset(-th * .05, -th * .18), b + Offset(-th * .05, -th * .18), p(const Color(0xFFFFE0B0), th * .3));
    canvas.restore();
  }

  // ------------------------------------------------------------ cubes & things

  /// A letter cube (front face with the letter, top and side faces).
  static void cube(Canvas canvas, Offset c, String letter, Color color, Color deep, {double s = 70, double rot = 0}) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rot);
    final double h = s / 2, d = s * .22;
    final Path top = Path()
      ..moveTo(-h, -h)
      ..lineTo(-h + d, -h - d)
      ..lineTo(h + d, -h - d)
      ..lineTo(h, -h)
      ..close();
    final Path side = Path()
      ..moveTo(h, -h)
      ..lineTo(h + d, -h - d)
      ..lineTo(h + d, h - d)
      ..lineTo(h, h)
      ..close();
    canvas.drawPath(top, Paint()..color = Color.lerp(color, const Color(0xFFFFFFFF), .35)!);
    canvas.drawPath(side, Paint()..color = deep);
    final RRect front = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s, height: s), Radius.circular(s * .16));
    canvas.drawRRect(front, Paint()..color = color);
    canvas.drawRRect(front.deflate(s * .08), Paint()..color = const Color(0xFFFFFFFF));
    final TextPainter tp = text(TextSpan(text: letter, style: cairo(s * .62, deep)));
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2 + s * .04));
    canvas.restore();
  }

  static void mCube(Canvas canvas, Offset c, {double s = 70, double rot = 0}) =>
      cube(canvas, c, 'مَ', ma, maDeep, s: s, rot: rot);

  static void banana(Canvas canvas, Offset c, {double s = 1, double rot = 0}) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rot - .35);
    canvas.scale(s);
    final Path b = Path()
      ..moveTo(-46, -12)
      ..quadraticBezierTo(-10, 40, 48, -4)
      ..quadraticBezierTo(56, -14, 50, -18)
      ..quadraticBezierTo(4, 14, -38, -20)
      ..close();
    canvas.drawPath(b.shift(const Offset(3, 5)), Paint()..color = const Color(0x33000000));
    canvas.drawPath(b, Paint()..color = const Color(0xFFFFD43B));
    canvas.drawPath(
      Path()
        ..moveTo(-34, -8)
        ..quadraticBezierTo(4, 22, 42, -6),
      Paint()
        ..color = const Color(0xFFF2B705)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-30, -14)
        ..quadraticBezierTo(0, 8, 30, -8),
      Paint()
        ..color = const Color(0x99FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(const Offset(-44, -15), 5, Paint()..color = const Color(0xFF6B4A1E));
    canvas.drawCircle(const Offset(52, -16), 4, Paint()..color = const Color(0xFF6B4A1E));
    canvas.restore();
  }

  static void apple(Canvas canvas, Offset c, {double s = 1, double rot = 0}) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rot);
    canvas.scale(s);
    canvas.drawCircle(const Offset(-12, 4), 26, Paint()..color = const Color(0xFFE84855));
    canvas.drawCircle(const Offset(12, 4), 26, Paint()..color = const Color(0xFFE84855));
    canvas.drawCircle(const Offset(-14, -6), 8, Paint()..color = const Color(0x66FFFFFF));
    canvas.drawLine(const Offset(0, -18), const Offset(4, -32), Paint()
      ..color = const Color(0xFF6B4A1E)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round);
    canvas.drawOval(Rect.fromCenter(center: const Offset(14, -30), width: 22, height: 11), Paint()..color = const Color(0xFF3FB97E));
    canvas.restore();
  }

  static void carrot(Canvas canvas, Offset c, {double s = 1, double rot = 0}) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rot + .5);
    canvas.scale(s);
    canvas.drawPath(
      Path()
        ..moveTo(-16, -26)
        ..lineTo(16, -26)
        ..lineTo(2, 40)
        ..close(),
      Paint()..color = const Color(0xFFFF8A2B),
    );
    for (int i = -1; i <= 1; i++) {
      canvas.drawOval(Rect.fromCenter(center: Offset(i * 8.0, -38), width: 9, height: 24), Paint()..color = const Color(0xFF3FB97E));
    }
    canvas.restore();
  }

  static void cupcake(Canvas canvas, Offset c, {double s = 1, double rot = 0}) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rot);
    canvas.scale(s);
    canvas.drawPath(
      Path()
        ..moveTo(-26, 0)
        ..lineTo(26, 0)
        ..lineTo(18, 30)
        ..lineTo(-18, 30)
        ..close(),
      Paint()..color = const Color(0xFF5AB8F0),
    );
    canvas.drawCircle(const Offset(-12, -6), 16, Paint()..color = const Color(0xFFFF9CC8));
    canvas.drawCircle(const Offset(12, -6), 16, Paint()..color = const Color(0xFFFF9CC8));
    canvas.drawCircle(const Offset(0, -18), 16, Paint()..color = const Color(0xFFFF9CC8));
    canvas.drawCircle(const Offset(0, -34), 6, Paint()..color = const Color(0xFFE84855));
    canvas.restore();
  }

  /// A small parachute above an object; [sway] tilts it.
  static void parachute(Canvas canvas, Offset hook, double sway, {Color color = const Color(0xFF52D1C6)}) {
    canvas.save();
    canvas.translate(hook.dx, hook.dy);
    canvas.rotate(sway);
    final Path canopy = Path()
      ..moveTo(-44, -62)
      ..quadraticBezierTo(0, -118, 44, -62)
      ..quadraticBezierTo(30, -56, 22, -62)
      ..quadraticBezierTo(11, -56, 0, -62)
      ..quadraticBezierTo(-11, -56, -22, -62)
      ..quadraticBezierTo(-30, -56, -44, -62)
      ..close();
    canvas.drawPath(canopy, Paint()..color = color);
    canvas.drawPath(
      Path()
        ..moveTo(-20, -96)
        ..quadraticBezierTo(0, -108, 20, -96),
      Paint()
        ..color = const Color(0x77FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    final Paint line = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = 1.6;
    for (final double x in <double>[-44, -16, 16, 44]) {
      canvas.drawLine(Offset(x, -62), const Offset(0, -4), line);
    }
    canvas.restore();
  }

  /// The word card «مَوْزَة» with its مَ in orange, and a banana.
  static void wordCard(Canvas canvas, Offset c, {double k = 1, double glow = 0}) {
    if (k < .01) {
      return;
    }
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(k);
    final TextPainter tp = text(TextSpan(
      style: cairo(96, ink).copyWith(height: 1.3),
      children: const <InlineSpan>[
        TextSpan(text: 'مَ', style: TextStyle(color: AppColors.letterMim)),
        TextSpan(text: 'وْزَة'),
      ],
    ));
    final double w = tp.width + 170, hh = tp.height + 16;
    final RRect r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: w, height: hh), const Radius.circular(38));
    if (glow > .01) {
      canvas.drawRRect(
        r.inflate(14),
        Paint()
          ..color = const Color(0xFFFFE3B0).withValues(alpha: .75 * glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
      );
    }
    canvas.drawRRect(r.shift(const Offset(0, 7)), Paint()..color = const Color(0x33000000));
    canvas.drawRRect(r, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawRRect(
      r,
      Paint()
        ..color = AppColors.letterMim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
    tp.paint(canvas, Offset(-tp.width / 2 + 50, -tp.height / 2 + 6));
    banana(canvas, Offset(-w / 2 + 64, 4), s: .9);
    canvas.restore();
  }

  // ------------------------------------------------------------ the cart

  /// The factory cart Thaloub pushes. [c] = centre of its tub's rim.
  static void cart(Canvas canvas, Offset c, double wheelAngle, {double w = 220}) {
    final double h = 76;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    // Handle (behind, on the left: Thaloub pushes from there).
    final Paint metal = Paint()
      ..color = const Color(0xFF5B6F8F)
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(-w / 2 + 6, 18)
        ..lineTo(-w / 2 - 34, -34)
        ..lineTo(-w / 2 - 52, -34),
      metal,
    );
    // Tub.
    final Path tub = Path()
      ..moveTo(-w / 2, 0)
      ..lineTo(w / 2, 0)
      ..lineTo(w / 2 - 16, h)
      ..lineTo(-w / 2 + 16, h)
      ..close();
    canvas.drawPath(
      tub,
      Paint()
        ..shader = Gradient.linear(const Offset(0, 0), Offset(0, h), const <Color>[Color(0xFF7A5CFA), Color(0xFF4B33C7)]),
    );
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-w / 2 - 6, -8, w + 12, 16), const Radius.circular(8)), Paint()..color = const Color(0xFF9C86FF));
    for (int i = -1; i <= 1; i++) {
      canvas.drawCircle(Offset(i * w * .3, h * .5), 6, Paint()..color = const Color(0xFFB9A8FF));
    }
    // Wheels.
    for (final double wx in <double>[-w * .3, w * .3]) {
      canvas.save();
      canvas.translate(wx, h + 10);
      canvas.rotate(wheelAngle);
      canvas.drawCircle(Offset.zero, 20, Paint()..color = const Color(0xFF2E2A4F));
      canvas.drawCircle(Offset.zero, 9, Paint()..color = const Color(0xFFD9D4FF));
      canvas.drawLine(const Offset(-15, 0), const Offset(15, 0), Paint()
        ..color = const Color(0xFFD9D4FF)
        ..strokeWidth = 3);
      canvas.restore();
    }
    canvas.restore();
  }

  /// Small sparkle star path.
  static Path star(double s) => Path()
    ..moveTo(0, -s)
    ..lineTo(s * .28, -s * .28)
    ..lineTo(s, 0)
    ..lineTo(s * .28, s * .28)
    ..lineTo(0, s)
    ..lineTo(-s * .28, s * .28)
    ..lineTo(-s, 0)
    ..lineTo(-s * .28, -s * .28)
    ..close();

  static double ease(double u) => 1 - math.pow(1 - u.clamp(0.0, 1.0), 3).toDouble();
}
