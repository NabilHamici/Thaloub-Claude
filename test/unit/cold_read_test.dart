import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/data/local_store/sqlite_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/data/repositories/session_recorder.dart';
import 'package:osratouna_fatha/domain/attempt/cold_read_probe.dart';
import 'package:osratouna_fatha/domain/attempt/learning_records.dart';
import 'package:osratouna_fatha/domain/progress/progress_ids.dart';
import 'package:osratouna_fatha/domain/progress/progress_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Stage 4 cold-read store rules (PDF p14, p25, p28 §11.2–11.4, p29 OBS-01 /
/// PROBE-01): baseline before step 1, adult score, no training attempt, no
/// second database.
void main() {
  sqfliteFfiInit();
  late Directory tmp;
  late SqliteProgressStore store;
  late ProgressRepository repo;

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('fatha_cold_');
    store = await SqliteProgressStore.open(factory: databaseFactoryFfi, path: '${tmp.path}/p.db');
    repo = ProgressRepository(store);
    await repo.init();
  });

  tearDown(() async {
    await store.close();
    tmp.deleteSync(recursive: true);
  });

  test('the probe is the PDF word, and it is not a path step', () {
    expect(ColdReadProbe.itemId, 'رَسَمَ');
    expect(ColdReadProbe.kind, 'baseline_cold_read');
    expect(FathaIds.steps, hasLength(9));
    expect(FathaIds.steps, isNot(contains(FathaIds.observerStep)));
    expect(FathaIds.steps.first, 'ra_clip');
  });

  test('a score is saved for this child, survives restart, and is not an attempt', () async {
    final String child = repo.activeChild!.childId;
    final String? sid = await repo.beginColdRead();
    expect(sid, isNotNull);
    expect(await repo.finishColdRead(sessionId: sid!, observerScore: 2, durationMs: 1500, assistance: 'يجب ألا تُحفظ', note: 'ملاحظة المراقب'), isTrue);
    final List<ReadingEvidence> rows = await store.readingEvidence(child);
    expect(rows, hasLength(1));
    expect(rows.single.observerScore, 2);
    expect(rows.single.unseenVerified, isTrue);
    expect(rows.single.assistance, isNull, reason: 'score 2 keeps no assistance');
    expect(rows.single.note, 'ملاحظة المراقب');
    expect(rows.single.durationMs, 1500);
    expect(rows.single.probeKind, ColdReadProbe.kind);
    expect(await store.attempts(child), isEmpty);
    final List<LearningEvent> ev = await store.events(child);
    expect(ev.map((LearningEvent e) => e.name), containsAll(<String>['observer_open', 'observer_score', 'session_end']));
    expect(ev.firstWhere((LearningEvent e) => e.name == 'session_end').payload['outcome'], 'completed');

    final String path = '${tmp.path}/p.db';
    await store.close();
    store = await SqliteProgressStore.open(factory: databaseFactoryFfi, path: path);
    repo = ProgressRepository(store);
    await repo.init();
    expect((await store.readingEvidence(child)).single.observerScore, 2);
  });

  test('leaving without a score is an interruption and writes no evidence', () async {
    final String child = repo.activeChild!.childId;
    expect(await repo.beginColdRead(), isNotNull);
    final String path = '${tmp.path}/p.db';
    await store.close();
    store = await SqliteProgressStore.open(factory: databaseFactoryFfi, path: path);
    repo = ProgressRepository(store);
    await repo.init();
    expect(repo.interruptedAtLaunch, 1);
    expect(await store.readingEvidence(child), isEmpty);
    expect((await store.events(child)).where((LearningEvent e) => e.name == 'observer_score'), isEmpty);
    expect((await store.events(child)).firstWhere((LearningEvent e) => e.name == 'session_end').payload['outcome'], 'interrupted');
  });

  test('two children do not share evidence, and a score of 3 is refused', () async {
    final ChildProfile a = repo.activeChild!;
    final ChildProfile b = await repo.addChild(avatarKey: 'star');
    final String? sid = await repo.beginColdRead();
    expect(await repo.finishColdRead(sessionId: sid!, observerScore: 1, durationMs: 800, assistance: 'مساعدة المراقب'), isTrue);
    expect((await store.readingEvidence(a.childId)).single.assistance, 'مساعدة المراقب');
    await repo.selectChild(b.childId);
    expect(await store.readingEvidence(b.childId), isEmpty);
    final String? sidB = await repo.beginColdRead();
    expect(await repo.finishColdRead(sessionId: sidB!, observerScore: 0, durationMs: 400), isTrue);
    expect((await store.readingEvidence(a.childId)).single.observerScore, 1);
    expect((await store.readingEvidence(b.childId)).single.observerScore, 0);
    expect(repo.finishColdRead(sessionId: sidB, observerScore: 3, durationMs: 1), throwsA(isA<InvalidRecordException>()));
    expect(await store.readingEvidence(b.childId), hasLength(1));
  });

  test('the same probe is not recorded twice, and it is refused after step 1', () async {
    final String? sid = await repo.beginColdRead();
    expect(await repo.finishColdRead(sessionId: sid!, observerScore: 0, durationMs: 10), isTrue);
    expect(await repo.finishColdRead(sessionId: sid, observerScore: 2, durationMs: 10), isFalse);
    expect(await store.readingEvidence(repo.activeChild!.childId), hasLength(1));

    final ChildProfile c = await repo.addChild(avatarKey: 'moon');
    await repo.selectChild(c.childId);
    await repo.completeStep(0, await repo.beginStep(0));
    expect(repo.pathProgress, 1);
    expect(await repo.beginColdRead(), isNull);
    expect(await store.readingEvidence(c.childId), isEmpty);
  });

  test('ordinary gameplay still writes no reading evidence', () async {
    final String child = repo.activeChild!.childId;
    final String? play = await repo.beginStep(6);
    final SessionRecorder rec = repo.recorderFor(6, play)!;
    rec.prompt('paint.r0', item: 'sa');
    rec.attempt('paint.r0', choice: 'sa', correct: true);
    await rec.flush();
    await repo.completeStep(6, play);
    expect(await store.attempts(child), isNotEmpty);
    expect(await store.readingEvidence(child), isEmpty);
    expect((await store.events(child)).where((LearningEvent e) => e.name == 'observer_score' || e.name == 'observer_open'), isEmpty);
  });

  test('D-VOCAB-05: once the child has opened the path, no baseline is begun or saved (step 1 not done)', () async {
    final String? early = await repo.beginColdRead();
    expect(early, isNotNull, reason: 'before the path: allowed');
    await repo.adventureOpened(); // the path showed «رَسَمَ»
    expect(repo.pathProgress, 0);
    expect(await repo.pathSeen(), isTrue);
    expect(await repo.finishColdRead(sessionId: early!, observerScore: 2, durationMs: 10), isFalse, reason: 'not unseen any more');
    expect(await repo.beginColdRead(), isNull);
    expect(await store.readingEvidence(repo.activeChild!.childId), isEmpty);

    // Another child who has not opened the path is unaffected.
    final ChildProfile other = await repo.addChild(avatarKey: 'sun');
    await repo.selectChild(other.childId);
    expect(await repo.pathSeen(), isFalse);
    expect(await repo.beginColdRead(), isNotNull);
  });
}
