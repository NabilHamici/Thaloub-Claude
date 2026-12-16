import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_game.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_voice.dart';

/// Step 4 checkpoints (SAVE-01 p29; §8.2 p23; §9.3 p26): saved at each round,
/// each catch, the round's end, the flight and the finale; a restored game
/// is on the right roof with the right targets caught and plays on to the
/// end; invalid checkpoints are refused.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late double clock;
  late List<(double, Completer<void>)> pending;
  late List<String> played;

  setUp(() {
    clock = 0;
    pending = <(double, Completer<void>)>[];
    played = <String>[];
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugVoicePlayHook = (String path) {
      played.add(path);
      final SaVoice v = SaVoice.values.firstWhere((SaVoice v) => v.path == path);
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.ms / 1000, c));
      return c.future;
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (MethodCall call) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (MethodCall call) async => 1);
  });

  tearDown(() => AudioManager.instance.resetSessionForTest());

  Future<void> step(SaBalloonGame g, [double dt = 1 / 60]) async {
    g.update(dt);
    clock += dt;
    for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
      if (clock >= p.$1) {
        pending.remove(p);
        p.$2.complete();
      }
    }
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> until(SaBalloonGame g, bool Function() f, {double max = 120}) async {
    double el = 0;
    while (!f() && el < max) {
      await step(g);
      el += 1 / 60;
    }
    expect(f(), isTrue, reason: 'timed out in ${g.phase}');
  }

  Future<SaBalloonGame> make({GameCheckpoint? resume, List<GameCheckpoint>? saved, void Function()? done}) async {
    final SaBalloonGame g = SaBalloonGame(resume: resume, onCheckpoint: saved?.add, onComplete: done);
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    return g;
  }

  String key(GameCheckpoint c) => '${c.nextRound}:${c.state['stage']}:${c.state['found']}';

  Future<void> finish(SaBalloonGame g) async {
    await until(g, () => g.phase == BalloonPhase.done, max: 200);
    await Future<void>.delayed(const Duration(milliseconds: 750));
  }

  test('a played game saves at the round start, each catch, the round end and the finale', () async {
    final List<GameCheckpoint> saved = <GameCheckpoint>[];
    bool done = false;
    final SaBalloonGame g = await make(saved: saved, done: () => done = true);
    g.autoTaps = true;
    await finish(g);
    expect(done, isTrue);
    expect(saved.map(key).toList(), <String>['0:play:0', '0:play:1', '0:play:2', '0:say:3', '1:play:0']);
    for (final GameCheckpoint c in saved) {
      expect(c.stateVersion, 2);
      expect(SaBalloonGame.acceptsCheckpoint(c), isTrue, reason: '$c');
    }
  });

  test('restore at every saved point: right roof, targets caught, no opening flight; plays on to the end', () async {
    final List<GameCheckpoint> saved = <GameCheckpoint>[];
    final SaBalloonGame first = await make(saved: saved);
    first.autoTaps = true;
    await finish(first);
    final List<GameCheckpoint> points = <GameCheckpoint>[...saved];
    for (final GameCheckpoint cp in points) {
      played.clear();
      bool done = false;
      final SaBalloonGame g = await make(resume: cp, done: () => done = true);
      final int round = cp.nextRound.clamp(0, 0);
      expect(g.restoredAt, key(cp));
      expect(g.round, round);
      expect(g.scroll, closeTo(g.rooftopGap * round, 1e-6), reason: 'over the right roof');
      expect(played, isNot(contains(SaVoice.entrance.path)), reason: 'the opening flight is not replayed');
      if (cp.state['stage'] == 'play' && cp.nextRound < 1) {
        expect(g.found, cp.state['found']);
        expect(g.targets.where((dynamic t) => t.caught == true).length, cp.state['found']);
      }
      g.autoTaps = true;
      await finish(g);
      expect(done, isTrue, reason: 'finished after restoring ${key(cp)}');
    }
  });

  test('invalid or inconsistent checkpoints are refused', () async {
    GameCheckpoint c(int v, int next, Map<String, Object?> s) => GameCheckpoint(stateVersion: v, nextRound: next, roundsCompleted: next, state: s);
    expect(SaBalloonGame.acceptsCheckpoint(c(2, 0, <String, Object?>{'stage': 'play', 'found': 2, 'pops': 9, 'hints': 0})), isTrue);
    final List<GameCheckpoint> bad = <GameCheckpoint>[
      c(3, 0, <String, Object?>{'stage': 'play', 'found': 0, 'pops': 0, 'hints': 0}), // unknown future version
      c(2, 2, <String, Object?>{'stage': 'play', 'found': 0, 'pops': 0, 'hints': 0}), // past the finale (one round now)
      c(2, 0, <String, Object?>{'stage': 'play', 'found': 3, 'pops': 0, 'hints': 0}), // all found but still "play"
      c(2, 0, <String, Object?>{'stage': 'say', 'found': 1, 'pops': 0, 'hints': 0}), // "say" before the round is complete
      c(2, 0, <String, Object?>{'stage': 'fly', 'found': 0, 'pops': 0, 'hints': 0}),
      c(2, 1, <String, Object?>{'stage': 'say', 'found': 0, 'pops': 0, 'hints': 0}),
      c(1, 3, <String, Object?>{'stage': 'play', 'found': 0, 'pops': 0, 'hints': 0}), // v1 out of range
      c(1, 1, <String, Object?>{'stage': 'play', 'found': '0', 'pops': 0, 'hints': 0}), // v1 wrong type
    ];
    for (final GameCheckpoint b in bad) {
      expect(SaBalloonGame.acceptsCheckpoint(b), isFalse, reason: '$b');
    }
    final SaBalloonGame g = await make(resume: bad.first);
    expect(g.phase, BalloonPhase.flyIn);
    expect(g.restoredAt, isNull);
    g.cancelForExit();
  });

  test('old (v1) checkpoints saved before VOCAB-01 still restore, and never show the removed word round', () async {
    GameCheckpoint v1(int next, String stage, int found) =>
        GameCheckpoint(stateVersion: 1, nextRound: next, roundsCompleted: stage == 'say' ? next + 1 : next, state: <String, Object?>{'stage': stage, 'found': found, 'pops': 7, 'hints': 1});
    // Every point the v1 game could save (its played sequence).
    final List<(GameCheckpoint, String)> cases = <(GameCheckpoint, String)>[
      (v1(0, 'play', 0), '0:play:0'),
      (v1(0, 'play', 2), '0:play:2'),
      (v1(0, 'say', 3), '0:say:3'),
      (v1(1, 'play', 0), '1:play:0'), // landed on roof 2 (سمكة) → finale
      (v1(1, 'say', 1), '1:play:0'), // سمكة found → finale
      (v1(2, 'play', 0), '1:play:0'), // finale → finale
    ];
    for (final (GameCheckpoint, String) k in cases) {
      expect(SaBalloonGame.acceptsCheckpoint(k.$1), isTrue, reason: '${k.$1}');
      played.clear();
      bool done = false;
      final SaBalloonGame g = await make(resume: k.$1, done: () => done = true);
      expect(g.restoredAt, k.$2, reason: '${k.$1}');
      expect(g.round, 0);
      g.autoTaps = true;
      await finish(g);
      expect(done, isTrue, reason: 'finished after restoring ${k.$1}');
      for (final SaVoice v in <SaVoice>[SaVoice.wordIntro, SaVoice.catchSamaka, SaVoice.sayItSamaka, SaVoice.transition]) {
        expect(played, isNot(contains(v.path)), reason: 'after ${k.$1}');
      }
    }
  });
}
