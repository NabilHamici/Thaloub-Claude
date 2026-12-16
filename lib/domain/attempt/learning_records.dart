/// Attempt, learning event and reading evidence records (PDF §9.3 p25,
/// §11 p28). Plain data; the store fills ids, epochs and timestamps.
library;

/// One judged answer to a prompt (PDF Attempt: attemptId, childId,
/// activityId, promptId, firstChoice, correct, hintCount, durationMs,
/// timestamp).
class AttemptRecord {
  const AttemptRecord({
    required this.attemptId,
    required this.childId,
    required this.sessionId,
    required this.stepId,
    required this.engineId,
    required this.promptId,
    required this.attemptSeq,
    required this.choice,
    required this.correct,
    required this.isFirstAttempt,
    required this.hintCount,
    required this.durationMs,
    required this.occurredAt,
    this.itemId,
    this.phase = 'training',
    this.progressEpoch = 1,
  });

  final String attemptId, childId, sessionId, stepId, engineId, promptId, choice, phase;
  final String? itemId;
  final int attemptSeq, hintCount, durationMs, occurredAt, progressEpoch;
  final bool correct, isFirstAttempt;

  /// The PDF's activityId: the adventure activity this step runs.
  String get activityId => 'FTH-01-$stepId';
}

/// A learning / analytics event (PDF §11.1 names and the engine lists).
class LearningEvent {
  const LearningEvent({
    required this.eventId,
    required this.name,
    required this.occurredAt,
    this.childId,
    this.sessionId,
    this.stepId,
    this.engineId,
    this.payload = const <String, Object?>{},
  });

  final String eventId, name;
  final String? childId, sessionId, stepId, engineId;
  final int occurredAt;
  final Map<String, Object?> payload;
}

/// Observer-recorded reading evidence (PDF ReadingEvidence p25; scores p28
/// §11.2: 2 independent, 1 assisted / partial, 0 incorrect / no read).
class ReadingEvidence {
  const ReadingEvidence({
    required this.evidenceId,
    required this.childId,
    required this.probeId,
    required this.probeKind,
    required this.itemId,
    required this.unseenVerified,
    required this.observerScore,
    required this.recordedAt,
    this.sessionId,
    this.probeRound = 1,
    this.assistance,
    this.durationMs,
    this.note,
    this.progressEpoch = 1,
  });

  /// Probe kinds (schema CHECK).
  static const Set<String> kinds = <String>{'baseline_cold_read', 'cold_read', 'transfer', 'retention_48h'};

  final String evidenceId, childId, probeId, probeKind, itemId;
  final String? sessionId, assistance, note;
  final bool unseenVerified;
  final int observerScore, probeRound, recordedAt, progressEpoch;
  final int? durationMs;
}

class InvalidRecordException implements Exception {
  const InvalidRecordException(this.reason);
  final String reason;
  @override
  String toString() => 'InvalidRecordException($reason)';
}
