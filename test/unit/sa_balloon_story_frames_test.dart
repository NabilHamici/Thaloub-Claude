import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_game.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_voice.dart';

/// Plays the whole balloon game with auto-taps (the same `tapAt` a finger
/// uses) at the iPhone 17 Pro world size and, when SA_FRAMES is set, paints
/// a storyboard of its beats with the live game layers.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('balloon game storyboard', () async {
    final FontLoader loader = FontLoader('Cairo')..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();
    // Voices last their real length in game time.
    final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
    double clock = 0;
    AudioManager.instance.debugVoicePlayHook = (String path) {
      final SaVoice v = SaVoice.values.firstWhere((SaVoice v) => v.path == path);
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.ms / 1000, c));
      return c.future;
    };
    final SaBalloonGame g = SaBalloonGame()..autoTaps = true;
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    final String out = Platform.environment['SA_FRAMES'] ?? '';
    final bool every = Platform.environment['SA_EVERY'] == '1';
    final Set<String> taken = <String>{};
    final List<String> log = <String>[];
    int frame = 0;

    Future<void> shoot(String name) async {
      log.add('$name@${clock.toStringAsFixed(2)}');
      if (out.isEmpty) {
        return;
      }
      final ui.PictureRecorder rec = ui.PictureRecorder();
      g.paintStage(Canvas(rec));
      final ui.Image img = await rec.endRecording().toImage(g.worldWidth.round(), g.worldHeight.round());
      final ByteData? b = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(b!.buffer.asUint8List());
    }

    Future<void> once(String n, bool c) async {
      if (c && taken.add(n)) {
        await shoot(n);
      }
    }

    while (clock < 120 && g.phase != BalloonPhase.done) {
      g.update(1 / 60);
      clock += 1 / 60;
      frame++;
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
      await Future<void>.delayed(Duration.zero);
      if (every && frame % 20 == 0) {
        await shoot('t_${(clock * 100).round().toString().padLeft(5, '0')}');
      }
      final double p = g.phaseT;
      await once('01_flyin_early', g.phase == BalloonPhase.flyIn && p > 1.2);
      await once('02_flyin_late', g.phase == BalloonPhase.flyIn && p > 3.4);
      await once('03_landed_wave', g.phase == BalloonPhase.intro && g.round == 0 && p > .8);
      await once('04_target_shown', g.phase == BalloonPhase.intro && g.round == 0 && p > 3.4);
      await once('05_swarm', g.phase == BalloonPhase.intro && g.round == 0 && p > 5.4);
      await once('06_play', g.phase == BalloonPhase.play && g.round == 0 && g.pops >= 2);
      await once('07_catch_zoom', g.phase == BalloonPhase.catching && g.round == 0 && p > .6);
      await once('08_catch_slot', g.phase == BalloonPhase.catching && g.round == 0 && p > 1.3);
      await once('09_play_2', g.phase == BalloonPhase.play && g.round == 0 && g.found == 2);
      await once('10_round_clear', g.phase == BalloonPhase.roundClear && g.round == 0 && p > .8);
      await once('11_say_it', g.phase == BalloonPhase.sayIt && g.round == 0 && g.thaloob.performance == 'earListen');
      // VOCAB-01: no flight to a second roof and no سمكة round (old 12–16).
      await once('17_finale', g.phase == BalloonPhase.finale && p > 1.2);
      await once('18_goodbye', g.phase == BalloonPhase.finale && p > 3.6);
    }
    // ignore: avoid_print
    print('beats: ${log.join(' ')}');
    // ignore: avoid_print
    print('voices: ${g.voiceLog.map((SaVoice v) => v.name).join(',')}');
    AudioManager.instance.resetSessionForTest();
    expect(g.phase, BalloonPhase.done);
    expect(taken.length, 13, reason: log.join('\n'));
  });
}
