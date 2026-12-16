import 'package:flame/camera.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_runner_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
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
  });

  testWidgets('wide phone is full-bleed with expanded world', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(874 * 2, 402 * 2);
    tester.view.devicePixelRatio = 2;
    tester.view.padding = const FakeViewPadding(left: 59 * 2, right: 59 * 2);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);

    await tester.pumpWidget(
      const MaterialApp(home: RaRunnerScreen(reduceMotion: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final GameWidget<ThaloobRunGame> gw =
        tester.widget(find.byType(GameWidget<ThaloobRunGame>));
    final ThaloobRunGame wide = gw.game!;
    wide.pauseEngine();

    expect(find.byType(SafeArea), findsNothing);
    expect(wide.camera.viewport, isA<MaxViewport>());
    final Rect wideView = wide.camera.visibleWorldRect;
    final double wideZoom = wide.camera.viewfinder.zoom;
    expect(wide.canvasSize.x, closeTo(874, 2));
    expect(wide.canvasSize.y, closeTo(402, 2));
    expect(wideView.height, closeTo(720, 2));
    expect(wideView.width, greaterThan(1280));
    expect(wideView.width * wideZoom, closeTo(wide.canvasSize.x, 2));
    expect(wide.thaloob.size.x, closeTo(wide.worldWidth, 1));
    expect(wide.foxX, closeTo(wide.worldWidth * ThaloobRunGame.foxFrac, 1));
    final double centeredFox = (wide.worldWidth - 1280) / 2 + 930;
    expect((wide.foxX - centeredFox).abs(), greaterThan(15));
    expect(wide.safeInsets.left, closeTo(59, 1));
    expect(wide.safeInsets.right, closeTo(59, 1));
    expect(wide.safeWorld.left, greaterThan(0));
    expect(wide.hudBtnRadius * wideZoom * 2, greaterThanOrEqualTo(48 - 0.5));
  });

  testWidgets('16:9 landscape keeps design world 1280×720', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(640 * 2, 360 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: RaRunnerScreen(reduceMotion: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final GameWidget<ThaloobRunGame> gw =
        tester.widget(find.byType(GameWidget<ThaloobRunGame>));
    final ThaloobRunGame narrow = gw.game!;
    narrow.pauseEngine();

    expect(narrow.canvasSize.x, closeTo(640, 1));
    expect(narrow.canvasSize.y, closeTo(360, 1));
    expect(narrow.worldWidth, closeTo(1280, 2));
    expect(narrow.camera.visibleWorldRect.height, closeTo(720, 2));
    expect(narrow.thaloob.size.x, closeTo(1280, 2));
    expect(narrow.foxX, closeTo(1280 * ThaloobRunGame.foxFrac, 1));
  });
}
