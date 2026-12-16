import 'package:material_ui/material_ui.dart';

import '../../core/localization/path_strings.dart';

/// Constants ported from `docs/reference/thaloob_run.html` (ENG-G02 / CFG).
abstract final class RaRunConfig {
  static const String target = PathStrings.letterRa;
  static const int quota = 3;
  static const double speed = 340;
  static const double groundY = 590;
  static const double foxX = 930;
  /// RTL: fox on the right, world scrolls leftward (dir = -1).
  static const double dir = -1;
  static const double jumpV = 1150;
  static const double jumpG = 2500;
  static const double stumbleMs = 900;
  static const double stumbleSpeed = 0.35;
  static const int hintAfterMisses = 2;

  static const double paperW0 = 6100;
  static const double paperW1 = 11600;

  /// Paper-section gold-coin arcs. HTML / earlier native had **4**; M2-F uses **2**.
  /// Scoped to the notebook section only — does not change [quota] or coin pickup.
  static const int paperArcCount = 2;

  /// Coins per paper arc (HTML `mkArc(..., 5)`).
  static const int coinsPerPaperArc = 5;

  static const Size stage = Size(1280, 720);

  /// HTML `RIBC` — ribbon colour advances with each glowing letter collected.
  static const List<Color> ribColors = <Color>[
    Color(0xFFFFC93C),
    Color(0xFFFF5470),
    Color(0xFFB38AFF),
    Color(0xFF7B3FE4),
  ];
}

enum RaRunObjKind {
  mush,
  stump,
  tent,
  tentlog,
  bushP,
  plat,
  orb,
  coin,
  sign,
}

class RaRunObj {
  RaRunObj({
    required this.kind,
    required this.w,
    this.y = 0,
    this.top = 0,
    this.wid = 0,
    this.text = '',
    this.bob = 0,
  });

  final RaRunObjKind kind;
  double w;
  double y;
  double top;
  double wid;
  String text;
  double bob;
  bool hit = false;
  bool done = false;
  double wob = 0;
}

class RaObstacleHitbox {
  const RaObstacleHitbox(this.hw, this.hh);
  final double hw;
  final double hh;
}

const Map<RaRunObjKind, RaObstacleHitbox> kRaObstacles =
    <RaRunObjKind, RaObstacleHitbox>{
  RaRunObjKind.mush: RaObstacleHitbox(50, 46),
  RaRunObjKind.stump: RaObstacleHitbox(56, 62),
  RaRunObjKind.tent: RaObstacleHitbox(74, 94),
  RaRunObjKind.tentlog: RaObstacleHitbox(74, 94),
  RaRunObjKind.bushP: RaObstacleHitbox(52, 58),
};

List<RaRunObj> buildRaLevel() {
  const double gy = RaRunConfig.groundY;
  final List<RaRunObj> L = <RaRunObj>[
    RaRunObj(kind: RaRunObjKind.sign, w: -90, text: 'ابدأ'),
    RaRunObj(kind: RaRunObjKind.mush, w: 1500),
    RaRunObj(kind: RaRunObjKind.stump, w: 2300),
    RaRunObj(kind: RaRunObjKind.mush, w: 3100),
    RaRunObj(kind: RaRunObjKind.tent, w: 3900),
    RaRunObj(kind: RaRunObjKind.plat, w: 5000, top: 170, wid: 320),
    RaRunObj(kind: RaRunObjKind.orb, w: 5000, y: gy - 255, bob: 1),
    // Notebook paper: two coin arcs (was four: 6775, 7900, 8675, 9700 + 10375).
    // Kept first + mid arcs; dropped 7900, 9700, and the orb-adjacent 10375 arc.
    RaRunObj(kind: RaRunObjKind.bushP, w: 6900),
    ..._arc(6775, RaRunConfig.coinsPerPaperArc),
    RaRunObj(kind: RaRunObjKind.bushP, w: 8800),
    ..._arc(8675, RaRunConfig.coinsPerPaperArc),
    RaRunObj(kind: RaRunObjKind.bushP, w: 10500),
    RaRunObj(kind: RaRunObjKind.orb, w: 10500, y: gy - 250, bob: 2),
    RaRunObj(kind: RaRunObjKind.sign, w: 12000, text: '٢٠٠م'),
    RaRunObj(kind: RaRunObjKind.mush, w: 12800),
    RaRunObj(kind: RaRunObjKind.stump, w: 13500),
    RaRunObj(kind: RaRunObjKind.tentlog, w: 14400),
    RaRunObj(kind: RaRunObjKind.orb, w: 14400, y: gy - 270, bob: 3),
  ];
  L.sort((RaRunObj a, RaRunObj b) => a.w.compareTo(b.w));
  return L;
}

List<RaRunObj> _arc(double w, int n) {
  const double gy = RaRunConfig.groundY;
  return <RaRunObj>[
    for (int i = 0; i < n; i++)
      RaRunObj(
        kind: RaRunObjKind.coin,
        w: w + i * 62,
        y: gy - (112 + 170 * 4 * (n > 1 ? i / (n - 1) : 0.5) *
            (1 - (n > 1 ? i / (n - 1) : 0.5))),
        bob: i * 0.7,
      ),
  ];
}

String arNum(int n) {
  const List<String> digits = <String>[
    '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
  ];
  return n.toString().split('').map((String d) => digits[int.parse(d)]).join();
}
