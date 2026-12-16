/// Layout numbers from `docs/reference/Nabil.html` (1280×720 stage).
abstract final class NabilSpacing {
  static const double stageW = 1280;
  static const double stageH = 720;

  /// Shared page margin outside the safe inset.
  static const double pageSide = 48;

  /// Gap between the Thaloob column and the content rail.
  static const double colGap = 12;

  /// Gap between adventure cards (alias of [railGap]).
  static const double gap = 24;

  static const double topInset = 22;
  static const double topSide = pageSide;
  static const double topH = 80;
  static const double headRight = pageSide;
  static const double headTop = 126; // topBarBottom (102) + 24

  /// Section-head text band height (for vertical rhythm).
  static const double sectionHeadH = 40;

  /// Reserved Thaloob column width (design px), matching Nabil.html.
  static const double kThaloobZoneContentW = 372;
  static const double railLeft = kThaloobZoneContentW;
  static const double railTop = 168; // fallback; Home computes dynamically
  static const double railH = 372;
  static const double railGap = gap;

  static const double cardW = 256;
  static const double cardH = 320;
  static const double cardMinW = 220;
  static const double cardMaxW = 280;

  /// Vertical rhythm (8pt grid).
  static const double afterTopBar = 24;
  static const double afterSection = 16;
  static const double beforeDock = 24;
  static const double dockBottom = 32;

  static const double thaloobLeft = 14;
  static const double thaloobBottom = 30;
  static const double thaloobW = 350;
  static const double thaloobH = 420;
  static const double poolLeft = 12;
  static const double poolBottom = 18;
  static const double poolW = 360;
  static const double poolH = 120;
  static const double sayLeft = 176;
  static const double sayTop = 196;
  static const double sayMaxW = 230;
  static const double ctaH = 92;
  static const double ctaMinW = 360;
  static const double round = 62;
  static const double avatar = 76;
  static const double touchMin = 48;
  static const double dockH = 100;
}
