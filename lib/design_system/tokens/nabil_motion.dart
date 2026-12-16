import 'package:material_ui/material_ui.dart';

/// Motion tokens from `docs/reference/Nabil.html` keyframes / transitions.
abstract final class NabilMotion {
  static const Duration iris = Duration(milliseconds: 1500);
  static const Duration irisBusyLock = Duration(milliseconds: 1550);
  static const Duration bubbleReset = Duration(milliseconds: 1800);
  static const Duration giggleSpeak = Duration(milliseconds: 1400);
  static const Duration soonSpeak = Duration(milliseconds: 1700);
  static const Duration helloSpeak = Duration(milliseconds: 1300);
  static const Duration parentsSpeak = Duration(milliseconds: 1500);
  static const Duration restartSpeak = Duration(milliseconds: 1200);
  static const Duration wobble = Duration(milliseconds: 500);
  static const Duration cardHover = Duration(milliseconds: 350);
  static const Duration ctaPulse = Duration(milliseconds: 2000);
  static const Duration ctaSheen = Duration(milliseconds: 3600);
  static const Duration ctaPress = Duration(milliseconds: 120);
  static const Duration starTwinkle = Duration(milliseconds: 3200);
  static const Duration ghostDrift = Duration(milliseconds: 14000);
  static const Duration openGlow = Duration(milliseconds: 2600);
  static const Duration bubblePop = Duration(milliseconds: 500);
  static const Duration roundPress = Duration(milliseconds: 150);
  static const Duration reducedCrossFade = Duration(milliseconds: 280);

  /// cubic-bezier(.6, 0, .3, 1)
  static const Curve irisCurve = Cubic(0.6, 0, 0.3, 1);

  /// cubic-bezier(.2, 1.4, .4, 1)
  static const Curve cardSpring = Cubic(0.2, 1.4, 0.4, 1);

  /// cubic-bezier(.2, 1.6, .4, 1)
  static const Curve bubbleSpring = Cubic(0.2, 1.6, 0.4, 1);

  static const Curve soft = Curves.easeInOut;
}
