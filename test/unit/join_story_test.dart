import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/hand_guide.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/join/join_game.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart';

/// Plays step 8 start to finish (intro + five rounds + finale) with the
/// autopilot, every voice slot lasting its planned length in game time.
/// With `JOIN_FRAMES=dir` it also paints the key beats (phone and iPad).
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
    test('letter bridge plays start to finish ($name)', timeout: const Timeout(Duration(minutes: 3)), () async {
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
      final JoinGame g = JoinGame(onComplete: () => done = true)..autoPlay = true;
      await g.onLoad();
      await g.backdropLoaded;
      g.onGameResize(size);
      g.start();
      final String root = Platform.environment['JOIN_FRAMES'] ?? '';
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
      while (clock < 300 && g.phase != JoinPhase.done) {
        g.update(1 / 60);
        clock += 1 / 60;
        for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
          if (clock >= p.$1) {
            pending.remove(p);
            p.$2.complete();
          }
        }
        await Future<void>.delayed(Duration.zero);
        if (g.phase == JoinPhase.round && roundStart.length == g.round) {
          roundStart.add(clock);
        }
        final double pt = g.phaseT;
        final List<String> bt = g.beats;
        await once('01_run_in', g.phase == JoinPhase.arrive && clock > 1.0);
        await once('02_test_plank', bt.contains('creak') && !bt.contains('collapse'));
        await once('03_collapse', g.bridgeFall > .3 && g.bridgeFall < .5);
        await once('04_broken', g.phase == JoinPhase.broken && pt > 1.6);
        await once('05_spot_qalam', g.phase == JoinPhase.qalam && pt > .5);
        await once('06_tug', g.phase == JoinPhase.qalam && g.qalamWiggle > .8);
        await once('07_pop_fall', bt.contains('qalamOut') && g.phase == JoinPhase.qalam && g.thaloob.actor.airborne == false && pt > 4);
        await once('08_explain_stones', g.phase == JoinPhase.explain && pt > 2.2);
        await once('09_demo_ink', bt.contains('demoInk') && g.phase == JoinPhase.demoJoin && g.link.isNotEmpty && g.link[0] == 0 && pt > 5.5);
        await once('10_demo_fused', g.phase == JoinPhase.demoJoin && g.fusedGroups.isNotEmpty && g.fusedGroups.first.$3 >= 1);
        await once('11_demo_fly', bt.contains('fly:0') && !bt.contains('built:0'));
        await once('12_hop_on_plank', g.thaloob.actor.name == 'joinHopOn' && g.thaloob.actor.airborne && g.thaloob.worldX < g.layout.bankR);
        await once('13_demo_try', g.phase == JoinPhase.demoTry && g.link.isNotEmpty && g.link[0] == 0 && bt.where((String b) => b == 'demoInk').length == 2);
        await once('14_snap_teeter', g.phase == JoinPhase.demoTry && g.thaloob.actor.cues.contains('teeter') && !bt.contains('safe'));
        await once('15_ra_alone', g.phase == JoinPhase.demoTry && bt.contains('safe') && pt > 4);
        await once('16_your_turn', g.phase == JoinPhase.yourTurn && pt > 1.2);
        await once('17_round1', g.phase == JoinPhase.round && g.round == 0 && g.canTap && pt > 1.5);
        await once('h1_hand_drag_link', g.guide.kind == GuideKind.slide && g.round == 0 && g.guide.progress > .45);
        await once('h2_hand_taps', g.guide.kind == GuideKind.taps && g.guide.progress > .3);
        await once('h3_hand_hint', g.guide.tag == 'hint' && g.guide.progress > .5);
        await once('18_round1_drag', g.round == 0 && g.dragFrom >= 0);
        await once('19_round1_holds', g.round == 0 && g.joins >= 2 && g.fusedGroups.isNotEmpty && g.fusedGroups.first.$3 > .5);
        await once('20_twirl', g.thaloob.actor.name == 'joinTwirl' && g.thaloob.actor.airborne);
        await once('21_round2_tap_select', g.round == 1 && g.selected != null);
        await once('22_dance', g.thaloob.actor.name == 'joinDance');
        await once('23_round3_hint', g.round == 2 && g.hintT > 2);
        await once('24_round3_snap', g.round == 2 && bt.any((String b) => b.startsWith('snap:')) && g.locked);
        await once('25_round4_three', g.phase == JoinPhase.round && g.round == 3 && g.canTap && pt > 1.5);
        await once('26_round4_simplified', g.round == 3 && g.blocked.isNotEmpty && g.blocked[1] && !g.locked);
        await once('27_cartwheel', g.thaloob.actor.name == 'joinCartwheel' && g.thaloob.actor.spin.abs() > 120);
        await once('28_round5_word', g.phase == JoinPhase.round && g.round == 4 && g.canTap && pt > 1.5);
        await once('29_rasama', g.phase == JoinPhase.word && g.banner >= 1);
        await once('30_bridge_whole', g.phase == JoinPhase.cross && pt > .9);
        await once('31_crossing', g.phase == JoinPhase.cross && g.thaloob.actor.name == 'joinCross' && g.thaloob.worldX < (g.layout.bankL + g.layout.bankR) / 2);
        await once('32_finale_air', g.thaloob.actor.name == 'joinFinale' && g.thaloob.actor.spin.abs() > 300);
        await once('33_tada', bt.contains('tada') && g.phase == JoinPhase.celebrate && pt > 3.4);
        await once('34_bye', g.phase == JoinPhase.bye && pt > .4);
      }
      expect(g.phase, JoinPhase.done, reason: 'beats: ${g.beats}');
      // Every bridge segment was built, and holds the right letters.
      expect(g.deck.every((List<List<PaintLetter>>? d) => d != null), isTrue);
      String seg(int i) => g.deck[i]!.map((List<PaintLetter> grp) => grp.map((PaintLetter l) => l.name).join()).join('|');
      expect(<String>[for (int i = 0; i < 6; i++) seg(i)], <String>['sama', 'sama', 'masa', 'ra|sa', 'mara|sa', 'ra|sama']);
      expect(g.stars, 5);
      expect(g.replays, 1, reason: 'round 1 listens again');
      expect(g.totalHints, greaterThanOrEqualTo(1), reason: 'round 3 waits for the hint');
      expect(g.totalWrongs, 3, reason: 'two snaps in round 4, one in round 5 (round 3 is a discovery)');
      expect(g.beats, contains('simplified'));
      expect(g.joins, 1 + 4, reason: 'demo + rounds 1, 2, 4, 5');
      // Story order.
      final List<String> want = <String>[
        'arrive', 'creak', 'collapse', 'broken', 'qalam', 'qalamOut', 'explain', 'demoJoin', 'demoInk', 'join:0:sama', 'fly:0', 'built:0', //
        'demoTry', 'demoInk', 'snap:0:rasa', 'safe', 'yourTurn',
        'round0:sa-ma', 'replay', 'join:0:sama', 'built:1',
        'round1:ma-sa', 'join:0:masa', 'built:2',
        'round2:ra-sa', 'hint1', 'snap:0:rasa', 'built:3',
        'round3:ma-ra-sa', 'snap:1:rasa', 'snap:1:rasa', 'simplified', 'join:0:mara', 'built:4',
        'round4:ra-sa-ma', 'snap:0:rasa', 'join:1:sama', 'word', 'fly:5', 'built:5', 'cross', 'crossing', 'celebrate', 'tada', 'bye', 'done',
      ];
      int at = -1;
      for (final String b in want) {
        final int i = g.beats.indexOf(b, at + 1);
        expect(i, greaterThan(at), reason: '$b after ${at >= 0 ? g.beats[at] : 'start'}: ${g.beats}');
        at = i;
      }
      // The intro script, in order (silent slots until recorded).
      final List<String> intro = <String>['Join01_Hurry.m4a', 'Join02_Broken.m4a', 'Join03_Qalam.m4a', 'Join04_Explain.m4a', 'Join05_DemoJoin.m4a', 'Join06_DemoJoined.m4a', 'Join07_DemoTry.m4a', 'Join08_RaAlone.m4a', 'Join09_YourTurn.m4a'];
      int j = -1;
      for (final String f in intro) {
        final int i = said.indexOf(f, j + 1);
        expect(i, greaterThan(j), reason: '$f in order: $said');
        j = i;
      }
      for (final String f in <String>['Join16_RaDiscovery.m4a', 'Join17_NotThese.m4a', 'Join18_Hint.m4a', 'Join19_Rasama.m4a', 'Join20_Bridge.m4a', 'Join21_Goodbye.m4a']) {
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
