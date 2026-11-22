import 'package:material_ui/material_ui.dart';

abstract final class AppRadii {
  static const double sm = 12;
  static const double md = 20;
  static const double card = 32; // mid of 28–36
  static const double pill = 999;

  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(card));
  static const BorderRadius pillRadius = BorderRadius.all(Radius.circular(pill));
  static const BorderRadius smRadius = BorderRadius.all(Radius.circular(sm));
}
