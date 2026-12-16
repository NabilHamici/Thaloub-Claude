import 'package:material_ui/material_ui.dart';

/// Layout debug overlay. Enable with `--dart-define=DEBUG_LAYOUT=true`.
abstract final class DebugLayout {
  static const bool enabled = bool.fromEnvironment(
    'DEBUG_LAYOUT',
    defaultValue: false,
  );
}

/// Draws stage-level guides: safe insets, Thaloob zone, carousel rect.
class HomeLayoutDebugOverlay extends StatelessWidget {
  const HomeLayoutDebugOverlay({
    super.key,
    required this.stageSize,
    required this.safePadding,
    required this.zone,
    required this.carousel,
    required this.dock,
    required this.topBar,
    this.force = false,
  });

  final Size stageSize;
  final EdgeInsets safePadding;
  final Rect zone;
  final Rect carousel;
  final Rect dock;
  final Rect topBar;
  final bool force;

  @override
  Widget build(BuildContext context) {
    if (!force && !DebugLayout.enabled) {
      return const SizedBox.shrink();
    }
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _HomeDebugPainter(
            stageSize: stageSize,
            safePadding: safePadding,
            zone: zone,
            carousel: carousel,
            dock: dock,
            topBar: topBar,
          ),
        ),
      ),
    );
  }
}

class _HomeDebugPainter extends CustomPainter {
  _HomeDebugPainter({
    required this.stageSize,
    required this.safePadding,
    required this.zone,
    required this.carousel,
    required this.dock,
    required this.topBar,
  });

  final Size stageSize;
  final EdgeInsets safePadding;
  final Rect zone;
  final Rect carousel;
  final Rect dock;
  final Rect topBar;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint fill = Paint()..style = PaintingStyle.fill;
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Safe insets
    fill.color = const Color(0x55FF9800);
    if (safePadding.left > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, safePadding.left, size.height), fill);
    }
    if (safePadding.right > 0) {
      canvas.drawRect(
        Rect.fromLTWH(
          size.width - safePadding.right,
          0,
          safePadding.right,
          size.height,
        ),
        fill,
      );
    }

    stroke.color = const Color(0xFF00E5FF);
    canvas.drawRect(zone, stroke);

    stroke.color = const Color(0xFFFF4081);
    canvas.drawRect(carousel, stroke);

    stroke.color = const Color(0xFF69F0AE);
    canvas.drawRect(dock, stroke);

    stroke.color = const Color(0xFFFFFFFF);
    canvas.drawRect(topBar, stroke);

    final TextPainter tp = TextPainter(
      text: TextSpan(
        text:
            'stage ${stageSize.width.toStringAsFixed(0)}×${stageSize.height.toStringAsFixed(0)}\n'
            'safe L${safePadding.left.toStringAsFixed(0)} '
            'R${safePadding.right.toStringAsFixed(0)}\n'
            'zone ${zone.width.toStringAsFixed(0)}×${zone.height.toStringAsFixed(0)}',
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 14,
          fontWeight: FontWeight.w700,
          shadows: <Shadow>[Shadow(blurRadius: 4, color: Color(0xFF000000))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 280);
    tp.paint(canvas, Offset(safePadding.left + 8, 8));
  }

  @override
  bool shouldRepaint(covariant _HomeDebugPainter oldDelegate) {
    return oldDelegate.stageSize != stageSize ||
        oldDelegate.safePadding != safePadding ||
        oldDelegate.zone != zone ||
        oldDelegate.carousel != carousel;
  }
}
