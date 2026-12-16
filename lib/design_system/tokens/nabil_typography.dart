import 'package:material_ui/material_ui.dart';

import 'nabil_colors.dart';

/// Cairo styles with harakat-safe line heights from Nabil.html.
abstract final class NabilTypography {
  static const String family = 'Cairo';

  static const TextStyle logo = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    fontSize: 56,
    height: 1.35,
    color: NabilColors.white,
  );

  static const TextStyle sectionTitle = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    fontSize: 38,
    height: 1.45,
    color: NabilColors.white,
  );

  static const TextStyle sectionSub = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w700,
    fontSize: 20,
    height: 1.55,
    color: NabilColors.sectionSub,
  );

  static const TextStyle starCount = TextStyle(
    // Noto Kufi/Naskh render U+0660 as a real zero; Cairo w900 can look like "·".
    fontFamily: 'NotoKufiArabic',
    fontFamilyFallback: <String>['NotoNaskhArabic', 'Tajawal', family],
    fontWeight: FontWeight.w700,
    fontSize: 30,
    height: 1.4,
    color: NabilColors.starPillText,
  );

  static const TextStyle cardTab = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    fontSize: 34,
    height: 1.7,
    color: NabilColors.ink,
  );

  static const TextStyle tagNew = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    fontSize: 20,
    height: 1.55,
    color: NabilColors.white,
  );

  static const TextStyle cta = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    fontSize: 44,
    height: 1.7,
    color: NabilColors.white,
  );

  static const TextStyle speech = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    fontSize: 32,
    height: 1.5,
    color: NabilColors.ink,
  );

  static const TextStyle letterBubble = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    fontSize: 46,
    height: 1.2,
    color: NabilColors.white,
  );

  static const TextStyle irisLabel = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    fontSize: 46,
    height: 1.5,
    color: NabilColors.irisLabel,
  );

  static const TextStyle ghostLetter = TextStyle(
    fontFamily: family,
    fontWeight: FontWeight.w900,
    color: NabilColors.white,
  );
}
