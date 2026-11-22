import 'package:flutter/services.dart';

/// Hides / restores system UI for immersive play sessions.
///
/// Keep this out of widgets so engines and features share one policy.
class ImmersiveMode {
  const ImmersiveMode._();

  /// Enter immersive mode (hide status and navigation bars).
  static Future<void> enter() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  /// Restore the usual system bars (call on session exit / app dispose).
  static Future<void> restore() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
}
