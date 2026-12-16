import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/data/local_store/sqlite_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/session_recorder.dart';
import 'package:osratouna_fatha/domain/attempt/learning_records.dart';
import 'package:osratouna_fatha/domain/progress/progress_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Stage 3 recorder rules (PDF p6 DoD, p10, p14, p24–25, p28–29 EVENT-01 /
/// TAP-01): first attempts vs retries across sessions and epochs, hints and
/// durations per attempt, double taps, interrupted sessions, child
/// isolation, ordering — on the real SQLite store.
void main() {
  sqfliteFfiInit();
  late Directory tmp;
  late SqliteProgressStore store;
  int clock = 1000;

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('fatha_rec_');
    clock = 1000;
    // The store and the recorder share this clock. session_start is written
    // by the store; later events use the same timeline, so order is real.
    store = await SqliteProgressStore.open(factory: databaseFactoryFfi, path: '${tmp.path}/p.db', now: () => clock);
  });
  tearDown(() async {
    await store.close();
    tmp.deleteSync(recursive: true);
  });

  Future<SessionRecorder> session(ChildProfile c, {String step = 'paint'}) async {
    final String sid = await store.startSession(childId: c.childId, stepId: step);
    return SessionRecorder(store: store, childId: c.childId, sessionId: sid, stepId: step, now: () => clock);
  }

  List<String> names(List<LearningEvent> ev) => ev.map((LearningEvent e) => e.name).toList();

  test('first attempt, retries, hints before each attempt, durations from the prompt', () async {
    final ChildProfile c = await store.createProfile(avatarKey: 'fox');
    final SessionRecorder r = await session(c);
    r.prompt('paint.r0', item: 'sa');
    clock += 1500;
    r.attempt('paint.r0', choice: 'ra', correct: false); // wrong, no hint yet
    clock += 4000;
    r.hint('paint.r0');
    clock += 500;
    r.hint('paint.r0', kind: 'simplify');
    clock += 1000;
    r.attempt('paint.r0', choice: 'sa', correct: true);
    await r.flush();
    final List<AttemptRecord> a = await store.attempts(c.childId);
    expect(a.map((AttemptRecord x) => (x.attemptSeq, x.isFirstAttempt, x.correct, x.hintCount, x.durationMs, x.choice)).toList(), <(int, bool, bool, int, int, String)>[
      (1, true, false, 0, 1500, 'ra'),
      (2, false, true, 2, 7000, 'sa'),
    ]);
    expect(a.every((AttemptRecord x) => x.phase == 'training' && x.itemId == 'sa' && x.engineId == 'pop_catch'), isTrue);
    final List<LearningEvent> ev = await store.events(c.childId);
    expect(names(ev), <String>['session_start', 'prompt_played', 'first_attempt', 'attempt_wrong', 'hint_shown', 'hint_shown', 'attempt_correct']);
    expect(ev.firstWhere((LearningEvent e) => e.name == 'first_attempt').payload['correct'], isFalse, reason: 'firstAttemptCorrect = false, saved before any hint');
  });

  test('a double tap (same choice within 300 ms) is one attempt; a later tap is a retry', () async {
    final ChildProfile c = await store.createProfile(avatarKey: 'fox');
    final SessionRecorder r = await session(c);
    r.prompt('paint.r1');
    r.attempt('paint.r1', choice: 'ma', correct: false);
    clock += 120;
    r.attempt('paint.r1', choice: 'ma', correct: false);
    clock += 100;
    r.attempt('paint.r1', choice: 'ma', correct: false);
    clock += 600;
    r.attempt('paint.r1', choice: 'ma', correct: false);
    await r.flush();
    expect(r.droppedDoubleTaps, 2);
    expect((await store.attempts(c.childId)).map((AttemptRecord x) => x.attemptSeq).toList(), <int>[1, 2]);
  });

  test('interrupted session, then a new launch: the re-asked prompt is not a first attempt; repeated launches keep counting', () async {
    final ChildProfile c = await store.createProfile(avatarKey: 'fox');
    final SessionRecorder r1 = await session(c, step: 'trail');
    r1.prompt('trail.r0');
    r1.attempt('trail.r0', choice: 'wrong_way', correct: false);
    await r1.flush();
    // The app is killed; next launch closes the session as interrupted.
    expect(await store.closeOpenSessionsAsInterrupted(), 1);
    final SessionRecorder r2 = await session(c, step: 'trail');
    r2.prompt('trail.r0');
    clock += 2000;
    r2.attempt('trail.r0', choice: 'read', correct: true);
    r2.prompt('trail.r1');
    r2.attempt('trail.r1', choice: 'read', correct: true);
    await r2.flush();
    final SessionRecorder r3 = await session(c, step: 'trail'); // a replay later
    r3.prompt('trail.r1');
    r3.attempt('trail.r1', choice: 'read', correct: true);
    await r3.flush();
    final List<AttemptRecord> a = await store.attempts(c.childId);
    expect(a.map((AttemptRecord x) => '${x.promptId}:${x.attemptSeq}:${x.isFirstAttempt}').toList(), <String>[
      'trail.r0:1:true',
      'trail.r0:1:false', // first in its session, not the child's first
      'trail.r1:1:true',
      'trail.r1:1:false',
    ]);
    expect(a.map((AttemptRecord x) => x.sessionId).toSet(), hasLength(3));
    final List<LearningEvent> ev = await store.events(c.childId);
    expect(ev.where((LearningEvent e) => e.name == 'session_end').map((LearningEvent e) => e.payload['outcome']).toList(), <String>['interrupted']);
    expect(ev.where((LearningEvent e) => e.name == 'first_attempt'), hasLength(2));
  });

  test('after a reset (evidence kept) the next attempt is a first attempt again', () async {
    final ChildProfile c = await store.createProfile(avatarKey: 'fox');
    final SessionRecorder r1 = await session(c);
    r1.attempt('paint.r0', choice: 'sa', correct: true);
    await r1.flush();
    await store.resetLearningProgress(c.childId, retainEvidence: true);
    final SessionRecorder r2 = await session(c);
    r2.attempt('paint.r0', choice: 'ra', correct: false);
    await r2.flush();
    final List<AttemptRecord> a = await store.attempts(c.childId);
    expect(a.map((AttemptRecord x) => (x.progressEpoch, x.isFirstAttempt)).toList(), <(int, bool)>[(1, true), (2, true)]);
  });

  test('two children on one device: attempts and events never mix', () async {
    final ChildProfile a = await store.createProfile(avatarKey: 'fox');
    final ChildProfile b = await store.createProfile(avatarKey: 'star');
    final SessionRecorder ra = await session(a);
    final SessionRecorder rb = await session(b);
    ra.attempt('paint.r0', choice: 'sa', correct: true);
    rb.attempt('paint.r0', choice: 'ra', correct: false);
    rb.attempt('paint.r0', choice: 'sa', correct: true);
    await ra.flush();
    await rb.flush();
    expect((await store.attempts(a.childId)).map((AttemptRecord x) => x.isFirstAttempt).toList(), <bool>[true]);
    expect((await store.attempts(b.childId)).map((AttemptRecord x) => x.isFirstAttempt).toList(), <bool>[true, false]);
    expect((await store.events(a.childId)).every((LearningEvent e) => e.childId == a.childId), isTrue);
    expect((await store.events(b.childId)).where((LearningEvent e) => e.name == 'attempt_wrong'), hasLength(1));
  });

  test('many quick reports are all saved, in order, with no gaps or duplicates', () async {
    final ChildProfile c = await store.createProfile(avatarKey: 'fox');
    final SessionRecorder r = await session(c, step: 'join');
    for (int i = 0; i < 40; i++) {
      clock += 400;
      r.attempt('join.r3.l1', choice: i.isEven ? 'snap' : 'holds', correct: i.isOdd);
      r.event('tile_drop', <String, Object?>{'n': i});
    }
    await r.flush();
    final List<AttemptRecord> a = await store.attempts(c.childId);
    expect(a.map((AttemptRecord x) => x.attemptSeq).toList(), List<int>.generate(40, (int i) => i + 1));
    expect(a.where((AttemptRecord x) => x.isFirstAttempt), hasLength(1));
    expect((await store.events(c.childId)).where((LearningEvent e) => e.name == 'tile_drop'), hasLength(40));
  });

  test('gameplay never writes reading evidence; ids are unique and survive a restart', () async {
    final ChildProfile c = await store.createProfile(avatarKey: 'fox');
    final SessionRecorder r = await session(c, step: 'trail');
    r.prompt('trail.r0', item: 'rasama');
    r.event('blend_start');
    r.attempt('trail.r0', choice: 'read', correct: true);
    r.event('blend_complete', <String, Object?>{'prompt': 'trail.r0'});
    r.hint('trail.r0', kind: 'corrective');
    await r.flush();
    expect(await store.readingEvidence(c.childId), isEmpty, reason: 'a correct trace is not reading evidence');
    final List<LearningEvent> ev = await store.events(c.childId);
    expect(ev.where((LearningEvent e) => e.name == 'observer_open' || e.name == 'observer_score'), isEmpty);
    final List<AttemptRecord> a = await store.attempts(c.childId);
    expect(a.single.phase, 'training');
    expect(a.map((AttemptRecord x) => x.attemptId).toSet(), hasLength(a.length));
    expect(ev.map((LearningEvent e) => e.eventId).toSet(), hasLength(ev.length));
    final String path = '${tmp.path}/p.db';
    await store.close();
    store = await SqliteProgressStore.open(factory: databaseFactoryFfi, path: path, now: () => clock);
    expect((await store.attempts(c.childId)).single.choice, 'read');
    expect(await store.readingEvidence(c.childId), isEmpty);
    expect((await store.events(c.childId)).map((LearningEvent e) => e.name), containsAll(<String>['session_start', 'prompt_played', 'first_attempt', 'attempt_correct', 'blend_complete']));
  });
}
