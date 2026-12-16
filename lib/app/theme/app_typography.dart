import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Cairo text styles. Display uses height 1.8 so harakat never clip.
abstract final class AppTypography {
  static const String family = 'Cairo';

  /// Body / labels — height 1.55 (M0.1 accepted).
  static const double bodyHeight = 1.55;

  /// Display / letters / buttons — height 1.8 (M0.1 accepted).
  static const double displayHeight = 1.8;

  static const TextStyle displayXl = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    fontSize: 48,
    height: displayHeight,
    color: AppColors.ink,
  );

  static const TextStyle displayLg = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w800,
    fontSize: 36,
    height: displayHeight,
    color: AppColors.ink,
  );

  static const TextStyle button = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w800,
    fontSize: 28,
    height: displayHeight,
    color: AppColors.white,
  );

  static const TextStyle title = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w800,
    fontSize: 22,
    height: bodyHeight,
    color: AppColors.ink,
  );

  static const TextStyle label = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w600,
    fontSize: 16,
    height: bodyHeight,
    color: AppColors.ink,
  );

  static const TextStyle chip = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w800,
    fontSize: 18,
    height: bodyHeight,
    color: AppColors.ink,
  );

  static const TextStyle badge = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w700,
    fontSize: 13,
    height: bodyHeight,
    color: AppColors.white,
  );

  static const TextStyle cardTab = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w700,
    fontSize: 15,
    height: bodyHeight,
    color: AppColors.ink,
  );

  /// Gold eyebrow (HTML `.eyebrow`).
  static const TextStyle eyebrow = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w700,
    fontSize: 17,
    height: bodyHeight,
    color: AppColors.gold,
    letterSpacing: 0.6,
  );

  static const TextStyle homeTitle = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    fontSize: 40,
    height: 1.4,
    color: AppColors.white,
  );

  static const TextStyle wordHero = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    fontSize: 96,
    height: 1.45,
    color: AppColors.white,
  );

  static const TextStyle meta = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w600,
    fontSize: 18,
    height: bodyHeight,
    color: AppColors.inkMuted,
  );
}
