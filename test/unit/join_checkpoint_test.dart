import 'dart:async';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/join/join_game.dart';
import 'package:osratouna_fatha/engines/join/join_voice.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart';

/// Step 8 round-level checkpoints (SAVE-01 p29; §8.2 p23; §9.3 p26): saved at
/// each round, after each link, and at the word stage; a restored game has
/// the same bridge, stars and links as a played one and plays on to the end;
/// invalid checkpoints are refused.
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
    SfxBank.debugHook = (String e, String p, double v) {};
    VoiceLineDirector.debugPlay = (VoiceLine v) {
      said.add(v);
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future;
    };
  });
  tearDown(() {
    VoiceLineDirector.debugPlay = null;
    SfxBank.debugHook = null;
    AudioManager.instance.resetSessionForTest();
  });

  Future<void> step(JoinGame g, [double secs = 1 / 60]) async {
    for (double e = 0; e < secs - 1e-9; e += 1 / 60) {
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
  }

  Future<void> until(JoinGame g, bool Function() f, {double max = 150}) async {
    double e = 0;
    while (!f() && e < max) {
      await step(g);
      e += 1 / 60;
    }
    expect(f(), isTrue, reason: 'timed out; beats ${g.beats}');
  }

  void drag(JoinGame g, int a, int b) {
    g.dragStart(g.stones[a].home);
    g.dragMove(Offset.lerp(g.stones[a].home, g.stones[b].home, .5)!);
    g.dragMove(g.stones[b].home);
    g.dragEnd();
  }

  bool ready(JoinGame g, int r) => g.phase == JoinPhase.round && g.round == r && g.canTap && g.quiet && !g.locked;

  Future<void> solveRound(JoinGame g, int r) async {
    await until(g, () => ready(g, r));
    final JoinRound jr = JoinGame.kRounds[r];
    for (int k = 0; k < jr.letters.length - 1; k++) {
      if ((jr.holds(k) || jr.discovery) && g.link[k] != 1) {
        await until(g, () => !g.locked);
        drag(g, k, k + 1);
      }
    }
  }

  Future<JoinGame> make({GameCheckpoint? resume, List<GameCheckpoint>? saved, void Function()? done}) async {
    final JoinGame g = JoinGame(resume: resume, onCheckpoint: saved?.add, onComplete: done);
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    return g;
  }

  Future<void> finish(JoinGame g) async {
    await until(g, () => g.phase == JoinPhase.done, max: 150);
    await Future<void>.delayed(const Duration(milliseconds: 450));
  }

  Future<void> playToEnd(JoinGame g, int from) async {
    for (int r = from; r < JoinGame.kRounds.length; r++) {
      await solveRound(g, r);
    }
    await finish(g);
  }

  List<int?> builtSegments(JoinGame g) => <int?>[for (int i = 0; i < g.deck.length; i++) g.deck[i]?.length];

  test('a played game saves at each round start, after links, and at the word stage', () async {
    final List<GameCheckpoint> saved = <GameCheckpoint>[];
    bool done = false;
    final JoinGame g = await make(saved: saved, done: () => done = true);
    await until(g, () => ready(g, 0));
    expect(saved.first.nextRound, 0, reason: 'nothing saved during the opening story');
    await playToEnd(g, 0);
    expect(done, isTrue);
    final List<int> rounds = saved.map((GameCheckpoint c) => c.nextRound).toSet().toList()..sort();
    expect(rounds, <int>[0, 1, 2, 3, 4, 5]);
    for (final GameCheckpoint c in saved) {
      expect(JoinGame.acceptsCheckpoint(c), isTrue, reason: '$c');
      final int landed = c.nextRound < 5 ? c.nextRound : 4;
      expect(c.state['stars'], landed, reason: 'the word stage waits for its last segment');
      expect((c.state['deck']! as List<Object?>).length, landed + 1);
    }
  });

  for (int k = 0; k <= 5; k++) {
    test('restore at checkpoint $k: same bridge and stars as a played game; no opening story; plays on to the end', () async {
      final List<GameCheckpoint> saved = <GameCheckpoint>[];
      final JoinGame played = await make(saved: saved);
      for (int r = 0; r < k && r < JoinGame.kRounds.length; r++) {
        await solveRound(played, r);
      }
      if (k < 5) {
        await until(played, () => ready(played, k));
      } else {
        await until(played, () => played.phase == JoinPhase.word);
      }
      final GameCheckpoint cp = saved.lastWhere((GameCheckpoint c) => c.nextRound == k);
      played.cancelForExit();

      said.clear();
      bool done = false;
      final JoinGame g = await make(resume: cp, done: () => done = true);
      expect(g.beats, contains('restored:$k'));
      expect(said, isNot(contains(JoinVoice.hurry)), reason: 'the opening story is not replayed');
      expect(g.stars, k < 5 ? k : 4);
      expect(builtSegments(g), builtSegments(played), reason: 'the same bridge segments');
      for (int i = 0; i <= (k < 5 ? k : 4); i++) {
        expect(g.deck[i], played.deck[i]);
      }
      expect(g.bridgeFall, greaterThan(0), reason: 'the old bridge has already fallen');
      expect(g.qalamHeld, isTrue);
      if (k < 5) {
        expect(g.phase, JoinPhase.round);
        expect(g.round, k);
        await playToEnd(g, k);
      } else {
        expect(g.phase, JoinPhase.word);
        await finish(g);
      }
      expect(done, isTrue);
      expect(g.stars, 5);
      g.cancelForExit();
    });
  }

  test('mid-round: a held link, a closed-off link and the wrong count are restored', () async {
    final List<GameCheckpoint> saved = <GameCheckpoint>[];
    final JoinGame played = await make(saved: saved);
    for (int r = 0; r < 3; r++) {
      await solveRound(played, r);
    }
    // Round 4 (مَ رَ سَ): the رَ→سَ link snaps twice (closed off)…
    await until(played, () => ready(played, 3));
    for (int i = 0; i < 2; i++) {
      await until(played, () => !played.locked && played.canTap);
      drag(played, 1, 2);
      await step(played, .1);
    }
    expect(played.blocked[1], isTrue);
    final GameCheckpoint cp = saved.last;
    expect(cp.nextRound, 3);
    expect(cp.state['blocked'], <int>[0, 1]);
    expect(cp.state['wrongs'], 2);
    played.cancelForExit();

    final JoinGame g = await make(resume: cp);
    expect(g.round, 3);
    expect(g.blocked, <bool>[false, true]);
    expect(g.wrongs, 2);
    expect(g.link, <int>[0, 0]);
    // …then the child joins مَ→رَ: the round completes as usual.
    await until(g, () => ready(g, 3));
    drag(g, 0, 1);
    await until(g, () => g.round == 4 || g.phase != JoinPhase.round);
    expect(g.round, 4);
    g.cancelForExit();
  });

  test('a held link restored mid-round stays fused', () async {
    final JoinGame g = await make(
      resume: GameCheckpoint(stateVersion: 1, nextRound: 4, roundsCompleted: 4, state: <String, Object?>{
        'stars': 4,
        'deck': <List<List<String>>>[
          <List<String>>[<String>['sa', 'ma']],
          <List<String>>[<String>['sa', 'ma']],
          <List<String>>[<String>['ma', 'sa']],
          <List<String>>[<String>['ra'], <String>['sa']],
          <List<String>>[<String>['ma', 'ra'], <String>['sa']],
        ],
        'joins': 5, 'snaps': 1, 'total_wrongs': 0, 'total_hints': 0, 'replays': 0, //
        'links': <int>[0, 1], 'blocked': <int>[0, 0], 'wrongs': 0,
      }),
    );
    expect(g.link, <int>[0, 1]);
    expect(g.fuse[1], 1.0);
    expect(g.groups.map((List<PaintLetter> x) => x.length).toList(), <int>[1, 2]);
    g.cancelForExit();
  });

  test('invalid, outdated or inconsistent checkpoints are refused and the game starts normally', () async {
    GameCheckpoint c(int v, int next, Map<String, Object?> state) => GameCheckpoint(stateVersion: v, nextRound: next, roundsCompleted: next, state: state);
    Map<String, Object?> base(int n) => <String, Object?>{
          'stars': n,
          'deck': <List<List<String>>>[for (int i = 0; i <= n; i++) <List<String>>[<String>['sa', 'ma']]],
          'joins': 0, 'snaps': 0, 'total_wrongs': 0, 'total_hints': 0, 'replays': 0,
        };
    expect(JoinGame.acceptsCheckpoint(c(1, 2, base(2))), isTrue);
    final List<GameCheckpoint> bad = <GameCheckpoint>[
      c(2, 2, base(2)), // unknown format
      c(1, 6, base(6)), // no such round
      c(1, 2, <String, Object?>{...base(2), 'stars': 1}), // stars ≠ rounds done
      c(1, 2, <String, Object?>{...base(2), 'deck': <Object?>[]}), // missing bridge
      c(1, 2, <String, Object?>{...base(2), 'deck': <List<List<String>>>[<List<String>>[<String>['xx']], <List<String>>[<String>['sa']], <List<String>>[<String>['ma']]]}), // unknown letter
      c(1, 2, <String, Object?>{...base(2), 'links': <int>[1], 'blocked': <int>[0], 'wrongs': 0}), // رَ→سَ can never hold
      c(1, 3, <String, Object?>{...base(3), 'links': <int>[1, 0], 'blocked': <int>[1, 0], 'wrongs': 0}), // held and closed off
      c(1, 3, <String, Object?>{...base(3), 'links': <int>[1], 'blocked': <int>[0], 'wrongs': 0}), // wrong length
    ];
    for (final GameCheckpoint b in bad) {
      expect(JoinGame.acceptsCheckpoint(b), isFalse, reason: '$b');
    }
    final JoinGame g = await make(resume: bad.first);
    expect(g.phase, JoinPhase.arrive);
    expect(g.stars, 0);
    g.cancelForExit();
  });
}
