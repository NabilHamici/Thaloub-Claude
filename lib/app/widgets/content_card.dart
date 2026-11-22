import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Big rounded picture card with soft shadow, inner highlight, white label tab.
class ContentCard extends StatelessWidget {
  const ContentCard({
    super.key,
    required this.label,
    this.child,
    this.width = 220,
    this.height = 160,
    this.onTap,
  });

  final String label;
  final Widget? child;
  final double width;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: AppRadii.cardRadius,
            boxShadow: AppShadows.card,
            border: Border.all(
              color: AppColors.white.withValues(alpha: 0.7),
              width: 2,
            ),
          ),
          child: ClipRRect(
            borderRadius: AppRadii.cardRadius,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                // Soft inner highlight
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.center,
                      colors: <Color>[
                        Color(0x66FFFFFF),
                        Color(0x00FFFFFF),
                      ],
                    ),
                  ),
                ),
                if (child != null) Positioned.fill(child: child!),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.all(AppSpacing.sm),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.white,
                      borderRadius: AppRadii.smRadius,
                    ),
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTypography.cardTab,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
