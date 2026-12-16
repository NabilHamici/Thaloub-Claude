import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/data/local_store/memory_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/data/repositories/session_recorder.dart';
import 'package:osratouna_fatha/domain/attempt/learning_records.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_game.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloons.dart';

import '../support/test_packs.dart';

/// PDF §11.1 (p28) minimum events, in the order a real first session
/// produces them: the adult baseline, the child opens the path, plays step 4
/// (a wrong decoy, a hint, the catches, checkpoints) to the end, and the
/// step is completed with its one-time reward.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugVoicePlayHook = (String _) async {};
    final TestDefaultBinaryMessenger bm = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    bm.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (MethodCall call) async => null);
    bm.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (MethodCall call) async => 1);
  });
  tearDown(AudioManager.instance.resetSessionForTest);

  test('all 13 PDF events occur, in a valid order, in one complete flow', () async {
    final MemoryProgressStore store = MemoryProgressStore();
    final ProgressRepository repo = ProgressRepository(store);
    await repo.init();
    final String child = repo.activeChild!.childId;

    // Adult baseline (before the child sees the path).
    final String? cr = await repo.beginColdRead();
    await repo.finishColdRead(sessionId: cr!, observerScore: 1, durationMs: 4000, assistance: 'cue');

    // The child opens the path and launches step 4, as the path does.
    await repo.adventureOpened();
    const int step = 3;
    final String? sid = await repo.beginStep(step);
    final SessionRecorder rec = repo.recorderFor(step, sid)!;
    rec.event('engine_start', <String, Object?>{'resumed_round': null});
    bool done = false;
    // Engine test pack with decoys (the shipped step 4 has none): a wrong
    // pick is needed to see attempt_wrong.
    final SaBalloonGame g = SaBalloonGame(pack: balloonDecoyTestPack(), events: rec, onCheckpoint: (c) => unawaited(repo.saveCheckpoint(step, sid, c)), onComplete: () => done = true);
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    bool decoyTapped = false;
    for (int i = 0; i < 60 * 200 && !done; i++) {
      g.update(1 / 60);
      if (!decoyTapped && g.phase == BalloonPhase.play) {
        // Two wrong picks: uncover each رَ decoy and tap it (two errors
        // bring the hint, PDF p8).
        for (final BalloonTarget d in g.targets.where((BalloonTarget t) => t.isDecoy).toList()) {
          while (g.balloons.any((Balloon b) => b.coverOf == g.targets.indexOf(d))) {
            g.tapAt(g.balloons.lastWhere((Balloon b) => b.coverOf == g.targets.indexOf(d)).pos);
          }
          g.tapAt(d.pos);
        }
        decoyTapped = true;
        g.autoTaps = true;
      }
      await Future<void>.delayed(Duration.zero);
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(done, isTrue);
    await rec.flush();
    await repo.completeStep(step, sid);

    final List<String> names = (await store.events(child)).map((LearningEvent e) => e.name).toList();
    const List<String> pdf = <String>[
      'session_start', 'adventure_open', 'engine_start', 'prompt_played', 'first_attempt', 'attempt_correct', 'attempt_wrong', //
      'hint_shown', 'checkpoint_save', 'observer_open', 'observer_score', 'reward_granted', 'session_end',
    ];
    for (final String e in pdf) {
      expect(names, contains(e), reason: '$e missing from $names');
    }
    int first(String e) => names.indexOf(e);
    int last(String e) => names.lastIndexOf(e);
    // Baseline first, entirely before the path.
    expect(last('observer_score'), lessThan(first('adventure_open')));
    expect(first('observer_open'), lessThan(first('observer_score')));
    // Then the step: its session opens, the engine starts, a prompt is
    // played before any answer, the first attempt is logged before any
    // hint, checkpoints are saved, the reward precedes the session's end.
    final int open = names.indexOf('session_start', first('adventure_open'));
    expect(open, greaterThan(first('adventure_open')));
    expect(first('engine_start'), greaterThan(open));
    expect(names.indexOf('prompt_played', open), greaterThan(first('engine_start')));
    expect(first('first_attempt'), greaterThan(names.indexOf('prompt_played', open)));
    expect(first('first_attempt'), lessThan(first('hint_shown')), reason: 'G01 acceptance: first attempt saved before any hint');
    expect(first('attempt_wrong'), lessThan(first('attempt_correct')), reason: 'the decoy came first');
    expect(first('checkpoint_save'), greaterThan(open));
    expect(last('reward_granted'), lessThan(last('session_end')));
    expect(last('session_end'), names.length - 1);
    expect(names.where((String n) => n == 'reward_granted').length, 1);
  });
}
