import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/seen_clip/seen_clip_game.dart';

/// Plays the whole Letter س intro with voice clips that last their real
/// durations (game time), and paints a storyboard of the key beats with
/// the live game layers (same render as the app) at the iPhone 17 Pro
/// landscape world size.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const Map<String, Duration> durs = <String, Duration>{
    IntroAudio.thisIsLetterSa: IntroAudio.thisIsLetterSaDur,
    IntroAudio.letterSaSaysSa: IntroAudio.letterSaSaysSaDur,
    IntroAudio.letterSa: IntroAudio.letterSaDur,
    IntroAudio.justLikeSamaka: IntroAudio.justLikeSamakaDur,
    IntroAudio.itsYourTurn: IntroAudio.itsYourTurnDur,
    IntroAudio.seeYouNextTime: IntroAudio.seeYouNextTimeDur,
  };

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

  test('Seen intro storyboard (real clip lengths)', () async {
    final FontLoader loader = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();

    double clock = 0;
    final List<(double, String)> voices = <(double, String)>[];
    final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
    AudioManager.instance.debugVoicePlayHook = (String path) {
      voices.add((clock, path));
      final Completer<void> c = Completer<void>();
      pending.add((clock + durs[path]!.inMilliseconds / 1000.0, c));
      return c.future;
    };

    final SeenClipGame g = SeenClipGame();
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    expect(g.worldWidth, closeTo(1565, 2));
    g.start();

    final String outDir = Platform.environment['SEEN_FRAMES'] ?? '';
    final Map<String, double> cuesAt = <String, double>{};
    final List<String> shots = <String>[];
    final Set<String> taken = <String>{};
    SeenPhase last = g.phase;
    final Map<SeenPhase, double> phaseAt = <SeenPhase, double>{SeenPhase.opening: 0};

    Future<void> shoot(String name) async {
      shots.add('$name @ ${clock.toStringAsFixed(2)}s');
      if (outDir.isEmpty) {
        return;
      }
      final int w = g.worldWidth.round(), h = g.worldHeight.round();
      final ui.PictureRecorder rec = ui.PictureRecorder();
      final Canvas canvas = Canvas(rec);
      g.paintStage(canvas);
      final ui.Picture pic = rec.endRecording();
      final ui.Image img = await pic.toImage(w, h);
      final ByteData? bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$outDir/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
      pic.dispose();
    }

    // Every 0.25 s for a contact sheet when SEEN_EVERY is set.
    final bool every = Platform.environment['SEEN_EVERY'] == '1';
    int frame = 0;
    const double dt = 1 / 60;
    while (clock < 60 && g.phase != SeenPhase.done) {
      g.update(dt);
      clock += dt;
      frame++;
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
      await Future<void>.delayed(Duration.zero);
      for (final String c in g.thaloob.actor.cues) {
        cuesAt.putIfAbsent(c, () => clock);
      }
      if (g.phase != last) {
        phaseAt[g.phase] = clock;
        last = g.phase;
      }
      if (every && frame % 15 == 0) {
        await shoot('t_${(clock * 100).round().toString().padLeft(5, '0')}');
      }
      // Named beats.
      Future<void> once(String n, bool cond) async {
        if (cond && taken.add(n)) {
          await shoot(n);
        }
      }

      final double pT = g.phaseT;
      await once('01_run_in', clock >= 1.6);
      await once('02_swim', clock >= 2.6);
      await once('03_peek', cuesAt.containsKey('peek') && clock - cuesAt['peek']! > .6);
      await once('04_leap', cuesAt.containsKey('leap') && clock - cuesAt['leap']! > .45);
      await once('05_landed', cuesAt.containsKey('landed') && clock - cuesAt['landed']! > .3);
      await once('06_shake', cuesAt.containsKey('shake') && clock - cuesAt['shake']! > .3);
      await once('07_wave', cuesAt.containsKey('wave') && clock - cuesAt['wave']! > .3);
      await once('08_present', g.phase == SeenPhase.thisIs && pT > 1.6);
      await once('09_says_pulse', g.phase == SeenPhase.says && pT > 2.1);
      await once('10_hop0_air', g.phase == SeenPhase.hop && g.rep == 0 && g.thaloob.actor.airborne && g.thaloob.actor.vy < 0);
      await once('11_tooth0', g.phase == SeenPhase.sound && g.rep == 0 && pT > .15);
      await once('12_tooth1', g.phase == SeenPhase.sound && g.rep == 1 && pT > .15);
      await once('13_tooth2', g.phase == SeenPhase.sound && g.rep == 2 && pT > .3);
      await once('14_ride', g.phase == SeenPhase.ride && cuesAt.containsKey('ride') && clock - cuesAt['ride']! > .45);
      await once('15_flip', g.phase == SeenPhase.ride && cuesAt.containsKey('ride') && g.thaloob.actor.airborne && g.thaloob.actor.spin > 200);
      await once('16_tada', cuesAt.containsKey('tada') && clock - cuesAt['tada']! > .35);
      // Letters only: the fish still leaps, with no «سمكة» card.
      await once('17_fish_leap', g.phase == SeenPhase.fish && pT > .5);
      await once('19_your_turn', g.phase == SeenPhase.yourTurnWait && pT > 1.2);
      await once('20_success', g.phase == SeenPhase.success && pT > .7);
      await once('21_goodbye', g.phase == SeenPhase.success && pT > 2.6);
    }

    // ignore: avoid_print
    print('voices: ${voices.map(((double, String) v) => '${v.$1.toStringAsFixed(2)} ${v.$2.split('/').last}').join(' | ')}');
    // ignore: avoid_print
    print('cues: ${cuesAt.entries.map((MapEntry<String, double> e) => '${e.key}@${e.value.toStringAsFixed(2)}').join(' ')}');
    // ignore: avoid_print
    print('phases: ${phaseAt.entries.map((MapEntry<SeenPhase, double> e) => '${e.key.name}@${e.value.toStringAsFixed(2)}').join(' ')}');
    // ignore: avoid_print
    print('shots: ${shots.join(', ')}');

    expect(g.phase, SeenPhase.done);
    expect(voices.map(((double, String) v) => v.$2).toList(), <String>[
      IntroAudio.thisIsLetterSa,
      IntroAudio.letterSaSaysSa,
      IntroAudio.letterSa,
      IntroAudio.letterSa,
      IntroAudio.letterSa,
      IntroAudio.itsYourTurn,
      IntroAudio.seeYouNextTime,
    ]);
    // Every named beat happened.
    expect(g.wordAt, lessThan(0), reason: 'no word card');
    expect(taken.length, 20, reason: shots.join('\n'));
  });
}
