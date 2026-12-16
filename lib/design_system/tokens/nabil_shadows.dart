import 'package:material_ui/material_ui.dart';

import 'nabil_colors.dart';

abstract final class NabilShadows {
  static const List<BoxShadow> avatar = <BoxShadow>[
    BoxShadow(
      color: Color(0x730A0528),
      blurRadius: 20,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> starPill = <BoxShadow>[
    BoxShadow(color: NabilColors.ctaEdge, offset: Offset(0, 6)),
    BoxShadow(
      color: Color(0x660A0528),
      blurRadius: 24,
      offset: Offset(0, 14),
    ),
  ];

  static const List<BoxShadow> round = <BoxShadow>[
    BoxShadow(
      color: Color(0x590A0528),
      blurRadius: 20,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> card = <BoxShadow>[
    BoxShadow(
      color: Color(0xA6080420),
      blurRadius: 34,
      offset: Offset(0, 22),
      spreadRadius: -10,
    ),
  ];

  static const List<BoxShadow> ctaRest = <BoxShadow>[
    BoxShadow(color: NabilColors.ctaEdge, offset: Offset(0, 8)),
    BoxShadow(
      color: Color(0x73782800),
      blurRadius: 26,
      offset: Offset(0, 18),
    ),
  ];

  static const List<BoxShadow> ctaPressed = <BoxShadow>[
    BoxShadow(color: NabilColors.ctaEdge, offset: Offset(0, 2)),
    BoxShadow(
      color: Color(0x66782800),
      blurRadius: 14,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> dock = <BoxShadow>[
    BoxShadow(
      color: Color(0x8C080420),
      blurRadius: 40,
      offset: Offset(0, 18),
    ),
  ];

  static const List<BoxShadow> speech = <BoxShadow>[
    BoxShadow(
      color: Color(0x2E28145A),
      offset: Offset(0, 10),
    ),
    BoxShadow(
      color: Color(0x59080420),
      blurRadius: 28,
      offset: Offset(0, 16),
    ),
  ];

  static const List<BoxShadow> tab = <BoxShadow>[
    BoxShadow(
      color: Color(0x1F28145A),
      blurRadius: 14,
      offset: Offset(-6, -6),
    ),
  ];

  static const List<Shadow> logoText = <Shadow>[
    Shadow(color: NabilColors.logoShadow1, offset: Offset(0, 4)),
    Shadow(color: NabilColors.logoShadow2, offset: Offset(0, 8)),
    Shadow(color: Color(0x8C0A0528), offset: Offset(0, 14), blurRadius: 24),
  ];

  static const List<Shadow> ctaText = <Shadow>[
    Shadow(color: Color(0x8C963C00), offset: Offset(0, 3)),
  ];

  static const List<Shadow> sectionTitle = <Shadow>[
    Shadow(color: Color(0x590A0528), offset: Offset(0, 3)),
  ];
}
