import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Glass star chip (HTML `.chip`).
class StarChip extends StatelessWidget {
  const StarChip({
    super.key,
    required this.count,
    this.onLongPress,
    this.useBlur = true,
  });

  final int count;
  final VoidCallback? onLongPress;
  final bool useBlur;

  static String arabicDigits(int n) {
    const String western = '0123456789';
    const String arabic = '٠١٢٣٤٥٦٧٨٩';
    return n.toString().split('').map((String c) {
      final int i = western.indexOf(c);
      return i >= 0 ? arabic[i] : c;
    }).join();
  }

  @override
  Widget build(BuildContext context) {
    Widget body = Container(
      height: 68,
      padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 26, 0),
      decoration: BoxDecoration(
        borderRadius: AppRadii.pillRadius,
        gradient: AppColors.glassFill,
        border: Border.all(color: AppColors.glassBorder, width: 1.5),
        boxShadow: AppShadows.glassDeep,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            arabicDigits(count),
            style: AppTypography.chip.copyWith(
              fontSize: 32,
              fontWeight: FontWeight.w900,
              height: 1.7,
              color: AppColors.white,
            ),
          ),
          const SizedBox(width: 16),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                center: Alignment(-0.3, -0.4),
                colors: <Color>[
                  AppColors.goldStarLite,
                  AppColors.goldStar,
                  AppColors.goldStarDeep,
                ],
                stops: <double>[0, 0.55, 1],
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.goldStar.withValues(alpha: 0.6),
                  blurRadius: 22,
                ),
              ],
            ),
            child: const Icon(
              Icons.star_rounded,
              color: AppColors.white,
              size: 26,
            ),
          ),
        ],
      ),
    );

    if (useBlur) {
      body = ClipRRect(
        borderRadius: AppRadii.pillRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: body,
        ),
      );
    }

    return GestureDetector(
      onLongPress: onLongPress,
      behavior: HitTestBehavior.opaque,
      child: body,
    );
  }
}
