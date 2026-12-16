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
import 'package:osratouna_fatha/engines/join/join_game.dart';

/// Frame strip of step 8's magic-pen pull (not part of the normal suite).
/// `PULL_FRAMES=<dir> flutter test test/capture/join_pull_frames_test.dart`
/// writes one PNG every 0.1 s from the qalam phase until 1.5 s after it
/// comes free, plus the paw / pen positions per frame.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final String out = Platform.environment['PULL_FRAMES'] ?? '';

  test('magic pen pull frames', timeout: const Timeout(Duration(minutes: 3)), () async {
    if (out.isEmpty) {
      return;
    }
    AudioManager.instance.resetSessionForTest();
    SfxBank.debugHook = (String e, String p, double v) {};
    await (FontLoader('Cairo')..addFont(rootBundle.load('assets/fonts/Cairo.ttf'))).load();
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
    g.onGameResize(Vector2(874, 402));
    g.start();
    double next = -1, until = 1e9;
    int n = 0;
    final List<String> rows = <String>[];
    while (clock < 120 && clock < until) {
      g.update(1 / 60);
      clock += 1 / 60;
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
      await Future<void>.delayed(Duration.zero);
      if (g.phase == JoinPhase.qalam && next < 0) {
        next = clock;
      }
      if (g.beats.contains('qalamOut') && until > 1e8) {
        until = clock + 1.5;
      }
      if (next >= 0 && clock >= next) {
        next += .1;
        final ui.PictureRecorder rec = ui.PictureRecorder();
        g.paintStage(Canvas(rec));
        final ui.Image img = await rec.endRecording().toImage(g.worldWidth.round(), g.worldHeight.round());
        final ByteData? b = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$out/f_${(n++).toString().padLeft(3, '0')}.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(b!.buffer.asUint8List());
        final Offset paw = g.handPoint;
        final double grip = (paw - (g.layout.qalam + Offset(0, -40 - 7.0 * g.qalamLoose))).distance;
        rows.add('${clock.toStringAsFixed(2)} perf=${g.thaloob.performance} cues=${g.thaloob.actor.cues.join(',')} held=${g.qalamHeld} grip=${grip.toStringAsFixed(0)} paw=(${paw.dx.toStringAsFixed(0)},${paw.dy.toStringAsFixed(0)}) qalam=(${g.layout.qalam.dx.toStringAsFixed(0)},${g.layout.qalam.dy.toStringAsFixed(0)}) x=${g.thaloob.worldX.toStringAsFixed(0)} dir=${g.thaloob.actor.dir} view=${g.thaloob.actor.view}');
      }
    }
    File('$out/positions.txt').writeAsStringSync(rows.join('\n'));
    VoiceLineDirector.debugPlay = null;
    SfxBank.debugHook = null;
  });
}
