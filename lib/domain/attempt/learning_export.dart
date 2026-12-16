import 'dart:convert';

import '../mastery/mastery.dart';
import '../progress/progress_models.dart';
import 'learning_records.dart';

/// A one-child learning packet for the adult / research handoff.
///
/// The PDF keeps a full parent dashboard out of the MVP (p5 §2.2). Cohort 0
/// still needs usable local logs and observation (p32–33). This builds a
/// JSON document from the same SQLite rows the adult area already reads —
/// no second store, no cloud sync.
abstract final class LearningExport {
  static const String format = 'osratouna_learning_export_v1';

  /// Pretty JSON for one child. Only that child's rows are included.
  static String build({
    required ChildProfile profile,
    required ChildProgress progress,
    required int pathProgress,
    required List<ReadingEvidence> evidence,
    required List<AttemptRecord> attempts,
    required List<MasteryRecord> mastery,
    required int exportedAt,
    String adventureId = 'FTH-01',
    String contentVersion = 'fatha_2.1.0',
  }) {
    if (evidence.any((ReadingEvidence e) => e.childId != profile.childId) ||
        attempts.any((AttemptRecord a) => a.childId != profile.childId)) {
      throw ArgumentError('export rows must belong to the profile child');
    }
    final List<String> completed = progress.steps.keys.toList()..sort();
    final Map<String, Object?> body = <String, Object?>{
      'format': format,
      'exportedAt': exportedAt,
      'adventureId': adventureId,
      'contentVersion': contentVersion,
      'child': <String, Object?>{
        'childId': profile.childId,
        'avatarKey': profile.avatarKey,
        if (profile.nickname != null && profile.nickname!.isNotEmpty) 'nickname': profile.nickname,
        'createdAt': profile.createdAt,
        'progressEpoch': profile.progressEpoch,
      },
      'progress': <String, Object?>{
        'pathProgress': pathProgress,
        'pathStars': progress.pathStars,
        'completedSteps': completed,
      },
      'readingEvidence': <Map<String, Object?>>[
        for (final ReadingEvidence e in evidence)
          <String, Object?>{
            'evidenceId': e.evidenceId,
            'probeId': e.probeId,
            'probeKind': e.probeKind,
            'itemId': e.itemId,
            'probeRound': e.probeRound,
            'observerScore': e.observerScore,
            'unseenVerified': e.unseenVerified,
            'durationMs': e.durationMs,
            'assistance': e.assistance,
            'note': e.note,
            'recordedAt': e.recordedAt,
            'progressEpoch': e.progressEpoch,
            'sessionId': e.sessionId,
          },
      ],
      'attempts': <Map<String, Object?>>[
        for (final AttemptRecord a in attempts)
          <String, Object?>{
            'attemptId': a.attemptId,
            'sessionId': a.sessionId,
            'stepId': a.stepId,
            'engineId': a.engineId,
            'activityId': a.activityId,
            'promptId': a.promptId,
            'attemptSeq': a.attemptSeq,
            'choice': a.choice,
            'correct': a.correct,
            'isFirstAttempt': a.isFirstAttempt,
            'hintCount': a.hintCount,
            'durationMs': a.durationMs,
            'phase': a.phase,
            'itemId': a.itemId,
            'occurredAt': a.occurredAt,
            'progressEpoch': a.progressEpoch,
          },
      ],
      'mastery': <Map<String, Object?>>[
        for (final MasteryRecord m in mastery)
          <String, Object?>{
            'skillId': m.skillId,
            'estimatedLevel': m.estimatedLevel,
            'evidenceCount': m.evidenceCount,
            'lastReviewed': m.lastReviewed,
            'nextReviewAt': m.nextReviewAt,
          },
      ],
      'summary': <String, Object?>{
        'evidenceCount': evidence.length,
        'attemptCount': attempts.length,
        'firstAttemptCorrect': attempts.where((AttemptRecord a) => a.isFirstAttempt && a.correct).length,
        'firstAttemptWrong': attempts.where((AttemptRecord a) => a.isFirstAttempt && !a.correct).length,
        'scores': <String, int>{
          for (final ReadingEvidence e in evidence) e.probeId: e.observerScore,
        },
      },
    };
    return const JsonEncoder.withIndent('  ').convert(body);
  }
}
