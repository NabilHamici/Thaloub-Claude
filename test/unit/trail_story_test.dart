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
import 'package:osratouna_fatha/engines/trail/trail_game.dart';

/// Plays step 9 start to finish (intro + five rounds + finale) with the
/// autopilot, every voice slot lasting its planned length in game time.
/// With `TRAIL_FRAMES=dir` it also paints the key beats (phone and iPad).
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
    test('sound trail plays start to finish ($name)', timeout: const Timeout(Duration(minutes: 3)), () async {
      final FontLoader loader = FontLoader('Cairo')..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
      await loader.load();
      double clock = 0;
      final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
      final List<String> said = <String>[];
      VoiceLineDirector.debugPlay = (VoiceLine v) {
        said.add(v.path.split('/').last);
        final Completer<void> c = Completer<void>();
        pending.add((clock + v.duration.inMilliseconds / 1000, c));
        return c.future;
      };
      bool done = false;
      final TrailGame g = TrailGame(onComplete: () => done = true)..autoPlay = true;
      await g.onLoad();
      await g.backdropLoaded;
      expect(g.valley.ready, isTrue, reason: 'the painted valley loads');
      g.onGameResize(size);
      g.start();
      final String root = Platform.environment['TRAIL_FRAMES'] ?? '';
      final String out = root.isEmpty ? '' : '$root/$name';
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

      final List<double> roundStart = <double>[];
      while (clock < 300 && g.phase != TrailPhase.done) {
        g.update(1 / 60);
        clock += 1 / 60;
        for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
          if (clock >= p.$1) {
            pending.remove(p);
            p.$2.complete();
          }
        }
        await Future<void>.delayed(Duration.zero);
        if (g.phase == TrailPhase.round && roundStart.length == g.round) {
          roundStart.add(clock);
        }
        final double pt = g.phaseT;
        final List<String> bt = g.beats;
        await once('01_walk_in_asleep', g.phase == TrailPhase.arrive && clock > 1.5);
        await once('02_notices_sleeping_valley', bt.contains('notice') && g.phase == TrailPhase.arrive && pt > 4);
        await once('03_explain_word', g.phase == TrailPhase.explain && pt > 2);
        await once('04_demo_reading', g.phase == TrailPhase.demo && g.nextL == 2);
        await once('05_your_turn', g.phase == TrailPhase.yourTurn && pt > 1);
        await once('06_round1_guides', g.phase == TrailPhase.round && g.round == 0 && g.canTap && pt > 2);
        await once('h1_hand_listen_each', g.guide.active && g.guide.tag == 'listenEach' && g.guideLit[1] > 0 && g.guideLit[2] == 0);
        await once('h2_hand_faster', g.guide.active && g.guide.tag == 'faster' && g.guideLit[0] > 0);
        await once('h3_hand_from_right', g.guide.active && g.guide.tag == 'fromRight' && g.guideLit[0] > 0);
        await once('h4_hand_card', g.guide.tag == 'findWord' && g.guide.progress > .4);
        await once('07_round1_tapped', g.round == 0 && g.nextL == 2);
        await once('08_sparks_fly', g.round == 0 && g.flows.isNotEmpty && g.t - g.flows.first.$3 > .4);
        await once('08b_monument1_awakening', g.round == 0 && g.awake[0] > .4 && g.awake[0] < .8);
        await once('09_round2_slide', g.round == 1 && g.dragging && g.nextL >= 2 && g.slowTries == 1);
        await once('10_monument2_awake', g.round == 1 && g.awake[1] >= 1);
        await once('11_round3_hint', g.round == 2 && g.hintT > 2);
        await once('12_round3_wrong_way', g.round == 2 && bt.contains('wrongWay') && pt > 0 && g.voice.now != null);
        await once('13_monument3_awake', g.round == 2 && g.awake[2] >= 1);
        await once('14_round4_cards', g.round == 3 && g.canTap && g.cards.isNotEmpty && pt > 3);
        await once('15_round4_wrong_card', g.round == 3 && g.totalWrongs == 1 && g.locked);
        await once('16_monument4_awake', g.round == 3 && g.awake[3] >= 1);
        await once('17_walk_to_circle', g.phase == TrailPhase.climb && g.thaloob.actor.loco.on);
        await once('18_word_in_circle', g.phase == TrailPhase.round && g.round == 4 && g.canTap && pt > 2);
        await once('19_canvas_painting', g.round == 4 && g.paintDone > .3 && g.paintDone < .9);
        await once('20_circle_awake_painted', g.phase == TrailPhase.painted && g.paintDone >= 1 && pt > 2);
        await once('21_finale_air', g.thaloob.actor.name == 'joinFinale' && g.thaloob.actor.spin.abs() > 300);
        await once('22_tada_fireworks', bt.contains('tada') && g.phase == TrailPhase.celebrate && pt > 3.6);
        await once('23_bye', g.phase == TrailPhase.bye && pt > .6);
      }
      expect(g.phase, TrailPhase.done, reason: 'beats: ${g.beats}');
      expect(g.stars, 5);
      expect(g.readings, 5);
      expect(g.reveals.length, 5, reason: 'every reading wakes part of the valley');
      expect(g.awake, <double>[1, 1, 1, 1]);
      expect(g.circleAwake, 1);
      expect(g.paintDone, 1);
      expect(g.replays, 1);
      expect(g.totalHints, greaterThanOrEqualTo(1));
      expect(g.totalWrongs, 1, reason: 'one wrong card (the wrong way and the slow reading are not mistakes)');
      final List<String> want = <String>[
        'arrive', 'notice', 'explain', 'demo', 'hit:0', 'hit:1', 'hit:2', 'demoRead', 'blend:rasama', 'yourTurn', //
        'round0:listen', 'replay', 'tap:0', 'hit:0', 'tap:1', 'hit:1', 'tap:2', 'hit:2', 'read:', 'reveal:0',
        'round1:faster', 'slow:', 'read:', 'reveal:1',
        'round2:alone', 'hint1', 'wrongWay', 'read:', 'reveal:2',
        // D-VOCAB-02: the wrong card is not read aloud; the word is, once found.
        'round3:find', 'wrongCard:', 'found:', 'reveal:3', 'blend:rasama',
        'climb', 'summit', 'round4:canvas', 'read:', 'reveal:4', 'painted', 'celebrate', 'tada', 'bye', 'done',
      ];
      int at = -1;
      for (final String b in want) {
        int i = -1;
        for (int k = at + 1; k < g.beats.length; k++) {
          if (b.endsWith(':') ? g.beats[k].startsWith(b) : g.beats[k] == b) {
            i = k;
            break;
          }
        }
        expect(i, greaterThan(at), reason: '$b after ${at >= 0 ? g.beats[at] : 'start'}: ${g.beats}');
        at = i;
      }
      for (final String f in <String>['Trail01_Arrive.m4a', 'Trail02_Faded.m4a', 'Trail03_Explain.m4a', 'Trail04_Demo.m4a', 'Trail05_Word.m4a', 'Trail06_YourTurn.m4a', 'Trail14_FromRight.m4a', 'Trail16_NotThis.m4a', 'Trail17_Hint.m4a', 'Trail18_Found.m4a', 'Trail19_Painted.m4a', 'Trail20_Champion.m4a', 'Trail21_Goodbye.m4a']) {
        expect(said, contains(f));
      }
      // ignore: avoid_print
      print('[$name] finished in ${clock.toStringAsFixed(1)} s; rounds began at ${roundStart.map((double s) => s.toStringAsFixed(1)).join(', ')}');
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(done, isTrue);
      g.cancelForExit();
    });
  }
}
