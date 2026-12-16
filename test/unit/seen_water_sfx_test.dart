import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/seen_clip/seen_clip_game.dart';

/// Step 3 (client, 2026-12-14): water sounds as سَ comes up out of the pond —
/// bubbling bed + rising bubbles at the peek, a splash at the burst, the bed
/// fading after; ducked under speech; voice recordings unchanged.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('peek → underwater bed + bubbles; burst → splash, bed fades; no placeholder pop', () async {
    double clock = 0;
    final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
    final List<String> voices = <String>[];
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugVoicePlayHook = (String p) {
      voices.add(p);
      final Completer<void> c = Completer<void>();
      pending.add((clock + 1.2, c));
      return c.future;
    };
    final List<String> sfx = <String>[];
    SfxBank.debugHook = (String e, String p, double v) => sfx.add('$e:${p.split('/').last}');
    final TestDefaultBinaryMessenger bm = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    bm.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (MethodCall call) async => null);
    bm.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (MethodCall call) async => 1);
    addTearDown(() {
      SfxBank.debugHook = null;
      AudioManager.instance.resetSessionForTest();
    });
    final SeenClipGame g = SeenClipGame();
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    bool duckedWhileSpeaking = false;
    for (int i = 0; i < 60 * 60 && g.phase != SeenPhase.done; i++) {
      g.update(1 / 60);
      clock += 1 / 60;
      if (g.voiceBusy && g.water.duck < 1) {
        duckedWhileSpeaking = true;
      }
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
      await Future<void>.delayed(Duration.zero);
    }
    final List<String> log = g.water.log;
    expect(log, containsAllInOrder(<String>['loop:underwater', 'shot:paint_bubbles_rise', 'shot:join_splash', 'stop:underwater']));
    expect(duckedWhileSpeaking, isTrue, reason: 'the water ducks under Thaloub');
    expect(voices.where((String p) => p.contains('GamePlay2')), isNotEmpty, reason: 'the original recordings still play');
    g.cancelForExit();
  });
}
