import 'dart:async';
import 'dart:io';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/paint/paint_art.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';
import 'package:osratouna_fatha/engines/paint/paint_sfx.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice_mouth.dart';

/// Step 7 rules: sound discrimination, gentle wrong answers, simplifying,
/// hints, listen-again, no lost progress, audio files and cleanup.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late double clock;
  late List<(double, Completer<void>)> pending;
  late List<VoiceLine> said;
  late List<String> sfx;
  late int inFlight, maxInFlight;

  setUp(() {
    clock = 0;
    pending = <(double, Completer<void>)>[];
    said = <VoiceLine>[];
    sfx = <String>[];
    inFlight = 0;
    maxInFlight = 0;
    AudioManager.instance.resetSessionForTest();
    SfxBank.debugHook = (String e, String p, double v) {
      if (e == 'shot') {
        sfx.add(p.split('/').last.split('.').first);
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

  Future<void> until(PaintGame g, bool Function() f, {double max = 120}) async {
    double e = 0;
    while (!f() && e < max) {
      await step(g);
      e += 1 / 60;
    }
    expect(f(), isTrue, reason: 'timed out; beats ${g.beats}');
  }

  /// A game waiting for the child in round [r] (earlier rounds answered).
  Future<PaintGame> atRound(int r, {Vector2? size}) async {
    final PaintGame g = PaintGame();
    await g.onLoad();
    g.onGameResize(size ?? Vector2(874, 402));
    g.start();
    for (int i = 0; i <= r; i++) {
      await until(g, () => g.phase == PaintPhase.round && g.round == i && g.canTap && g.voice.idle);
      if (i < r) {
        g.tapAt(g.bubbles.firstWhere((PaintBubble b) => b.letter == g.target).home);
      }
    }
    return g;
  }

  PaintBubble bubbleOf(PaintGame g, PaintLetter l) => g.bubbles.firstWhere((PaintBubble b) => b.letter == l);

  test('six rounds, three stages: 2 then 3 coloured, then 3 in one colour; each sound twice, never twice running', () {
    expect(PaintGame.kRounds.length, 6);
    expect(<int>[for (int r = 0; r < 6; r++) PaintGame.stageOf(r)], <int>[0, 0, 1, 1, 2, 2]);
    expect(<int>[for (final (PaintLetter, List<PaintLetter>) r in PaintGame.kRounds) r.$2.length], <int>[2, 2, 3, 3, 3, 3]);
    for (final PaintLetter l in PaintLetter.values) {
      expect(PaintGame.kRounds.where(((PaintLetter, List<PaintLetter>) r) => r.$1 == l).length, 2);
    }
    for (int i = 1; i < 6; i++) {
      expect(PaintGame.kRounds[i].$1, isNot(PaintGame.kRounds[i - 1].$1));
      expect(PaintGame.kRounds[i].$2, contains(PaintGame.kRounds[i].$1));
    }
    // Each round paints the region of its letter.
    for (int i = 0; i < 6; i++) {
      expect(PaintRegion.values[i].letter, PaintGame.kRounds[i].$1);
    }
  });

  test('the prompt is the sound: a guide line then the real letter recording', () async {
    final PaintGame g = await atRound(0);
    final int i = said.lastIndexWhere((VoiceLine v) => v == PaintVoice.find1);
    expect(g.flips, 0);
    expect(i, greaterThanOrEqualTo(0));
    expect(said[i + 1], PaintSound.sa);
    expect(PaintSound.sa.recorded, isTrue);
    expect(g.neutral, isFalse);
    g.cancelForExit();
  });

  test('stage 3 bubbles are all one colour (the game can not be solved by colour)', () async {
    final PaintGame g = await atRound(4);
    expect(g.neutral, isTrue);
    expect(g.bubbles.length, 3);
    final PaintGame g2 = await atRound(2);
    expect(g2.neutral, isFalse);
    g.cancelForExit();
    g2.cancelForExit();
  });

  test('right answer: flies to the brush, sound again + praise, the region paints, a star fills', () async {
    final PaintGame g = await atRound(0);
    said.clear();
    g.tapAt(bubbleOf(g, PaintLetter.sa).home);
    await until(g, () => g.stars == 1);
    expect(g.painted[PaintRegion.hills], 1);
    expect(said.take(2).toList(), <VoiceLine>[PaintSound.sa, PaintVoice.good1]);
    expect(sfx, containsAll(<String>['paint_select_pop', 'paint_correct', 'paint_splat', 'paint_brush']));
    expect(g.flips, 1, reason: 'a backflip celebrates the right answer');
    await until(g, () => g.thaloob.actor.spin.abs() > 90);
    await until(g, () => g.thaloob.actor.spin == 0 && !g.thaloob.actor.airborne);
    await until(g, () => g.round == 1);
    g.cancelForExit();
  });

  test('wrong answer: it says its own sound, Thaloub asks again; nothing is taken away', () async {
    final PaintGame g = await atRound(1);
    final int starsBefore = g.stars;
    final Map<PaintRegion, double> paintedBefore = Map<PaintRegion, double>.of(g.painted);
    said.clear();
    g.tapAt(bubbleOf(g, PaintLetter.ma).home);
    expect(g.wrongs, 1);
    expect(g.locked, isTrue, reason: 'a short pause to hear the difference');
    await step(g, 6);
    expect(said, <VoiceLine>[PaintSound.ma, PaintVoice.wrong, PaintSound.ra]);
    expect(sfx, contains('paint_wrong_wobble'));
    expect(g.stars, starsBefore);
    expect(g.painted, paintedBefore);
    expect(bubbleOf(g, PaintLetter.ma).state, 'idle', reason: 'it floats back, still there');
    // Then the right one still works.
    g.tapAt(bubbleOf(g, PaintLetter.ra).home);
    await until(g, () => g.stars == starsBefore + 1);
    g.cancelForExit();
  });

  test('two wrong tries: only the right bubble stays (glowing); the others can not be chosen', () async {
    final PaintGame g = await atRound(2);
    final List<PaintBubble> wrong = g.bubbles.where((PaintBubble b) => b.letter != g.target).toList();
    g.tapAt(wrong[0].home);
    await step(g, 1);
    g.tapAt(wrong[1].home);
    await step(g, 1);
    expect(g.wrongs, 2);
    for (final PaintBubble b in wrong) {
      expect(b.state, 'gone');
    }
    await step(g, 6);
    expect(said, contains(PaintVoice.onlyOne));
    g.tapAt(wrong[0].home);
    expect(g.wrongs, 2, reason: 'a faded bubble ignores taps');
    g.tapAt(bubbleOf(g, PaintLetter.ma).home);
    await until(g, () => g.stars == 3);
    g.cancelForExit();
  });

  test('listen again: replays the asked sound, any number of times', () async {
    final PaintGame g = await atRound(3);
    said.clear();
    for (int i = 0; i < 3; i++) {
      g.tapAt(g.layout.replay);
      await step(g, 1.3);
    }
    expect(said, <VoiceLine>[PaintSound.sa, PaintSound.sa, PaintSound.sa]);
    expect(g.replays, 3);
    expect(maxInFlight, 1);
    g.cancelForExit();
  });

  test('hints: after a quiet spell Thaloub points and repeats the sound; the second time a hand shows', () async {
    final PaintGame g = await atRound(1);
    said.clear();
    await step(g, PaintGame.hintAfter + .2);
    expect(g.hints, 1);
    await step(g, 2.5);
    expect(said.take(2).toList(), <VoiceLine>[PaintVoice.hint, PaintSound.ra]);
    expect(sfx, contains('paint_hint_twinkle'));
    await until(g, () => g.hints == 2, max: 20);
    expect(g.hintT, greaterThan(0));
    g.cancelForExit();
  });

  test('taps before the bubbles settle, or outside a round, do nothing', () async {
    final PaintGame g = PaintGame();
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    await until(g, () => g.phase == PaintPhase.round);
    expect(g.canTap, isFalse);
    g.tapAt(g.bubbles.first.home);
    expect(g.wrongs + g.stars, 0);
    g.cancelForExit();
  });

  test('the answer never sits where the last answer sat', () async {
    final PaintGame g = await atRound(5);
    expect(g.targetSlots.length, 6);
    for (int i = 1; i < 6; i++) {
      expect(g.targetSlots[i], isNot(g.targetSlots[i - 1]), reason: '${g.targetSlots}');
    }
    g.cancelForExit();
  });

  test('layout: bubbles and buttons stay on screen and apart (phone and iPad)', () async {
    for (final Vector2 s in <Vector2>[Vector2(874, 402), Vector2(1024, 768), Vector2(1366, 1024)]) {
      final PaintGame g = PaintGame();
      await g.onLoad();
      g.onGameResize(s);
      final PaintLayout L = g.layout;
      for (final int n in <int>[2, 3]) {
        final List<Offset> sl = L.slots(n);
        for (int i = 0; i < n; i++) {
          expect(sl[i].dx + PaintLayout.bubbleR, lessThan(g.worldWidth), reason: '$s');
          expect(sl[i].dx - PaintLayout.bubbleR, greaterThan(L.canvas.right), reason: 'bubbles clear of the canvas ($s)');
          for (int j = i + 1; j < n; j++) {
            expect((sl[i] - sl[j]).distance, greaterThan(PaintLayout.bubbleR * 2.3), reason: 'clear separation ($s)');
          }
          expect((sl[i] - L.replay).distance, greaterThan(PaintLayout.bubbleR + PaintLayout.replayR + 20));
        }
      }
      expect(L.thaloubX + 60, lessThan(L.canvas.left));
      g.cancelForExit();
    }
  });

  test('audio files: guide slots, reused letter sounds and effects are all bundled / declared', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    for (final PaintSound s in PaintSound.values) {
      expect(File(s.path).existsSync(), isTrue, reason: s.path);
    }
    for (final PaintSfx s in PaintSfx.values) {
      expect(File(s.path).existsSync(), isTrue, reason: s.path);
    }
    expect(pubspec, contains('- assets/audio/paint_sfx/'));
    final String credits = File('assets/audio/paint_sfx/CREDITS.md').readAsStringSync();
    for (final PaintSfx s in PaintSfx.values.where((PaintSfx s) => s.file.startsWith('paint_sfx/'))) {
      final String row = credits.split('\n').firstWhere((String l) => l.contains('`${s.file.split('/').last}.m4a`'), orElse: () => '');
      expect(row, contains('CC0 1.0'), reason: s.file);
    }
    // 22 guide slots, unique names, each recorded iff its file is delivered.
    expect(PaintVoice.values.length, 22);
    expect(PaintVoice.values.map((PaintVoice v) => v.file).toSet().length, 22);
    for (final PaintVoice v in PaintVoice.values) {
      expect(v.path, startsWith('assets/GamePlay5/Paint'));
      expect(v.recorded, File(v.path).existsSync() && kPaintRecorded.contains(v.file));
    }
  });

  test('missing guide recording (any future line): a silent slot, no crash', () async {
    VoiceLineDirector.debugPlay = null;
    final VoiceLineDirector<VoiceLine> d = VoiceLineDirector<VoiceLine>();
    const _Missing m = _Missing();
    d.say(m);
    expect(d.speaking, isFalse, reason: 'no mouth movement for a silent slot');
    await Future<void>.delayed(m.duration + const Duration(milliseconds: 100));
    expect(d.spoke(m), isTrue);
  });

  test('all 22 recordings: delivered, declared, measured lengths, lip-sync data', () async {
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/GamePlay5/'));
    expect(kPaintRecorded.length, 22);
    final ProcessResult which = await Process.run('which', <String>['ffprobe']);
    for (final PaintVoice v in PaintVoice.values) {
      expect(v.recorded, isTrue, reason: v.file);
      expect(File(v.path).lengthSync(), greaterThan(5000), reason: v.file);
      expect(kPaintMouth[v.file], isNotNull, reason: '${v.file} lip-sync');
      // The mouth opens somewhere in the line and is shut at its start.
      expect(kPaintMouth[v.file]!.any((double m) => m > .6), isTrue);
      expect(PaintGame.mouthAt(v, 0), lessThan(.2), reason: 'silent lead-in');
      expect(PaintGame.mouthAt(v, 99), 0);
      if (which.exitCode == 0) {
        final ProcessResult r = await Process.run('ffprobe', <String>['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', v.path]);
        final double real = double.parse((r.stdout as String).trim());
        expect(v.duration.inMilliseconds / 1000, greaterThanOrEqualTo(real), reason: '${v.file} never cut short');
        expect(v.duration.inMilliseconds / 1000, lessThan(real + .01), reason: '${v.file} measured length');
      }
    }
    // Line 9 is used under its delivered name (double dot), not renamed.
    expect(PaintVoice.find2.file, 'Paint09_Find_2..m4a');
  });

  test('one voice at a time; leaving stops everything (no sound after exit)', () async {
    final PaintGame g = await atRound(2);
    expect(maxInFlight, 1);
    g.cancelForExit();
    expect(g.sound.bank.closed, isTrue);
    final int n = sfx.length;
    g.sound.play(PaintSfx.correct);
    expect(sfx.length, n);
  });
}

/// A guide line whose file does not exist (models any missing recording).
class _Missing implements VoiceLine {
  const _Missing();
  @override
  String get path => 'assets/GamePlay5/PaintXX_Missing.m4a';
  @override
  Duration get duration => const Duration(milliseconds: 900);
  @override
  bool get once => true;
  @override
  bool get recorded => false;
}
