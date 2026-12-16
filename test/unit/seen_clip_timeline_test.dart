import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/seen_clip/seen_clip_game.dart';
import 'package:osratouna_fatha/engines/seen_clip/seen_letter.dart';
import 'package:osratouna_fatha/engines/seen_clip/seen_stage_paint.dart';

/// Letter س intro staging: Thaloub physically interacts with the letter
/// (stands on each tooth, rides the bowl, lands on the floor), on every
/// supported screen width. Voices complete after 0.4 s of game time.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AudioManager.instance.resetSessionForTest();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (MethodCall call) async => null,
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (MethodCall call) async => 1,
    );
  });

  tearDown(() {
    AudioManager.instance.resetSessionForTest();
  });

  for (final (String name, Vector2 canvas) in <(String, Vector2)>[
    ('iPhone 17 Pro', Vector2(874, 402)),
    ('16:9', Vector2(1280, 720)),
    ('iPad 4:3', Vector2(1024, 768)),
  ]) {
    test('staging on $name', () async {
      double clock = 0;
      final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
      AudioManager.instance.debugVoicePlayHook = (String path) {
        final Completer<void> c = Completer<void>();
        pending.add((clock + .4, c));
        return c.future;
      };
      final SeenClipGame g = SeenClipGame();
      await g.onLoad();
      g.onGameResize(canvas);
      g.start();
      final double W = g.worldWidth;
      final double k = g.thaloob.k;

      // Letter fits on screen, standing on the floor.
      final Offset tip = g.letter.rest + SeenLetter.b3 * g.letter.s;
      final Offset right = g.letter.rest + Offset(SeenLetter.teethX[0] + SeenLetter.thick / 2, 0) * g.letter.s;
      expect(tip.dx, greaterThan(150), reason: name);
      expect(right.dx, lessThan(W - 150), reason: name);
      expect(g.letter.floorY, closeTo(SeenLayout.floor, .5));

      final Map<SeenPhase, double> minX = <SeenPhase, double>{};
      double peakDuringRide = double.infinity;
      bool rodeTheBowl = false;
      double? groundAtTada;
      bool shadowAtTada = false;
      while (clock < 70 && g.phase != SeenPhase.done) {
        g.update(1 / 60);
        clock += 1 / 60;
        for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
          if (clock >= p.$1) {
            pending.remove(p);
            p.$2.complete();
          }
        }
        await Future<void>.delayed(Duration.zero);
        final double x = g.thaloob.worldX;
        if (g.phase != SeenPhase.opening) {
          minX[g.phase] = minX.containsKey(g.phase) ? (x < minX[g.phase]! ? x : minX[g.phase]!) : x;
        }
        if (g.phase == SeenPhase.ride && !g.thaloob.actor.airborne && g.thaloob.actor.cues.contains('ride')) {
          final double gy = g.thaloob.actor.ground * k;
          if (gy > g.letter.toothTopRest(2).dy + 40) {
            rodeTheBowl = true;
          }
        }
        if (groundAtTada == null && g.thaloob.actor.cues.contains('tada')) {
          groundAtTada = g.thaloob.actor.ground * k;
          shadowAtTada = g.thaloob.shadow && !g.thaloob.actor.airborne;
        }
        if (g.phase == SeenPhase.ride && g.thaloob.actor.airborne) {
          final double headY = g.thaloob.actor.ground * k - g.thaloob.worldAir;
          peakDuringRide = headY < peakDuringRide ? headY : peakDuringRide;
        }
      }
      expect(g.phase, SeenPhase.done, reason: name);
      expect(rodeTheBowl, isTrue, reason: 'rides down inside the bowl');
      // Back on the floor, on screen, clear of the left safe area.
      expect(groundAtTada, closeTo(SeenLayout.floor, .5), reason: 'lands the flip on the floor');
      for (final MapEntry<SeenPhase, double> e in minX.entries) {
        expect(e.value, greaterThan(120), reason: '$name ${e.key.name}: on screen');
      }
      expect(shadowAtTada, isTrue, reason: 'floor shadow back on the floor');
      expect(peakDuringRide, greaterThan(-50), reason: 'flip stays in frame');
    });
  }

  test('teeth are platforms: each landing dips the tooth and he rides it', () async {
    final List<Completer<void>> gates = <Completer<void>>[];
    AudioManager.instance.debugVoicePlayHook = (String path) {
      final Completer<void> c = Completer<void>();
      gates.add(c);
      return c.future;
    };
    final SeenClipGame g = SeenClipGame();
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    double t = 0;
    while (g.phase != SeenPhase.sound && t < 40) {
      g.update(1 / 60);
      t += 1 / 60;
      if (gates.isNotEmpty && !gates.last.isCompleted) {
        gates.last.complete();
        await Future<void>.delayed(Duration.zero);
      }
    }
    expect(g.phase, SeenPhase.sound);
    expect(g.standTooth, 0);
    expect(g.thaloob.shadow, isFalse, reason: 'no floor shadow on a tooth');
    // Landing pushed the tooth down; his feet follow it.
    double maxDip = 0;
    for (int i = 0; i < 30; i++) {
      g.update(1 / 60);
      maxDip = g.letter.teeth[0].x > maxDip ? g.letter.teeth[0].x : maxDip;
      expect(g.thaloob.actor.ground * g.thaloob.k, closeTo(g.letter.toothTop(0).dy, 1.5));
    }
    expect(maxDip, greaterThan(2));
  });
}
