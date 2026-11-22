import 'package:flutter/services.dart';

/// Landscape-only orientation policy for Osratouna Fatha.
///
/// Kept as a named constant so tests can assert the lock without launching UI.
class OrientationLock {
  const OrientationLock._();

  /// Allowed orientations for the whole app (product rule: landscape only).
  static const List<DeviceOrientation> preferred = <DeviceOrientation>[
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ];

  static Future<void> apply() =>
      SystemChrome.setPreferredOrientations(preferred);
}
