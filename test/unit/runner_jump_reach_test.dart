import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/character/thaloub_actor/thaloub_actor_component.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_run_config.dart';

/// Jump ↔ letter ر calibration on the real level, physics and rig.
///
/// A scripted player taps [lead] world px before each obstacle / letter (the
/// same `jump()` a screen tap calls). For every child-like reaction distance
/// that clears the obstacles, all three ر must be collected exactly once,
/// and on the pickup frame Thaloub's drawn paw must be on the letter (inside
/// its 31-unit white disc), not just inside the pickup radius.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    for (final String ch in <String>[
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers',
      'plugins.flutter.io/path_provider',
    ]) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        MethodChannel(ch),
        (MethodCall c) async => ch.contains('path') ? '/tmp' : 1,
      );
    }
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugRunnerPlayHook = (String p, String c) async {};
  });

  tearDown(AudioManager.instance.resetSessionForTest);

  /// Letter white-disc radius in run_world_paint `drawOrb`.
  const double letterDisc = 31;

  for (final double lead in <double>[120, 140, 160, 180]) {
    test('tap ${lead.toInt()} px ahead: 3 ر collected once, paw on letter',
        () async {
      final ThaloobRunGame g = ThaloobRunGame();
      await g.onLoad();
      g.start();
      g.debugEnterRun();
      int hits = 0;
      double maxH = 0;
      final List<double> pawGaps = <double>[];
      for (int f = 0; f < 60 * 80 && g.state != 'end'; f++) {
        double best = 1e9;
        for (final RaRunObj o in g.objs) {
          final bool target = (kRaObstacles.containsKey(o.kind) && !o.hit) ||
              (o.kind == RaRunObjKind.orb && !o.done);
          final double ahead = (g.sx(o.w) - g.foxX) * RaRunConfig.dir;
          if (target && ahead > 0 && ahead < best) {
            best = ahead;
          }
        }
        if (best <= lead && g.grounded) {
          g.jump();
        }
        final int before = g.collected;
        final bool wasStumbling = g.stumbleT > 0;
        g.update(1 / 60);
        if (g.h > maxH) {
          maxH = g.h;
        }
        if (g.stumbleT > 0 && !wasStumbling) {
          hits++;
        }
        expect(g.collected - before, lessThanOrEqualTo(1));
        if (g.collected > before) {
          // Draw the real rig for this frame, then measure the paw tip.
          final ui.PictureRecorder rec = ui.PictureRecorder();
          g.thaloob.render(ui.Canvas(rec));
          rec.endRecording();
          final FoxActor a = g.thaloob.actor;
          final ui.Offset tip = a.views[a.view]!.handTips['L']!;
          final ui.Offset paw =
              g.thaloob.stageToWorld(a.toStage(tip.dx, tip.dy));
          final ui.Offset letter =
              ui.Offset(g.flies.last.x0, g.flies.last.y0);
          pawGaps.add((paw - letter).distance);
        }
      }
      expect(g.collected, RaRunConfig.quota);
      expect(g.misses, 0);
      expect(hits, 0);
      expect(g.state, 'end');
      // Jump apex (60 fps steps) clears every letter height (250–270, ±8).
      expect(maxH, greaterThan(250));
      expect(pawGaps, hasLength(3));
      for (final double gap in pawGaps) {
        expect(gap, lessThan(letterDisc), reason: 'paw gaps $pawGaps');
      }
    });
  }

  test('jump arc drives the rig: airborne poses, then back to the run', () async {
    final ThaloobRunGame g = ThaloobRunGame();
    await g.onLoad();
    g.start();
    g.debugEnterRun();
    for (int i = 0; i < 90; i++) {
      g.update(1 / 60);
    }
    expect(g.thaloob.actor.loco.on, isTrue);
    g.jump();
    g.update(1 / 60);
    final FoxActor a = g.thaloob.actor;
    expect(a.airborne, isTrue);
    expect(a.airStyle, isNotNull);
    double peak = 0;
    while (!g.grounded) {
      g.update(1 / 60);
      // The drawn body follows the physical arc exactly.
      expect(a.air * a.U * g.thaloob.k, closeTo(g.h, 1e-6));
      if (g.h > peak) {
        peak = g.h;
      }
    }
    expect(peak, closeTo(255, 6));
    for (int i = 0; i < 30; i++) {
      g.update(1 / 60);
    }
    expect(a.airborne, isFalse);
    expect(a.loco.on, isTrue);
    expect(a.view, 'side');
  });
}
