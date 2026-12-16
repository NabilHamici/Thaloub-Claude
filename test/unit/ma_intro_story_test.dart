import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/ma_common/ma_voice.dart';
import 'package:osratouna_fatha/engines/ma_intro/ma_intro_game.dart';

/// Plays the whole مَ intro (voice slots last their planned length in game
/// time), checks the story order, and with MA_FRAMES set paints the beats.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => VoiceLineDirector.debugPlay = null);

  for (final (String name, Vector2 size) in <(String, Vector2)>[
    ('iphone', Vector2(874, 402)),
    ('ipad', Vector2(1024, 768)),
  ]) {
    test('مَ intro plays start to finish ($name)', () async {
      final FontLoader loader = FontLoader('Cairo')..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
      await loader.load();
      double clock = 0;
      final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
      VoiceLineDirector.debugPlay = (VoiceLine v) {
        final Completer<void> c = Completer<void>();
        pending.add((clock + v.duration.inMilliseconds / 1000, c));
        return c.future;
      };
      bool done = false;
      final MaIntroGame g = MaIntroGame(onComplete: () => done = true);
      await g.onLoad();
      g.onGameResize(size);
      g.start();
      final String out = name == 'iphone' ? (Platform.environment['MA_FRAMES'] ?? '') : '';
      final Set<String> taken = <String>{};
      final List<String> shots = <String>[];
      Future<void> shoot(String n) async {
        shots.add('$n@${clock.toStringAsFixed(1)}');
        if (out.isEmpty) {
          return;
        }
        final ui.PictureRecorder rec = ui.PictureRecorder();
        g.paintStage(Canvas(rec));
        final ui.Image img = await rec.endRecording().toImage(g.worldWidth.round(), g.worldHeight.round());
        final ByteData? b = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/$n.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(b!.buffer.asUint8List());
      }

      Future<void> once(String n, bool c) async {
        if (c && taken.add(n)) {
          await shoot(n);
        }
      }

      while (clock < 90 && g.phase != MaIntroPhase.done) {
        g.update(1 / 60);
        clock += 1 / 60;
        for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
          if (clock >= p.$1) {
            pending.remove(p);
            p.$2.complete();
          }
        }
        await Future<void>.delayed(Duration.zero);
        final double pt = g.phaseT;
        await once('01_tiptoe', g.phase == MaIntroPhase.enter && clock > 2.5);
        await once('02_shh_sleeping', g.phase == MaIntroPhase.discover && pt > 1.4);
        await once('03_knock', g.phase == MaIntroPhase.knock && g.knocks >= 2);
        await once('04_wakes_startled', g.beats.contains('awake') && g.phase == MaIntroPhase.knock && pt > 2.6);
        await once('05_press_button', g.phase == MaIntroPhase.press && g.crate > .3);
        await once('06_letter_rises', g.phase == MaIntroPhase.press && g.letterUp > .9);
        await once('07_fatha_flies', g.phase == MaIntroPhase.fatha && g.fathaT > .55 && g.fathaIn < 1);
        await once('08_this_is_ma', g.beats.contains('fathaLands') && g.phase == MaIntroPhase.fatha && pt > 1.5);
        await once('09_stamp_1', g.beats.contains('stamp0') && g.machine.press > .6);
        await once('10_stamp_3', g.beats.contains('stamp2') && g.phase == MaIntroPhase.stamp);
        await once('13_say_it', g.phase == MaIntroPhase.sayIt && g.pauseT > 1);
        await once('14_gate_opens', g.phase == MaIntroPhase.finale && pt > 1.4);
        await once('15_to_factory', g.phase == MaIntroPhase.finale && g.fade > .2);
      }
      // ignore: avoid_print
      print('$name beats: ${g.beats.join(' ')} | voice: ${g.voice.log.join(',')} | shots: ${shots.join(' ')}');
      expect(g.phase, MaIntroPhase.done);
      // Letters only: no banana, no «مَوْزَة».
      expect(g.voice.log, MaIntroVoice.values.where((MaIntroVoice v) => v != MaIntroVoice.mawza).toList());
      expect(g.bananaT, lessThan(0));
      expect(g.beats, containsAllInOrder(<String>['discover', 'knock', 'awake', 'press', 'letterRises', 'fatha', 'fathaLands', 'stamp', 'stamp0', 'stamp1', 'stamp2', 'sayIt', 'finale', 'done']));
      expect(g.beats, isNot(contains('bananaCaught')));
      expect(taken.length, 13, reason: shots.join('\n'));
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(done, isTrue);
    });
  }
}
