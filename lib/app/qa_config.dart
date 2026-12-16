import 'package:flutter/foundation.dart';

/// QA-only switches. Off by default and impossible in release builds.
abstract final class QaConfig {
  /// `--dart-define=QA_UNLOCK_ALL=1` opens every path card for manual QA.
  /// Also on in every non-release build while recording / device QA needs
  /// every step open; turn this back to [_unlockDefine] before shipping.
  static const bool _unlockDefine = bool.fromEnvironment('QA_UNLOCK_ALL') || String.fromEnvironment('QA_UNLOCK_ALL') == '1';

  /// Whether every card may be opened out of order.
  static bool get unlockAllCards => unlockAllCardsFor(defineOn: true, release: kReleaseMode);

  /// The rule, separated for tests: only when asked for, and never in a
  /// release build.
  static bool unlockAllCardsFor({required bool defineOn, required bool release}) => defineOn && !release;
}
