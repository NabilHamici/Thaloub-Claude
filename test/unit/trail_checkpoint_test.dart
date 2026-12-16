import 'dart:async';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/trail/trail_art.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';
import 'package:osratouna_fatha/engines/trail/trail_voice.dart';

/// Step 9 round-level checkpoints (SAVE-01 p29; PDF §8.2 p23 snapshot /
/// restore; §9.3 p26 Checkpoint engineState + stateVersion): what is saved,
/// that a restored game equals a played one, that play continues to the end,
/// and that invalid checkpoints are refused.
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

  Future<void> step(TrailGame g, [double secs = 1 / 60]) async {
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

  Future<void> until(TrailGame g, bool Function() f, {double max = 150}) async {
    double e = 0;
    while (!f() && e < max) {
      await step(g);
      e += 1 / 60;
    }
    expect(f(), isTrue, reason: 'timed out; beats ${g.beats}');
  }

  Future<void> slide(TrailGame g) async {
    final WordGeom w = g.word;
    final Offset a = Offset(w.bounds.right + 10, w.centre.dy), b = Offset(w.bounds.left - 10, w.centre.dy);
    g.dragStart(a);
    for (int i = 1; i <= 24; i++) {
      g.dragMove(Offset.lerp(a, b, i / 24)!);
      await step(g, .6 / 24);
    }
    g.dragEnd();
  }

  bool ready(TrailGame g, int r) => g.phase == TrailPhase.round && g.round == r && g.canTap && g.quiet && !g.locked;
  TrailCard cardOf(TrailGame g, bool isWord) => g.cards.firstWhere((TrailCard c) => c.isWord == isWord && !c.gone);

  Future<TrailGame> make({GameCheckpoint? resume, List<GameCheckpoint>? saved, void Function()? done}) async {
    final TrailGame g = TrailGame(resume: resume, onCheckpoint: saved?.add, onComplete: done);
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    return g;
  }

  Future<void> playRound(TrailGame g, int r) async {
    if (TrailGame.rounds[r] == TrailRoundKind.canvas) {
      // The independent reading comes first; the child taps on.
      await until(g, () => g.canContinueReading || ready(g, r));
      if (g.phase == TrailPhase.readAlone) {
        g.tapAt(g.continueButton);
      }
    }
    await until(g, () => ready(g, r));
    if (TrailGame.rounds[r] == TrailRoundKind.find) {
      g.tapAt(cardOf(g, true).home);
    } else {
      await slide(g);
    }
  }

  /// Plays from the current round to the end of the game; [finished] turns
  /// true when the game reports completion (a real 300 ms timer after the
  /// fade, so real time is given for it).
  Future<void> playToEnd(TrailGame g, bool Function() finished) async {
    // In the independent reading the next round is the canvas (index 4).
    for (int r = g.phase == TrailPhase.readAlone ? 4 : g.round; r < TrailGame.rounds.length; r++) {
      await playRound(g, r);
    }
    await until(g, () => g.phase == TrailPhase.done, max: 120);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    expect(finished(), isTrue);
  }

  test('a played game saves a checkpoint as each round starts and once the last reading is done', () async {
    final List<GameCheckpoint> saved = <GameCheckpoint>[];
    bool finished = false;
    final TrailGame g = await make(saved: saved, done: () => finished = true);
    expect(saved, isEmpty, reason: 'no checkpoint during the opening story');
    await until(g, () => ready(g, 0));
    expect(saved.single.nextRound, 0);
    await playToEnd(g, () => finished);
    expect(saved.map((GameCheckpoint c) => c.nextRound).toList(), <int>[0, 1, 2, 3, 4, 5]);
    for (final GameCheckpoint c in saved) {
      expect(c.stateVersion, TrailGame.checkpointVersion);
      expect(c.state['stars'], c.nextRound, reason: 'one star per finished round');
      expect(TrailGame.acceptsCheckpoint(c), isTrue);
    }
    expect(saved[3].state['card_order'], hasLength(3), reason: 'the find round keeps its card order');
  });

  for (int k = 0; k <= 5; k++) {
    test('restore at checkpoint $k: the valley, stars and round equal a played game; no opening story; play continues to the end', () async {
      final List<GameCheckpoint> saved = <GameCheckpoint>[];
      final TrailGame played = await make(saved: saved);
      for (int r = 0; r < k && r < TrailGame.rounds.length; r++) {
        await playRound(played, r);
      }
      await until(played, () => saved.length > k);
      final GameCheckpoint cp = saved[k];
      // Let the played game's world settle to compare like with like.
      await step(played, 3);
      played.cancelForExit();

      said.clear();
      bool finished = false;
      final List<GameCheckpoint> again = <GameCheckpoint>[];
      final TrailGame g = await make(resume: cp, saved: again, done: () => finished = true);
      expect(g.beats, contains('restored:$k'));
      expect(g.stars, k);
      // At 4 the independent reading comes first (the canvas is round 5).
      expect(g.round, k < 4 ? k : (k == 4 ? 3 : 4));
      expect(g.phase, k < 4 ? TrailPhase.round : (k == 4 ? TrailPhase.readAlone : TrailPhase.painted));
      for (int i = 0; i < 4; i++) {
        expect(g.awake[i], i < k ? 1.0 : 0.0, reason: 'monument ${i + 1}');
        expect(g.awake[i], closeTo(played.awake[i], 1e-9), reason: 'same as the played game, monument ${i + 1}');
      }
      expect(g.circleAwake, k >= 5 ? 1.0 : 0.0);
      expect(g.readings, cp.state['readings']);
      expect(said, isNot(contains(TrailVoice.arrive)), reason: 'the opening story is not replayed');
      if (k == 3) {
        expect(g.cards.map((TrailCard c) => c.letters).toList(), played.cards.map((TrailCard c) => c.letters).toList());
      }
      await step(g, 1);
      // Continue to the end of the game.
      if (k < 5) {
        await playToEnd(g, () => finished);
      } else {
        await until(g, () => g.phase == TrailPhase.done, max: 120);
        await Future<void>.delayed(const Duration(milliseconds: 450));
      }
      expect(finished, isTrue);
      expect(g.stars, 5);
      expect(g.awake.every((double a) => a == 1), isTrue);
      g.cancelForExit();
    });
  }

  test('the find round restores its wrong picks and the removed card', () async {
    final List<GameCheckpoint> saved = <GameCheckpoint>[];
    final TrailGame played = await make(saved: saved);
    for (int r = 0; r < 3; r++) {
      await until(played, () => ready(played, r));
      await slide(played);
    }
    await until(played, () => ready(played, 3));
    for (int i = 0; i < 2; i++) {
      await until(played, () => ready(played, 3));
      played.tapAt(cardOf(played, false).home);
      await step(played, .2);
    }
    final GameCheckpoint cp = saved.last;
    expect(cp.nextRound, 3);
    expect(cp.state['wrongs'], 2);
    expect(cp.state['gone'], hasLength(1));
    played.cancelForExit();

    final TrailGame g = await make(resume: cp);
    expect(g.wrongs, 2);
    expect(g.cards.where((TrailCard c) => c.gone), hasLength(1));
    expect(g.cards.firstWhere((TrailCard c) => c.gone).isWord, isFalse);
    expect(<int>[for (int i = 0; i < 3; i++) if (g.cards[i].gone) i], cp.state['gone']);
    g.cancelForExit();
  });

  test('invalid, outdated or inconsistent checkpoints are refused and the game starts normally', () async {
    GameCheckpoint c(int version, int next, Map<String, Object?> state) => GameCheckpoint(stateVersion: version, nextRound: next, roundsCompleted: next, state: state);
    final Map<String, Object?> ok = <String, Object?>{'stars': 2, 'readings': 2, 'total_wrongs': 0, 'total_hints': 0, 'replays': 0};
    expect(TrailGame.acceptsCheckpoint(c(1, 2, ok)), isTrue);
    final List<GameCheckpoint> bad = <GameCheckpoint>[
      c(2, 2, ok), // unknown (newer) format
      c(1, 6, ok), // no such round
      c(1, 3, ok), // stars do not match the round
      c(1, 2, <String, Object?>{...ok, 'stars': '2'}), // wrong type
      c(1, 2, <String, Object?>{'stars': 2}), // missing fields
      c(1, 2, <String, Object?>{...ok, 'card_order': <String>['ra-sa-ma', 'sa-ma-ra', 'ma-ra-sa'], 'gone': <int>[], 'wrongs': 0}), // cards outside round 4
      c(1, 3, <String, Object?>{...ok, 'stars': 3, 'card_order': <String>['ra-sa-ma', 'xx', 'ma-ra-sa'], 'gone': <int>[], 'wrongs': 0}), // unknown word
      c(1, 3, <String, Object?>{...ok, 'stars': 3, 'card_order': <String>['ra-sa-ma', 'sa-ma-ra', 'ma-ra-sa'], 'gone': <int>[0], 'wrongs': 2}), // the word removed
    ];
    for (final GameCheckpoint b in bad) {
      expect(TrailGame.acceptsCheckpoint(b), isFalse, reason: '$b');
    }
    final TrailGame g = await make(resume: bad.first);
    expect(g.phase, TrailPhase.arrive, reason: 'a refused checkpoint never half-restores');
    expect(g.stars, 0);
    g.cancelForExit();
  });
}
