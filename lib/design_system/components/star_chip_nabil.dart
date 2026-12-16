import 'package:material_ui/material_ui.dart';

import '../tokens/nabil_colors.dart';
import '../tokens/nabil_radii.dart';
import '../tokens/nabil_shadows.dart';
import '../tokens/nabil_typography.dart';

/// Orange star counter pill (HTML `.pill`).
class StarChipNabil extends StatelessWidget {
  const StarChipNabil({super.key, required this.count, this.onLongPress});

  final int count;
  final VoidCallback? onLongPress;

  static String arabicDigits(int n) {
    const String western = '0123456789';
    // Arabic-Indic digits (U+0660..U+0669). Explicit code points avoid
    // locale/shaper falling back to a middle-dot glyph.
    const List<int> arabic = <int>[
      0x0660, 0x0661, 0x0662, 0x0663, 0x0664,
      0x0665, 0x0666, 0x0667, 0x0668, 0x0669,
    ];
    final String mapped = n.toString().split('').map((String c) {
      final int i = western.indexOf(c);
      return i >= 0 ? String.fromCharCode(arabic[i]) : c;
    }).join();
    return mapped.isEmpty ? String.fromCharCode(0x0660) : mapped;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 62,
        padding: const EdgeInsetsDirectional.fromSTEB(26, 0, 22, 0),
        decoration: const BoxDecoration(
          borderRadius: NabilRadii.starPillRadius,
          gradient: NabilColors.starPillGradient,
          boxShadow: NabilShadows.starPill,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(arabicDigits(count), style: NabilTypography.starCount),
            const SizedBox(width: 12),
            CustomPaint(
              size: const Size(36, 36),
              painter: _StarPainter(),
            ),
          ],
        ),
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Path p = Path()
      ..moveTo(20, 2)
      ..lineTo(25.6, 14)
      ..lineTo(38.6, 15.6)
      ..lineTo(29, 24.5)
      ..lineTo(31.6, 37.4)
      ..lineTo(20, 30.8)
      ..lineTo(8.4, 37.4)
      ..lineTo(11, 24.5)
      ..lineTo(1.4, 15.6)
      ..lineTo(14.4, 14)
      ..close();
    final double s = size.width / 40;
    canvas.save();
    canvas.scale(s, s);
    canvas.drawPath(
      p,
      Paint()
        ..color = const Color(0xFFFFF3B0)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      p,
      Paint()
        ..color = const Color(0xFFB87400)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
