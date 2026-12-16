import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';

/// Plays step 7 start to finish (intro + six rounds + finale) with the
/// autopilot, every voice slot lasting its planned length in game time.
/// With `PAINT_FRAMES=dir` it also paints the key beats.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AudioManager.instance.resetSessionForTest();
    SfxBank.debugHook = (String e, String p, double v) {};
  });
  tearDown(() {
    VoiceLineDirector.debugPlay = null;
    SfxBank.debugHook = null;
    AudioManager.instance.resetSessionForTest();
  });

  for (final (String name, Vector2 size) in <(String, Vector2)>[
    ('iphone', Vector2(874, 402)),
    ('ipad', Vector2(1024, 768)),
  ]) {
    test('magic painting plays start to finish ($name)', timeout: const Timeout(Duration(minutes: 3)), () async {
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
      final PaintGame g = PaintGame(onComplete: () => done = true)..autoPlay = true;
      await g.onLoad();
      g.onGameResize(size);
      g.start();
      final String out = name == 'iphone' ? (Platform.environment['PAINT_FRAMES'] ?? '') : '';
      final Set<String> taken = <String>{};
      Future<void> once(String n, bool c) async {
        if (!c || !taken.add(n) || out.isEmpty) {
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

      while (clock < 300 && g.phase != PaintPhase.done) {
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
        await once('01_haul', g.phase == PaintPhase.drag && clock > 2.2);
        await once('02_stall_heave', g.boardStuck && g.beats.contains('strain'));
        await once('03_slip', g.beats.contains('slip') && g.thaloob.actor.airborne == false && g.phase == PaintPhase.drag && g.beats.last == 'slip');
        await once('04_exhausted', g.phase == PaintPhase.tired && pt > .8);
        await once('05_wipe_brow', g.phase == PaintPhase.tired && pt > 2.1);
        await once('06_explain', g.phase == PaintPhase.explain && pt > 1.5);
        await once('07_meet_sounds', g.phase == PaintPhase.meet && g.bubbles.any((PaintBubble b) => b.glow > .9));
        await once('08_demo_think', g.phase == PaintPhase.demo && pt > 5);
        await once('09_demo_tap', g.phase == PaintPhase.magic && g.comet.length > 8);
        await once('10_board_magic', g.burst > .6);
        await once('11_your_turn', g.phase == PaintPhase.yourTurn && pt > 1.5);
        await once('12_round1_two', g.phase == PaintPhase.round && g.round == 0 && g.canTap && pt > 2);
        await once('13_backflip_air', g.thaloob.actor.spin.abs() > 150);
        await once('14_flip_landing', g.flips >= 1 && g.thaloob.actor.spin == 0 && !g.thaloob.actor.airborne && g.thaloob.actor.name == 'paintFlip' && taken.contains('13_backflip_air'));
        await once('15_round2_wrong', g.round == 1 && g.wrongs == 1 && g.locked);
        await once('16_stage2_three', g.phase == PaintPhase.round && g.round == 2 && g.canTap && pt > 2);
        await once('17_stage3_neutral', g.phase == PaintPhase.round && g.round == 4 && g.canTap && pt > 2);
        await once('18_simplified', g.round == 4 && g.wrongs >= 2 && !g.locked);
        await once('19_alive', g.phase == PaintPhase.alive && g.alive > .9);
        await once('20_letters_sing', g.phase == PaintPhase.alive && g.finaleLetters > 0 && pt > 3);
        await once('21_goodbye', g.phase == PaintPhase.bye && pt > 1.2);
      }
      expect(g.phase, PaintPhase.done, reason: 'beats: ${g.beats}');
      expect(g.stars, 6);
      expect(g.flips, 6, reason: 'a backflip for every right answer');
      expect(g.painted.length, 6);
      expect(g.painted.values.every((double v) => v >= 1), isTrue);
      // Story order.
      final List<String> want = <String>['drag', 'strain', 'slip', 'tired', 'explain', 'meet', 'soundsHeard', 'demo', 'demoTap', 'magic', 'boardMagic', 'yourTurn', 'round0:sa', 'flip', 'round1:ra', 'flip', 'stage', 'round2:ma', 'round3:sa', 'stage', 'round4:ra', 'round5:ma', 'flip', 'finale', 'alive', 'bye', 'done'];
      int at = -1;
      for (final String b in want) {
        final int i = g.beats.indexOf(b, at + 1);
        expect(i, greaterThan(at), reason: '$b after ${at >= 0 ? g.beats[at] : 'start'}: ${g.beats}');
        at = i;
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(done, isTrue);
      g.cancelForExit();
    });
  }
}
