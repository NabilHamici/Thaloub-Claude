import 'dart:async';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/join/join_game.dart';

/// Step 8's magic-pen pull: a "hammer from the rock" moment. Thaloub faces
/// the pen, grips the handle with his front paw (in front of him, never
/// behind his hip), heaves while the pen loosens, and it comes free.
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
    test('the pen is pulled with the front paw, facing it ($name)', timeout: const Timeout(Duration(minutes: 2)), () async {
      double clock = 0;
      final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
      VoiceLineDirector.debugPlay = (VoiceLine v) {
        final Completer<void> c = Completer<void>();
        pending.add((clock + v.duration.inMilliseconds / 1000, c));
        return c.future;
      };
      final JoinGame g = JoinGame(onComplete: () {})..autoPlay = true;
      await g.onLoad();
      await g.backdropLoaded;
      g.onGameResize(size);
      g.start();
      final List<String> cueOrder = <String>[];
      final Set<String> seen = <String>{};
      int gripFrames = 0;
      double worst = 0;
      int looseAtPop = -1;
      while (clock < 60 && !seen.contains('raised')) {
        g.update(1 / 60);
        clock += 1 / 60;
        for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
          if (clock >= p.$1) {
            pending.remove(p);
            p.$2.complete();
          }
        }
        await Future<void>.delayed(Duration.zero);
        if (g.thaloob.performance != 'joinPull') {
          continue;
        }
        // The paw position comes from the drawn rig: draw this frame.
        g.paintStage(Canvas(ui.PictureRecorder()));
        final Set<String> cues = g.thaloob.actor.cues;
        for (final String c in <String>['grab', 'tug', 'pop', 'raised']) {
          if (cues.contains(c) && seen.add(c)) {
            cueOrder.add(c);
          }
        }
        if (cues.contains('grab') && !cues.contains('pop')) {
          gripFrames++;
          final double toward = (g.layout.qalam.dx - g.thaloob.worldX).sign;
          expect(g.thaloob.actor.dir, toward, reason: 'facing the pen at ${clock.toStringAsFixed(2)} s');
          final Offset paw = g.handPoint;
          expect((paw.dx - g.thaloob.worldX).sign, toward, reason: 'paw in front of him, toward the pen (not behind his hip)');
          final Offset handle = g.layout.qalam + Offset(0, -40 - 7.0 * g.qalamLoose);
          final double d = (paw - handle).distance;
          worst = d > worst ? d : worst;
        }
        if (cues.contains('pop') && looseAtPop < 0) {
          looseAtPop = g.qalamLoose;
        }
      }
      expect(cueOrder, <String>['grab', 'tug', 'pop', 'raised']);
      expect(gripFrames, greaterThan(60), reason: 'a real heave, not a blink');
      expect(worst, lessThan(70), reason: 'the paw stays on the handle (worst $worst)');
      expect(looseAtPop, 3, reason: 'three heaves loosen the pen before it pops');
      expect(g.qalamHeld, isTrue);
    });
  }
}
