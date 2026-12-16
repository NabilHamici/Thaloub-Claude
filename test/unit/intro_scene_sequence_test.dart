import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/clip/clip_easing.dart';
import 'package:osratouna_fatha/engines/clip/clip_scene_paint.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';

void main() {
  late List<String> played;
  late List<Completer<void>> gates;
  late int inFlight;
  late int maxInFlight;

  setUp(() {
    played = <String>[];
    gates = <Completer<void>>[];
    inFlight = 0;
    maxInFlight = 0;
    AudioManager.instance.debugVoicePlayHook = (String path) {
      inFlight++;
      if (inFlight > maxInFlight) {
        maxInFlight = inFlight;
      }
      played.add(path);
      final Completer<void> gate = Completer<void>();
      gates.add(gate);
      return gate.future.whenComplete(() {
        inFlight--;
      });
    };
  });

  tearDown(() {
    AudioManager.instance.resetSessionForTest();
  });

  Future<void> release(int index) async {
    gates[index].complete();
    await Future<void>.delayed(Duration.zero);
  }

  void tick(RaClipGame g, double seconds) {
    final int n = (seconds / 0.05).ceil();
    for (int i = 0; i < n; i++) {
      g.update(0.05);
    }
  }

  /// Steps the entrance until its `wave` cue opens scene 1's present beat.
  void tickToWave(RaClipGame g) {
    for (int i = 0; i < 400 && g.phase == IntroPhase.scene1Walk; i++) {
      g.update(0.05);
    }
    expect(g.phase, IntroPhase.scene1Present);
    expect(g.thaloob.actor.cues, contains('wave'));
  }

  test('voice order is scene1, says, letter x3, your turn — no example word, never overlapping', () async {
    bool completed = false;
    final RaClipGame g = RaClipGame(
      reduceMotion: false,
      onComplete: () {
        completed = true;
      },
    );
    g.worldWidth = 1560;
    g.start();
    g.start();
    expect(played, isEmpty);
    expect(g.phase, IntroPhase.scene1Walk);
    // Enters from off-stage right, already running, in side view.
    expect(g.thaloob.worldX, greaterThan(g.worldWidth));
    expect(g.thaloob.performance, 'scene1Entrance');
    expect(g.thaloob.actor.view, 'side');

    tick(g, 0.20);
    expect(g.phase, IntroPhase.scene1Walk);
    expect(played, isEmpty);
    expect(g.stingerQ, greaterThan(0));
    expect(g.stingerQ, lessThan(HtmlStinger.qEnd));
    expect(g.stageShift, 0);

    tick(g, 2.35);
    expect(g.phase, IntroPhase.scene1Walk);
    expect(played, isEmpty);
    expect(g.stingerQ, lessThan(0));

    // The whole entrance (trip, slide, recovery, hop) plays with no voice.
    for (int i = 0; i < 400 && g.phase == IntroPhase.scene1Walk; i++) {
      expect(played, isEmpty);
      g.update(0.05);
    }
    expect(g.phase, IntroPhase.scene1Present);
    // The line starts on the first frame of the wave: stopped on his mark,
    // facing the child.
    expect(g.thaloob.actor.cues, contains('wave'));
    expect(g.thaloob.actor.view, 'front');
    expect(g.thaloob.actor.airborne, isFalse);
    expect(g.thaloob.actor.loco.v, 0);
    expect(g.thaloob.worldX, closeTo(g.worldWidth * 0.70, 4));
    expect(played, <String>[IntroAudio.thisIsLetterRa]);
    g.start();
    expect(played, <String>[IntroAudio.thisIsLetterRa]);

    tick(g, 8);
    expect(g.phase, IntroPhase.scene1Present);
    expect(played, <String>[IntroAudio.thisIsLetterRa]);

    await release(0);
    g.update(0.05);
    expect(g.phase, IntroPhase.slideTo2);
    expect(g.stageShift, 0);
    expect(played, <String>[IntroAudio.thisIsLetterRa]);
    g.update(0.05);
    expect(g.stingerQ, greaterThan(0));
    expect(g.stingerQ, lessThan(HtmlStinger.swapQ));
    expect(g.scene, 1);

    tick(g, 0.30);
    expect(g.phase, IntroPhase.slideTo2);
    expect(g.scene, 2);
    expect(g.stageShift, 0);
    expect(played, <String>[IntroAudio.thisIsLetterRa]);

    tick(g, RaClipGame.slideDur);
    expect(g.phase, IntroPhase.scene2Says);
    expect(g.stingerQ, lessThan(0));
    expect(played[1], IntroAudio.saysRa);
    tick(g, 3);
    expect(played.where((String p) => p == IntroAudio.letterRa), isEmpty);

    await release(1);
    tick(g, RaClipGame.gapDur + 0.15);
    expect(played.where((String p) => p == IntroAudio.letterRa).length, 1);

    for (int n = 0; n < 3; n++) {
      expect(played.last, IntroAudio.letterRa);
      await release(played.length - 1);
      tick(g, RaClipGame.gapDur + 0.15);
    }
    expect(played.where((String p) => p == IntroAudio.letterRa).length, 3);
    // PDF §10.2 (p27): after the repetitions comes «دَوْرُك الآن»; no example
    // word (VOCAB-01: scene 3 «… مِثْلَ رَسَمَ» is skipped).
    expect(g.phase, IntroPhase.slideTo4);

    tick(g, RaClipGame.slideDur + 0.1);
    expect(g.phase, IntroPhase.scene4Turn);
    expect(completed, isFalse);
    expect(maxInFlight, 1);
    expect(played, <String>[
      IntroAudio.thisIsLetterRa,
      IntroAudio.saysRa,
      IntroAudio.letterRa,
      IntroAudio.letterRa,
      IntroAudio.letterRa,
      IntroAudio.itsYourTurn,
    ]);
    expect(played, isNot(contains(IntroAudio.justLikeRacama)));
  });

  test('a failed voice clip does not freeze scene 1', () async {
    AudioManager.instance.debugVoicePlayHook = (String path) async {
      played.add(path);
      throw StateError('missing clip');
    };
    final RaClipGame g = RaClipGame(reduceMotion: false);
    g.start();
    tick(g, 2.5);
    expect(played, isEmpty);
    expect(g.phase, IntroPhase.scene1Walk);
    tickToWave(g);
    await Future<void>.delayed(Duration.zero);
    expect(played, <String>[IntroAudio.thisIsLetterRa]);
    tick(g, RaClipGame.presentMin + 0.1);
    expect(g.phase, IntroPhase.slideTo2);
  });

  test('scene 2 and 3 share the HTML bump, and the wipe matches stg', () {
    final RaClipGame g = RaClipGame();
    g.pulseT = 0;
    expect(g.pulseScaleForScene(1), htmlLetterPulseScale(0, 0, 0.12));
    expect(g.pulseScaleForScene(2), g.pulseScaleForScene(1));
    expect(
      g.pulseScaleForScene(3),
      htmlLetterPulseScale(0, 0, RaClipGame.wordPulseGain),
    );
    g.pulseT = 0.2;
    expect(
      g.pulseScaleForScene(2),
      closeTo(1 + 0.12 * bump(0.2, 0), 1e-9),
    );
    expect(
      g.pulseScaleForScene(3),
      closeTo(1 + 0.18 * bump(0.2, 0), 1e-9),
    );
    expect(HtmlStinger.bandX(0, 0, 1700), closeTo(1700, 1e-9));
    expect(HtmlStinger.bandX(0.86, 0, 1700), closeTo(-1700, 1e-9));
    expect(HtmlStinger.bandX(0.5, 1, 1700), closeTo(0, 1e-6));
    expect(HtmlStinger.duration, closeTo(0.72, 1e-9));
    expect(IntroExampleWord.full, 'رَسَمَ');
    expect(IntroExampleWord.lead, 'رَ');
    expect(IntroExampleWord.rest, 'سَمَ');
    expect(IntroExampleWord.rest.startsWith('ر'), isFalse);
  });
}
