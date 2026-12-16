import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Gold label with gradient hairlines (HTML `.eyebrow`).
class Eyebrow extends StatelessWidget {
  const Eyebrow({
    super.key,
    required this.text,
    this.centered = false,
  });

  final String text;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final Widget line = Container(
      width: 34,
      height: 2,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[Color(0x00FFD36B), AppColors.gold],
        ),
      ),
    );
    final Widget lineEnd = Container(
      width: 34,
      height: 2,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[AppColors.gold, Color(0x00FFD36B)],
        ),
      ),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment:
          centered ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: <Widget>[
        if (centered) line else line,
        const SizedBox(width: 12),
        Text(text, style: AppTypography.eyebrow),
        if (centered) ...<Widget>[
          const SizedBox(width: 12),
          lineEnd,
        ],
      ],
    );
  }
}
