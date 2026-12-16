/// Plain data for child profiles and their learning progress. No storage or
/// UI code here.
library;

/// A child profile on this device. Only an avatar and an optional nickname
/// are kept — no other personal data.
class ChildProfile {
  const ChildProfile({
    required this.childId,
    required this.avatarKey,
    required this.progressEpoch,
    required this.createdAt,
    this.nickname,
  });

  final String childId;
  final String avatarKey;
  final String? nickname;

  /// Goes up by one at every "reset learning progress", so records kept from
  /// before a reset can be told apart from new ones.
  final int progressEpoch;
  final int createdAt;
}

/// One completed step for one child.
class StepRecord {
  const StepRecord({
    required this.stepId,
    required this.timesCompleted,
    required this.firstCompletedAt,
    required this.lastCompletedAt,
    this.bestInGameStars,
  });

  final String stepId;
  final int timesCompleted;
  final int firstCompletedAt;
  final int lastCompletedAt;

  /// Best stars seen inside the game (not the path reward). Null until the
  /// games report them.
  final int? bestInGameStars;
}

/// Everything the path needs to know about one child.
class ChildProgress {
  const ChildProgress({required this.steps, required this.pathStars});

  static const ChildProgress empty = ChildProgress(steps: <String, StepRecord>{}, pathStars: 0);

  /// Completed steps by step id.
  final Map<String, StepRecord> steps;

  /// One-time path rewards granted (at most one per step).
  final int pathStars;

  bool isDone(String stepId) => steps.containsKey(stepId);

  /// How many steps of [order] are done in a row from the start. The card
  /// after them is the current one. Replaying an earlier step can never make
  /// this go down, because it only depends on which steps are done.
  int prefixDone(List<String> order) {
    int n = 0;
    while (n < order.length && steps.containsKey(order[n])) {
      n++;
    }
    return n;
  }
}

enum SessionOutcome { completed, abandoned, interrupted }

/// The result of recording a completed step.
class StepCompletion {
  const StepCompletion({required this.firstCompletion, required this.rewardGranted, required this.pathStars});

  /// The step had never been completed by this child before.
  final bool firstCompletion;

  /// A path star was granted now (false on every replay).
  final bool rewardGranted;

  /// The child's path stars after this completion.
  final int pathStars;
}

/// Row counts for one child, per table (tests and the adult area).
class ChildDataCounts {
  const ChildDataCounts(this.byTable);
  final Map<String, int> byTable;
  int operator [](String table) => byTable[table] ?? 0;
  int get total => byTable.values.fold(0, (int a, int b) => a + b);
}

class UnknownChildException implements Exception {
  const UnknownChildException(this.childId);
  final String childId;
  @override
  String toString() => 'UnknownChildException($childId)';
}
