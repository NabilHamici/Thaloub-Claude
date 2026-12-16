import 'package:material_ui/material_ui.dart';

import '../tokens/nabil_typography.dart';

/// Glossy letter bubble (HTML card SVG bubbles) — letter is Flutter Text.
class LetterBubble extends StatelessWidget {
  const LetterBubble({
    super.key,
    required this.letter,
    required this.light,
    required this.deep,
    required this.stroke,
    this.diameter = 72,
    this.fontSize,
  });

  final String letter;
  final Color light;
  final Color deep;
  final Color stroke;
  final double diameter;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final double r = diameter / 2;
    return SizedBox(
      width: diameter,
      height: diameter,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.3, -0.4),
                radius: 0.85,
                colors: <Color>[light, deep],
              ),
              border: Border.all(color: Colors.white, width: 4),
            ),
            child: const SizedBox.expand(),
          ),
          Positioned(
            left: r * 0.18,
            top: r * 0.18,
            child: Transform.rotate(
              angle: -0.52,
              child: Container(
                width: diameter * 0.25,
                height: diameter * 0.14,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ),
          Text(
            letter,
            textAlign: TextAlign.center,
            style: NabilTypography.letterBubble.copyWith(
              fontSize: fontSize ?? (diameter > 64 ? 46 : 38),
              shadows: <Shadow>[
                Shadow(color: stroke, offset: const Offset(0, 0), blurRadius: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
