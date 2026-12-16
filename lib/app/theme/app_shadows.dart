import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppShadows {
  static List<BoxShadow> card = <BoxShadow>[
    BoxShadow(
      color: AppColors.ink.withValues(alpha: 0.45),
      blurRadius: 60,
      offset: const Offset(0, 30),
    ),
  ];

  static List<BoxShadow> glassDeep = <BoxShadow>[
    BoxShadow(
      color: const Color(0xFF04001E).withValues(alpha: 0.45),
      blurRadius: 60,
      offset: const Offset(0, 30),
    ),
  ];

  static List<BoxShadow> glass = glassDeep;

  static List<BoxShadow> ctaRest = <BoxShadow>[
    const BoxShadow(
      color: AppColors.ctaEdge,
      offset: Offset(0, 9),
      blurRadius: 0,
    ),
    BoxShadow(
      color: AppColors.ctaEnd.withValues(alpha: 0.5),
      blurRadius: 50,
      offset: const Offset(0, 26),
    ),
  ];

  static List<BoxShadow> ctaPressed = <BoxShadow>[
    const BoxShadow(
      color: AppColors.ctaEdge,
      offset: Offset(0, 2),
      blurRadius: 0,
    ),
    BoxShadow(
      color: AppColors.ctaEnd.withValues(alpha: 0.45),
      blurRadius: 22,
      offset: const Offset(0, 10),
    ),
  ];
}
