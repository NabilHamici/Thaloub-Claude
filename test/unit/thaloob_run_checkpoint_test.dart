import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_run_config.dart';

/// Step 2 (Thaloub Run) checkpoints — SAVE-01 and RUN-01 p29; PDF G02 p11
/// (loop … → collect → checkpoint → finish; "resume from checkpoint"): saved
/// at every catch; a restored run continues from the saved place with the
/// caught letters, passes the countdown, and reaches the finish; invalid
/// checkpoints are refused.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    for (final String ch in <String>['xyz.luan/audioplayers.global', 'xyz.luan/audioplayers']) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(MethodChannel(ch), (MethodCall c) async => ch.endsWith('global') ? null : 1);
    }
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugRunnerPlayHook = (String p, String c) async {};
  });
  tearDown(() => AudioManager.instance.resetSessionForTest());

  Future<ThaloobRunGame> make({GameCheckpoint? resume, List<GameCheckpoint>? saved, void Function()? done}) async {
    final ThaloobRunGame g = ThaloobRunGame(resume: resume, onCheckpoint: saved?.add, onComplete: done)..autoPlay = true;
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    return g;
  }

  /// The countdown's end ("هَيّا!"). Its wall-clock timers only run with
  /// the game mounted in a widget (the device check covers that), so here
  /// the same end is triggered directly.
  Future<void> countdown(ThaloobRunGame g) async {
    expect(g.state, 'count');
    g.debugEndCountdown();
    expect(g.state, isNot('count'));
  }

  Future<void> runUntil(ThaloobRunGame g, bool Function() f, {double max = 180}) async {
    double el = 0;
    while (!f() && el < max) {
      g.update(1 / 60);
      el += 1 / 60;
      if (el % 1 < 1 / 60) {
        await Future<void>.delayed(Duration.zero);
      }
    }
    expect(f(), isTrue, reason: 'timed out: state ${g.state}, u ${g.u.round()}, caught ${g.collected}');
  }

  test('a run saves a checkpoint at every catch, further along each time', () async {
    final List<GameCheckpoint> saved = <GameCheckpoint>[];
    final ThaloobRunGame g = await make(saved: saved);
    await countdown(g);
    await runUntil(g, () => g.state == 'end');
    expect(saved.map((GameCheckpoint c) => c.state['collected']).toList(), <int>[1, 2, 3]);
    final List<int> us = saved.map((GameCheckpoint c) => c.state['u']! as int).toList();
    expect(us, orderedEquals(<int>[...us]..sort()));
    expect(us.first, greaterThan(0));
    for (final GameCheckpoint c in saved) {
      expect(ThaloobRunGame.acceptsCheckpoint(c), isTrue, reason: '$c');
    }
  });

  for (int k = 1; k <= 3; k++) {
    test('restore after catch $k: same place, $k رَ in their slots, nothing passed is left, the run reaches the finish', () async {
      final List<GameCheckpoint> saved = <GameCheckpoint>[];
      final ThaloobRunGame played = await make(saved: saved);
      await countdown(played);
      await runUntil(played, () => saved.length >= k);
      final GameCheckpoint cp = saved[k - 1];

      bool done = false;
      final List<GameCheckpoint> again = <GameCheckpoint>[];
      final ThaloobRunGame g = await make(resume: cp, saved: again, done: () => done = true);
      expect(g.restoredAt, '$k@${cp.state['u']}');
      expect(g.collected, k);
      expect(g.u.round(), cp.state['u']);
      expect(g.slots.where((bool s) => s).length, k);
      expect(g.objs.where((RaRunObj o) => o.w < g.u), isEmpty, reason: 'everything passed is gone');
      final int orbsAhead = g.objs.where((RaRunObj o) => o.kind == RaRunObjKind.orb && !o.done).length;
      expect(k + orbsAhead, greaterThanOrEqualTo(RaRunConfig.quota), reason: 'enough رَ ahead to finish');
      expect(g.state, 'count', reason: 'the short countdown runs again');
      await countdown(g);
      expect(g.state, k < RaRunConfig.quota ? 'run' : 'finish');
      await runUntil(g, () => g.state == 'end');
      expect(g.collected, RaRunConfig.quota);
      // Its later checkpoints carry on from there.
      for (final GameCheckpoint c in again) {
        expect(c.state['collected']! as int, greaterThan(k));
      }
      // The finish dock appears; the child's tap on it completes the step.
      // (The dock appears after a mounted-only timer; its tap calls this.)
      g.onComplete!();
      expect(done, isTrue);
      g.stopRunnerAudio();
      played.stopRunnerAudio();
    });
  }

  test('invalid, outdated or inconsistent checkpoints are refused (the run starts from the beginning)', () async {
    GameCheckpoint c(int v, int next, Map<String, Object?> s) => GameCheckpoint(stateVersion: v, nextRound: next, roundsCompleted: next, state: s);
    expect(ThaloobRunGame.acceptsCheckpoint(c(1, 2, <String, Object?>{'u': 7000, 'collected': 2, 'misses': 0, 'coins': 3})), isTrue);
    final List<GameCheckpoint> bad = <GameCheckpoint>[
      c(2, 2, <String, Object?>{'u': 7000, 'collected': 2, 'misses': 0, 'coins': 3}),
      c(1, 0, <String, Object?>{'u': 0, 'collected': 0, 'misses': 0, 'coins': 0}), // nothing caught: not a checkpoint
      c(1, 2, <String, Object?>{'u': 7000, 'collected': 1, 'misses': 0, 'coins': 3}), // round ≠ caught
      c(1, 4, <String, Object?>{'u': 7000, 'collected': 4, 'misses': 0, 'coins': 3}), // above the quota
      c(1, 2, <String, Object?>{'u': -5, 'collected': 2, 'misses': 0, 'coins': 3}),
      c(1, 2, <String, Object?>{'u': 7000.5, 'collected': 2, 'misses': 0, 'coins': 3}),
    ];
    for (final GameCheckpoint b in bad) {
      expect(ThaloobRunGame.acceptsCheckpoint(b), isFalse, reason: '$b');
    }
    final ThaloobRunGame g = await make(resume: bad.first);
    expect(g.restoredAt, isNull);
    expect(g.u, 0);
    expect(g.collected, 0);
    g.stopRunnerAudio();
  });
}
