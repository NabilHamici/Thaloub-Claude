import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/seen_clip/seen_clip_game.dart';

/// Letter س intro: audio order, gates and sync with Thaloub's acting.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> played;
  late List<Completer<void>> gates;
  late int inFlight;
  late int maxInFlight;

  setUp(() {
    played = <String>[];
    gates = <Completer<void>>[];
    inFlight = 0;
    maxInFlight = 0;
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugVoicePlayHook = (String path) {
      inFlight++;
      maxInFlight = inFlight > maxInFlight ? inFlight : maxInFlight;
      played.add(path);
      final Completer<void> gate = Completer<void>();
      gates.add(gate);
      return gate.future.whenComplete(() => inFlight--);
    };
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

  Future<void> release(int i) async {
    gates[i].complete();
    await Future<void>.delayed(Duration.zero);
  }

  Future<SeenClipGame> newGame() async {
    final SeenClipGame g = SeenClipGame();
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    return g;
  }

  /// Ticks at 60 fps until [until] holds (or [max] seconds pass).
  double tickUntil(SeenClipGame g, bool Function() until, {double max = 20}) {
    double el = 0;
    while (!until() && el < max) {
      g.update(1 / 60);
      el += 1 / 60;
    }
    return el;
  }

  test('no voice until Thaloub stops and waves; then ThisIsLetterSA', () async {
    final SeenClipGame g = await newGame();
    tickUntil(g, () => g.thaloob.actor.cues.contains('landed'));
    expect(g.thaloob.actor.cues, containsAll(<String>['peek', 'leap', 'landed']));
    expect(played, isEmpty, reason: 'the reveal plays without voice');
    tickUntil(g, () => played.isNotEmpty);
    expect(played, <String>[IntroAudio.thisIsLetterSa]);
    expect(g.thaloob.actor.cues, contains('wave'));
    expect(g.thaloob.actor.airborne, isFalse);
    expect(g.thaloob.actor.loco.v.abs(), lessThan(1), reason: 'stopped');
    expect(g.phase, SeenPhase.thisIs);
    expect(g.letter.visible, isTrue);
    expect(g.letter.pos, g.letter.rest, reason: 'letter landed on its mark');
  });

  test('full order, one clip at a time, sounds fire on tooth landings', () async {
    final SeenClipGame g = await newGame();
    tickUntil(g, () => played.isNotEmpty);
    // Hold: nothing new while ThisIs plays.
    tickUntil(g, () => false, max: 3);
    expect(played.length, 1);
    await release(0);
    g.update(1 / 60);
    expect(played.last, IntroAudio.letterSaSaysSa);
    expect(g.pulseT, lessThan(0), reason: 'no pulse at Says start');

    // Pulse waits for the final «سَ» (2.02 s).
    final double armed = tickUntil(g, () => g.pulseT >= 0, max: 4);
    expect(armed, closeTo(IntroAudio.letterSaSaysFinalSaAt.inMilliseconds / 1000, .05));
    await release(1);

    for (int rep = 0; rep < 3; rep++) {
      // He hops; the sound waits for his feet to hit the tooth.
      tickUntil(g, () => g.phase == SeenPhase.hop);
      expect(g.rep, rep);
      expect(played.where((String p) => p == IntroAudio.letterSa).length, rep);
      tickUntil(g, () => g.phase == SeenPhase.sound, max: 4);
      expect(g.thaloob.actor.cues, contains('land$rep'));
      expect(g.standTooth, rep);
      expect(played.last, IntroAudio.letterSa);
      expect(g.pulseT, closeTo(0, 1 / 30), reason: 'pulse with the sound');
      expect(g.letter.litTarget[rep], 1);
      // Feet on the tooth top (world).
      final double feet = g.thaloob.actor.ground * g.thaloob.k;
      expect(feet, closeTo(g.letter.toothTop(rep).dy, 1.5));
      // Next rep only after voice AND pulse finish.
      await release(gates.length - 1);
      g.update(1 / 60);
      expect(g.phase, SeenPhase.sound, reason: 'pulse still running');
    }

    // Ride → the fish still leaps (the pond story), but letters only: no
    // «سمكة» card and no "just like samaka" line.
    tickUntil(g, () => g.phase == SeenPhase.ride);
    tickUntil(g, () => g.phase == SeenPhase.fish, max: 12);
    expect(g.thaloob.actor.cues, containsAll(<String>['ride', 'tada']));
    tickUntil(g, () => played.length == 6, max: 12);
    expect(played, isNot(contains(IntroAudio.justLikeSamaka)));
    expect(g.wordAt, lessThan(0), reason: 'no word card');
    expect(played.last, IntroAudio.itsYourTurn);
    await release(5);
    g.update(1 / 60);
    expect(g.phase, SeenPhase.yourTurnWait);
    final double wait = tickUntil(g, () => played.length == 7, max: 4);
    expect(wait, closeTo(SeenClipGame.yourTurnToSuccessDelay, .05));
    expect(played.last, IntroAudio.seeYouNextTime);
    expect(g.phase, SeenPhase.success);

    expect(g.finishing, isFalse, reason: 'success holds until the clip ends');
    await release(6);
    g.update(1 / 60);
    expect(g.phase, SeenPhase.done);
    expect(g.finishing, isTrue);

    expect(played, <String>[
      IntroAudio.thisIsLetterSa,
      IntroAudio.letterSaSaysSa,
      IntroAudio.letterSa,
      IntroAudio.letterSa,
      IntroAudio.letterSa,
      IntroAudio.itsYourTurn,
      IntroAudio.seeYouNextTime,
    ]);
    expect(maxInFlight, 1);
  });

  test('onComplete fires once after SeeYouNextTime', () async {
    int done = 0;
    final SeenClipGame g = SeenClipGame(onComplete: () => done++);
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    int released = 0;
    for (int i = 0; i < 60 * 60 && g.phase != SeenPhase.done; i++) {
      g.update(1 / 60);
      // Each clip "plays" for 0.5 s.
      if (gates.length > released && i % 30 == 0) {
        await release(released++);
      }
    }
    expect(g.phase, SeenPhase.done);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    for (int i = 0; i < 120; i++) {
      g.update(1 / 60);
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    expect(done, 1);
    expect(played.length, 7);
  });

  test('leaving cancels the in-flight voice; no later phase completes', () async {
    final SeenClipGame g = await newGame();
    tickUntil(g, () => played.isNotEmpty);
    g.cancelForExit();
    await release(0);
    tickUntil(g, () => false, max: 2);
    expect(g.phase, SeenPhase.thisIs);
    expect(played, <String>[IntroAudio.thisIsLetterSa]);
  });
}
