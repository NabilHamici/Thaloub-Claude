import 'package:material_ui/material_ui.dart';

abstract final class AppMotion {
  static const Duration entranceFast = Duration(milliseconds: 400);
  static const Duration entrance = Duration(milliseconds: 560);
  static const Duration entranceSlow = Duration(milliseconds: 700);
  static const Duration press = Duration(milliseconds: 120);
  static const Duration ambient = Duration(seconds: 12);
  static const Duration breath = Duration(milliseconds: 3200);
  static const Duration blink = Duration(milliseconds: 4600);
  static const Duration pulse = Duration(milliseconds: 1800);

  static const Curve spring = Curves.easeOutBack;
  static const Curve soft = Curves.easeInOut;
  static const Curve snappy = Curves.easeOutCubic;
}
