import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppShadows {
  static List<BoxShadow> card = <BoxShadow>[
    BoxShadow(
      color: AppColors.ink.withValues(alpha: 0.18),
      blurRadius: 28,
      offset: const Offset(0, 14),
    ),
    BoxShadow(
      color: AppColors.white.withValues(alpha: 0.55),
      blurRadius: 0,
      offset: const Offset(0, -2),
      spreadRadius: 0,
    ),
  ];

  static List<BoxShadow> ctaRest = <BoxShadow>[
    const BoxShadow(
      color: AppColors.ctaEdge,
      offset: Offset(0, 8),
      blurRadius: 0,
    ),
    BoxShadow(
      color: AppColors.ctaEnd.withValues(alpha: 0.35),
      blurRadius: 24,
      offset: const Offset(0, 16),
    ),
  ];

  static List<BoxShadow> ctaPressed = <BoxShadow>[
    const BoxShadow(
      color: AppColors.ctaEdge,
      offset: Offset(0, 2),
      blurRadius: 0,
    ),
    BoxShadow(
      color: AppColors.ctaEnd.withValues(alpha: 0.28),
      blurRadius: 12,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> glass = <BoxShadow>[
    BoxShadow(
      color: const Color(0xFF3C5AA0).withValues(alpha: 0.22),
      blurRadius: 16,
      offset: const Offset(0, 8),
    ),
    const BoxShadow(
      color: Color(0x403C5AA0),
      offset: Offset(0, 5),
      blurRadius: 0,
    ),
  ];
}
