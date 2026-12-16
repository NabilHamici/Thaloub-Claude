import '../attempt/learning_records.dart';

/// Mastery and the 48-hour retention review (PDF p3 §1.4, p24, p26, p28).
///
/// What the PDF fixes, and how it is applied here:
/// - Mastery is separate from game success (p24): only observer reading
///   evidence (`ReadingEvidence`, scored 0/1/2 by an adult, p28 §11.2)
///   feeds it. Catching, collecting, dragging after a model, the guided
///   trail and repeating after audio never do (p28 §11.4).
/// - Fields (p26): skillId, estimatedLevel, evidenceCount, lastReviewed,
///   nextReviewAt.
/// - Skill ids for FTH-01 (p25): sound.ra_fatha, sound.sin_fatha,
///   sound.mim_fatha; the word «رَسَمَ» is read.rasama.
/// - "After two days a sample of sounds and a new reserved word are
///   re-tested" (p3), "48 h, then a week if possible" (p28): the review is
///   due 48 h after the child finished the training (step 9).
///
/// Operational choices (documented, adjustable; the PDF leaves them open
/// and calls the observer coding "v2, adjustable after the first cohort"):
/// - estimatedLevel is the most recent observer score for the skill (0, 1
///   or 2), or null with no evidence. No weighting is invented.
/// - A review more than 24 h past its due time is "overdue"; it can still
///   be given, and the real interval is recorded with each score.
/// - The one-week review ("if possible") is not scheduled in this MVP.
abstract final class Skills {
  static const String ra = 'sound.ra_fatha';
  static const String sa = 'sound.sin_fatha';
  static const String ma = 'sound.mim_fatha';
  static const String rasama = 'read.rasama';

  static const List<String> all = <String>[ra, sa, ma, rasama];

  /// The skill an observer item measures, or null for an unknown item.
  static String? ofItem(String itemId) => switch (itemId) {
        'رَ' => ra,
        'سَ' => sa,
        'مَ' => ma,
        'رَسَمَ' => rasama,
        _ => null,
      };
}

/// One Mastery row (PDF p26).
class MasteryRecord {
  const MasteryRecord({
    required this.skillId,
    required this.estimatedLevel,
    required this.evidenceCount,
    required this.lastReviewed,
    required this.nextReviewAt,
  });

  final String skillId;

  /// Latest observer score for this skill: 0, 1, 2, or null (no evidence).
  final int? estimatedLevel;
  final int evidenceCount;

  /// Epoch ms of the latest observer evidence, or null.
  final int? lastReviewed;

  /// Epoch ms when the next review is due, or null (none scheduled).
  final int? nextReviewAt;

  @override
  bool operator ==(Object other) =>
      other is MasteryRecord &&
      other.skillId == skillId &&
      other.estimatedLevel == estimatedLevel &&
      other.evidenceCount == evidenceCount &&
      other.lastReviewed == lastReviewed &&
      other.nextReviewAt == nextReviewAt;

  @override
  int get hashCode => Object.hash(skillId, estimatedLevel, evidenceCount, lastReviewed, nextReviewAt);

  @override
  String toString() => 'Mastery($skillId level $estimatedLevel, n $evidenceCount, last $lastReviewed, next $nextReviewAt)';
}

/// The 48-hour review of FTH-01 (PDF p3, p28).
abstract final class RetentionProbe {
  static const String id = 'FTH-01-retention-48h';
  static const String kind = 'retention_48h';
  static const int round = 1;
  static const Duration interval = Duration(hours: 48);

  /// Operational: after this much past due, the review is "overdue".
  static const Duration overdueAfter = Duration(hours: 24);

  /// "A sample of sounds": the three taught letters, shown as text only
  /// (no audio model, no picture). They were seen in training, so they are
  /// recorded with `unseenVerified: false`.
  static const List<String> soundItems = <String>['رَ', 'سَ', 'مَ'];
}

enum RetentionState {
  /// Step 9 not finished: nothing to retain yet.
  notScheduled,

  /// Scheduled, not yet due.
  pending,

  /// Due now (within [RetentionProbe.overdueAfter] of the due time).
  due,

  /// Past due by more than [RetentionProbe.overdueAfter]; still allowed.
  overdue,

  /// Every available item is scored.
  completed,
}

class RetentionStatus {
  const RetentionStatus({required this.state, required this.dueAt, required this.scored, required this.remaining, required this.transferAvailable});

  final RetentionState state;

  /// Epoch ms the review becomes due, or null when not scheduled.
  final int? dueAt;

  /// Items already scored in this review.
  final List<String> scored;

  /// Items still to score.
  final List<String> remaining;

  /// False until a specialist-approved transfer word bank is in the pack.
  final bool transferAvailable;

  bool get canAdminister => state == RetentionState.due || state == RetentionState.overdue;
}

/// Pure rules: mastery rows and the review status from the evidence.
abstract final class MasteryRules {
  /// Mastery for every FTH-01 skill. [trainingDoneAt] is when step 9 was
  /// first completed (epoch ms), or null.
  static List<MasteryRecord> compute(List<ReadingEvidence> evidence, {required int? trainingDoneAt}) {
    return <MasteryRecord>[
      for (final String skill in Skills.all) _one(skill, evidence, trainingDoneAt),
    ];
  }

  static MasteryRecord _one(String skill, List<ReadingEvidence> evidence, int? trainingDoneAt) {
    final List<ReadingEvidence> mine = evidence.where((ReadingEvidence e) => Skills.ofItem(e.itemId) == skill).toList()
      ..sort((ReadingEvidence a, ReadingEvidence b) => a.recordedAt.compareTo(b.recordedAt));
    final bool reviewed = mine.any((ReadingEvidence e) => e.probeKind == RetentionProbe.kind);
    final bool sound = skill != Skills.rasama;
    return MasteryRecord(
      skillId: skill,
      estimatedLevel: mine.isEmpty ? null : mine.last.observerScore,
      evidenceCount: mine.length,
      lastReviewed: mine.isEmpty ? null : mine.last.recordedAt,
      // The sound sample is reviewed 48 h after training. The word's own
      // review needs a reserved transfer word (specialist bank): none yet.
      nextReviewAt: sound && trainingDoneAt != null && !reviewed ? trainingDoneAt + RetentionProbe.interval.inMilliseconds : null,
    );
  }

  /// The review's status at [now] (epoch ms).
  static RetentionStatus status(List<ReadingEvidence> evidence, {required int? trainingDoneAt, required int now, required bool transferAvailable}) {
    final List<String> scored = <String>[
      for (final String item in RetentionProbe.soundItems)
        if (evidence.any((ReadingEvidence e) => e.probeId == RetentionProbe.id && e.itemId == item && e.probeRound == RetentionProbe.round)) item,
    ];
    final List<String> remaining = RetentionProbe.soundItems.where((String i) => !scored.contains(i)).toList();
    if (trainingDoneAt == null) {
      return RetentionStatus(state: RetentionState.notScheduled, dueAt: null, scored: scored, remaining: remaining, transferAvailable: transferAvailable);
    }
    final int dueAt = trainingDoneAt + RetentionProbe.interval.inMilliseconds;
    final RetentionState state = remaining.isEmpty
        ? RetentionState.completed
        : now < dueAt
            ? RetentionState.pending
            : now < dueAt + RetentionProbe.overdueAfter.inMilliseconds
                ? RetentionState.due
                : RetentionState.overdue;
    return RetentionStatus(state: state, dueAt: dueAt, scored: scored, remaining: remaining, transferAvailable: transferAvailable);
  }
}
