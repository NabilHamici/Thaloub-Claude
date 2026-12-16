import 'dart:async';
import 'dart:io';

import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/core/localization/path_strings.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart';
import 'package:osratouna_fatha/engines/trail/trail_art.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';
import 'package:osratouna_fatha/engines/trail/trail_sfx.dart';
import 'package:osratouna_fatha/engines/trail/trail_voice.dart';
import 'package:osratouna_fatha/engines/trail/trail_voice_mouth.dart';

/// Step 9 rules: reading رَسَمَ by sliding right to left (or tapping in
/// order), each sound as the finger reaches it, the word blended from the
/// letter recordings; wrong way / half-way / too slow are gentle; the word
/// cards; hints; listen-again; the canvas; layout; audio; cleanup.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late double clock;
  late List<(double, Completer<void>)> pending;
  late List<VoiceLine> said;
  late List<(double, String)> shots;
  late int inFlight, maxInFlight;

  setUp(() {
    clock = 0;
    pending = <(double, Completer<void>)>[];
    said = <VoiceLine>[];
    shots = <(double, String)>[];
    inFlight = 0;
    maxInFlight = 0;
    AudioManager.instance.resetSessionForTest();
    SfxBank.debugHook = (String e, String p, double v) {
      if (e == 'shot') {
        shots.add((clock, p.split('/').last.split('.').first));
      }
    };
    VoiceLineDirector.debugPlay = (VoiceLine v) {
      said.add(v);
      inFlight++;
      maxInFlight = inFlight > maxInFlight ? inFlight : maxInFlight;
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future.whenComplete(() => inFlight--);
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

  /// A finger slide across the word, right to left (or the wrong way),
  /// over [secs] of game time.
  Future<void> slide(TrailGame g, {bool reverse = false, double secs = .6, double upTo = 1}) async {
    final WordGeom w = g.word;
    final Offset r = Offset(w.bounds.right + 10, w.centre.dy), l = Offset(w.bounds.left - 10, w.centre.dy);
    final Offset a = reverse ? l : r, b = reverse ? r : l;
    g.dragStart(a);
    const int n = 24;
    for (int i = 1; i <= n; i++) {
      g.dragMove(Offset.lerp(a, b, i / n * upTo)!);
      await step(g, secs / n);
    }
    g.dragEnd();
  }

  bool ready(TrailGame g, int r) => g.phase == TrailPhase.round && g.round == r && g.canTap && g.quiet && !g.locked;

  TrailCard cardOf(TrailGame g, bool isWord) => g.cards.firstWhere((TrailCard c) => c.isWord == isWord && !c.gone);

  Future<TrailGame> atRound(int r, {Vector2? size}) async {
    final TrailGame g = TrailGame();
    await g.onLoad();
    g.onGameResize(size ?? Vector2(874, 402));
    g.start();
    for (int i = 0; i <= r; i++) {
      if (TrailGame.rounds[i] == TrailRoundKind.canvas) {
        // The independent reading comes first; the child taps on.
        await until(g, () => g.canContinueReading || ready(g, i), max: 60);
        if (g.phase == TrailPhase.readAlone) {
          g.tapAt(g.continueButton);
        }
      }
      await until(g, () => ready(g, i));
      if (i < r) {
        if (TrailGame.rounds[i] == TrailRoundKind.find) {
          g.tapAt(cardOf(g, true).home);
        } else {
          await slide(g);
        }
      }
    }
    return g;
  }

  List<String> letterShots() => <String>[
        for (final (double, String) s in shots)
          if (s.$2 == 'LetterRA' || s.$2 == 'LetterSA' || s.$2 == 'MaIntro04_Ma_1') s.$2,
      ];

  test('five rounds from listening to reading; the cards are the same three sounds in other orders', () {
    expect(TrailGame.rounds, <TrailRoundKind>[TrailRoundKind.listen, TrailRoundKind.faster, TrailRoundKind.alone, TrailRoundKind.find, TrailRoundKind.canvas]);
    expect(TrailGame.rasama.map((PaintLetter l) => l.glyph).join(), PathStrings.wordRasama);
    expect(TrailGame.cardWords.where((List<PaintLetter> w) => w.join() == TrailGame.rasama.join()).length, 1);
    for (final List<PaintLetter> w in TrailGame.cardWords) {
      expect(w.toSet(), TrailGame.rasama.toSet(), reason: 'only the sounds already learnt');
    }
    // The sounds are the real recordings (not letter names).
    expect(PaintSound.ra.path, 'assets/GamePlay1/LetterRA.m4a');
    expect(PaintSound.sa.path, 'assets/GamePlay2/LetterSA.m4a');
    expect(PaintSound.ma.path, 'assets/GamePlay4/MaIntro04_Ma_1.m4a');
  });

  test('sliding right to left: each sound in turn as its letter is reached (queued, never overlapping), then the word; colour comes back; a star', () async {
    final TrailGame g = await atRound(0);
    shots.clear();
    await slide(g);
    expect(g.beats.where((String b) => b.startsWith('hit:')).toList().reversed.take(3).toList().reversed.toList(), <String>['hit:0', 'hit:1', 'hit:2']);
    expect(g.roundDone, isTrue);
    expect(g.reveals.length, 1);
    // A quick slide reaches all three letters at once; their sounds queue.
    await step(g, 3.5);
    expect(letterShots().take(3).toList(), <String>['LetterRA', 'LetterSA', 'MaIntro04_Ma_1'], reason: 'رَ then سَ then مَ, as reached');
    await step(g, 3.5);
    expect(letterShots().length, 6, reason: 'then read back as one word');
    // No two letter recordings ever overlap (each ≈ 1.05 s long).
    final List<double> starts = <double>[for (final (double, String) s in shots) if (s.$2 == 'LetterRA' || s.$2 == 'LetterSA' || s.$2 == 'MaIntro04_Ma_1') s.$1];
    for (int i = 1; i < starts.length; i++) {
      expect(starts[i] - starts[i - 1], greaterThanOrEqualTo(1.046 - 1 / 60 - .005), reason: 'sound $i starts after sound ${i - 1} has ended');
    }
    expect(shots.map(((double, String) s) => s.$2), contains('trail_word_chord'));
    await until(g, () => g.stars == 1);
    expect(said, containsAll(<VoiceLine>[TrailVoice.word, TrailVoice.praise1]));
    await until(g, () => ready(g, 1));
    g.cancelForExit();
  });

  test('the blended word: each recording starts only after the previous has ended; voices at least 0.3 s apart (client, 2026-12-14)', () async {
    final TrailGame g = await atRound(0);
    await step(g, 4); // let any queued sounds finish
    shots.clear();
    final double t0 = clock;
    final double end = g.blend(TrailGame.rasama, gap: .05);
    await step(g, 4);
    final List<(double, String)> l = <(double, String)>[for (final (double, String) s in shots) if (s.$2.startsWith('Letter') || s.$2.startsWith('Ma')) s];
    expect(l.map(((double, String) s) => s.$2).toList(), <String>['LetterRA', 'LetterSA', 'MaIntro04_Ma_1']);
    // Files never overlap (each 1.046 s), and the gap between voices
    // (رَ .27–.61, سَ .115–.64, مَ .272–.527 s) is at least 0.3 s.
    expect(l[1].$1 - l[0].$1, greaterThanOrEqualTo(1.046 - 1 / 60 - .005));
    expect(l[2].$1 - l[1].$1, greaterThanOrEqualTo(1.046 - 1 / 60 - .005));
    expect((l[1].$1 + .115) - (l[0].$1 + .61), greaterThanOrEqualTo(TrailGame.minLetterGap - .02));
    expect((l[2].$1 + .272) - (l[1].$1 + .64), greaterThanOrEqualTo(TrailGame.minLetterGap - .02));
    expect(end, closeTo(l[2].$1 - t0 + .527, .05), reason: 'blend() returns when the last voice ends');
    g.cancelForExit();
  });

  test('tapping the letters in order reads too; a letter out of order just says its sound', () async {
    final TrailGame g = await atRound(0);
    final WordGeom w = g.word;
    g.tapAt(w.boxes[2].center);
    expect(g.nextL, 0, reason: 'مَ first: no progress');
    g.tapAt(w.boxes[0].center);
    g.tapAt(w.boxes[1].center);
    expect(g.nextL, 2);
    g.tapAt(w.boxes[2].center);
    expect(g.roundDone, isTrue);
    g.cancelForExit();
  });

  test('the wrong way (left to right): no reading, a kind reminder and an arrow; nothing lost', () async {
    final TrailGame g = await atRound(2);
    said.clear();
    final int shownBefore = g.guide.shown;
    await slide(g, reverse: true);
    expect(g.beats, contains('wrongWay'));
    // The hand shows the right way, right to left.
    expect(g.guide.shown, shownBefore + 1);
    expect(g.guide.tag, 'fromRight');
    expect(g.guide.path.first.dx, greaterThan(g.guide.path.last.dx), reason: 'from the right, to the left');
    expect(g.roundDone, isFalse);
    expect(g.totalWrongs, 0);
    await step(g, .2);
    expect(said, contains(TrailVoice.fromRight));
    expect(g.hintT, greaterThan(0));
    await until(g, () => g.quiet && !g.thaloob.actor.busy);
    await slide(g);
    expect(g.roundDone, isTrue);
    g.cancelForExit();
  });

  test('stopping half-way: "finish the word", and the letters go dim again', () async {
    final TrailGame g = await atRound(0);
    said.clear();
    await slide(g, upTo: .45);
    expect(g.nextL, inInclusiveRange(1, 2));
    expect(g.roundDone, isFalse);
    expect(g.beats.where((String b) => b.startsWith('incomplete')), isNotEmpty);
    expect(g.guide.tag, 'finish', reason: 'the hand carries on to the end of the word');
    await step(g, 3);
    expect(said, contains(TrailVoice.finish));
    expect(g.nextL, 0);
    g.cancelForExit();
  });

  test('round 2 asks for a quicker reading (not a mistake), then accepts it', () async {
    final TrailGame g = await atRound(1);
    await slide(g, secs: 3.5);
    expect(g.slowTries, 1);
    expect(g.roundDone, isFalse);
    expect(g.totalWrongs, 0);
    await until(g, () => ready(g, 1) && g.nextL == 0);
    await slide(g, secs: .5);
    expect(g.roundDone, isTrue);
    g.cancelForExit();
  });

  test('D-VOCAB-02: sliding a finger across «سَمَرَ» or «مَرَسَ» lights it silently; across رَسَمَ it sounds', () async {
    final TrailGame g = await atRound(3);
    await until(g, () => !g.locked && g.quiet);
    Future<void> slideAcross(TrailCard card) async {
      final Size s = g.layout.cardSize;
      final double y = card.home.dy + 4;
      g.dragStart(Offset(card.home.dx + s.width * .48, y));
      for (int i = 1; i <= 24; i++) {
        g.dragMove(Offset(card.home.dx + s.width * (.48 - .96 * i / 24), y));
        await step(g, 1 / 60);
      }
      g.dragEnd();
      await step(g, 1.5);
    }

    for (final TrailCard card in g.cards.where((TrailCard c) => !c.isWord).toList()) {
      shots.clear();
      await slideAcross(card);
      final String key = card.letters.map((PaintLetter l) => l.name).join();
      expect(card.lit.every((double v) => v > 0), isTrue, reason: '$key: the letters still light (feedback kept)');
      expect(letterShots(), isEmpty, reason: '$key: no letter is pronounced');
      expect(g.totalWrongs, 0, reason: 'a slide is not a choice');
      expect(g.roundDone, isFalse);
    }
    shots.clear();
    await slideAcross(cardOf(g, true));
    await step(g, 3);
    expect(letterShots(), <String>['LetterRA', 'LetterSA', 'MaIntro04_Ma_1'], reason: 'the word itself still sounds as read (one at a time)');
    g.cancelForExit();
  });

  test('D-VOCAB-02: selecting «سَمَرَ» or «مَرَسَ» never plays its pronunciation; the retry still works', () async {
    final TrailGame g = await atRound(3);
    final List<TrailCard> wrong = g.cards.where((TrailCard c) => !c.isWord).toList();
    expect(wrong.map((TrailCard c) => c.letters.map((PaintLetter l) => l.glyph).join()).toSet(), <String>{'سَمَرَ', 'مَرَسَ'});
    for (final TrailCard card in wrong) {
      await until(g, () => !g.locked && g.quiet);
      if (card.gone) {
        continue; // simplified away after the first miss
      }
      shots.clear();
      said.clear();
      final int blendsBefore = g.blends;
      g.tapAt(card.home);
      expect(g.locked, isTrue, reason: 'the wrong pick is registered');
      await step(g, 3);
      final String key = card.letters.map((PaintLetter l) => l.name).join();
      expect(letterShots(), isEmpty, reason: '$key: none of its letter sounds play');
      expect(g.blends, blendsBefore, reason: '$key: it is not blended');
      expect(g.beats, isNot(contains('blend:$key')));
      expect(said, contains(TrailVoice.notThis), reason: 'the existing "not this one" feedback stays');
    }
    expect(g.totalWrongs, greaterThanOrEqualTo(1));
    expect(g.roundDone, isFalse, reason: 'the child can still choose');
    await until(g, () => !g.locked && g.quiet);
    g.tapAt(cardOf(g, true).home);
    expect(g.roundDone, isTrue, reason: 'retry: the word wins');
    g.cancelForExit();
  });

  test('the cards: a wrong card wobbles, is NOT read aloud, then "not this one"; two misses leave fewer cards; the word wins', () async {
    final TrailGame g = await atRound(3);
    expect(g.cards.length, 3);
    shots.clear();
    said.clear();
    final TrailCard wrong = cardOf(g, false);
    g.tapAt(wrong.home);
    expect(g.totalWrongs, 1);
    expect(g.locked, isTrue);
    await step(g, 3);
    expect(letterShots(), isEmpty, reason: 'D-VOCAB-02: a wrong card never says its sounds');
    expect(shots.map(((double, String) s) => s.$2), contains('paint_wrong_wobble'), reason: 'the wobble feedback stays');
    expect(said, contains(TrailVoice.notThis));
    expect(g.stars, 3, reason: 'nothing is taken away');
    await until(g, () => !g.locked);
    g.tapAt(cardOf(g, false).home);
    await step(g, .1);
    expect(g.cards.where((TrailCard c) => c.gone).length, 1);
    expect(g.beats, contains('simplified'));
    await until(g, () => !g.locked && g.quiet);
    g.tapAt(cardOf(g, true).home);
    expect(g.roundDone, isTrue);
    // The word is read back first (three sounds, one after another).
    await step(g, 4.5);
    expect(said, contains(TrailVoice.found));
    g.cancelForExit();
  });

  test('a wrong card can be traced with the finger before choosing (it lights, stays silent, nothing is chosen)', () async {
    final TrailGame g = await atRound(3);
    shots.clear();
    final TrailCard c = cardOf(g, false);
    final Size s = g.layout.cardSize;
    g.dragStart(c.home + Offset(s.width / 2 - 4, 0));
    for (int i = 1; i <= 12; i++) {
      g.dragMove(c.home + Offset(s.width / 2 - 4 - (s.width - 8) * i / 12, 0));
    }
    g.dragEnd();
    expect(c.lit.every((double v) => v > 0), isTrue);
    expect(letterShots(), isEmpty, reason: 'D-VOCAB-02: a wrong card is not pronounced, even letter by letter');
    expect(g.roundDone, isFalse);
    expect(g.totalWrongs, 0);
    g.cancelForExit();
  });

  test('hints: after a quiet spell a hand slides along the word', () async {
    final TrailGame g = await atRound(2);
    said.clear();
    await step(g, TrailGame.hintAfter + .2);
    expect(g.hints, 1);
    expect(g.hintT, greaterThan(0));
    expect(said.first, TrailVoice.hint);
    expect(shots.map(((double, String) s) => s.$2), contains('paint_hint_twinkle'));
    g.cancelForExit();
  });

  test('listen again: the ask, then each sound slowly; one voice at a time', () async {
    final TrailGame g = await atRound(0);
    said.clear();
    g.tapAt(g.layout.replay);
    await step(g, 7);
    expect(said, <VoiceLine>[TrailVoice.listenEach, PaintSound.ra, PaintSound.sa, PaintSound.ma]);
    expect(maxInFlight, 1);
    g.cancelForExit();
  });

  test('independent reading before the meaning picture: the word alone, no sound, no hint, no canvas; the child taps on', () async {
    final TrailGame g = await atRound(3);
    g.tapAt(cardOf(g, true).home);
    await until(g, () => g.phase == TrailPhase.readAlone, max: 60);
    expect(g.beats, contains('readAlone'));
    expect(g.round, 3, reason: 'round 5 (the canvas) has not started');
    shots.clear();
    said.clear();
    final int hintsBefore = g.totalHints;
    // A long quiet wait: nothing is said, sounded or hinted, nothing painted.
    await step(g, TrailGame.hintAfter + 6);
    expect(said, isEmpty, reason: 'no audio model');
    expect(letterShots(), isEmpty, reason: 'no letter sounds');
    expect(g.totalHints, hintsBefore, reason: 'no hint');
    expect(g.guide.active, isFalse, reason: 'no guiding hand');
    expect(g.paintDone, 0, reason: 'no meaning picture yet');
    expect(g.lit.every((double v) => v == 0), isTrue, reason: 'no automatic highlight');
    expect(g.wordAlpha, greaterThan(.9), reason: 'the word is on screen');
    // The adult may hold it while scoring; the child cannot skip past then.
    g.observerHold = true;
    g.tapAt(g.continueButton);
    expect(g.phase, TrailPhase.readAlone);
    g.observerHold = false;
    g.tapAt(g.continueButton);
    expect(g.phase, TrailPhase.round);
    expect(g.round, 4, reason: 'now the canvas round (meaning picture) begins');
    g.cancelForExit();
  });

  test('the magic circle: Thaloub walks to it; reading the word in the circle paints the light-picture, a third per sound; then the finale', () async {
    final TrailGame g = await atRound(4);
    expect(g.beats, containsAll(<String>['climb', 'summit']));
    expect((g.thaloob.worldX - g.layout.circleStand.dx).abs(), lessThan(40), reason: 'at the circle\'s rim');
    expect((g.word.centre - g.layout.circle).distance, lessThan(g.layout.circleRy), reason: 'the word is written in the circle');
    expect(g.awake, <double>[1, 1, 1, 1], reason: 'four readings woke the four monuments');
    expect(g.circleAwake, 0);
    await slide(g, upTo: .4);
    expect(g.paintDone, lessThan(.7));
    await until(g, () => g.quiet && !g.locked && g.nextL == 0 || g.roundDone);
    await slide(g);
    expect(g.roundDone, isTrue);
    await until(g, () => g.phase == TrailPhase.done, max: 60);
    expect(g.paintDone, 1);
    expect(g.circleAwake, 1);
    expect(g.dawn, greaterThan(.9), reason: 'the valley is fully awake');
    g.cancelForExit();
  });

  test('layout: the painting covers the screen; monuments, circle, word, cards and Thaloub fit and stay apart (phone and iPad)', () async {
    for (final Vector2 sz in <Vector2>[Vector2(874, 402), Vector2(1024, 768), Vector2(1366, 1024), Vector2(932, 430), Vector2(1668, 1042)]) {
      final TrailGame g = TrailGame();
      await g.onLoad();
      g.onGameResize(sz);
      final TrailLayout L = g.layout;
      expect(L.ox, lessThanOrEqualTo(.01));
      expect(L.oy, lessThanOrEqualTo(.01));
      expect(L.ox + TrailLayout.imgW * L.s, greaterThanOrEqualTo(g.worldWidth - .01));
      expect(L.oy + TrailLayout.imgH * L.s, greaterThanOrEqualTo(g.worldHeight - .01));
      // Every rune monument and the whole circle stay on screen.
      for (final String m in <String>[...TrailLayout.monuments, 'circle']) {
        final Rect r = L.layer(m);
        expect(r.left, greaterThan(0), reason: '$m ($sz)');
        expect(r.right, lessThan(g.worldWidth), reason: '$m ($sz)');
        expect(r.bottom, lessThanOrEqualTo(g.worldHeight + 1), reason: '$m ($sz)');
      }
      // The word floats clear of every rune (they must be seen to wake).
      final Rect word = g.word.bounds.inflate(g.word.fs * .3).translate(0, 17);
      for (final String m in TrailLayout.monuments) {
        expect(word.overlaps(L.layer(m)), isFalse, reason: 'word over $m ($sz)');
      }
      expect(word.top, greaterThan(80), reason: 'below the stars ($sz)');
      expect(word.right, lessThan(L.thaloubX - 50));
      final List<Offset> cp = L.cards(3);
      for (int i = 0; i < 3; i++) {
        final Rect cr = Rect.fromCenter(center: cp[i], width: L.cardSize.width, height: L.cardSize.height);
        expect(cr.left, greaterThan(L.x0 + 10));
        expect(cr.right, lessThan(L.thaloubX - 50), reason: 'cards clear of Thaloub ($sz)');
        for (final String m in TrailLayout.monuments) {
          expect(cr.overlaps(L.layer(m)), isFalse, reason: 'card over $m ($sz)');
        }
        if (i > 0) {
          expect(cp[i - 1].dx - cp[i].dx, greaterThan(L.cardSize.width + 12));
        }
      }
      expect(L.thaloubX + 50, lessThan(g.worldWidth));
      expect(L.floor, inInclusiveRange(g.worldHeight * .5, g.worldHeight - 60), reason: 'his ground is on screen ($sz)');
      expect(L.circleStand.dx, lessThan(L.thaloubX));
      // The word written in the circle (round 5) is fully on screen.
      final Rect cw = g.word.bounds;
      final TrailGame g5 = g;
      expect(cw.bottom + 0, greaterThan(0));
      g5.round = 4;
      final Rect inCircle = g5.word.bounds;
      expect(inCircle.bottom, lessThanOrEqualTo(g.worldHeight - 40), reason: 'circle word well clear of the bottom edge ($sz)');
      expect(inCircle.top, greaterThan(L.canvas.bottom - 4), reason: 'circle word below the light-picture ($sz)');
      expect(inCircle.left, greaterThan(L.x0), reason: 'circle word inside the screen ($sz)');
      g5.round = -1;
      g.cancelForExit();
    }
  });

  test('audio: effects bundled with credits; 21 guide slots in their own folder, recorded iff delivered', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/audio/trail_sfx/'));
    for (final TrailSfx s in TrailSfx.values) {
      expect(File(s.path).existsSync(), isTrue, reason: s.path);
    }
    final String credits = File('assets/audio/trail_sfx/CREDITS.md').readAsStringSync();
    for (final TrailSfx s in TrailSfx.values.where((TrailSfx s) => s.file.startsWith('trail_sfx/'))) {
      expect(credits, contains('`${s.file.split('/').last}.m4a`'));
    }
    expect(TrailVoice.values.length, 21);
    expect(TrailVoice.values.map((TrailVoice v) => v.file).toSet().length, 21);
    // Line 8 is used under its delivered name (double dot), not renamed.
    expect(TrailVoice.faster.file, 'Trail08_Faster..m4a');
    for (final TrailVoice v in TrailVoice.values) {
      expect(v.path, startsWith('assets/GamePlay7/Trail'));
      expect(v.recorded, File(v.path).existsSync() && kTrailRecorded.contains(v.file));
    }
  });

  test('leaving stops everything (no sound after exit)', () async {
    final TrailGame g = await atRound(1);
    expect(maxInFlight, 1);
    g.cancelForExit();
    expect(g.sound.bank.closed, isTrue);
    final int n = shots.length;
    g.sound.play(TrailSfx.chord);
    expect(shots.length, n);
  });

  test('all 21 recordings: delivered, declared, measured lengths, lip-sync data', () async {
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/GamePlay7/'));
    expect(kTrailRecorded.length, 21);
    final ProcessResult which = await Process.run('which', <String>['ffprobe']);
    for (final TrailVoice v in TrailVoice.values) {
      expect(v.recorded, isTrue, reason: v.file);
      expect(File(v.path).lengthSync(), greaterThan(5000), reason: v.file);
      expect(kTrailMouth[v.file], isNotNull, reason: '${v.file} lip-sync');
      expect(kTrailMouth[v.file]!.any((double m) => m > .6), isTrue);
      // Trail17_Hint was delivered with speech from its very first
      // millisecond (no lead-in silence); every other line has one.
      if (v != TrailVoice.hint) {
        expect(TrailGame.mouthAt(v, 0), lessThan(.2), reason: 'silent lead-in');
      }
      expect(TrailGame.mouthAt(v, 99), 0);
      if (which.exitCode == 0) {
        final ProcessResult r = await Process.run('ffprobe', <String>['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', v.path]);
        final double real = double.parse((r.stdout as String).trim());
        expect(v.duration.inMilliseconds / 1000, greaterThanOrEqualTo(real), reason: '${v.file} never cut short');
        expect(v.duration.inMilliseconds / 1000, lessThan(real + .01), reason: '${v.file} measured length');
      }
    }
  });
}
