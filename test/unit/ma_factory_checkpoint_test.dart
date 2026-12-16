import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/ma_common/ma_voice.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';

/// Step 6 checkpoints (SAVE-01 p29; §8.2 p23; §9.3 p26): saved at the first
/// instruction, each catch, each finished hall, the "say it" pause and the
/// finale; a restored factory has the right hall, cart place and cargo and
/// plays on to the end; invalid checkpoints are refused.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late double clock;
  late List<(double, Completer<void>)> pending;
  late List<VoiceLine> said;

  setUp(() {
    clock = 0;
    pending = <(double, Completer<void>)>[];
    said = <VoiceLine>[];
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugRunnerPlayHook = (String p, String c) async {};
    VoiceLineDirector.debugPlay = (VoiceLine v) {
      said.add(v);
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future;
    };
  });
  tearDown(() {
    VoiceLineDirector.debugPlay = null;
    AudioManager.instance.resetSessionForTest();
  });

  Future<void> step(MaFactoryGame g) async {
    g.update(1 / 60);
    clock += 1 / 60;
    for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
      if (clock >= p.$1) {
        pending.remove(p);
        p.$2.complete();
      }
    }
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> until(MaFactoryGame g, bool Function() f, {double max = 240}) async {
    double el = 0;
    while (!f() && el < max) {
      await step(g);
      el += 1 / 60;
    }
    expect(f(), isTrue, reason: 'timed out in ${g.phase}');
  }

  Future<MaFactoryGame> make({GameCheckpoint? resume, List<GameCheckpoint>? saved, void Function()? done}) async {
    final MaFactoryGame g = MaFactoryGame(resume: resume, onCheckpoint: saved?.add, onComplete: done)..autoPush = true;
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    return g;
  }

  Future<void> finish(MaFactoryGame g) async {
    await until(g, () => g.phase == MaFactoryPhase.done);
    await Future<void>.delayed(const Duration(milliseconds: 750));
  }

  String key(GameCheckpoint c) => '${c.nextRound}:${c.state['stage']}:${c.state['found']}';

  test('a played game saves at the first instruction, each catch, the pause and the finale (one hall)', () async {
    final List<GameCheckpoint> saved = <GameCheckpoint>[];
    bool done = false;
    final MaFactoryGame g = await make(saved: saved, done: () => done = true);
    await finish(g);
    expect(done, isTrue);
    expect(saved.map(key).toList(), <String>['0:play:0', '0:play:1', '0:play:2', '0:say:3', '1:play:0']);
    for (final GameCheckpoint c in saved) {
      expect(c.stateVersion, 2);
      expect(MaFactoryGame.acceptsCheckpoint(c), isTrue, reason: '$c');
    }
  });

  test('restore at every saved point: right hall, cart place and cargo; no welcome; plays on to the end', () async {
    final List<GameCheckpoint> saved = <GameCheckpoint>[];
    final MaFactoryGame first = await make(saved: saved);
    await finish(first);
    for (final GameCheckpoint cp in <GameCheckpoint>[...saved]) {
      said.clear();
      bool done = false;
      final MaFactoryGame g = await make(resume: cp, done: () => done = true);
      expect(g.restoredAt, key(cp));
      expect(g.stage, 0);
      expect(said, isNot(contains(MaFactoryVoice.welcome)), reason: 'the welcome is not replayed');
      if (cp.nextRound < 1 && cp.state['stage'] == 'play') {
        expect(g.found, cp.state['found']);
        expect(g.cargo.length, cp.state['found'], reason: 'what the cart already holds');
        expect(g.dist.round(), cp.state['dist'], reason: 'where the cart stood');
      }
      await finish(g);
      expect(done, isTrue, reason: 'finished after restoring ${key(cp)}');
      expect(g.stage, 0);
    }
  });

  Map<String, Object?> st(String stage, int found) => <String, Object?>{'stage': stage, 'found': found, 'dist': 2600, 'wrong_catches': 1, 'missed': 0, 'hints': 1};
  GameCheckpoint c(int v, int next, Map<String, Object?> s) => GameCheckpoint(stateVersion: v, nextRound: next, roundsCompleted: next, state: s);

  test('invalid or inconsistent checkpoints are refused', () async {
    expect(MaFactoryGame.acceptsCheckpoint(c(2, 0, st('play', 2))), isTrue);
    expect(MaFactoryGame.acceptsCheckpoint(c(2, 0, st('say', 3))), isTrue, reason: 'the pause after the one hall');
    final List<GameCheckpoint> bad = <GameCheckpoint>[
      c(3, 0, st('play', 0)), // unknown future version
      c(2, 2, st('play', 0)), // past the finale (one hall now)
      c(2, 0, st('play', 3)), // three caught but still "play"
      c(2, 0, st('say', 2)),
      c(2, 1, st('say', 0)),
      c(2, 0, <String, Object?>{...st('play', 0), 'dist': 99999}),
      c(2, 0, <String, Object?>{...st('play', 0), 'found': '1'}),
      // v1 states v1 itself refused are not migrated either.
      c(1, 3, st('play', 0)),
      c(1, 0, st('play', 3)),
      c(1, 0, st('say', 3)),
      c(1, 1, st('say', 2)),
      c(1, 2, st('say', 0)),
      c(1, 0, <String, Object?>{...st('play', 0), 'dist': 99999}),
    ];
    for (final GameCheckpoint b in bad) {
      expect(MaFactoryGame.acceptsCheckpoint(b), isFalse, reason: '$b');
    }
    final MaFactoryGame g = await make(resume: bad.first);
    expect(g.phase, MaFactoryPhase.welcome);
    expect(g.restoredAt, isNull);
    g.cancelForExit();
  });

  test('old (v1) checkpoints saved before VOCAB-01 restore safely and never reach the banana hall', () async {
    // Every point the v1 game saved: hall 0 in play, hall 1 (bananas) in
    // play, hall 1 complete ("say"), the finale.
    final List<(GameCheckpoint, String)> cases = <(GameCheckpoint, String)>[
      (c(1, 0, st('play', 0)), '0:play:0'),
      (c(1, 0, st('play', 2)), '0:play:2'),
      (c(1, 1, st('play', 0)), '0:say:3'), // the مَ hall was complete
      (c(1, 1, st('play', 2)), '0:say:3'), // two bananas caught: not kept as مَ cubes
      (c(1, 1, st('say', 3)), '0:say:3'),
      (c(1, 2, st('play', 0)), '1:play:0'),
    ];
    for (final (GameCheckpoint, String) k in cases) {
      expect(MaFactoryGame.acceptsCheckpoint(k.$1), isTrue, reason: '${k.$1}');
      said.clear();
      bool done = false;
      final MaFactoryGame g = await make(resume: k.$1, done: () => done = true);
      expect(g.restoredAt, k.$2, reason: '${k.$1}');
      expect(g.stage, 0);
      expect(g.wrongCatches, 1, reason: 'counters carried over');
      final Set<MaItemKind> kinds = <MaItemKind>{};
      while (g.phase != MaFactoryPhase.done) {
        await step(g);
        kinds.addAll(g.items.map((MaItem i) => i.kind));
        kinds.addAll(g.cargo);
        expect(g.stage, 0, reason: 'never the second hall');
      }
      await Future<void>.delayed(const Duration(milliseconds: 750));
      expect(done, isTrue, reason: 'finished after restoring ${k.$1}');
      expect(kinds.intersection(<MaItemKind>{MaItemKind.banana, MaItemKind.apple, MaItemKind.carrot, MaItemKind.cupcake}), isEmpty, reason: '${k.$1}');
      for (final MaFactoryVoice v in <MaFactoryVoice>[MaFactoryVoice.findBananas, MaFactoryVoice.catchBanana1, MaFactoryVoice.toNextRoom, MaFactoryVoice.sayIt]) {
        expect(said, isNot(contains(v)), reason: '${v.file} after ${k.$1}');
      }
    }
  });
}
