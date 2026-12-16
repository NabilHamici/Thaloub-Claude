import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/debug/debug_layout.dart';
import '../../design_system/components/paint_pool.dart';
import '../../design_system/components/speech_bubble.dart';
import '../../design_system/tokens/nabil_spacing.dart';
import 'code_thaloob_controller.dart';
import 'thaloob_view.dart';

/// Reserved left-column stage for Thaloob on Home.
///
/// Zone width = [NabilSpacing.kThaloobZoneContentW] plus the left safe-area
/// inset. Fox / pool / bubble share one feet anchor — they cannot drift apart.
class ThaloobStage extends StatelessWidget {
  const ThaloobStage({
    super.key,
    required this.controller,
    required this.stageSize,
    required this.safePadding,
    required this.bubbleText,
    required this.bubbleKey,
    required this.onTap,
    this.topBarHeight = 102,
    this.reduceMotion = false,
    this.debug = false,
    this.contentWidth,
    this.bottomMargin = 30,
    this.headroom = 0,
    this.groundBuilder,
  });

  final CodeThaloobController controller;
  final Size stageSize;
  final EdgeInsets safePadding;
  final String bubbleText;
  final Key bubbleKey;
  final VoidCallback onTap;
  final double topBarHeight;
  final bool reduceMotion;
  final bool debug;

  /// Zone width without the safe inset (default: the Nabil 372 column).
  final double? contentWidth;

  /// Space kept free under Thaloob's ground (e.g. for a button).
  final double bottomMargin;

  /// Space kept free above Thaloob's head (room for the speech bubble).
  final double headroom;

  /// What Thaloob stands on (default: the paint pool), sized to the pool
  /// rect, which is centred on his feet.
  final Widget Function(Rect groundRect)? groundBuilder;

  static double zoneContentWidth([double? stageHeight]) =>
      NabilSpacing.kThaloobZoneContentW;

  static double zoneWidth({
    double? stageHeight,
    required double safeLeft,
  }) => math.max(0, safeLeft) + zoneContentWidth();

  @override
  Widget build(BuildContext context) {
    final ThaloobStageLayout layout = ThaloobStageLayout.resolve(
      stageSize: stageSize,
      safePadding: safePadding,
      topBarHeight: topBarHeight,
      bounds: controller.visibleBounds,
      feet: controller.feetAnchor,
      head: controller.headAnchor,
      contentWidth: contentWidth,
      bottomMargin: bottomMargin,
      headroom: headroom,
    );

    return Positioned(
      left: 0,
      top: topBarHeight,
      width: layout.zone.width,
      height: layout.zone.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Positioned(
            left: layout.poolRect.left,
            top: layout.poolRect.top,
            width: layout.poolRect.width,
            height: layout.poolRect.height,
            child: groundBuilder?.call(layout.poolRect) ??
                PaintPool(
                  width: layout.poolRect.width,
                  height: layout.poolRect.height,
                ),
          ),
          Positioned(
            left: layout.puppetRect.left,
            top: layout.puppetRect.top,
            width: layout.puppetRect.width,
            height: layout.puppetRect.height,
            child: ThaloobView(
              controller: controller,
              width: layout.puppetRect.width,
              height: layout.puppetRect.height,
              enableReach: false,
              playGiggleOnTap: false,
              onTap: onTap,
            ),
          ),
          Positioned(
            left: layout.bubbleOrigin.dx,
            top: layout.bubbleOrigin.dy,
            child: SpeechBubble(
              key: bubbleKey,
              text: bubbleText,
              reduceMotion: reduceMotion,
              maxWidth: layout.bubbleMaxWidth,
            ),
          ),
          if (debug || DebugLayout.enabled)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _ZoneDebugPainter(layout: layout),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ThaloobStageLayout {
  const ThaloobStageLayout({
    required this.zone,
    required this.puppetRect,
    required this.puppetSize,
    required this.poolRect,
    required this.feetInZone,
    required this.headInZone,
    required this.bubbleOrigin,
    required this.bubbleMaxWidth,
    required this.artScale,
  });

  final Rect zone;
  final Rect puppetRect;
  final Size puppetSize;
  final Rect poolRect;
  final Offset feetInZone;
  final Offset headInZone;
  final Offset bubbleOrigin;
  final double bubbleMaxWidth;
  final double artScale;

  /// Layout with real art bounds (no symmetric padding).
  ///
  /// Feet land at `boxLeft + (feet.dx - bounds.left) * scale`, matching
  /// [renderParts] heroFit when fitBounds is the same real rect.
  static ThaloobStageLayout resolve({
    required Size stageSize,
    required EdgeInsets safePadding,
    required double topBarHeight,
    required Rect bounds,
    required Offset feet,
    required Offset head,
    double? contentWidth,
    double bottomMargin = 30,
    double headroom = 0,
  }) {
    final double safeLeft = math.max(0, safePadding.left);
    final double safeRight = math.max(0, safePadding.right);
    final double contentW = contentWidth ?? NabilSpacing.kThaloobZoneContentW;
    final double zoneW = safeLeft + contentW;
    final double zoneH = math.max(1, stageSize.height - topBarHeight);
    final Rect zone = Rect.fromLTWH(0, topBarHeight, zoneW, zoneH);

    const double pad = 12;
    // Seat from bounds.top → feet.dy (not bounds.bottom) so layout scale
    // matches heroFit u = min(fitW/artW, fitH/artH).
    final Rect seat = Rect.fromLTRB(
      bounds.left,
      bounds.top,
      bounds.right,
      feet.dy,
    );
    final double artW = seat.width;
    final double artH = math.max(1.0, seat.height);
    final double availW = contentW - pad * 2;
    final double availH = math.max(8.0, zoneH - bottomMargin - headroom);
    final double scale = math.min(availW / artW, availH / artH);

    final double poolW = artW * scale * 1.1;
    final double poolH = poolW / 3;

    final double boxLeft = safeLeft + (contentW - artW * scale) / 2;
    final double feetX = boxLeft + (feet.dx - bounds.left) * scale;
    final double feetY = zoneH - bottomMargin - poolH * 0.3;
    final Size puppetSize = Size(artW * scale, artH * scale);
    final Rect puppetRect = Rect.fromLTWH(
      boxLeft,
      feetY - puppetSize.height,
      puppetSize.width,
      puppetSize.height,
    );

    final Offset feetInZone = Offset(feetX, feetY);
    final Offset headInZone = Offset(
      boxLeft + (head.dx - bounds.left) * scale,
      puppetRect.top + (head.dy - bounds.top) * scale,
    );

    final Rect poolRect = Rect.fromCenter(
      center: Offset(feetX, feetY + 4),
      width: poolW,
      height: poolH,
    );

    // Bubble sits above the head, centered on head X; may peek 16px into
    // the rail fade, never over card text. contentLeft = zone right + colGap.
    final double contentLeft = safeLeft + contentW + NabilSpacing.colGap;
    final double bubbleMaxW = math.min(230.0, contentW * 0.7);
    final double headR = 22 * scale;
    const double bubbleBodyH = 64;
    double bubbleX = headInZone.dx - bubbleMaxW / 2;
    double bubbleY = headInZone.dy - headR - bubbleBodyH - 8;
    final double maxRight = contentLeft + 16 - bubbleMaxW;
    bubbleX = bubbleX.clamp(safeLeft + 8, math.max(safeLeft + 8, maxRight));
    bubbleY = bubbleY.clamp(0.0, math.max(0.0, zoneH * 0.42));

    return ThaloobStageLayout(
      zone: zone,
      puppetRect: puppetRect,
      puppetSize: puppetSize,
      poolRect: poolRect,
      feetInZone: feetInZone,
      headInZone: headInZone,
      bubbleOrigin: Offset(bubbleX, bubbleY),
      bubbleMaxWidth: bubbleMaxW,
      artScale: scale,
    );
  }

  /// Rig feet in puppet-local px (must match [feetInZone] - puppet origin).
  Offset get feetInPuppet => Offset(
        feetInZone.dx - puppetRect.left,
        feetInZone.dy - puppetRect.top,
      );
}

class _ZoneDebugPainter extends CustomPainter {
  _ZoneDebugPainter({required this.layout});

  final ThaloobStageLayout layout;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    stroke.color = const Color(0xFF00E5FF);
    canvas.drawRect(Offset.zero & size, stroke);

    stroke.color = const Color(0xFFFFEB3B);
    canvas.drawRect(layout.puppetRect, stroke);

    stroke.color = const Color(0xFF76FF03);
    canvas.drawRect(layout.poolRect, stroke);

    final Paint fill = Paint()..style = PaintingStyle.fill;
    fill.color = const Color(0xFFFF1744);
    canvas.drawCircle(layout.feetInZone, 6, fill);
    fill.color = const Color(0xFFD500F9);
    canvas.drawCircle(layout.headInZone, 6, fill);
  }

  @override
  bool shouldRepaint(covariant _ZoneDebugPainter oldDelegate) {
    return oldDelegate.layout != layout;
  }
}
