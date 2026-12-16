import 'dart:math' as math;

/// Stable identifiers for the رَسَمَ adventure and its nine steps.
///
/// These strings are stored in every progress record, so they must never
/// change meaning. Reordering or adding steps later keeps old records valid
/// because they are keyed by these ids, not by card position.
abstract final class FathaIds {
  /// Adventure id (PDF §9.1 `adventureId`).
  static const String adventure = 'FTH-01';

  /// Content version written into every record (PDF §9.1 `contentVersion`).
  static const String contentVersion = 'fatha_2.1.0';

  /// Reward policy (PDF §9.1 `rewardPolicyId`): one path star per step.
  static const String rewardPolicy = 'reward_v1';

  /// App version written into sessions (pubspec `version`).
  static const String appVersion = '1.0.0+1';

  /// The nine steps of the approved path, in path order.
  static const List<String> steps = <String>[
    'ra_clip', // 1  رَ intro
    'ra_run', // 2  Thaloub Run
    'sa_clip', // 3  سَ intro
    'sa_balloons', // 4  سَ balloons
    'ma_intro', // 5  مَ intro
    'ma_factory', // 6  مَ factory
    'paint', // 7  magic painting
    'join', // 8  letter bridge
    'trail', // 9  sound trail
  ];

  /// The PDF engine each step runs on (PDF §4, §8.3).
  static const Map<String, String> engineOf = <String, String>{
    'ra_clip': 'letter_intro',
    'ra_run': 'thaloob_run',
    'sa_clip': 'letter_intro',
    'sa_balloons': 'pop_catch',
    'ma_intro': 'letter_intro',
    'ma_factory': 'pop_catch',
    'paint': 'pop_catch',
    'join': 'wasl_magic',
    'trail': 'sound_trail',
    // Adult cold-read session. Not a path step (PDF OBS-01; client: before step 1).
    'observer_cold_read': 'observer',
  };

  /// Session step id for the adult cold-read. Absent from [steps], so it
  /// never appears on the path and never earns a star.
  static const String observerStep = 'observer_cold_read';

  /// Avatars a child profile can use.
  static const List<String> avatars = <String>['fox', 'star', 'moon', 'sun', 'leaf', 'drop'];
}

final math.Random _rng = math.Random.secure();

/// A random (version 4) UUID, generated on the device. Used for every record
/// id so records stay unique if they are ever synced (PDF §8.5).
String newId() {
  final List<int> b = List<int>.generate(16, (_) => _rng.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final String h = b.map((int x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
}
