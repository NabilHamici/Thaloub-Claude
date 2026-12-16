import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/ma_common/ma_voice.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';

/// Plays the whole factory with the autopilot (it holds / releases through
/// the same `press` / `release` a finger uses), voice slots at their planned
/// length in game time; with MA_FRAMES set it paints the beats.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugRunnerPlayHook = (String p, String c) async {};
  });
  tearDown(() {
    VoiceLineDirector.debugPlay = null;
    AudioManager.instance.resetSessionForTest();
  });

  test('factory storyboard', () async {
    final FontLoader loader = FontLoader('Cairo')..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();
    double clock = 0;
    final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
    VoiceLineDirector.debugPlay = (VoiceLine v) {
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future;
    };
    final MaFactoryGame g = MaFactoryGame()..autoPush = true;
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    final String out = Platform.environment['MA_FRAMES'] ?? '';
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

    int wrongSeen = 0;
    while (clock < 200 && g.phase != MaFactoryPhase.done) {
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
      await once('01_welcome', g.phase == MaFactoryPhase.welcome && pt > 1.2);
      await once('02_instruct_point', g.phase == MaFactoryPhase.instruct && g.stage == 0 && pt > 1.0);
      await once('03_hold_hint_hand', g.phase == MaFactoryPhase.play && g.stage == 0 && !g.everPushed && pt > 1.5);
      await once('04_hint', g.voice.now == MaFactoryVoice.hintCube);
      await once('05_pushing', g.phase == MaFactoryPhase.play && g.stage == 0 && g.speed > 200);
      await once('06_cube_caught', g.stage == 0 && g.found == 1 && g.voice.now == MaFactoryVoice.catchCube1);
      if (g.wrongCatches > wrongSeen) {
        wrongSeen = g.wrongCatches;
        await once('07_wrong_bounce', true);
      }
      await once('08_stage1_done', g.phase == MaFactoryPhase.stageDone && g.stage == 0 && pt > 1.2);
      // VOCAB-01: no gear gate and no fruit hall (old frames 09–12).
      await once('13_say_it', g.phase == MaFactoryPhase.sayIt && g.pauseT > 1);
      await once('14_finale', g.phase == MaFactoryPhase.finale && pt > 1.2);
      await once('15_goodbye', g.phase == MaFactoryPhase.finale && pt > 3.2);
    }
    // ignore: avoid_print
    print('voice: ${g.voice.log.join(',')}\nshots: ${shots.join(' ')}\nwrong ${g.wrongCatches} missed ${g.missed} t=${clock.toStringAsFixed(1)}');
    expect(g.phase, MaFactoryPhase.done);
  });
}
