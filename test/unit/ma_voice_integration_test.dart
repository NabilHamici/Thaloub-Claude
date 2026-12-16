import 'dart:async';
import 'dart:io';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/ma_common/ma_voice.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';
import 'package:osratouna_fatha/engines/ma_intro/ma_intro_game.dart';

/// The 27 مَ voice slots: files on disk, the real voice channel, and both
/// games played end to end with every line at its moment, one at a time,
/// never cut short, the repeat-after-me pauses left quiet.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<VoiceLine> all = <VoiceLine>[...MaIntroVoice.values, ...MaFactoryVoice.values];

  group('files', () {
    test('28 slots on 27 files, every delivered recording is bundled', () {
      // 28 slots: the factory's "say مَ" (VOCAB-01) reuses the approved مَ
      // recording of the intro rather than a line that showed «مَوْزَة».
      expect(all.length, 28);
      expect(all.map((VoiceLine v) => v.path).toSet().length, 27);
      expect(MaFactoryVoice.sayMa.path, MaIntroVoice.ma1.path);
      expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/GamePlay4/'));
      final Set<String> onDisk = Directory('assets/GamePlay4')
          .listSync()
          .map((FileSystemEntity e) => e.uri.pathSegments.last)
          .where((String n) => n.endsWith('.m4a'))
          .toSet();
      // Every file in the folder has a slot, and is marked recorded.
      for (final String f in onDisk) {
        expect(all.any((VoiceLine v) => v.path.endsWith('/$f')), isTrue, reason: '$f has an event');
        expect(kMaRecorded, contains(f), reason: '$f is played (not a silent slot)');
      }
      // Every recorded slot's file exists.
      for (final VoiceLine v in all.where((VoiceLine v) => v.recorded)) {
        expect(File(v.path).existsSync(), isTrue, reason: v.path);
      }
      // The only silent slot is the one whose file was not delivered.
      final List<String> silent = all.where((VoiceLine v) => !v.recorded).map((VoiceLine v) => v.path).toList();
      expect(silent, <String>['assets/GamePlay4/MaFactory06_CatchCube_3.m4a']);
      expect(File(silent.single).existsSync(), isFalse, reason: 'if it arrives, add it to kMaRecorded');
    });

    test('each slot lasts at least as long as its recording (never cut short)', () async {
      final ProcessResult which = await Process.run('which', <String>['ffprobe']);
      if (which.exitCode != 0) {
        markTestSkipped('ffprobe not installed');
        return;
      }
      for (final VoiceLine v in all.where((VoiceLine v) => v.recorded)) {
        final ProcessResult r = await Process.run('ffprobe', <String>['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', v.path]);
        final double real = double.parse((r.stdout as String).trim());
        expect(v.duration.inMilliseconds / 1000, greaterThanOrEqualTo(real), reason: v.path);
        expect(v.duration.inMilliseconds / 1000, lessThan(real + .05), reason: '${v.path}: no dead air');
      }
    });
  });

  test('recorded lines go through the voice channel and open the jaw', () async {
    AudioManager.instance.resetSessionForTest();
    final List<String> played = <String>[];
    final Completer<void> done = Completer<void>();
    AudioManager.instance.debugVoicePlayHook = (String p) {
      played.add(p);
      return done.future;
    };
    final VoiceLineDirector<MaIntroVoice> d = VoiceLineDirector<MaIntroVoice>();
    d.say(MaIntroVoice.discover);
    d.say(MaIntroVoice.pressButton);
    await Future<void>.delayed(Duration.zero);
    expect(played, <String>['assets/GamePlay4/MaIntro01_Discover.m4a'], reason: 'second line waits');
    expect(d.speaking, isTrue);
    done.complete();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(played.last, 'assets/GamePlay4/MaIntro02_PressButton.m4a');
    d.stop();
    AudioManager.instance.resetSessionForTest();
  });

  group('full runs', () {
    late double clock;
    late List<(double, Completer<void>)> pending;
    late List<(VoiceLine, double)> starts;
    late int inFlight, maxInFlight;
    late List<String> sfx;

    setUp(() {
      clock = 0;
      pending = <(double, Completer<void>)>[];
      starts = <(VoiceLine, double)>[];
      inFlight = 0;
      maxInFlight = 0;
      sfx = <String>[];
      AudioManager.instance.resetSessionForTest();
      AudioManager.instance.debugRunnerPlayHook = (String p, String c) async {};
      SfxBank.debugHook = (String e, String p, double v) {
        if (e == 'shot') {
          sfx.add('${p.split('/').last}@${clock.toStringAsFixed(2)}');
        }
      };
      // Each line lasts exactly its slot on the game clock.
      VoiceLineDirector.debugPlay = (VoiceLine v) {
        inFlight++;
        maxInFlight = inFlight > maxInFlight ? inFlight : maxInFlight;
        starts.add((v, clock));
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

    void tickVoices() {
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
    }

    /// Sound effects that start inside [from, to).
    List<String> sfxBetween(double from, double to) => sfx.where((String s) {
          final double at = double.parse(s.split('@').last);
          return at >= from && at < to;
        }).toList();

    test('intro: all 9 lines once, in story order, one at a time; the pause stays quiet', () async {
      final MaIntroGame g = MaIntroGame();
      await g.onLoad();
      g.onGameResize(Vector2(874, 402));
      g.start();
      double pauseFrom = -1, pauseTo = -1;
      int jawFrames = 0, lineFrames = 0;
      while (clock < 120 && g.phase != MaIntroPhase.done) {
        g.update(1 / 60);
        clock += 1 / 60;
        if (g.phase == MaIntroPhase.sayIt && g.pauseT >= 0 && pauseFrom < 0) {
          pauseFrom = clock;
        }
        if (pauseFrom >= 0 && pauseTo < 0 && g.phase != MaIntroPhase.sayIt) {
          pauseTo = clock;
        }
        if (g.voice.busy) {
          lineFrames++;
          if (g.thaloob.actor.speaking) {
            jawFrames++;
          }
        }
        tickVoices();
        await Future<void>.delayed(Duration.zero);
      }
      expect(g.phase, MaIntroPhase.done);
      // Letters only: the «مَوْزَة» line is no longer said; the other 8 are,
      // in order, once each.
      expect(starts.map(((VoiceLine, double) s) => s.$1).toList(), MaIntroVoice.values.where((MaIntroVoice v) => v != MaIntroVoice.mawza).toList(), reason: '8 lines, in order, once each');
      expect(maxInFlight, 1);
      expect(jawFrames, greaterThanOrEqualTo(lineFrames - MaIntroVoice.values.length), reason: 'mouth moves through every recorded line (±1 edge frame per line)');
      expect(pauseTo - pauseFrom, greaterThanOrEqualTo(MaIntroGame.sayPause - .02));
      expect(starts.where(((VoiceLine, double) s) => s.$2 > pauseFrom && s.$2 < pauseTo - 1.5 / 60), isEmpty, reason: 'no voice in the pause');
      expect(sfxBetween(pauseFrom, pauseTo - 1.5 / 60), isEmpty, reason: 'no effect in the pause');
      // Story moments: each stamp says its «مَ»; the banana says مَوْزَة.
      double at(MaIntroVoice v) => starts.firstWhere(((VoiceLine, double) s) => s.$1 == v).$2;
      expect(at(MaIntroVoice.ma1) < at(MaIntroVoice.ma2) && at(MaIntroVoice.ma2) < at(MaIntroVoice.ma3), isTrue);
      g.cancelForExit();
    });

    test('factory: every letters-only slot at its event, one at a time, cooldowns kept, the pause stays quiet', () async {
      final MaFactoryGame g = MaFactoryGame()..autoPush = true;
      await g.onLoad();
      g.onGameResize(Vector2(874, 402));
      g.start();
      double pauseFrom = -1, pauseTo = -1;
      while (clock < 300 && g.phase != MaFactoryPhase.done) {
        g.update(1 / 60);
        clock += 1 / 60;
        if (g.phase == MaFactoryPhase.sayIt && g.pauseT >= 0 && pauseFrom < 0) {
          pauseFrom = clock;
        }
        if (pauseFrom >= 0 && pauseTo < 0 && g.phase != MaFactoryPhase.sayIt) {
          pauseTo = clock;
        }
        tickVoices();
        await Future<void>.delayed(Duration.zero);
      }
      expect(g.phase, MaFactoryPhase.done);
      final List<MaFactoryVoice> said = starts.map(((VoiceLine, double) s) => s.$1 as MaFactoryVoice).toList();
      // Every event line plays. The two wrong-answer lines play only when a
      // wrong catch finds Thaloub silent and ≥ 6 s since the last one (their
      // rule is covered on its own in ma_factory_game_test), so a run may
      // legitimately skip one.
      const Set<MaFactoryVoice> wrong = <MaFactoryVoice>{MaFactoryVoice.wrongCube, MaFactoryVoice.wrongFruit};
      // VOCAB-01: the fruit hall and its lines are gone; the old say-it line
      // (shown with «مَوْزَة») is replaced by the letter itself.
      const Set<MaFactoryVoice> removed = <MaFactoryVoice>{
        MaFactoryVoice.stage1Done, MaFactoryVoice.toNextRoom, MaFactoryVoice.findBananas, MaFactoryVoice.catchBanana1, //
        MaFactoryVoice.catchBanana2, MaFactoryVoice.catchBanana3, MaFactoryVoice.wrongFruit, MaFactoryVoice.hintBanana, MaFactoryVoice.sayIt,
      };
      expect(said.toSet().intersection(removed), isEmpty, reason: 'no fruit-hall or word line');
      expect(said.toSet(), containsAll(MaFactoryVoice.values.where((MaFactoryVoice v) => !wrong.contains(v) && !removed.contains(v))), reason: 'every event slot played');
      expect(g.wrongCatches, greaterThanOrEqualTo(1), reason: 'a wrong cube was caught');
      expect(said.where(wrong.contains).length, lessThanOrEqualTo(g.wrongCatches));
      for (final MaFactoryVoice v in MaFactoryVoice.values.where((MaFactoryVoice v) => v.once && !removed.contains(v))) {
        expect(said.where((MaFactoryVoice x) => x == v).length, 1, reason: '$v once');
      }
      expect(maxInFlight, 1, reason: 'never two voices at once');
      // Cooldowns: wrong-answer lines ≥ 6 s apart; hints ≥ 8 s apart.
      List<double> times(MaFactoryVoice v) => starts.where(((VoiceLine, double) s) => s.$1 == v).map(((VoiceLine, double) s) => s.$2).toList();
      for (final MaFactoryVoice v in <MaFactoryVoice>[MaFactoryVoice.wrongCube, MaFactoryVoice.wrongFruit]) {
        final List<double> ts = times(v);
        for (int i = 1; i < ts.length; i++) {
          expect(ts[i] - ts[i - 1], greaterThanOrEqualTo(6), reason: '$v cooldown');
        }
      }
      for (final MaFactoryVoice v in <MaFactoryVoice>[MaFactoryVoice.hintCube, MaFactoryVoice.hintBanana]) {
        final List<double> ts = times(v);
        for (int i = 1; i < ts.length; i++) {
          expect(ts[i] - ts[i - 1], greaterThanOrEqualTo(MaFactoryGame.hintAfter), reason: '$v cooldown');
        }
      }
      // Event order of the once-lines.
      expect(said.where((MaFactoryVoice v) => v.once).toList(), <MaFactoryVoice>[
        MaFactoryVoice.welcome, MaFactoryVoice.findCubes, MaFactoryVoice.howToPush, //
        MaFactoryVoice.catchCube1, MaFactoryVoice.catchCube2, MaFactoryVoice.catchCube3,
        MaFactoryVoice.sayMa, MaFactoryVoice.goodbye,
      ]);
      expect(pauseTo - pauseFrom, greaterThanOrEqualTo(MaFactoryGame.sayPause - .02));
      expect(starts.where(((VoiceLine, double) s) => s.$2 > pauseFrom && s.$2 < pauseTo - 1.5 / 60).map(((VoiceLine, double) s) => '${s.$1}@${s.$2.toStringAsFixed(2)} pause $pauseFrom-$pauseTo'), isEmpty, reason: 'no voice in the pause');
      expect(sfxBetween(pauseFrom, pauseTo - 1.5 / 60), isEmpty, reason: 'no effect in the pause');
      g.cancelForExit();
    });
  });
}
