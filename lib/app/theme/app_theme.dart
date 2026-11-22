import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_typography.dart';

export 'app_colors.dart';
export 'app_motion.dart';
export 'app_radii.dart';
export 'app_shadows.dart';
export 'app_spacing.dart';
export 'app_typography.dart';

abstract final class AppTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: AppTypography.family,
      scaffoldBackgroundColor: AppColors.skyTop,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.purpleMid,
        primary: AppColors.ctaEnd,
        secondary: AppColors.letterRa,
        surface: AppColors.paper,
        onSurface: AppColors.ink,
      ),
      textTheme: const TextTheme(
        displayLarge: AppTypography.displayXl,
        displayMedium: AppTypography.displayLg,
        titleLarge: AppTypography.title,
        labelLarge: AppTypography.button,
        bodyLarge: AppTypography.label,
        bodyMedium: AppTypography.label,
      ),
    );
  }
}
