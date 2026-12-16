import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/clip/clip_easing.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';

void main() {
  late List<String> played;
  late List<Completer<void>> gates;

  setUp(() {
    played = <String>[];
    gates = <Completer<void>>[];
    AudioManager.instance.debugVoicePlayHook = (String path) {
      played.add(path);
      final Completer<void> gate = Completer<void>();
      gates.add(gate);
      return gate.future;
    };
  });

  tearDown(AudioManager.instance.resetSessionForTest);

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

  /// Plays scene 1 and the three «رَ» of scene 2, up to the slide to scene 4.
  Future<void> reachHold(RaClipGame g) async {
    g.worldWidth = 1560;
    g.start();
    tickToWave(g);
    tick(g, RaClipGame.presentMin);
    await release(0);
    g.update(0.05);
    expect(g.phase, IntroPhase.slideTo2);
    tick(g, RaClipGame.slideDur);
    expect(g.phase, IntroPhase.scene2Says);
    await release(1);
    tick(g, RaClipGame.gapDur + 0.15);
    for (int n = 0; n < 3; n++) {
      expect(played.last, IntroAudio.letterRa);
      await release(played.length - 1);
      tick(g, RaClipGame.gapDur + 0.15);
    }
    // Straight from the third «رَ» to the child's turn (PDF §10.2; VOCAB-01).
    expect(g.phase, IntroPhase.slideTo4);
  }

  test('after the third رَ the slide goes to your-turn (no scene 3), then pulse, success, exit', () async {
    bool completed = false;
    final RaClipGame g = RaClipGame(
      onComplete: () {
        completed = true;
      },
    );
    await reachHold(g);
    expect(g.stageShift, 0);
    expect(g.stingerQ, greaterThanOrEqualTo(0));
    expect(g.stingerQ, lessThan(HtmlStinger.qEnd));
    expect(played.where((String p) => p == IntroAudio.itsYourTurn), isEmpty, reason: 'not before the slide lands');
    expect(played, isNot(contains(IntroAudio.justLikeRacama)));
    expect(completed, isFalse);

    final int beforeTurn = played.length;
    tick(g, RaClipGame.slideDur);
    expect(g.phase, IntroPhase.scene4Turn);
    expect(g.stingerQ, lessThan(0));
    expect(g.thaloob.worldX, closeTo(g.worldWidth * RaClipGame.scene4FoxFrac, 2));
    expect(g.thaloob.performance, 'yourTurn');
    expect(played.length, beforeTurn + 1);
    expect(played.last, IntroAudio.itsYourTurn);
    g.start();
    tick(g, 2);
    expect(g.phase, IntroPhase.scene4Turn);
  });

  test('leaving during scene 4 does not replay or advance', () async {
    final RaClipGame g = RaClipGame();
    await reachHold(g);
    tick(g, RaClipGame.slideDur + 0.2);
    expect(g.phase, IntroPhase.scene4Turn);
    expect(played.where((String p) => p == IntroAudio.itsYourTurn).length, 1);

    g.cancelForExit();
    g.start();
    await release(played.length - 1);
    tick(g, 3);
    expect(g.phase, IntroPhase.scene4Turn);
    expect(played.where((String p) => p == IntroAudio.itsYourTurn).length, 1);
    expect(played.where((String p) => p == IntroAudio.letterRa).length, 3);
  });

  test('a failed clip still walks scene 4 to the exit', () async {
    AudioManager.instance.debugVoicePlayHook = (String path) async {
      played.add(path);
      throw StateError('missing clip');
    };
    bool completed = false;
    final RaClipGame g = RaClipGame(
      onComplete: () {
        completed = true;
      },
    );
    g.worldWidth = 1560;
    g.start();

    tickToWave(g);
    await Future<void>.delayed(Duration.zero);
    tick(g, RaClipGame.presentMin + 0.05);
    expect(g.phase, IntroPhase.slideTo2);
    tick(g, RaClipGame.slideDur);
    await Future<void>.delayed(Duration.zero);
    expect(g.phase, IntroPhase.scene2Says);

    tick(g, RaClipGame.gapDur + 0.15);
    await Future<void>.delayed(Duration.zero);
    for (int n = 0; n < 3; n++) {
      expect(played.last, IntroAudio.letterRa);
      tick(g, RaClipGame.gapDur + 0.15);
      await Future<void>.delayed(Duration.zero);
    }
    expect(played.where((String p) => p == IntroAudio.letterRa).length, 3);
    expect(g.phase, IntroPhase.slideTo4);
    expect(played.where((String p) => p == IntroAudio.itsYourTurn), isEmpty);

    tick(g, RaClipGame.slideDur);
    await Future<void>.delayed(Duration.zero);
    expect(g.phase, IntroPhase.scene4Turn);
    expect(played.where((String p) => p == IntroAudio.itsYourTurn).length, 1);

    tick(g, 0.1);
    await Future<void>.delayed(Duration.zero);
    expect(g.phase, IntroPhase.scene4Letter);
    expect(played.where((String p) => p == IntroAudio.letterRa).length, 4);

    tick(g, RaClipGame.htmlPulseDur + 0.15);
    await Future<void>.delayed(Duration.zero);
    expect(g.phase, IntroPhase.scene4Success);
    // Celebration performance active (hopLand -> hopUp -> celebrate -> excited)
    expect(played.where((String p) => p == IntroAudio.seeYouNextTime).length, 1);

    tick(g, 0.1);
    expect(g.phase, IntroPhase.slideOut);
    expect(completed, isFalse);
    tick(g, RaClipGame.slideDur);
    expect(completed, isTrue);
    expect(
      played,
      <String>[
        IntroAudio.thisIsLetterRa,
        IntroAudio.saysRa,
        IntroAudio.letterRa,
        IntroAudio.letterRa,
        IntroAudio.letterRa,
        IntroAudio.itsYourTurn,
        IntroAudio.letterRa,
        IntroAudio.seeYouNextTime,
      ],
    );
  });

  test('scene 4 reuses the HTML bump, hop, and wiggle', () {
    final RaClipGame g = RaClipGame();
    g.pulseT = 0.2;
    expect(g.pulseScaleForScene(4), g.pulseScaleForScene(2));
    expect(
      g.pulseScaleForScene(4),
      closeTo(htmlLetterPulseScale(0.2, 0, 0.12), 1e-9),
    );
    expect(
      htmlSuccessJump(0.2),
      closeTo(math.sin(0.2 * 7).abs() * 60, 1e-9),
    );
    expect(htmlSuccessJump(2.5), 0);
    expect(htmlSuccessJump(1.2), 0);
    expect(htmlSuccessLetterRotation(0), 0);
    expect(
      htmlSuccessLetterRotation(0.2),
      closeTo(math.sin(0.2 * 14) * 8 * math.exp(-3 * 0.2), 1e-9),
    );
    expect(htmlSuccessCaptionScale(0), closeTo(1.1, 1e-9));
    expect(RaClipGame.successJumpDur, 1.2);
    expect(RaClipGame.htmlPulseDur, 1);
  });
}
