import 'package:material_ui/material_ui.dart';

/// M0.2 color tokens — no hard-coded colours outside `lib/app/theme/`.
abstract final class AppColors {
  // Letters
  static const Color letterRa = Color(0xFF7B3FE4);
  static const Color letterSin = Color(0xFF13A777);
  static const Color letterMim = Color(0xFFF5871F);

  // CTA
  static const Color ctaStart = Color(0xFFFFB52E);
  static const Color ctaEnd = Color(0xFFFF7A18);
  static const Color ctaEdge = Color(0xFFC4560B);

  // Ink / paper / glass
  static const Color ink = Color(0xFF2A1B54);
  static const Color paper = Color(0xFFFFF8EC);
  static const Color glass = Color(0xD1FFFFFF); // ~.82 white
  static const Color glassBorder = Color(0x66FFFFFF);

  // Purple environment (Lingokids-feel shells)
  static const Color purpleDeep = Color(0xFF2B1B6B);
  static const Color purpleMid = Color(0xFF5B2FB8);

  // Forest / sky (HTML preview)
  static const Color skyTop = Color(0xFF7FD2FF);
  static const Color skyBottom = Color(0xFFE4F7FF);
  static const Color sunGlow = Color(0xFFFFF6B0);
  static const Color sunCore = Color(0xFFFFC928);
  static const Color hillFarTop = Color(0xFF9BE08A);
  static const Color hillFarBottom = Color(0xFF6CCB6E);
  static const Color hillMidTop = Color(0xFF6FD16C);
  static const Color hillMidBottom = Color(0xFF3DB354);
  static const Color hillNearTop = Color(0xFF52C45B);
  static const Color hillNearBottom = Color(0xFF2E9E4A);
  static const Color treeTrunk = Color(0xFF8B5A2B);
  static const Color treeCanopy = Color(0xFF4DBA62);
  static const Color treeCanopyLite = Color(0xFF5CC96F);
  static const Color flowerYellow = Color(0xFFFFD84D);
  static const Color flowerPink = Color(0xFFFF8FB1);
  static const Color cloud = Color(0xFFFFFFFF);
  static const Color goldStar = Color(0xFFFFC93C);
  static const Color white = Color(0xFFFFFFFF);
  static const Color inkMuted = Color(0xFF8A82B8);
  static const Color trailLocked = Color(0xFFE6E0F0);
  static const Color windmillWood = Color(0xFFA8672C);
  static const Color windmillSail = Color(0xFFFFF8EC);
  static const Color butterfly = Color(0xFFE0457B);
  static const Color sparkle = Color(0xFFFFE98A);

  static const LinearGradient ctaGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[ctaStart, ctaEnd],
  );

  static const LinearGradient skyGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[skyTop, skyBottom],
  );

  static const LinearGradient purpleEnvironment = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[purpleDeep, purpleMid],
  );

  static Color letterFor(String letter) {
    switch (letter) {
      case 'ر':
        return letterRa;
      case 'س':
        return letterSin;
      case 'م':
        return letterMim;
      default:
        return ink;
    }
  }
}
