import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/app/qa_config.dart';
import 'package:osratouna_fatha/data/local_store/memory_progress_store.dart';
import 'package:osratouna_fatha/data/local_store/migrations.dart';
import 'package:osratouna_fatha/data/local_store/progress_store.dart';
import 'package:osratouna_fatha/data/local_store/sqlite_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/attempt/learning_records.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/domain/progress/progress_ids.dart';
import 'package:osratouna_fatha/domain/progress/progress_models.dart';
import 'package:sqflite/sqflite.dart' show Sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Stage 1 persistence (PDF §8.5 p24; SAVE-01, REWARD-01 p29): the local
/// store contract (run against SQLite and the in-memory QA store), SQLite
/// migrations / recovery / foreign keys, reset and delete, and the QA lock.
void main() {
  sqfliteFfiInit();
  late Directory tmp;
  int n = 0;

  setUp(() => tmp = Directory.systemTemp.createTempSync('fatha_store_'));
  tearDown(() {
    if (tmp.existsSync()) {
      tmp.deleteSync(recursive: true);
    }
  });

  String dbPath() => '${tmp.path}/progress_${n++}.db';
  Future<SqliteProgressStore> openSqlite(String path, {List<Migration> migrations = kMigrations}) =>
      SqliteProgressStore.open(factory: databaseFactoryFfi, path: path, migrations: migrations);

  // ------------------------------------------------------------ contract
  final Map<String, Future<ProgressStore> Function()> stores = <String, Future<ProgressStore> Function()>{
    'sqlite': () => openSqlite(dbPath()),
    'memory': () async => MemoryProgressStore(),
  };

  for (final MapEntry<String, Future<ProgressStore> Function()> e in stores.entries) {
    group('contract (${e.key})', () {
      late ProgressStore s;
      setUp(() async => s = await e.value());
      tearDown(() => s.close());

      test('launch: no profiles → one is created and opened; one → reopened; several → picker', () async {
        final ProgressRepository r1 = ProgressRepository(s);
        await r1.init();
        expect(r1.profiles, hasLength(1));
        expect(r1.activeChild, isNotNull);
        final String first = r1.activeChild!.childId;
        final ProgressRepository r2 = ProgressRepository(s);
        await r2.init();
        expect(r2.activeChild!.childId, first, reason: 'one profile is reopened');
        await s.createProfile(avatarKey: 'moon', nickname: 'سارة');
        final ProgressRepository r3 = ProgressRepository(s);
        await r3.init();
        expect(r3.profiles, hasLength(2));
        expect(r3.activeChild, isNull, reason: 'several profiles: the picker chooses');
      });

      test('a step completed twice (and twice at once) grants exactly one path star; at most nine', () async {
        final ChildProfile c = await s.createProfile(avatarKey: 'fox');
        final StepCompletion a = await s.completeStep(childId: c.childId, stepId: 'ra_clip');
        expect(a.firstCompletion, isTrue);
        expect(a.rewardGranted, isTrue);
        expect(a.pathStars, 1);
        final StepCompletion b = await s.completeStep(childId: c.childId, stepId: 'ra_clip');
        expect(b.firstCompletion, isFalse);
        expect(b.rewardGranted, isFalse, reason: 'a replay never grants another path star');
        expect(b.pathStars, 1);
        final List<StepCompletion> both = await Future.wait(<Future<StepCompletion>>[
          s.completeStep(childId: c.childId, stepId: 'ra_run'),
          s.completeStep(childId: c.childId, stepId: 'ra_run'),
        ]);
        expect(both.where((StepCompletion x) => x.rewardGranted), hasLength(1));
        for (int round = 0; round < 2; round++) {
          for (final String step in FathaIds.steps) {
            await s.completeStep(childId: c.childId, stepId: step);
          }
        }
        final ChildProgress p = await s.progress(c.childId);
        expect(p.pathStars, 9);
        expect(p.steps['ra_clip']!.timesCompleted, 4);
      });

      test('best in-game stars are kept separately and only go up', () async {
        final ChildProfile c = await s.createProfile(avatarKey: 'fox');
        await s.completeStep(childId: c.childId, stepId: 'trail', inGameStars: 3);
        await s.completeStep(childId: c.childId, stepId: 'trail', inGameStars: 2);
        await s.completeStep(childId: c.childId, stepId: 'trail');
        final ChildProgress p = await s.progress(c.childId);
        expect(p.steps['trail']!.bestInGameStars, 3);
        expect(p.pathStars, 1);
      });

      test('replaying an earlier step never moves progress back', () async {
        final ChildProfile c = await s.createProfile(avatarKey: 'fox');
        for (int i = 0; i < 6; i++) {
          await s.completeStep(childId: c.childId, stepId: FathaIds.steps[i]);
        }
        await s.completeStep(childId: c.childId, stepId: FathaIds.steps[0]);
        expect((await s.progress(c.childId)).prefixDone(FathaIds.steps), 6);
      });

      test('children are isolated', () async {
        final ChildProfile a = await s.createProfile(avatarKey: 'fox');
        final ChildProfile b = await s.createProfile(avatarKey: 'star');
        await s.completeStep(childId: a.childId, stepId: 'ra_clip');
        await s.startSession(childId: a.childId, stepId: 'ra_run');
        final ChildProgress pb = await s.progress(b.childId);
        expect(pb.steps, isEmpty);
        expect(pb.pathStars, 0);
        expect((await s.counts(b.childId)).total, 1, reason: 'only its own profile row');
      });

      test('sessions: an open session is closed as interrupted at launch; an abandoned one is not', () async {
        final ChildProfile c = await s.createProfile(avatarKey: 'fox');
        final String left = await s.startSession(childId: c.childId, stepId: 'join');
        await s.endSession(childId: c.childId, sessionId: left, outcome: SessionOutcome.abandoned);
        await s.startSession(childId: c.childId, stepId: 'trail');
        expect(await s.closeOpenSessionsAsInterrupted(), 1);
        expect(await s.closeOpenSessionsAsInterrupted(), 0);
        expect((await s.progress(c.childId)).steps, isEmpty, reason: 'interrupted is not completed');
        expect((await s.progress(c.childId)).pathStars, 0);
      });

      test('reset learning progress clears progress and rewards and raises the epoch', () async {
        final ChildProfile c = await s.createProfile(avatarKey: 'fox');
        await s.completeStep(childId: c.childId, stepId: 'ra_clip');
        await s.resetLearningProgress(c.childId, retainEvidence: false);
        expect((await s.progress(c.childId)).steps, isEmpty);
        expect((await s.progress(c.childId)).pathStars, 0);
        expect((await s.counts(c.childId))['sessions'], 0);
        expect((await s.profiles()).single.progressEpoch, 2);
        // A new completion after the reset grants the star again (new epoch).
        expect((await s.completeStep(childId: c.childId, stepId: 'ra_clip')).rewardGranted, isTrue);
      });

      test('deleting a child removes everything of that child and nothing of another', () async {
        final ChildProfile a = await s.createProfile(avatarKey: 'fox');
        final ChildProfile b = await s.createProfile(avatarKey: 'star');
        for (final ChildProfile c in <ChildProfile>[a, b]) {
          await s.completeStep(childId: c.childId, stepId: 'ra_clip', sessionId: await s.startSession(childId: c.childId, stepId: 'ra_clip'));
        }
        final int bBefore = (await s.counts(b.childId)).total;
        await s.deleteChild(a.childId);
        expect((await s.counts(a.childId)).total, 0);
        expect((await s.counts(b.childId)).total, bBefore);
        expect(() => s.progress(a.childId), throwsA(isA<UnknownChildException>()));
      });

      test('checkpoints: saved and replaced per child and step, cleared when the step completes and on reset', () async {
        final ChildProfile a = await s.createProfile(avatarKey: 'fox');
        final ChildProfile b = await s.createProfile(avatarKey: 'star');
        GameCheckpoint cp(int next) => GameCheckpoint(stateVersion: 1, nextRound: next, roundsCompleted: next, state: <String, Object?>{'stars': next, 'list': <int>[1, 2]});
        final String sid = await s.startSession(childId: a.childId, stepId: 'trail');
        await s.saveCheckpoint(childId: a.childId, stepId: 'trail', sessionId: sid, checkpoint: cp(1));
        await s.saveCheckpoint(childId: a.childId, stepId: 'trail', sessionId: sid, checkpoint: cp(3));
        final GameCheckpoint? got = await s.loadCheckpoint(childId: a.childId, stepId: 'trail');
        expect(got!.nextRound, 3, reason: 'replaced, not duplicated');
        expect(got.state['list'], <int>[1, 2]);
        expect((await s.counts(a.childId))['checkpoints'], 1);
        expect(await s.loadCheckpoint(childId: b.childId, stepId: 'trail'), isNull, reason: "another child's checkpoint is never visible");
        expect(await s.loadCheckpoint(childId: a.childId, stepId: 'join'), isNull);
        // Completing the step removes its checkpoint (and grants the star once).
        await s.completeStep(childId: a.childId, stepId: 'trail', sessionId: sid);
        expect(await s.loadCheckpoint(childId: a.childId, stepId: 'trail'), isNull);
        await s.saveCheckpoint(childId: a.childId, stepId: 'join', checkpoint: cp(2));
        await s.resetLearningProgress(a.childId, retainEvidence: true);
        expect(await s.loadCheckpoint(childId: a.childId, stepId: 'join'), isNull, reason: 'reset clears checkpoints');
      });

      test('session lifecycle events are written with the change: start, end (completed / abandoned / interrupted), reward once, checkpoint', () async {
        final ChildProfile c = await s.createProfile(avatarKey: 'fox');
        final String s1 = await s.startSession(childId: c.childId, stepId: 'paint');
        await s.saveCheckpoint(childId: c.childId, stepId: 'paint', sessionId: s1, checkpoint: const GameCheckpoint(stateVersion: 1, nextRound: 2, roundsCompleted: 2, state: <String, Object?>{}));
        await s.completeStep(childId: c.childId, stepId: 'paint', sessionId: s1);
        final String s2 = await s.startSession(childId: c.childId, stepId: 'paint');
        await s.completeStep(childId: c.childId, stepId: 'paint', sessionId: s2); // replay: no second reward
        final String s3 = await s.startSession(childId: c.childId, stepId: 'join');
        await s.endSession(childId: c.childId, sessionId: s3, outcome: SessionOutcome.abandoned);
        await s.endSession(childId: c.childId, sessionId: s3, outcome: SessionOutcome.abandoned); // already closed: no event
        final String s4 = await s.startSession(childId: c.childId, stepId: 'trail');
        await s.closeOpenSessionsAsInterrupted();
        final List<LearningEvent> ev = await s.events(c.childId);
        List<String> named(String n) => ev.where((LearningEvent e) => e.name == n).map((LearningEvent e) => '${e.sessionId}:${e.payload['outcome'] ?? ''}').toList();
        expect(named('session_start'), <String>['$s1:', '$s2:', '$s3:', '$s4:']);
        expect(named('session_end'), <String>['$s1:completed', '$s2:completed', '$s3:abandoned', '$s4:interrupted']);
        expect(ev.where((LearningEvent e) => e.name == 'reward_granted'), hasLength(1));
        expect(ev.where((LearningEvent e) => e.name == 'checkpoint_save').single.payload['next_round'], 2);
        expect(ev.every((LearningEvent e) => e.childId == c.childId), isTrue);
        expect(ev.firstWhere((LearningEvent e) => e.name == 'session_start').engineId, 'pop_catch');
      });

      AttemptRecord att(String child, String session, String prompt, int seq, {bool correct = true, bool first = false}) => AttemptRecord(
            attemptId: newId(), childId: child, sessionId: session, stepId: 'paint', engineId: 'pop_catch', promptId: prompt, attemptSeq: seq, //
            choice: 'sa', correct: correct, isFirstAttempt: first, hintCount: 0, durationMs: 100, occurredAt: 1,
          );

      test('attempts: saved per child, counted per prompt in the current epoch, never duplicated', () async {
        final ChildProfile a = await s.createProfile(avatarKey: 'fox');
        final ChildProfile b = await s.createProfile(avatarKey: 'star');
        final String sa = await s.startSession(childId: a.childId, stepId: 'paint');
        final String sb = await s.startSession(childId: b.childId, stepId: 'paint');
        expect(await s.recordAttempt(att(a.childId, sa, 'paint.r0', 1, correct: false, first: true)), isTrue);
        expect(await s.recordAttempt(att(a.childId, sa, 'paint.r0', 2)), isTrue);
        expect(await s.recordAttempt(att(a.childId, sa, 'paint.r0', 2)), isFalse, reason: 'same session, prompt and sequence');
        expect(await s.recordAttempt(att(b.childId, sb, 'paint.r0', 1, first: true)), isTrue);
        expect(await s.priorAttempts(childId: a.childId, promptId: 'paint.r0'), 2);
        expect(await s.priorAttempts(childId: b.childId, promptId: 'paint.r0'), 1);
        expect(await s.priorAttempts(childId: a.childId, promptId: 'paint.r1'), 0);
        expect((await s.attempts(a.childId)).map((AttemptRecord x) => x.attemptSeq).toList(), <int>[1, 2]);
        expect((await s.attempts(a.childId)).first.activityId, 'FTH-01-paint');
        await expectLater(s.recordAttempt(att(b.childId, sa, 'paint.r0', 9)), throwsA(anything), reason: "never on another child's session");
        // After a reset that keeps evidence, the old attempts stay but do not
        // count in the new epoch: the next attempt is a first attempt again.
        await s.resetLearningProgress(a.childId, retainEvidence: true);
        expect((await s.attempts(a.childId)), hasLength(2));
        expect(await s.priorAttempts(childId: a.childId, promptId: 'paint.r0'), 0);
        expect((await s.attempts(a.childId)).first.progressEpoch, 1);
      });

      test('reading evidence: validated, once per child/probe/item/round, child-scoped, removed by default reset and delete', () async {
        final ChildProfile a = await s.createProfile(avatarKey: 'fox');
        final ChildProfile b = await s.createProfile(avatarKey: 'star');
        ReadingEvidence ev(String child, {String kind = 'baseline_cold_read', int score = 2, String item = 'w1', int round = 1}) => ReadingEvidence(
              evidenceId: newId(), childId: child, probeId: 'baseline-1', probeKind: kind, itemId: item, unseenVerified: true, //
              observerScore: score, recordedAt: 1, probeRound: round, assistance: score == 1 ? 'sounded first letter' : null,
            );
        expect(await s.recordReadingEvidence(ev(a.childId)), isTrue);
        expect(await s.recordReadingEvidence(ev(a.childId)), isFalse, reason: 'already recorded');
        expect(await s.recordReadingEvidence(ev(a.childId, round: 2, score: 1)), isTrue);
        expect(await s.recordReadingEvidence(ev(b.childId, score: 0)), isTrue);
        await expectLater(s.recordReadingEvidence(ev(a.childId, score: 3)), throwsA(isA<InvalidRecordException>()));
        await expectLater(s.recordReadingEvidence(ev(a.childId, kind: 'guess')), throwsA(isA<InvalidRecordException>()));
        await expectLater(s.recordReadingEvidence(ev(a.childId, item: '')), throwsA(isA<InvalidRecordException>()));
        expect((await s.readingEvidence(a.childId)).map((ReadingEvidence x) => x.observerScore).toList(), <int>[2, 1]);
        expect((await s.readingEvidence(b.childId)).single.observerScore, 0);
        expect((await s.events(a.childId)).where((LearningEvent e) => e.name == 'observer_score'), hasLength(2));
        await s.resetLearningProgress(a.childId, retainEvidence: false);
        expect(await s.readingEvidence(a.childId), isEmpty);
        expect(await s.events(a.childId), isEmpty);
        await s.deleteChild(b.childId);
        expect((await s.counts(b.childId)).total, 0);
      });

      test('an unknown child is refused', () async {
        expect(() => s.completeStep(childId: 'nobody', stepId: 'ra_clip'), throwsA(isA<UnknownChildException>()));
        expect(() => s.startSession(childId: 'nobody', stepId: 'ra_clip'), throwsA(isA<UnknownChildException>()));
      });
    });
  }

  // ------------------------------------------------------------ SQLite
  group('sqlite', () {
    test('schema v1: tables, foreign keys on, version 1', () async {
      final SqliteProgressStore s = await openSqlite(dbPath());
      expect(await s.schemaVersion(), kMigrations.length);
      final List<String> tables = (await s.db.rawQuery("SELECT name FROM sqlite_master WHERE type = 'table'")).map((Map<String, Object?> r) => r['name']! as String).toList();
      expect(tables, containsAll(<String>['app_meta', 'child_profiles', 'step_progress', 'rewards', 'sessions', 'checkpoints', 'attempts', 'reading_evidence', 'events']));
      expect(Sqflite.firstIntValue(await s.db.rawQuery('PRAGMA foreign_keys')), 1);
      await s.close();
    });

    test('progress survives closing and reopening (restart)', () async {
      final String path = dbPath();
      final SqliteProgressStore s1 = await openSqlite(path);
      final ProgressRepository r1 = ProgressRepository(s1);
      await r1.init();
      for (int i = 0; i < 3; i++) {
        await r1.completeStep(i, await r1.beginStep(i));
      }
      final String child = r1.activeChild!.childId;
      await s1.close();
      final SqliteProgressStore s2 = await openSqlite(path);
      final ProgressRepository r2 = ProgressRepository(s2);
      await r2.init();
      expect(r2.activeChild!.childId, child);
      expect(r2.pathProgress, 3);
      expect(r2.pathStars, 3);
      expect(s2.recovery, isNull);
      await s2.close();
    });

    test('real migration v1 → v2 (Stage 3): progress, rewards, checkpoints, sessions and attempts are kept', () async {
      final String path = dbPath();
      // A database exactly as Stage 1/2 left it (schema v1).
      final SqliteProgressStore v1 = await openSqlite(path, migrations: <Migration>[migrationV1]);
      expect(await v1.schemaVersion(), 1);
      // Rows written with plain SQL, exactly as the Stage 1/2 code did (it
      // wrote no events).
      final ChildProfile c = await v1.createProfile(avatarKey: 'fox', nickname: 'ليلى');
      const Map<String, Object?> stamp = <String, Object?>{'created_at': 1, 'updated_at': 1};
      final String sid = newId();
      await v1.db.insert('sessions', <String, Object?>{
        'session_id': sid, 'child_id': c.childId, 'progress_epoch': 1, 'adventure_id': FathaIds.adventure, 'step_id': 'trail', 'engine_id': 'sound_trail', //
        'started_at': 1, 'app_version': '1', 'content_version': 'x', ...stamp,
      });
      await v1.db.insert('step_progress', <String, Object?>{
        'child_id': c.childId, 'adventure_id': FathaIds.adventure, 'step_id': 'ra_clip', 'first_completed_at': 1, 'last_completed_at': 1, //
        'times_completed': 1, 'content_version': 'x', ...stamp,
      });
      await v1.db.insert('rewards', <String, Object?>{
        'reward_id': newId(), 'child_id': c.childId, 'reward_policy_id': FathaIds.rewardPolicy, 'adventure_id': FathaIds.adventure, //
        'step_id': 'ra_clip', 'reward_kind': 'path_star', 'granted_at': 1, 'content_version': 'x', ...stamp,
      });
      await v1.db.insert('checkpoints', <String, Object?>{
        'checkpoint_id': newId(), 'child_id': c.childId, 'adventure_id': FathaIds.adventure, 'step_id': 'trail', 'engine_id': 'sound_trail', //
        'state_version': 1, 'engine_state': '{"stars":3}', 'rounds_completed': 3, 'next_round': 3, 'session_id': sid, 'content_version': 'x', ...stamp,
      });
      await v1.db.insert('attempts', <String, Object?>{
        'attempt_id': newId(), 'child_id': c.childId, 'session_id': sid, 'progress_epoch': 1, 'adventure_id': FathaIds.adventure, 'step_id': 'trail', //
        'activity_id': 'FTH-01-trail', 'engine_id': 'sound_trail', 'prompt_id': 'trail.r0', 'attempt_seq': 1, 'phase': 'training', 'is_first_attempt': 1,
        'correct': 1, 'occurred_at': 1, 'content_version': 'x', 'created_at': 1, 'updated_at': 1,
      });
      await v1.close();
      final SqliteProgressStore v2 = await openSqlite(path);
      expect(await v2.schemaVersion(), kMigrations.length, reason: 'upgraded through every migration (v3 adds mastery)');
      expect(v2.recovery, isNull);
      expect((await v2.profiles()).single.nickname, 'ليلى');
      expect((await v2.progress(c.childId)).pathStars, 1);
      expect((await v2.loadCheckpoint(childId: c.childId, stepId: 'trail'))!.nextRound, 3);
      expect(await v2.priorAttempts(childId: c.childId, promptId: 'trail.r0'), 1);
      final List<String> cols = (await v2.db.rawQuery('PRAGMA table_info(events)')).map((Map<String, Object?> r) => r['name']! as String).toList();
      expect(cols, containsAll(<String>['step_id', 'engine_id', 'progress_epoch']));
      // The migrated database takes the new events.
      final String s2 = await v2.startSession(childId: c.childId, stepId: 'paint');
      expect((await v2.events(c.childId)).single.sessionId, s2);
      await v2.close();
    });

    test('migration v1 → v2 keeps the data', () async {
      final String path = dbPath();
      final SqliteProgressStore s1 = await openSqlite(path);
      final ChildProfile c = await s1.createProfile(avatarKey: 'fox');
      await s1.completeStep(childId: c.childId, stepId: 'ra_clip');
      await s1.close();
      final List<Migration> v2 = <Migration>[...kMigrations, <String>['CREATE TABLE future_extra (x INTEGER)']];
      final SqliteProgressStore s2 = await openSqlite(path, migrations: v2);
      expect(await s2.schemaVersion(), kMigrations.length + 1);
      expect((await s2.progress(c.childId)).pathStars, 1);
      expect(await s2.db.rawQuery('SELECT * FROM future_extra'), isEmpty);
      await s2.close();
    });

    test('a database from a newer app is moved aside, never deleted', () async {
      final String path = dbPath();
      final SqliteProgressStore s1 = await openSqlite(path, migrations: <Migration>[...kMigrations, <String>['CREATE TABLE future_extra (x INTEGER)']]);
      await s1.createProfile(avatarKey: 'fox');
      await s1.close();
      final SqliteProgressStore s2 = await openSqlite(path);
      expect(s2.recovery, isNotNull);
      expect(s2.recovery!.reason, 'newer_schema');
      expect(File(s2.recovery!.movedTo).existsSync(), isTrue, reason: 'kept');
      expect(await s2.profiles(), isEmpty, reason: 'fresh store');
      await s2.close();
    });

    test('a corrupt file is moved aside with its bytes; an empty file just opens', () async {
      final String bad = dbPath();
      File(bad).writeAsBytesSync(List<int>.generate(4096, (int i) => (i * 37) % 251));
      final SqliteProgressStore s = await openSqlite(bad);
      expect(s.recovery, isNotNull);
      expect(File(s.recovery!.movedTo).lengthSync(), 4096);
      expect(await s.schemaVersion(), kMigrations.length);
      final List<Map<String, Object?>> meta = await s.db.query('app_meta', where: "key = 'last_recovery'");
      expect(meta, hasLength(1));
      await s.close();
      final String empty = dbPath();
      File(empty).writeAsBytesSync(<int>[]);
      final SqliteProgressStore e = await openSqlite(empty);
      expect(e.recovery, isNull);
      expect(await e.schemaVersion(), kMigrations.length);
      await e.close();
    });

    test('unreadable rows are skipped, not trusted, and nothing crashes', () async {
      final SqliteProgressStore s = await openSqlite(dbPath());
      final ChildProfile c = await s.createProfile(avatarKey: 'fox');
      await s.completeStep(childId: c.childId, stepId: 'ra_clip');
      const String cols = 'child_id, adventure_id, step_id, first_completed_at, last_completed_at, times_completed, content_version, created_at, updated_at';
      await s.db.rawInsert("INSERT INTO step_progress ($cols) VALUES (?, 'FTH-01', 'ra_run', 1, 1, 'abc', 'x', 1, 1)", <Object?>[c.childId]);
      await s.db.rawInsert("INSERT INTO step_progress ($cols) VALUES (?, 'FTH-01', 'not_a_step', 1, 1, 1, 'x', 1, 1)", <Object?>[c.childId]);
      final ChildProgress p = await s.progress(c.childId);
      expect(p.steps.keys, <String>['ra_clip']);
      await s.close();
    });

    test('an unreadable stored checkpoint is discarded, not trusted', () async {
      final SqliteProgressStore s = await openSqlite(dbPath());
      final ChildProfile c = await s.createProfile(avatarKey: 'fox');
      await s.saveCheckpoint(childId: c.childId, stepId: 'trail', checkpoint: const GameCheckpoint(stateVersion: 1, nextRound: 2, roundsCompleted: 2, state: <String, Object?>{}));
      await s.db.rawUpdate("UPDATE checkpoints SET engine_state = '{not json'");
      expect(await s.loadCheckpoint(childId: c.childId, stepId: 'trail'), isNull);
      expect((await s.counts(c.childId))['checkpoints'], 0, reason: 'removed');
      await s.saveCheckpoint(childId: c.childId, stepId: 'trail', checkpoint: const GameCheckpoint(stateVersion: 1, nextRound: 2, roundsCompleted: 2, state: <String, Object?>{}));
      await s.db.rawUpdate("UPDATE checkpoints SET engine_state = '[1, 2]'");
      expect(await s.loadCheckpoint(childId: c.childId, stepId: 'trail'), isNull, reason: 'state must be an object');
      await s.close();
    });

    test('the database itself refuses a second reward, a duplicate checkpoint and a bad state version', () async {
      final SqliteProgressStore s = await openSqlite(dbPath());
      final ChildProfile c = await s.createProfile(avatarKey: 'fox');
      await s.completeStep(childId: c.childId, stepId: 'ra_clip');
      Future<void> reward() => s.db.insert('rewards', <String, Object?>{
            'reward_id': newId(), 'child_id': c.childId, 'reward_policy_id': FathaIds.rewardPolicy, 'adventure_id': FathaIds.adventure, //
            'step_id': 'ra_clip', 'reward_kind': 'path_star', 'granted_at': 1, 'content_version': 'x', 'created_at': 1, 'updated_at': 1,
          });
      await expectLater(reward(), throwsA(isA<DatabaseException>()));
      Future<void> checkpoint(int version) => s.db.insert('checkpoints', <String, Object?>{
            'checkpoint_id': newId(), 'child_id': c.childId, 'adventure_id': FathaIds.adventure, 'step_id': 'trail', 'engine_id': 'sound_trail', //
            'state_version': version, 'engine_state': '{}', 'content_version': 'x', 'created_at': 1, 'updated_at': 1,
          });
      await checkpoint(1);
      await expectLater(checkpoint(1), throwsA(isA<DatabaseException>()), reason: 'one checkpoint per child, adventure, step and engine');
      await s.db.delete('checkpoints');
      await expectLater(checkpoint(0), throwsA(isA<DatabaseException>()), reason: 'state_version must be ≥ 1');
      await s.close();
    });

    Future<String> attempt(SqliteProgressStore s, String child, String session, {int epoch = 1}) async {
      final String id = newId();
      await s.db.insert('attempts', <String, Object?>{
        'attempt_id': id, 'child_id': child, 'session_id': session, 'progress_epoch': epoch, 'adventure_id': FathaIds.adventure, 'step_id': 'trail', //
        'activity_id': 'FTH-01-A4', 'engine_id': 'sound_trail', 'prompt_id': 'p1', 'attempt_seq': 1, 'phase': 'training', 'is_first_attempt': 1,
        'correct': 1, 'occurred_at': 1, 'content_version': 'x', 'created_at': 1, 'updated_at': 1,
      });
      return id;
    }

    Future<void> evidence(SqliteProgressStore s, String child, String? session) => s.db.insert('reading_evidence', <String, Object?>{
          'evidence_id': newId(), 'child_id': child, 'session_id': session, 'progress_epoch': 1, 'probe_id': 'baseline', 'probe_kind': 'baseline_cold_read', //
          'item_id': 'w1', 'unseen_verified': 1, 'observer_score': 2, 'recorded_at': 1, 'content_version': 'x', 'created_at': 1, 'updated_at': 1,
        });

    Future<void> event(SqliteProgressStore s, String child) => s.db.insert('events', <String, Object?>{
          'event_id': newId(), 'child_id': child, 'name': 'session_start', 'occurred_at': 1, 'created_at': 1, 'updated_at': 1,
        });

    test("a record can never point at another child's session", () async {
      final SqliteProgressStore s = await openSqlite(dbPath());
      final ChildProfile a = await s.createProfile(avatarKey: 'fox');
      final ChildProfile b = await s.createProfile(avatarKey: 'star');
      final String sa = await s.startSession(childId: a.childId, stepId: 'trail');
      await attempt(s, a.childId, sa);
      await expectLater(attempt(s, b.childId, sa), throwsA(isA<DatabaseException>()));
      await expectLater(evidence(s, b.childId, sa), throwsA(isA<DatabaseException>()));
      await s.close();
    });

    Future<(SqliteProgressStore, ChildProfile, ChildProfile)> twoChildrenWithEverything() async {
      final SqliteProgressStore s = await openSqlite(dbPath());
      final ChildProfile a = await s.createProfile(avatarKey: 'fox');
      final ChildProfile b = await s.createProfile(avatarKey: 'star');
      for (final ChildProfile c in <ChildProfile>[a, b]) {
        final String sid = await s.startSession(childId: c.childId, stepId: 'trail');
        await s.completeStep(childId: c.childId, stepId: 'trail', sessionId: sid);
        await attempt(s, c.childId, sid);
        await evidence(s, c.childId, sid);
        await event(s, c.childId);
        await s.db.insert('checkpoints', <String, Object?>{
          'checkpoint_id': newId(), 'child_id': c.childId, 'adventure_id': FathaIds.adventure, 'step_id': 'trail', 'engine_id': 'sound_trail', //
          'state_version': 1, 'engine_state': '{}', 'session_id': sid, 'content_version': 'x', 'created_at': 1, 'updated_at': 1,
        });
      }
      return (s, a, b);
    }

    test('reset (default): deletes progress, rewards, checkpoints, sessions, attempts, evidence and events of that child only', () async {
      final (SqliteProgressStore s, ChildProfile a, ChildProfile b) = await twoChildrenWithEverything();
      final ChildDataCounts bBefore = await s.counts(b.childId);
      await s.resetLearningProgress(a.childId, retainEvidence: false);
      final ChildDataCounts ca = await s.counts(a.childId);
      expect(ca.total, 1, reason: 'only the profile remains: ${ca.byTable}');
      expect((await s.counts(b.childId)).byTable, bBefore.byTable);
      expect((await s.profiles()).firstWhere((ChildProfile p) => p.childId == a.childId).progressEpoch, 2);
      expect(await s.db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      await s.close();
    });

    test('reset keeping evidence (explicit adult choice): sessions, attempts and evidence stay, marked with the old epoch', () async {
      final (SqliteProgressStore s, ChildProfile a, _) = await twoChildrenWithEverything();
      await s.resetLearningProgress(a.childId, retainEvidence: true);
      final ChildDataCounts ca = await s.counts(a.childId);
      expect(ca['step_progress'], 0);
      expect(ca['rewards'], 0);
      expect(ca['checkpoints'], 0);
      expect(ca['sessions'], 1);
      expect(ca['attempts'], 1);
      expect(ca['reading_evidence'], 1);
      final int epoch = (await s.profiles()).firstWhere((ChildProfile p) => p.childId == a.childId).progressEpoch;
      final int kept = Sqflite.firstIntValue(await s.db.rawQuery('SELECT progress_epoch FROM attempts WHERE child_id = ?', <Object?>[a.childId]))!;
      expect(kept, lessThan(epoch), reason: 'kept records are recognisably from before the reset');
      await s.close();
    });

    test('delete child: every row of that child is gone (all tables), the other child is untouched', () async {
      final (SqliteProgressStore s, ChildProfile a, ChildProfile b) = await twoChildrenWithEverything();
      await s.setActiveChildId(a.childId);
      final ChildDataCounts bBefore = await s.counts(b.childId);
      await s.deleteChild(a.childId);
      expect((await s.counts(a.childId)).total, 0);
      expect((await s.counts(b.childId)).byTable, bBefore.byTable);
      expect(await s.activeChildId(), isNull);
      expect(await s.db.rawQuery('PRAGMA foreign_key_check'), isEmpty);
      await s.close();
    });
  });

  // ------------------------------------------------------------ QA lock
  group('QA lock', () {
    test('unlock-all needs the QA define and is impossible in release builds', () {
      expect(QaConfig.unlockAllCardsFor(defineOn: false, release: false), isFalse);
      expect(QaConfig.unlockAllCardsFor(defineOn: true, release: false), isTrue);
      expect(QaConfig.unlockAllCardsFor(defineOn: true, release: true), isFalse);
      expect(QaConfig.unlockAllCardsFor(defineOn: false, release: true), isFalse);
      expect(QaConfig.unlockAllCards, isFalse, reason: 'off in the default build');
    });

    test('the QA repository is isolated and seeding never touches a real store', () async {
      final ProgressRepository qa = ProgressRepository.qa(completedSteps: 8);
      expect(qa.isQa, isTrue);
      expect(qa.store.isPersistent, isFalse);
      expect(qa.pathProgress, 8);
      final SqliteProgressStore real = await openSqlite(dbPath());
      final ProgressRepository r = ProgressRepository(real);
      await r.init();
      r.seedQaSync(8);
      expect(r.pathProgress, 0, reason: 'developer seeding is ignored by the real store');
      expect((await real.progress(r.activeChild!.childId)).steps, isEmpty);
      await real.close();
    });
  });
}
