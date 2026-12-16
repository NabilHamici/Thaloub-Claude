import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart';

/// Step 7 round-level checkpoints (SAVE-01 p29; §8.2 p23; §9.3 p26): saved
/// at each round, after wrong taps and when a region finishes painting; a
/// restored studio equals a played one; play continues to the end; invalid
/// checkpoints are refused.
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

  Future<void> step(PaintGame g, [double secs = 1 / 60]) async {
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

  Future<void> until(PaintGame g, bool Function() f, {double max = 150}) async {
    double e = 0;
    while (!f() && e < max) {
      await step(g);
      e += 1 / 60;
    }
    expect(f(), isTrue, reason: 'timed out; beats ${g.beats}');
  }

  bool ready(PaintGame g, int r) => g.phase == PaintPhase.round && g.round == r && g.canTap && g.voice.idle && !g.locked;

  Future<void> answer(PaintGame g, int r) async {
    await until(g, () => ready(g, r));
    g.tapAt(g.bubbles.firstWhere((PaintBubble b) => b.letter == g.target).home);
  }

  Future<PaintGame> make({GameCheckpoint? resume, List<GameCheckpoint>? saved, void Function()? done}) async {
    final PaintGame g = PaintGame(resume: resume, onCheckpoint: saved?.add, onComplete: done);
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    return g;
  }

  Future<void> finish(PaintGame g) async {
    await until(g, () => g.phase == PaintPhase.done, max: 150);
    await Future<void>.delayed(const Duration(milliseconds: 450));
  }

  int paintedCount(PaintGame g) => g.painted.values.where((double v) => v >= 1).length;

  test('a played game saves at each round, after a wrong tap, when a region is painted, and at the finale', () async {
    final List<GameCheckpoint> saved = <GameCheckpoint>[];
    bool done = false;
    final PaintGame g = await make(saved: saved, done: () => done = true);
    await until(g, () => ready(g, 0));
    expect(saved.single.nextRound, 0, reason: 'nothing saved during the opening story');
    expect(saved.single.state['order'], hasLength(2));
    for (int r = 0; r < PaintGame.kRounds.length; r++) {
      await answer(g, r);
    }
    await finish(g);
    expect(done, isTrue);
    expect(saved.map((GameCheckpoint c) => c.nextRound).toSet().toList()..sort(), <int>[0, 1, 2, 3, 4, 5, 6]);
    for (final GameCheckpoint c in saved) {
      expect(PaintGame.acceptsCheckpoint(c), isTrue, reason: '$c');
      expect(c.state['stars'], c.nextRound);
    }
  });

  for (int k = 0; k <= 6; k++) {
    test('restore at checkpoint $k: Thaloub teaches again first, then the same painting, stars and bubbles as a played game; plays on to the end', () async {
      final List<GameCheckpoint> saved = <GameCheckpoint>[];
      final PaintGame played = await make(saved: saved);
      for (int r = 0; r < k; r++) {
        await answer(played, r);
      }
      if (k < 6) {
        await until(played, () => ready(played, k));
      } else {
        await until(played, () => played.phase == PaintPhase.finale);
      }
      final GameCheckpoint cp = saved.last;
      expect(cp.nextRound, k);
      played.cancelForExit();

      said.clear();
      bool done = false;
      final List<GameCheckpoint> resaved = <GameCheckpoint>[];
      final PaintGame g = await make(resume: cp, saved: resaved, done: () => done = true);
      // Saved progress is there from the first frame: stars and painted regions.
      expect(g.stars, k);
      expect(paintedCount(g), k);
      expect(paintedCount(g), paintedCount(played));
      if (k < 6) {
        // A saved round: the teaching introduction plays first (the board
        // is hauled in, Thaloub explains and finds سَ himself) …
        expect(g.beats, contains('resumeAfterIntro:$k'));
        expect(g.phase, PaintPhase.drag);
        await until(g, () => g.beats.contains('restored:$k'), max: 120);
        expect(said, containsAllInOrder(<VoiceLine>[PaintVoice.pull, PaintVoice.explain, PaintVoice.meet, PaintVoice.demo, PaintSound.sa, PaintVoice.found, PaintVoice.yourTurn]));
        expect(g.beats, containsAllInOrder(<String>['demoTap', 'yourTurn', 'restored:$k']));
        expect(resaved.every((GameCheckpoint c) => c.nextRound == k), isTrue, reason: 'the intro never overwrites the saved round (${resaved.map((GameCheckpoint c) => c.nextRound)})');
      } else {
        expect(g.beats, contains('restored:$k'));
        expect(said, isNot(contains(PaintVoice.pull)), reason: 'only the finale was left');
      }
      expect(g.stars, k);
      expect(paintedCount(g), k);
      expect(g.boardPlaced, isTrue);
      expect(g.outline, 1.0);
      if (k < 6) {
        expect(g.round, k);
        expect(g.bubbles.map((PaintBubble b) => b.letter).toList(), played.bubbles.map((PaintBubble b) => b.letter).toList(), reason: 'the same arrangement');
        for (int r = k; r < PaintGame.kRounds.length; r++) {
          await answer(g, r);
        }
      } else {
        expect(g.phase, PaintPhase.finale);
      }
      await finish(g);
      expect(done, isTrue);
      expect(g.stars, 6);
      g.cancelForExit();
    });
  }

  test('a kill during the stage interlude resumes at the next round, not the painted one', () async {
    final List<GameCheckpoint> saved = <GameCheckpoint>[];
    final PaintGame played = await make(saved: saved);
    await answer(played, 0);
    await answer(played, 1);
    await until(played, () => played.phase == PaintPhase.stage);
    expect(saved.last.nextRound, 2, reason: 'saved as soon as the region was painted');
    expect(saved.last.state['stars'], 2);
    played.cancelForExit();
  });

  test('wrong taps (and the simplification after two) are restored', () async {
    final List<GameCheckpoint> saved = <GameCheckpoint>[];
    final PaintGame played = await make(saved: saved);
    await answer(played, 0);
    await answer(played, 1);
    await until(played, () => ready(played, 2));
    for (int i = 0; i < 2; i++) {
      await until(played, () => ready(played, 2));
      played.tapAt(played.bubbles.firstWhere((PaintBubble b) => b.letter != played.target && b.state != 'gone').home);
      await step(played, .2);
    }
    final GameCheckpoint cp = saved.last;
    expect(cp.state['wrongs'], 2);
    played.cancelForExit();
    final PaintGame g = await make(resume: cp);
    await until(g, () => g.beats.contains('restored:2'), max: 120);
    expect(g.wrongs, 2);
    expect(g.bubbles.where((PaintBubble b) => b.state != 'gone').map((PaintBubble b) => b.letter).toList(), <PaintLetter>[g.target!], reason: 'only the right bubble is left');
    g.cancelForExit();
  });

  test('invalid, outdated or inconsistent checkpoints are refused and the game starts normally', () async {
    GameCheckpoint c(int v, int next, Map<String, Object?> state) => GameCheckpoint(stateVersion: v, nextRound: next, roundsCompleted: next, state: state);
    Map<String, Object?> base(int n) => <String, Object?>{'stars': n, 'flips': n, 'total_wrongs': 0, 'total_hints': 0, 'replays': 0, 'last_slot': 0};
    expect(PaintGame.acceptsCheckpoint(c(1, 2, base(2))), isTrue);
    expect(PaintGame.acceptsCheckpoint(c(1, 2, <String, Object?>{...base(2), 'order': <String>['ma', 'sa', 'ra'], 'wrongs': 1})), isTrue);
    final List<GameCheckpoint> bad = <GameCheckpoint>[
      c(2, 2, base(2)),
      c(1, 7, base(7)),
      c(1, 2, <String, Object?>{...base(2), 'stars': 3}),
      c(1, 2, <String, Object?>{...base(2), 'last_slot': 9}),
      c(1, 2, <String, Object?>{...base(2), 'order': <String>['ma', 'sa'], 'wrongs': 0}), // not this round's bubbles
      c(1, 2, <String, Object?>{...base(2), 'order': <String>['ma', 'sa', 'xx'], 'wrongs': 0}),
      c(1, 6, <String, Object?>{...base(6), 'order': <String>['ma', 'sa', 'ra'], 'wrongs': 0}), // bubbles after the last round
    ];
    for (final GameCheckpoint b in bad) {
      expect(PaintGame.acceptsCheckpoint(b), isFalse, reason: '$b');
    }
    final PaintGame g = await make(resume: bad.first);
    expect(g.phase, PaintPhase.drag);
    g.cancelForExit();
  });
}
