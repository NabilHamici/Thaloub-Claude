import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/domain/attempt/learning_export.dart';
import 'package:osratouna_fatha/domain/attempt/learning_records.dart';
import 'package:osratouna_fatha/domain/mastery/mastery.dart';
import 'package:osratouna_fatha/domain/progress/progress_models.dart';

void main() {
  test('builds a usable JSON packet for one child only', () {
    const ChildProfile child = ChildProfile(childId: 'c1', avatarKey: 'fox', progressEpoch: 1, createdAt: 10);
    final ChildProgress progress = ChildProgress(
      steps: <String, StepRecord>{
        'trail': const StepRecord(stepId: 'trail', timesCompleted: 1, firstCompletedAt: 20, lastCompletedAt: 20),
      },
      pathStars: 1,
    );
    const ReadingEvidence evidence = ReadingEvidence(
      evidenceId: 'e1',
      childId: 'c1',
      probeId: 'FTH-01-post-game4',
      probeKind: 'cold_read',
      itemId: 'رَسَمَ',
      unseenVerified: false,
      observerScore: 2,
      recordedAt: 30,
    );
    const AttemptRecord attempt = AttemptRecord(
      attemptId: 'a1',
      childId: 'c1',
      sessionId: 's1',
      stepId: 'trail',
      engineId: 'sound_trail',
      promptId: 'trail.r0',
      attemptSeq: 1,
      choice: 'ok',
      correct: true,
      isFirstAttempt: true,
      hintCount: 0,
      durationMs: 400,
      occurredAt: 25,
    );
    const MasteryRecord mastery = MasteryRecord(
      skillId: Skills.rasama,
      estimatedLevel: 2,
      evidenceCount: 1,
      lastReviewed: 30,
      nextReviewAt: 30 + 48 * 3600 * 1000,
    );

    final String json = LearningExport.build(
      profile: child,
      progress: progress,
      pathProgress: 9,
      evidence: const <ReadingEvidence>[evidence],
      attempts: const <AttemptRecord>[attempt],
      mastery: const <MasteryRecord>[mastery],
      exportedAt: 40,
    );
    final Map<String, Object?> decoded = jsonDecode(json) as Map<String, Object?>;
    expect(decoded['format'], LearningExport.format);
    expect((decoded['child']! as Map)['childId'], 'c1');
    expect((decoded['progress']! as Map)['pathStars'], 1);
    expect((decoded['readingEvidence']! as List).single, containsPair('observerScore', 2));
    expect((decoded['attempts']! as List).single, containsPair('isFirstAttempt', true));
    expect((decoded['summary']! as Map)['evidenceCount'], 1);
    expect((decoded['summary']! as Map)['firstAttemptCorrect'], 1);
  });

  test('refuses rows that belong to another child', () {
    const ChildProfile child = ChildProfile(childId: 'c1', avatarKey: 'fox', progressEpoch: 1, createdAt: 1);
    expect(
      () => LearningExport.build(
        profile: child,
        progress: ChildProgress.empty,
        pathProgress: 0,
        evidence: const <ReadingEvidence>[
          ReadingEvidence(
            evidenceId: 'e',
            childId: 'other',
            probeId: 'p',
            probeKind: 'cold_read',
            itemId: 'رَسَمَ',
            unseenVerified: true,
            observerScore: 0,
            recordedAt: 1,
          ),
        ],
        attempts: const <AttemptRecord>[],
        mastery: const <MasteryRecord>[],
        exportedAt: 1,
      ),
      throwsArgumentError,
    );
  });
}
