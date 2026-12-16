import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_game.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';

/// PDF p27: music ducks under speech. Steps 6–9 duck their own beds (their
/// sound tests); steps 2 and 4 share the runner bed and duck it here.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AudioManager.instance.resetSessionForTest();
    final TestDefaultBinaryMessenger bm = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    bm.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (MethodCall call) async => null);
    bm.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (MethodCall call) async => 1);
  });
  tearDown(AudioManager.instance.resetSessionForTest);

  test('step 4: the bed is ducked on every frame a voice line plays, full otherwise', () async {
    double clock = 0;
    final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
    AudioManager.instance.debugVoicePlayHook = (String p) {
      final Completer<void> c = Completer<void>();
      pending.add((clock + 1.5, c));
      return c.future;
    };
    final SaBalloonGame g = SaBalloonGame()..autoTaps = true;
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    int ducked = 0, full = 0;
    for (int i = 0; i < 60 * 60 && g.phase != BalloonPhase.done; i++) {
      g.update(1 / 60);
      // Same frame: the level follows whether a line is playing.
      expect(g.musicLevel, g.voiceBusy ? AudioManager.musicDuckedUnderSpeech : 1.0);
      g.voiceBusy ? ducked++ : full++;
      clock += 1 / 60;
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
      await Future<void>.delayed(Duration.zero);
    }
    expect(ducked, greaterThan(60), reason: 'speech happened');
    expect(full, greaterThan(60), reason: 'and quiet moments at full level');
    g.cancelForExit();
  });

  test('step 2: the bed is ducked while a caught letter sounds', () async {
    final ThaloobRunGame g = ThaloobRunGame()..autoPlay = true;
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    g.debugEndCountdown();
    bool sawDuck = false;
    for (int i = 0; i < 60 * 90 && g.state != 'end'; i++) {
      g.update(1 / 60);
      expect(g.musicLevel, g.isCatching ? AudioManager.musicDuckedUnderSpeech : 1.0);
      sawDuck |= g.isCatching;
      await Future<void>.delayed(Duration.zero);
    }
    expect(sawDuck, isTrue);
    expect(g.collected, g.quota);
  });
}
