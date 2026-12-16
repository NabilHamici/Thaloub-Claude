import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/data/content_pack/content_pack.dart';
import 'package:osratouna_fatha/data/local_store/memory_progress_store.dart';
import 'package:osratouna_fatha/data/local_store/migrations.dart';
import 'package:osratouna_fatha/data/local_store/progress_store.dart';
import 'package:osratouna_fatha/data/local_store/sqlite_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/data/repositories/session_recorder.dart';
import 'package:osratouna_fatha/domain/attempt/learning_records.dart';
import 'package:osratouna_fatha/domain/mastery/mastery.dart';
import 'package:osratouna_fatha/domain/progress/progress_ids.dart';
import 'package:osratouna_fatha/domain/progress/progress_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Mastery and the 48-hour review (PDF p3 §1.4, p24, p26, p28 §11.2–11.4).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  const int hour = 3600000;

  ReadingEvidence ev(String item, int score, int at, {String kind = 'retention_48h', String probe = 'FTH-01-retention-48h'}) => ReadingEvidence(
        evidenceId: '$item-$at',
        childId: 'c',
        probeId: probe,
        probeKind: kind,
        itemId: item,
        unseenVerified: false,
        observerScore: score,
        recordedAt: at,
      );

  group('rules (pure)', () {
    test('PDF fields per skill; nothing without evidence; review 48 h after training for the sounds only', () {
      final List<MasteryRecord> none = MasteryRules.compute(const <ReadingEvidence>[], trainingDoneAt: null);
      expect(none.map((MasteryRecord m) => m.skillId), Skills.all);
      expect(none.every((MasteryRecord m) => m.estimatedLevel == null && m.evidenceCount == 0 && m.lastReviewed == null && m.nextReviewAt == null), isTrue);
      expect(Skills.all, containsAll(<String>['sound.ra_fatha', 'sound.sin_fatha', 'sound.mim_fatha']), reason: 'PDF p25 skill ids');

      final List<MasteryRecord> trained = MasteryRules.compute(const <ReadingEvidence>[], trainingDoneAt: 1000);
      for (final MasteryRecord m in trained) {
        expect(m.nextReviewAt, m.skillId == Skills.rasama ? isNull : 1000 + 48 * hour, reason: m.skillId);
      }
    });

    test('estimatedLevel is the latest observer score; a reviewed sound is no longer due', () {
      final List<MasteryRecord> m = MasteryRules.compute(
        <ReadingEvidence>[
          ev('رَسَمَ', 0, 10, kind: 'baseline_cold_read', probe: 'FTH-01-baseline'),
          ev('رَ', 1, 49 * hour),
          ev('سَ', 2, 49 * hour + 5),
        ],
        trainingDoneAt: hour,
      );
      MasteryRecord of(String s) => m.firstWhere((MasteryRecord r) => r.skillId == s);
      expect(of(Skills.rasama), const MasteryRecord(skillId: Skills.rasama, estimatedLevel: 0, evidenceCount: 1, lastReviewed: 10, nextReviewAt: null));
      expect(of(Skills.ra).estimatedLevel, 1, reason: 'assisted');
      expect(of(Skills.ra).nextReviewAt, isNull);
      expect(of(Skills.sa).estimatedLevel, 2, reason: 'independent');
      expect(of(Skills.ma).estimatedLevel, isNull);
      expect(of(Skills.ma).nextReviewAt, hour + 48 * hour, reason: 'still due');
    });

    test('status timeline: not scheduled → pending → due (48 h) → overdue (72 h) → completed', () {
      const int done = 1000;
      RetentionState at(int now, [List<ReadingEvidence> e = const <ReadingEvidence>[]]) =>
          MasteryRules.status(e, trainingDoneAt: done, now: now, transferAvailable: false).state;
      expect(MasteryRules.status(const <ReadingEvidence>[], trainingDoneAt: null, now: done, transferAvailable: false).state, RetentionState.notScheduled);
      expect(at(done + 47 * hour), RetentionState.pending);
      expect(at(done + 48 * hour - 1), RetentionState.pending);
      expect(at(done + 48 * hour), RetentionState.due);
      expect(at(done + 72 * hour - 1), RetentionState.due);
      expect(at(done + 72 * hour), RetentionState.overdue);
      final List<ReadingEvidence> all = <ReadingEvidence>[for (final String i in RetentionProbe.soundItems) ev(i, 2, done + 50 * hour)];
      expect(at(done + 50 * hour, all.take(2).toList()), RetentionState.due, reason: 'part-way: still due');
      expect(at(done + 500 * hour, all), RetentionState.completed);
    });
  });

  group('repository (memory store)', () {
    late MemoryProgressStore store;
    late ProgressRepository repo;
    late String child;
    int? doneAt;

    setUp(() async {
      store = MemoryProgressStore();
      repo = ProgressRepository(store);
      await repo.init();
      child = repo.activeChild!.childId;
    });

    Future<void> finishTraining() async {
      for (int i = 0; i < FathaIds.steps.length; i++) {
        await repo.completeStep(i, await repo.beginStep(i));
      }
      doneAt = repo.trainingDoneAt;
    }

    test('gameplay never counts as reading evidence or mastery (PDF p24, p28 §11.4)', () async {
      // Catching, collecting, dragging, the guided trail: all training.
      for (final int step in <int>[1, 3, 5, 6, 7, 8]) {
        final String? sid = await repo.beginStep(step);
        final SessionRecorder rec = repo.recorderFor(step, sid)!;
        rec.prompt('p$step', item: 'ra');
        rec.attempt('p$step', choice: 'ra', correct: true);
        await rec.flush();
        await repo.completeStep(step, sid);
      }
      await finishTraining();
      expect(await store.readingEvidence(child), isEmpty);
      final List<MasteryRecord> m = await store.mastery(child);
      expect(m.every((MasteryRecord r) => r.estimatedLevel == null && r.evidenceCount == 0), isTrue);
    });

    test('training done schedules the review 48 h later; it is refused before it is due', () async {
      expect((await repo.retentionStatus())!.state, RetentionState.notScheduled);
      await finishTraining();
      final List<MasteryRecord> m = await store.mastery(child);
      expect(m.where((MasteryRecord r) => r.nextReviewAt == doneAt! + 48 * hour).length, 3, reason: 'persisted with the schedule');
      expect((await repo.retentionStatus(now: doneAt! + hour))!.state, RetentionState.pending);
      expect(await repo.beginRetentionReview(now: doneAt! + hour), isNull);
      expect(await store.readingEvidence(child), isEmpty);
    });

    test('due review: score each letter 0/1/2, no duplicates, resume after leaving, then completed', () async {
      await finishTraining();
      final int due = doneAt! + 49 * hour;
      final String? s1 = await repo.beginRetentionReview(now: due);
      expect(s1, isNotNull);
      expect(await repo.scoreRetentionItem(sessionId: s1!, itemId: 'رَ', observerScore: 2, durationMs: 900, now: due), isTrue);
      expect(await repo.scoreRetentionItem(sessionId: s1, itemId: 'رَ', observerScore: 0, durationMs: 900, now: due), isFalse, reason: 'already scored');
      expect(await repo.scoreRetentionItem(sessionId: s1, itemId: 'رَسَمَ', observerScore: 2, durationMs: 1, now: due), isFalse, reason: 'not a review item');
      expect(() => repo.scoreRetentionItem(sessionId: s1, itemId: 'سَ', observerScore: 3, durationMs: 1, now: due), throwsA(isA<InvalidRecordException>()));
      await repo.abandonStep(s1); // the adult leaves part-way

      final RetentionStatus mid = (await repo.retentionStatus(now: due + hour))!;
      expect(mid.scored, <String>['رَ']);
      expect(mid.remaining, <String>['سَ', 'مَ']);
      final String? s2 = await repo.beginRetentionReview(now: due + hour);
      expect(await repo.scoreRetentionItem(sessionId: s2!, itemId: 'سَ', observerScore: 1, durationMs: 1, assistance: 'cue', now: due + hour), isTrue);
      expect(await repo.scoreRetentionItem(sessionId: s2, itemId: 'مَ', observerScore: 0, durationMs: 1, now: due + hour), isTrue);
      expect((await repo.retentionStatus(now: due + hour))!.state, RetentionState.completed);
      expect(await repo.beginRetentionReview(now: due + 2 * hour), isNull, reason: 'never repeated');

      final List<ReadingEvidence> e = await store.readingEvidence(child);
      expect(e.map((ReadingEvidence r) => '${r.itemId}:${r.observerScore}:${r.probeKind}:${r.unseenVerified}').toList(),
          <String>['رَ:2:retention_48h:false', 'سَ:1:retention_48h:false', 'مَ:0:retention_48h:false']);
      expect(e[1].assistance, 'cue');
      final Map<String, MasteryRecord> m = <String, MasteryRecord>{for (final MasteryRecord r in await store.mastery(child)) r.skillId: r};
      expect(m[Skills.ra]!.estimatedLevel, 2);
      expect(m[Skills.sa]!.estimatedLevel, 1);
      expect(m[Skills.ma]!.estimatedLevel, 0);
      expect(m.values.every((MasteryRecord r) => r.nextReviewAt == null), isTrue);
      expect(await store.attempts(child), isEmpty, reason: 'a review is never a training attempt');
      final List<LearningEvent> ev = await store.events(child);
      expect(ev.where((LearningEvent x) => x.name == 'observer_score').length, 3);
      expect(ev.where((LearningEvent x) => x.name == 'retention_item').map((LearningEvent x) => x.payload['hours_after_training']).toList(), <String>['49.0', '50.0', '50.0']);
    });

    test('overdue review can still be given; the lateness is recorded', () async {
      await finishTraining();
      final int late = doneAt! + 100 * hour;
      expect((await repo.retentionStatus(now: late))!.state, RetentionState.overdue);
      final String? sid = await repo.beginRetentionReview(now: late);
      expect(await repo.scoreRetentionItem(sessionId: sid!, itemId: 'مَ', observerScore: 2, durationMs: 1, now: late), isTrue);
      final LearningEvent e = (await store.events(child)).lastWhere((LearningEvent x) => x.name == 'retention_item');
      expect(e.payload['overdue'], isTrue);
      expect(e.payload['hours_after_training'], '100.0');
    });

    test('children are isolated; a reset that keeps evidence clears the schedule', () async {
      await finishTraining();
      final ChildProfile other = await repo.addChild(avatarKey: 'sun');
      await repo.selectChild(other.childId);
      expect((await repo.retentionStatus(now: doneAt! + 50 * hour))!.state, RetentionState.notScheduled);
      expect(await repo.beginRetentionReview(now: doneAt! + 50 * hour), isNull);
      await repo.selectChild(child);
      final String? sid = await repo.beginRetentionReview(now: doneAt! + 50 * hour);
      await repo.scoreRetentionItem(sessionId: sid!, itemId: 'رَ', observerScore: 2, durationMs: 1, now: doneAt! + 50 * hour);
      expect(await store.readingEvidence(other.childId), isEmpty);
      expect(await store.mastery(other.childId), isEmpty);

      await repo.resetLearning(child, retainEvidence: true);
      final Map<String, MasteryRecord> m = <String, MasteryRecord>{for (final MasteryRecord r in await store.mastery(child)) r.skillId: r};
      expect(m[Skills.ra]!.estimatedLevel, 2, reason: 'kept evidence still counts');
      expect(m.values.every((MasteryRecord r) => r.nextReviewAt == null), isTrue, reason: 'training cleared: nothing scheduled');
    });
  });

  group('post-training cold read (step 9 independent reading)', () {
    test('scored once, never an attempt, feeds read.rasama; observer_open precedes observer_score', () async {
      final MemoryProgressStore store = MemoryProgressStore();
      final ProgressRepository repo = ProgressRepository(store);
      await repo.init();
      final String child = repo.activeChild!.childId;
      final String? sid = await repo.beginStep(8);
      expect(await repo.recordIndependentRead(sessionId: sid, observerScore: 1, durationMs: 5200, assistance: 'first sound'), isTrue);
      expect(await repo.recordIndependentRead(sessionId: sid, observerScore: 2, durationMs: 10), isFalse, reason: 'never twice');
      final List<ReadingEvidence> e = await store.readingEvidence(child);
      expect(e.single.probeId, 'FTH-01-post-game4');
      expect(e.single.probeKind, 'cold_read');
      expect(e.single.itemId, 'رَسَمَ');
      expect(e.single.assistance, 'first sound');
      expect(await store.attempts(child), isEmpty);
      final MasteryRecord m = (await store.mastery(child)).firstWhere((MasteryRecord r) => r.skillId == Skills.rasama);
      expect(m.estimatedLevel, 1);
      final List<String> names = (await store.events(child)).map((LearningEvent x) => x.name).toList();
      expect(names.indexOf('observer_open'), lessThan(names.indexOf('observer_score')));
    });
  });

  group('SQLite', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('mastery'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('a v2 database gains the mastery table; review evidence and mastery survive a restart', () async {
      final String path = '${dir.path}/p.db';
      final SqliteProgressStore v2 = await SqliteProgressStore.open(factory: databaseFactoryFfi, path: path, migrations: <Migration>[migrationV1, migrationV2]);
      expect(await v2.schemaVersion(), 2);
      final ChildProfile c = await v2.createProfile(avatarKey: 'fox');
      await v2.setActiveChildId(c.childId);
      await v2.close();

      final SqliteProgressStore s = await SqliteProgressStore.open(factory: databaseFactoryFfi, path: path);
      expect(await s.schemaVersion(), 3);
      expect(await s.mastery(c.childId), isEmpty);
      final ProgressRepository repo = ProgressRepository(s);
      await repo.init();
      for (int i = 0; i < FathaIds.steps.length; i++) {
        await repo.completeStep(i, await repo.beginStep(i));
      }
      final int due = repo.trainingDoneAt! + 48 * hour;
      final String? sid = await repo.beginRetentionReview(now: due);
      expect(await repo.scoreRetentionItem(sessionId: sid!, itemId: 'سَ', observerScore: 2, durationMs: 5, now: due), isTrue);
      await s.close();

      final ProgressStore again = await SqliteProgressStore.open(factory: databaseFactoryFfi, path: path);
      final Map<String, MasteryRecord> m = <String, MasteryRecord>{for (final MasteryRecord r in await again.mastery(c.childId)) r.skillId: r};
      expect(m[Skills.sa]!.estimatedLevel, 2);
      expect(m[Skills.sa]!.evidenceCount, 1);
      expect(m[Skills.ra]!.nextReviewAt, due, reason: 'still scheduled after a restart (offline, local)');
      expect((await again.counts(c.childId))['mastery'], 4);
      await again.deleteChild(c.childId);
      expect((await again.counts(c.childId))['mastery'], 0, reason: 'deleted with the child');
      await again.close();
    });
  });

  test('no transfer probe without a specialist-approved bank; the pack accepts one later as data only', () {
    expect(ContentCatalog.fatha.transferWords, isEmpty, reason: 'nothing invented');
    expect(MasteryRules.status(const <ReadingEvidence>[], trainingDoneAt: 0, now: 0, transferAvailable: ContentCatalog.fatha.transferWords.isNotEmpty).transferAvailable, isFalse);
  });
}
