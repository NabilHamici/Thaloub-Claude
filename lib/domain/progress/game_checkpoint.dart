/// A game's saved position inside a step (PDF §8.2 p23 `snapshot()` /
/// `restore()`; §9.3 p26 Checkpoint `engineState` + `stateVersion`).
///
/// Games produce these at safe points (a round has started, a choice has
/// been made) and are rebuilt from them after the app was closed or killed
/// (SAVE-01, p29). Storage is the same SQLite store as everything else;
/// games never persist anything themselves.
class GameCheckpoint {
  const GameCheckpoint({
    required this.stateVersion,
    required this.nextRound,
    required this.roundsCompleted,
    required this.state,
  });

  /// Format version of [state] for this game. A checkpoint whose version
  /// the game does not know is discarded and the step starts fresh.
  final int stateVersion;

  /// The round (or stage) the game resumes at.
  final int nextRound;

  /// Rounds fully finished before this checkpoint.
  final int roundsCompleted;

  /// The game's own state (JSON-compatible values only).
  final Map<String, Object?> state;

  @override
  String toString() => 'GameCheckpoint(v$stateVersion, next $nextRound, done $roundsCompleted, $state)';
}

/// Where a game sends its checkpoints (the path wires this to the store).
typedef CheckpointSink = void Function(GameCheckpoint checkpoint);

/// Strict readers for checkpoint state: a wrong type or an out-of-range
/// value returns null, so the game can refuse the checkpoint instead of
/// rebuilding a broken scene.
abstract final class CheckpointRead {
  static int? integer(Map<String, Object?> m, String key, {int min = 0, int max = 1 << 30}) {
    final Object? v = m[key];
    return v is int && v >= min && v <= max ? v : null;
  }

  static List<int>? integers(Map<String, Object?> m, String key, {int min = 0, int max = 1 << 30, int maxLength = 64}) {
    final Object? v = m[key];
    if (v is! List || v.length > maxLength) {
      return null;
    }
    final List<int> out = <int>[];
    for (final Object? x in v) {
      if (x is! int || x < min || x > max) {
        return null;
      }
      out.add(x);
    }
    return out;
  }

  static List<String>? strings(Map<String, Object?> m, String key, {int maxLength = 64}) {
    final Object? v = m[key];
    if (v is! List || v.length > maxLength || v.any((Object? x) => x is! String)) {
      return null;
    }
    return v.cast<String>();
  }
}
