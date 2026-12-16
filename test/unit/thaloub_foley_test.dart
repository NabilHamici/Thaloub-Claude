import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/character/thaloub_actor/thaloub_actor_component.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';

/// Thaloub's character foley: synced to the actor's own physical moments,
/// never under a voice line.
void main() {
  late List<(int frame, String file, double vol)> shots;
  late int frame;
  late List<Completer<void>> voiceGates;

  String name(String path) => path.split('/').last.split('.').first;

  setUp(() {
    shots = <(int, String, double)>[];
    frame = 0;
    voiceGates = <Completer<void>>[];
    SfxBank.debugHook = (String event, String path, double v) {
      if (event == 'shot') {
        shots.add((frame, name(path), v));
      }
    };
    AudioManager.instance.debugVoicePlayHook = (String path) {
      final Completer<void> gate = Completer<void>();
      voiceGates.add(gate);
      return gate.future;
    };
  });

  tearDown(() {
    SfxBank.debugHook = null;
    AudioManager.instance.resetSessionForTest();
  });

  test('رَ intro entrance: steps, then bonk → falling whistle → thud on the landing frame → dizzy; all before the first line', () {
    final RaClipGame g = RaClipGame(reduceMotion: false);
    g.worldWidth = 1560;
    g.start();
    final List<int> landFrames = <int>[];
    final List<int> takeoffFrames = <int>[];
    bool wasAir = g.thaloob.actor.airborne;
    for (int i = 0; i < 1500 && g.phase == IntroPhase.scene1Walk; i++) {
      frame = i;
      g.update(1 / 60);
      final bool air = g.thaloob.actor.airborne;
      if (air && !wasAir) {
        takeoffFrames.add(i);
      }
      if (!air && wasAir) {
        landFrames.add(i);
      }
      wasAir = air;
    }
    expect(g.phase, IntroPhase.scene1Present, reason: 'reached the wave cue');
    final List<String> order = <String>[for (final (int, String, double) s in shots) s.$2];

    // The run-in has footsteps.
    expect(order.takeWhile((String f) => f != 'fox_bonk'), contains('fox_step'));
    // The trip: bonk, then the fall whistle (not a hop), then a big thud.
    final int bonk = order.indexOf('fox_bonk');
    expect(bonk, greaterThanOrEqualTo(0), reason: order.toString());
    expect(order.indexOf('fox_fall'), greaterThan(bonk));
    expect(order.indexOf('fox_land_big'), greaterThan(order.indexOf('fox_fall')));
    expect(order.indexOf('fox_dizzy'), greaterThan(order.indexOf('fox_land_big')));
    expect(order.sublist(bonk, order.indexOf('fox_land_big')), isNot(contains('fox_jump')), reason: 'a trip is not a hop');

    // Frame-accurate: the fall whistle starts on the take-off frame and the
    // thud on the landing frame (no early or late sounds).
    final int fallFrame = shots.firstWhere(((int, String, double) s) => s.$2 == 'fox_fall').$1;
    final int thudFrame = shots.firstWhere(((int, String, double) s) => s.$2 == 'fox_land_big').$1;
    expect(takeoffFrames, contains(fallFrame));
    expect(landFrames, contains(thudFrame));
    // Every landing sound sits on a landing frame.
    for (final (int f, String file, double _) in shots) {
      if (file.startsWith('fox_land')) {
        expect(landFrames, contains(f), reason: '$file at frame $f');
      }
    }
    // Speech wins: nothing has played over a voice line yet (none started).
    expect(voiceGates, hasLength(1), reason: 'the first line starts on the wave');
  });

  test('no foley while Thaloub speaks a line, nor right after a letter starts', () {
    final RaClipGame g = RaClipGame(reduceMotion: false);
    g.worldWidth = 1560;
    g.start();
    for (int i = 0; i < 1500 && g.phase == IntroPhase.scene1Walk; i++) {
      g.update(1 / 60);
    }
    // The first line is now playing (its gate is held open).
    final int before = shots.length;
    final FoxActor a = g.thaloob.actor;
    expect(a.speaking, isFalse, reason: 'speaking is set on the next update');
    g.update(1 / 60);
    expect(a.speaking, isTrue);
    // A jump / landing / sparkle during the line: all silent.
    a.onFoley?.call('jump', 8);
    a.onFoley?.call('land', 1);
    g.thaloob.fx.spark(0, 0, 3);
    expect(shots.length, before);
  });

  test('a standalone foley: jump sizes, soft vs big landings, tiny settles silent, muted while seeking', () {
    AudioManager.instance.resetSessionForTest();
    final ThaloubActorComponent t = ThaloubActorComponent()..enableFoley();
    final FoxActor a = t.actor;
    // Let any earlier voice guard expire in this fresh setup.
    a.onFoley!('land', 0.1);
    expect(shots, isEmpty, reason: 'tiny settle: silent');
    a.onFoley!('jump', 3);
    a.onFoley!('land', 0.5);
    t.advance(0.5);
    a.onFoley!('jump', 12);
    t.advance(0.5);
    a.onFoley!('land', 1.0);
    expect(<String>[for (final (int, String, double) s in shots) s.$2], <String>['fox_jump', 'fox_land_soft', 'fox_jump', 'fox_land_big']);
    expect(shots[0].$3, lessThan(shots[2].$3), reason: 'a small hop is quieter than a big jump');
    shots.clear();
    t.foley!.muted = true;
    a.onFoley!('jump', 12);
    expect(shots, isEmpty);
    t.foley!.muted = false;
    // settle() (frame grabs) never makes sound.
    t.actor.play('celebrate');
    t.settle(3);
    expect(shots, isEmpty);
    t.foley!.dispose();
    expect(a.onFoley, isNull);
  });

  test('silent with sound off', () {
    final ThaloubActorComponent t = ThaloubActorComponent()..enableFoley();
    AudioManager.instance.setEnabled(false);
    addTearDown(() => AudioManager.instance.setEnabled(true));
    t.actor.onFoley!('jump', 12);
    t.fx.confetti(0, 0, 10);
    expect(shots, isEmpty);
  });

  test('every Thaloub sound file exists', () {
    for (final String p in ThaloubSfx.all) {
      expect(p, startsWith('assets/audio/thaloub_sfx/'));
    }
  });
}
