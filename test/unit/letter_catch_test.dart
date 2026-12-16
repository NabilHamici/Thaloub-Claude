import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_run_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // Silence offline audio plugins in pure unit tests.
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
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugRunnerPlayHook =
        (String path, String channel) async {};
  });

  tearDown(() {
    AudioManager.instance.resetSessionForTest();
  });

  test('burstAnim follows HTML bIn keyframe envelope', () {
    final ({double scale, double rot, double opacity}) a0 = burstAnim(0);
    expect(a0.scale, closeTo(0.1, 0.02));
    expect(a0.opacity, 1);

    final ({double scale, double rot, double opacity}) peak =
        burstAnim(1.9 * 0.16);
    expect(peak.scale, closeTo(1.12, 0.05));

    final ({double scale, double rot, double opacity}) mid = burstAnim(1.0);
    expect(mid.scale, closeTo(1.0, 0.02));
    expect(mid.opacity, 1);

    final ({double scale, double rot, double opacity}) end = burstAnim(1.9);
    expect(end.scale, closeTo(0.2, 0.05));
    expect(end.opacity, closeTo(0, 0.05));
  });

  test('orb collect starts catch FX and resumes run after freeze', () async {
    final ThaloobRunGame g = ThaloobRunGame(reduceMotion: true);
    await g.onLoad();
    g.start();
    // Grounded at cy0 height so collect works without leap pose.
    g.state = 'run';
    g.spMul = 1;
    g.u = 5000;
    g.h = 0;
    g.grounded = true;
    g.vh = 0;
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
    g.debugRunPose();

    g.update(0.016);
    expect(g.collected, 1);
    expect(g.freeze, greaterThan(1.5));
    expect(g.burstT, greaterThanOrEqualTo(0));
    expect(g.flies, isNotEmpty);
    expect(g.slots[0], isFalse); // fills when fly completes
    expect(g.isCatching, isTrue);
    expect(g.thaloob.performance, 'runner');

    // reduceMotion halves dt → need ≥0.65 / 0.01 = 65 frames for fly.
    for (int i = 0; i < 80; i++) {
      g.grounded = true;
      g.h = 0;
      g.vh = 0;
      g.update(0.02);
    }
    expect(g.slots[0], isTrue);
    expect(g.flies, isEmpty);

    for (int i = 0; i < 200; i++) {
      g.grounded = true;
      g.h = 0;
      g.vh = 0;
      g.update(0.02);
    }
    expect(g.freeze, lessThanOrEqualTo(0));
    expect(g.isCatching, isFalse);
    expect(g.burstT, -1);
    expect(g.thaloob.performance, 'runner');
  });

  test('three orbs each trigger catch without stacking burst forever', () async {
    final ThaloobRunGame g = ThaloobRunGame(reduceMotion: true);
    await g.onLoad();
    g.start();
    g.state = 'run';
    g.spMul = 1;
    g.debugRunPose();

    for (int n = 1; n <= 3; n++) {
      g.u = 1000.0 * n;
      g.h = 0;
      g.grounded = true;
      g.vh = 0;
      g.objs
        ..clear()
        ..add(
          RaRunObj(
            kind: RaRunObjKind.orb,
            w: g.u,
            y: RaRunConfig.groundY - 100,
            bob: 0,
          ),
        );
      g.update(0.016);
      expect(g.collected, n, reason: 'collect #$n');
      expect(g.burstT, greaterThanOrEqualTo(0));
      expect(g.flies, isNotEmpty);
      for (int i = 0; i < 80; i++) {
        g.grounded = true;
        g.h = 0;
        g.vh = 0;
        g.update(0.02);
      }
      expect(g.slots[n - 1], isTrue, reason: 'slot $n filled after fly');
      g.freeze = 0;
      g.burstT = -1;
      g.catchLeaves.clear();
    }
    expect(g.collected, 3);
    expect(g.slots.where((bool s) => s).length, 3);
  });

  test('slotCenter matches HUD layout used by slotFly', () {
    expect(ThaloobRunGame.slotCenter(0), const Offset(560, 47));
    expect(ThaloobRunGame.slotCenter(1), const Offset(634, 47));
    expect(ThaloobRunGame.slotCenter(2), const Offset(708, 47));
  });
}
