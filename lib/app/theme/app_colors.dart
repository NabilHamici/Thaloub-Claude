import 'package:material_ui/material_ui.dart';

/// M0.2+ color tokens — aligned to `docs/reference/home_premium.html`.
abstract final class AppColors {
  // Letters (HTML --ra / --sa / --ma)
  static const Color letterRa = Color(0xFF9A6BFF);
  static const Color letterRaDeep = Color(0xFF4B1FA8);
  static const Color letterSin = Color(0xFF22D3A0);
  static const Color letterSinDeep = Color(0xFF0A6B4B);
  static const Color letterMim = Color(0xFFFFA33F);
  static const Color letterMimDeep = Color(0xFFB4560A);
  static const Color letterMagic = Color(0xFFE64FA0);
  static const Color letterMagicDeep = Color(0xFFB2286B);

  // Gold eyebrow / accents
  static const Color gold = Color(0xFFFFD36B);
  static const Color goldStar = Color(0xFFFFC42E);
  static const Color goldStarDeep = Color(0xFFD9950A);
  static const Color goldStarLite = Color(0xFFFFF2B0);

  // CTA
  static const Color ctaHighlight = Color(0xFFFFC247);
  static const Color ctaStart = Color(0xFFFFB52E);
  static const Color ctaEnd = Color(0xFFFF7A18);
  static const Color ctaEdge = Color(0xFFB34D08);

  // Ink / surfaces (dark UI)
  static const Color ink = Color(0xFF0A0626);
  static const Color inkMuted = Color(0x9EFFFFFF); // --mut ~62%
  static const Color paper = Color(0xFFFFF8EC);
  static const Color paperWarm = Color(0xFFFFF3DC);
  static const Color white = Color(0xFFFFFFFF);
  static const Color tx = white;

  // Glass
  static const Color glassFillTop = Color(0x26FFFFFF); // ~15%
  static const Color glassFillBottom = Color(0x0BFFFFFF); // ~4.5%
  static const Color glassBorder = Color(0x2EFFFFFF); // ~18%
  static const Color glassHighlight = Color(0x38FFFFFF); // ~22%
  static const Color glass = Color(0x26FFFFFF);
  static const Color shelfPurple = Color(0xFF1B1250);

  // Stage / aurora sky
  static const Color stageTop = Color(0xFF170D4C);
  static const Color stageBottom = Color(0xFF09051F);
  static const Color stageGlow = Color(0xFF4A2BAA);
  static const Color auroraPurple = Color(0xFF6D3BFF);
  static const Color auroraTeal = Color(0xFF13B58C);
  static const Color auroraPink = Color(0xFFE64FA0);
  static const Color auroraCorner = Color(0xFF7A3FE4);
  static const Color auroraCornerTeal = Color(0xFF0F9C86);

  // Hills
  static const Color hillFarTop = Color(0xFF3A2A9A);
  static const Color hillFarBottom = Color(0xFF150C48);
  static const Color hillNearTop = Color(0xFF1B6E86);
  static const Color hillNearBottom = Color(0xFF0A1F4A);
  static const Color hillSilhouette = Color(0xFF120A3E);
  static const Color rimStart = letterRa;
  static const Color rimMid = Color(0xFF7DF0D0);
  static const Color rimEnd = Color(0xFFFFB060);

  // Hero pedestal
  static const Color halo = Color(0xB3A078FF);
  static const Color discTop = Color(0xFF5B3AC9);
  static const Color discBottom = Color(0xFF2B1A7E);
  static const Color lockBadge = Color(0xFF1B1250);

  // Firefly / stars
  static const Color firefly = Color(0xFFFFE58A);
  static const Color sparkle = firefly;

  // Compat aliases (gallery / older names)
  static const Color skyNight = stageTop;
  static const Color skyMid = Color(0xFF34198A);
  static const Color skyGlow = auroraCorner;
  static const Color skyDawn = Color(0xFFE86FA8);
  static const Color skyTop = stageTop;
  static const Color skyBottom = stageBottom;
  static const Color purpleDeep = Color(0xFF2B1B6B);
  static const Color purpleMid = Color(0xFF5B2FB8);
  static const Color moon = gold;
  static const Color moonCore = Color(0xFFFFFBEA);
  static const Color farHillTop = hillFarTop;
  static const Color farHillBottom = hillFarBottom;
  static const Color midHillTop = Color(0xFF2F4FA8);
  static const Color midHillBottom = Color(0xFF1E2B7E);
  static const Color nearHillTop = hillNearTop;
  static const Color nearHillBottom = hillNearBottom;
  static const Color padTop = discTop;
  static const Color padBottom = discBottom;
  static const Color padShadow = Color(0x80000000);
  static const Color trailBarTop = Color(0x26FFFFFF);
  static const Color trailBarBottom = Color(0x0BFFFFFF);
  static const Color clipStop = Color(0xFFFFF4DC);
  static const Color clipStopEdge = Color(0xFFC9B8F0);
  static const Color sunGlow = gold;
  static const Color sunCore = goldStarDeep;
  static const Color hillFarTopAlias = hillFarTop;
  static const Color treeTrunk = Color(0xFF1B2766);
  static const Color treeCanopy = Color(0xFF26398A);
  static const Color treeCanopyLite = Color(0xFF4A6AD0);
  static const Color flowerYellow = gold;
  static const Color flowerPink = letterMagic;
  static const Color cloud = Color(0xFFFFBEE1);
  static const Color trailLocked = Color(0xFF6A5A9A);

  static const LinearGradient ctaGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[ctaHighlight, ctaEnd],
  );

  static const LinearGradient homeSkyGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[stageTop, stageBottom],
  );

  static const LinearGradient skyGradient = homeSkyGradient;

  static const LinearGradient glassFill = LinearGradient(
    begin: Alignment(-0.6, -1),
    end: Alignment(0.8, 1),
    colors: <Color>[glassFillTop, glassFillBottom],
  );

  static const LinearGradient purpleEnvironment = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[stageTop, purpleMid],
  );

  static const LinearGradient chipFill = glassFill;

  static const LinearGradient rimGradient = LinearGradient(
    colors: <Color>[rimStart, rimMid, rimEnd],
  );

  static Color letterFor(String letter) {
    switch (letter) {
      case 'ر':
      case 'رَ':
        return letterRa;
      case 'س':
      case 'سَ':
        return letterSin;
      case 'م':
      case 'مَ':
        return letterMim;
      default:
        return letterMagic;
    }
  }

  static Color letterDeepFor(String letter) {
    switch (letter) {
      case 'ر':
      case 'رَ':
        return letterRaDeep;
      case 'س':
      case 'سَ':
        return letterSinDeep;
      case 'م':
      case 'مَ':
        return letterMimDeep;
      default:
        return letterMagicDeep;
    }
  }
}
