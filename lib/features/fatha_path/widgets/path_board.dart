import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/localization/path_strings.dart';
import '../../../design_system/tokens/nabil_colors.dart';
import '../../../design_system/tokens/nabil_typography.dart';
import '../path_step_data.dart';
import 'path_node.dart' show PathNodeVisualState;
import 'path_step_card.dart';

/// Full-stage 9-step board: 6 top + 3 bottom, RTL purple arrows, letter legend.
class PathBoard extends StatelessWidget {
  const PathBoard({
    super.key,
    required this.progress,
    required this.onCardTap,
    required this.cardKeys,
    this.reduceMotion = false,
    this.wobbleTokens = const <int>[],
  });

  final int progress;
  final void Function(int index) onCardTap;
  final List<GlobalKey> cardKeys;
  final bool reduceMotion;
  final List<int> wobbleTokens;

  PathNodeVisualState _state(int i) {
    if (i < progress) {
      return PathNodeVisualState.done;
    }
    if (i == progress && progress < RasamaPath.stepCount) {
      return PathNodeVisualState.current;
    }
    return PathNodeVisualState.locked;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double boardW = constraints.maxWidth;
        final double boardH = constraints.maxHeight;
        final double side = (boardW * 0.018).clamp(10.0, 20.0);
        final double titleH = (boardH * 0.07).clamp(28.0, 42.0);
        final double legendH = (boardH * 0.055).clamp(22.0, 32.0);
        final double gapY = (boardH * 0.03).clamp(8.0, 16.0);
        final double arrow = (boardW * 0.014).clamp(12.0, 20.0);
        final double gap = (boardW * 0.008).clamp(6.0, 12.0);

        final double usableW = boardW - side * 2;
        final double topCardW = (usableW - 5 * gap - 5 * arrow) / 6;
        final double botCardW = (usableW - 2 * gap - 2 * arrow) / 3;

        final double bodyH = boardH - titleH - legendH - gapY * 2.2;
        final double topCardH = math.min(topCardW * 1.35, bodyH * 0.52);
        final double botCardH = math.min(botCardW * 0.72, bodyH * 0.42);

        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: side),
            child: Column(
              children: <Widget>[
                SizedBox(
                  height: titleH,
                  child: Center(
                    child: Text(
                      PathStrings.boardTitle,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: NabilTypography.sectionTitle.copyWith(
                        fontSize: (titleH * 0.55).clamp(16.0, 26.0),
                        height: 1.2,
                        shadows: const <Shadow>[
                          Shadow(offset: Offset(0, 2), color: Color(0x66080420)),
                        ],
                      ),
                    ),
                  ),
                ),
                SizedBox(height: gapY * 0.4),
                // Top row: steps 0..5 (RTL visual order = 1..6)
                SizedBox(
                  height: topCardH,
                  child: Row(
                    textDirection: TextDirection.rtl,
                    children: <Widget>[
                      for (int i = 0; i < 6; i++) ...<Widget>[
                        if (i > 0) _ArrowSlot(width: arrow + gap, lit: i <= progress),
                        Expanded(
                          child: Center(
                            child: PathStepCard(
                              key: cardKeys[i],
                              step: RasamaPath.steps[i],
                              state: _state(i),
                              reduceMotion: reduceMotion,
                              wobbleToken: i < wobbleTokens.length
                                  ? wobbleTokens[i]
                                  : 0,
                              width: topCardW,
                              height: topCardH,
                              onTap: () => onCardTap(i),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // Down arrow from step 6 toward bottom row
                SizedBox(
                  height: gapY * 1.1,
                  child: Center(
                    child: CustomPaint(
                      size: Size(arrow * 1.2, gapY),
                      painter: _DownArrowPainter(lit: progress >= 6),
                    ),
                  ),
                ),
                // Bottom row: 7 under 6 (left) → 8 → 9 (Z continuation).
                SizedBox(
                  height: botCardH,
                  child: Row(
                    textDirection: TextDirection.ltr,
                    children: <Widget>[
                      for (int j = 0; j < 3; j++) ...<Widget>[
                        if (j > 0)
                          _ArrowSlot(
                            width: arrow + gap,
                            lit: (6 + j) <= progress,
                            pointRight: true,
                          ),
                        Expanded(
                          child: Center(
                            child: PathStepCard(
                              key: cardKeys[6 + j],
                              step: RasamaPath.steps[6 + j],
                              state: _state(6 + j),
                              reduceMotion: reduceMotion,
                              wobbleToken: (6 + j) < wobbleTokens.length
                                  ? wobbleTokens[6 + j]
                                  : 0,
                              width: botCardW,
                              height: botCardH,
                              onTap: () => onCardTap(6 + j),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  height: legendH,
                  child: const _LetterLegend(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ArrowSlot extends StatelessWidget {
  const _ArrowSlot({
    required this.width,
    required this.lit,
    this.pointRight = false,
  });

  final double width;
  final bool lit;
  final bool pointRight;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: CustomPaint(
        painter: _HArrowPainter(lit: lit, pointRight: pointRight),
      ),
    );
  }
}

/// Horizontal path arrow. Default tip points left (RTL top row).
class _HArrowPainter extends CustomPainter {
  _HArrowPainter({required this.lit, this.pointRight = false});

  final bool lit;
  final bool pointRight;

  @override
  void paint(Canvas canvas, Size size) {
    final Color c = lit ? NabilColors.gold : NabilColors.glow.withValues(alpha: 0.55);
    final Paint p = Paint()
      ..color = c
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final double y = size.height / 2;
    final double left = size.width * 0.15;
    final double right = size.width * 0.85;
    canvas.drawLine(Offset(left, y), Offset(right, y), p);
    final double tipX = pointRight ? right : left;
    final double wing = pointRight ? -size.width * 0.22 : size.width * 0.22;
    final Path tip = Path()
      ..moveTo(tipX, y)
      ..lineTo(tipX + wing, y - 6)
      ..lineTo(tipX + wing, y + 6)
      ..close();
    canvas.drawPath(tip, Paint()..color = c);
  }

  @override
  bool shouldRepaint(covariant _HArrowPainter oldDelegate) {
    return oldDelegate.lit != lit || oldDelegate.pointRight != pointRight;
  }
}

class _DownArrowPainter extends CustomPainter {
  _DownArrowPainter({required this.lit});

  final bool lit;

  @override
  void paint(Canvas canvas, Size size) {
    final Color c = lit ? NabilColors.gold : NabilColors.glow.withValues(alpha: 0.55);
    final Paint p = Paint()
      ..color = c
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final double x = size.width / 2;
    canvas.drawLine(Offset(x, 2), Offset(x, size.height - 8), p);
    final Path tip = Path()
      ..moveTo(x, size.height - 2)
      ..lineTo(x - 7, size.height - 12)
      ..lineTo(x + 7, size.height - 12)
      ..close();
    canvas.drawPath(tip, Paint()..color = c);
  }

  @override
  bool shouldRepaint(covariant _DownArrowPainter oldDelegate) {
    return oldDelegate.lit != lit;
  }
}

class _LetterLegend extends StatelessWidget {
  const _LetterLegend();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          PathStrings.legendLabel,
          style: NabilTypography.sectionSub.copyWith(
            fontSize: 13,
            color: NabilColors.white.withValues(alpha: 0.75),
          ),
        ),
        const SizedBox(width: 14),
        const _LegendChip(letter: PathStrings.letterRa, color: NabilColors.ra),
        const SizedBox(width: 10),
        const _LegendChip(letter: PathStrings.letterSin, color: NabilColors.sa),
        const SizedBox(width: 10),
        const _LegendChip(letter: PathStrings.letterMim, color: NabilColors.ma),
      ],
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({required this.letter, required this.color});

  final String letter;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Text(
        letter,
        style: NabilTypography.letterBubble.copyWith(
          fontSize: 16,
          height: 1.2,
          color: NabilColors.white,
          shadows: const <Shadow>[],
        ),
      ),
    );
  }
}
