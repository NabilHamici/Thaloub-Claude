import 'dart:ui';

/// The official app icon (docs/Osratouna_Fatha_Bible_v2.pdf, page 1), drawn
/// from the PDF's own vector geometry: a rounded cream tile and a flat fox
/// head authored in a 128-unit box. Same source as the launcher bitmaps
/// (`tool/generate_brand_icons.swift`) and `assets/brand/app_icon_master.svg`.
abstract final class OfficialIcon {
  static const Color tile = Color(0xFFF7E8DC);
  static const Color ears = Color(0xFFBF5629);
  static const Color head = Color(0xFFE07C3C);
  static const Color muzzle = Color(0xFFFBEFE2);
  static const Color ink = Color(0xFF3A2E26);

  /// Corner radius / side, from the PDF (34 / 105).
  static const double cornerRatio = 34 / 105;

  /// The fox's 128-unit box / tile side, from the PDF (0.508).
  static const double foxBoxRatio = (128 * 1.30208325) / (105 * 3.125);

  /// Native launch screens show the tile at this size (pt / dp), centred.
  static const double launchSide = 160;

  static final Path _head = Path()
    ..moveTo(64, 24)
    ..cubicTo(96, 24, 112, 50, 112, 74)
    ..cubicTo(112, 100, 92, 114, 64, 114)
    ..cubicTo(36, 114, 16, 100, 16, 74)
    ..cubicTo(16, 50, 32, 24, 64, 24)
    ..close();

  static final Path _muzzle = Path()
    ..moveTo(64, 58)
    ..cubicTo(84, 58, 96, 72, 96, 86)
    ..cubicTo(96, 104, 80, 112, 64, 112)
    ..cubicTo(48, 112, 32, 104, 32, 86)
    ..cubicTo(32, 72, 44, 58, 64, 58)
    ..close();

  static final Path _ears = Path()
    ..moveTo(20, 44)
    ..lineTo(30, 6)
    ..lineTo(58, 34)
    ..close()
    ..moveTo(108, 44)
    ..lineTo(98, 6)
    ..lineTo(70, 34)
    ..close();

  /// Paints the tile in [rect] (square). [blink] 0..1 closes the eyes;
  /// [opacity] fades the whole icon.
  static void paint(Canvas canvas, Rect rect, {double blink = 0, double opacity = 1}) {
    if (opacity <= 0) {
      return;
    }
    final Paint p = Paint()..isAntiAlias = true;
    Color a(Color c) => c.withValues(alpha: c.a * opacity);
    final double side = rect.shortestSide;
    final double r = side * cornerRatio;
    canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)), p..color = a(tile));

    final double k = side * foxBoxRatio / 128;
    canvas.save();
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.scale(k);
    canvas.translate(-64, -60);
    canvas.drawPath(_ears, p..color = a(ears));
    canvas.drawPath(_head, p..color = a(head));
    canvas.drawPath(_muzzle, p..color = a(muzzle));
    p.color = a(ink);
    final double eyeH = 12 * (1 - blink.clamp(0.0, 0.9));
    canvas.drawOval(Rect.fromCenter(center: const Offset(48, 64), width: 12, height: eyeH), p);
    canvas.drawOval(Rect.fromCenter(center: const Offset(80, 64), width: 12, height: eyeH), p);
    canvas.drawOval(Rect.fromCenter(center: const Offset(64, 79), width: 12, height: 10), p);
    canvas.restore();
  }
}
