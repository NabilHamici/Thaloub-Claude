import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_run_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AudioManager audio;
  late List<({String path, String channel})> plays;

  void mockChannels() {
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
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (MethodCall call) async => '/tmp',
    );
  }

  setUp(() {
    mockChannels();
    audio = AudioManager.instance;
    audio.resetSessionForTest();
    plays = <({String path, String channel})>[];
    audio.debugRunnerPlayHook = (String path, String channel) async {
      plays.add((path: path, channel: channel));
    };
  });

  tearDown(() {
    audio.resetSessionForTest();
  });

  Future<ThaloobRunGame> readyGame() async {
    final ThaloobRunGame g = ThaloobRunGame(reduceMotion: false);
    await g.onLoad();
    g.started = true;
    return g;
  }

  void forceRun(ThaloobRunGame g) {
    g.started = true;
    g.state = 'run';
    g.spMul = 1;
    g.h = 0;
    g.vh = 0;
    g.grounded = true;
    g.freeze = 0;
    g.stumbleT = 0;
    if (g.thaloob.performance != 'runner') {
      g.debugRunPose();
    }
  }

  test('orb collect plays LetterRA once; coin does not', () async {
    final ThaloobRunGame g = await readyGame();
    forceRun(g);
    g.u = 5000;
    g.objs
      ..clear()
      ..add(
        RaRunObj(
          kind: RaRunObjKind.orb,
          w: 5000,
          y: RaRunConfig.groundY - 100,
          bob: 0,
        ),
      );

    g.update(0.016);
    expect(g.collected, 1);
    expect(
      plays.where((e) => e.channel == 'letter').map((e) => e.path).toList(),
      <String>[RunnerAudio.letterRa],
    );
    expect(audio.runnerLetterPlayCount, 1);

    g.update(0.016);
    expect(audio.runnerLetterPlayCount, 1);

    plays.clear();
    g.u = 6000;
    g.objs
      ..clear()
      ..add(
        RaRunObj(
          kind: RaRunObjKind.coin,
          w: 6000,
          y: RaRunConfig.groundY - 100,
          bob: 0,
        ),
      );
    g.freeze = 0;
    g.update(0.016);
    expect(g.coins, 1);
    expect(plays.where((e) => e.channel == 'letter'), isEmpty);
    expect(audio.runnerLetterPlayCount, 1);
  });

  test('background music starts once on run entry and stops on exit', () async {
    final ThaloobRunGame g = await readyGame();
    expect(plays.where((e) => e.channel == 'music'), isEmpty);

    g.debugEnterRun();
    await Future<void>.delayed(Duration.zero);
    expect(g.state, 'run');
    expect(audio.runnerMusicStartCount, 1);
    expect(
      plays.where((e) => e.channel == 'music').map((e) => e.path).toList(),
      <String>[RunnerAudio.backgroundMusic],
    );

    g.debugEnterRun();
    g.debugEnterRun();
    for (int i = 0; i < 30; i++) {
      g.update(0.016);
    }
    expect(audio.runnerMusicStartCount, 1);

    g.lifecycleStateChange(AppLifecycleState.paused);
    await Future<void>.delayed(Duration.zero);
    expect(audio.runnerMusicPausedForTest, isTrue);

    g.lifecycleStateChange(AppLifecycleState.resumed);
    await Future<void>.delayed(Duration.zero);
    expect(audio.runnerMusicPausedForTest, isFalse);

    g.stopRunnerAudio();
    expect(audio.runnerMusicActiveForTest, isFalse);
    expect(audio.runnerMusicStartCount, 1);
  });

  test('footsteps follow run cadence and stop for jump, freeze, victory',
      () async {
    final ThaloobRunGame g = await readyGame();
    forceRun(g);
    // Footsteps come from real foot plants of the gait (the gait runs at
    // the scroll speed, ~1.8 strides/s → several plants in one second).
    for (int i = 0; i < 60; i++) {
      forceRun(g);
      g.update(1 / 60);
    }
    expect(audio.runnerFootPlayCount, greaterThan(2));
    expect(
      plays.where((e) => e.channel == 'foot').every(
            (e) => e.path == RunnerAudio.footSteps,
          ),
      isTrue,
    );

    final int afterRun = audio.runnerFootPlayCount;
    for (int i = 0; i < 30; i++) {
      g.started = true;
      g.state = 'run';
      g.grounded = false;
      g.h = 180;
      g.vh = 400;
      g.freeze = 0;
      g.update(1 / 60);
      expect(g.thaloob.actor.airborne, isTrue);
    }
    expect(audio.runnerFootPlayCount, afterRun);

    forceRun(g);
    g.update(1 / 60);
    final int beforeFreeze = audio.runnerFootPlayCount;
    for (int i = 0; i < 30; i++) {
      forceRun(g);
      g.freeze = 1.0;
      g.update(1 / 60);
    }
    expect(audio.runnerFootPlayCount, beforeFreeze);

    final int beforeEnd = audio.runnerFootPlayCount;
    for (int i = 0; i < 30; i++) {
      g.state = 'end';
      g.grounded = true;
      g.freeze = 0;
      g.update(1 / 60);
    }
    expect(audio.runnerFootPlayCount, beforeEnd);
  });

  test('footstep busy gate prevents overlapping plays', () async {
    audio.debugHoldFootBusy = true;
    await audio.playRunnerFootstep();
    await audio.playRunnerFootstep();
    await audio.playRunnerFootstep();
    expect(audio.runnerFootPlayCount, 1);
    audio.stopRunnerFootsteps();
    await audio.playRunnerFootstep();
    expect(audio.runnerFootPlayCount, 2);
  });

  test('paper section requires exactly two coin arcs; quota unchanged', () {
    final List<RaRunObj> level = buildRaLevel();
    final List<RaRunObj> coins =
        level.where((RaRunObj o) => o.kind == RaRunObjKind.coin).toList();
    expect(coins.length, 10);
    expect(RaRunConfig.paperArcCount, 2);
    expect(RaRunConfig.quota, 3);
    expect(level.where((RaRunObj o) => o.kind == RaRunObjKind.orb).length, 3);
    expect(coins.where((RaRunObj o) => o.w >= 7900 && o.w < 8210), isEmpty);
    expect(coins.where((RaRunObj o) => o.w >= 9700 && o.w < 10010), isEmpty);
    expect(coins.where((RaRunObj o) => o.w >= 10375 && o.w < 10700), isEmpty);
  });
}
