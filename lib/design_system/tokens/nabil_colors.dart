import 'package:material_ui/material_ui.dart';

/// Exact colour tokens from `docs/reference/Nabil.html` `:root` + CSS.
abstract final class NabilColors {
  static const Color night = Color(0xFF1B1040);
  static const Color dusk = Color(0xFF2E1A6B);
  static const Color violet = Color(0xFF4A2A9E);
  static const Color glow = Color(0xFF8B5CF6);
  static const Color ink = Color(0xFF2A1B54);
  static const Color paper = Color(0xFFFFF8EC);
  static const Color gold = Color(0xFFFFC93C);
  static const Color cta1 = Color(0xFFFFB52E);
  static const Color cta2 = Color(0xFFFF7A18);
  static const Color ctaEdge = Color(0xFFC4560B);
  static const Color ra = Color(0xFF7B3FE4);
  static const Color sa = Color(0xFF13A777);
  static const Color ma = Color(0xFFF5871F);
  static const Color white = Color(0xFFFFFFFF);
  static const Color iris = cta1;
  static const Color irisLabel = Color(0xFF4A2300);
  static const Color pageBg0 = Color(0xFF3A2290);
  static const Color pageBg1 = Color(0xFF241353);
  static const Color pageBg2 = Color(0xFF150C33);
  static const Color stage0 = Color(0xFF4B2BB4);
  static const Color stage1 = Color(0xFF2E1A6B);
  static const Color stage2 = Color(0xFF190E3D);
  static const Color orb1 = Color(0xFF7C4DFF);
  static const Color orb2 = Color(0xFFFF7A18);
  static const Color orb3 = Color(0xFF13A777);
  static const Color hillFar = Color(0xFF26145E);
  static const Color hillMid = Color(0xFF1E0F4E);
  static const Color hillNear = Color(0xFF170B3D);
  static const Color logoShadow1 = Color(0xFF6D3FD0);
  static const Color logoShadow2 = Color(0xFF4A2A9E);
  static const Color sectionSub = Color(0xFFC9B8FF);
  static const Color starPillTop = Color(0xFFFFC24A);
  static const Color starPillBot = Color(0xFFFF9A1F);
  static const Color starPillText = Color(0xFF4A2300);
  static const Color avatarTop = Color(0xFFFFE9C2);
  static const Color avatarBot = Color(0xFFFFC27A);
  static const Color tagTop = Color(0xFF8B5CF6);
  static const Color tagBot = Color(0xFF5B2FD0);
  static const Color tagEdge = Color(0xFF3A1C99);
  static const Color lockedTabBg = Color(0xFFE4DAF7);
  /// Dark enough for ≥4.5:1 on [lockedTabBg].
  static const Color lockedTabFg = Color(0xFF3A2A6E);
  static const Color dockTop = Color(0xD95E3AC8); // rgba(94,58,200,.85)
  static const Color dockBot = Color(0xEB3A1E8C); // rgba(58,30,140,.92)
  static const Color lockBadge = Color(0xC7160A3C); // rgba(22,10,60,.78)
  static const Color glassFill = Color(0x1FFFFFFF); // rgba(255,255,255,.12)
  static const Color glassBorder = Color(0x47FFFFFF); // .28

  static const RadialGradient pageBackground = RadialGradient(
    center: Alignment(0.4, -0.8),
    radius: 1.2,
    colors: <Color>[pageBg0, pageBg1, pageBg2],
    stops: <double>[0, 0.45, 1],
  );

  static const RadialGradient stageBackground = RadialGradient(
    center: Alignment(0.44, -0.84),
    radius: 1.0,
    colors: <Color>[stage0, stage1, stage2],
    stops: <double>[0, 0.42, 1],
  );

  static const LinearGradient ctaGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[cta1, cta2],
  );

  static const LinearGradient starPillGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[starPillTop, starPillBot],
  );

  static const LinearGradient dockGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[dockTop, dockBot],
  );

  static const LinearGradient tagGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[tagTop, tagBot],
  );

  static const LinearGradient avatarGradient = LinearGradient(
    begin: Alignment(-0.4, -1),
    end: Alignment(0.4, 1),
    colors: <Color>[avatarTop, avatarBot],
  );
}
