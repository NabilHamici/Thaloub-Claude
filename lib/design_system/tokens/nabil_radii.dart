import 'package:material_ui/material_ui.dart';

abstract final class NabilRadii {
  static const double adventureCard = 38;
  static const double cta = 46;
  static const double dockPill = 64;
  static const double starPill = 31;
  static const double tag = 20;
  static const double speech = 30;
  static const double tabCorner = 30;
  static const double round = 999;

  static const BorderRadius adventureCardRadius =
      BorderRadius.all(Radius.circular(adventureCard));
  static const BorderRadius ctaRadius =
      BorderRadius.all(Radius.circular(cta));
  static const BorderRadius dockPillRadius =
      BorderRadius.all(Radius.circular(dockPill));
  static const BorderRadius starPillRadius =
      BorderRadius.all(Radius.circular(starPill));
  static const BorderRadius speechRadius =
      BorderRadius.all(Radius.circular(speech));
  static const BorderRadius tabRadius = BorderRadius.only(
    topLeft: Radius.circular(tabCorner),
  );
}
