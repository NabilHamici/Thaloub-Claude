import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Gold star + count pill (RTL: sits top-right on Home).
class StarChip extends StatelessWidget {
  const StarChip({
    super.key,
    required this.count,
    this.onLongPress,
  });

  final int count;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: AppSpacing.touchSecondary),
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.md,
          AppSpacing.xs,
          AppSpacing.sm,
          AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.glass,
          borderRadius: AppRadii.pillRadius,
          border: Border.all(color: AppColors.glassBorder),
          boxShadow: AppShadows.glass,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.star_rounded, color: AppColors.goldStar, size: 28),
            const SizedBox(width: AppSpacing.xs),
            Text('$count', style: AppTypography.chip),
          ],
        ),
      ),
    );
  }
}
