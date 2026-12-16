import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';
import 'package:osratouna_fatha/engines/common/design_camera.dart';
import 'package:osratouna_fatha/engines/common/game_design_stage.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_clip_screen.dart';
import 'package:osratouna_fatha/features/ra_run/ra_run_config.dart';
import 'package:osratouna_fatha/features/ra_run/ra_runner_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpAt(
    WidgetTester tester,
    Size logical,
    Widget home,
  ) async {
    tester.view.physicalSize = Size(logical.width * 3, logical.height * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: home));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('RaClipScreen is full-bleed MaxViewport (no contain stage)', (
    WidgetTester tester,
  ) async {
    await pumpAt(
      tester,
      const Size(874, 402),
      const RaClipScreen(reduceMotion: true),
    );
    expect(find.byType(GameDesignStage), findsNothing);
    expect(find.byType(GameWidget<RaClipGame>), findsOneWidget);
    expect(find.byType(SafeArea), findsNothing);
    final GameWidget<RaClipGame> gw =
        tester.widget(find.byType(GameWidget<RaClipGame>));
    expect(gw.game!.camera.viewport, isA<MaxViewport>());
    expect(gw.game!.worldWidth, greaterThan(1280));
  });

  testWidgets('RaRunnerScreen is full-bleed with MaxViewport (no SafeArea)', (
    WidgetTester tester,
  ) async {
    await pumpAt(
      tester,
      const Size(874, 402),
      const RaRunnerScreen(reduceMotion: true),
    );
    expect(find.byType(GameDesignStage), findsNothing);
    expect(find.byType(GameWidget<ThaloobRunGame>), findsOneWidget);
    expect(find.byType(SafeArea), findsNothing);
    final GameWidget<ThaloobRunGame> gw =
        tester.widget(find.byType(GameWidget<ThaloobRunGame>));
    expect(gw.game!.camera.viewport, isA<MaxViewport>());
  });

  testWidgets('RaRunnerScreen expands world width on wide phone under notch', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(874 * 3, 402 * 3);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(
      left: 59 * 3,
      right: 59 * 3,
      top: 0,
      bottom: 0,
    );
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
    final ThaloobRunGame game = gw.game!;
    final double zoom = game.camera.viewfinder.zoom;

    // Full screen 874×402 is the canvas (world ignores safe area).
    expect(game.camera.viewport, isA<MaxViewport>());
    expect(game.canvasSize.x, closeTo(874, 2));
    expect(game.canvasSize.y, closeTo(402, 2));
    // Single scale: zoom = H/720, worldWidth = W/zoom.
    expect(zoom, closeTo(402 / 720, 0.001));
    expect(game.worldWidth, closeTo(874 / zoom, 1));
    expect(game.worldWidth, greaterThan(RaRunConfig.stage.width));
    expect(
      game.foxX,
      closeTo(game.worldWidth * ThaloobRunGame.foxFrac, 1),
    );
    // A 160-unit log must be ~87 logical px (not ~170).
    expect(160 * zoom, closeTo(160 * 402 / 720, 0.5));
    expect(160 * zoom, lessThan(100));
    expect(game.thaloob.size.x, closeTo(game.worldWidth, 1));
    expect(game.safeInsets.left, closeTo(59, 1));
    // Components live under world so the zoom actually applies.
    expect(game.thaloob.parent, same(game.world));
  });

  testWidgets('RaRunnerScreen height-locks on exact 16:9 landscape', (
    WidgetTester tester,
  ) async {
    await pumpAt(
      tester,
      const Size(640, 360),
      const RaRunnerScreen(reduceMotion: true),
    );
    final GameWidget<ThaloobRunGame> gw =
        tester.widget(find.byType(GameWidget<ThaloobRunGame>));
    expect(gw.game!.canvasSize.x, closeTo(640, 1));
    expect(gw.game!.canvasSize.y, closeTo(360, 1));
    expect(gw.game!.camera.viewfinder.zoom, closeTo(360 / 720, 0.001));
    expect(gw.game!.worldWidth, closeTo(RaRunConfig.stage.width, 2));
    expect(
      gw.game!.camera.visibleWorldRect.height,
      closeTo(RaRunConfig.stage.height, 2),
    );
  });

  testWidgets('ThaloobRunGame camera fills a wide canvas', (
    WidgetTester tester,
  ) async {
    final ThaloobRunGame game = ThaloobRunGame(reduceMotion: true);
    await pumpAt(
      tester,
      const Size(874, 402),
      Scaffold(body: GameWidget<ThaloobRunGame>(game: game)),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(game.camera.viewport, isA<MaxViewport>());
    expect(game.camera.viewfinder.anchor, Anchor.topLeft);
    final double zoom = runnerZoomFor(const Size(874, 402));
    expect(game.camera.viewfinder.zoom, closeTo(zoom, 0.001));

    final Rect visible = game.camera.visibleWorldRect;
    expect(visible.left, closeTo(0, 1));
    expect(visible.top, closeTo(0, 1));
    expect(visible.height, closeTo(RaRunConfig.stage.height, 2));
    expect(visible.width, closeTo(874 / zoom, 2));
    expect(game.thaloob.size.x, closeTo(visible.width, 1));
    expect(game.thaloob.parent, same(game.world));
    final double mushX = game.sx(1500);
    expect(mushX, lessThan(game.foxX));
    expect(mushX, greaterThan(-game.worldWidth));
  });

  testWidgets('RaClipGame expands world width on wide landscape', (
    WidgetTester tester,
  ) async {
    final RaClipGame game = RaClipGame(reduceMotion: true);
    await pumpAt(
      tester,
      const Size(874, 402),
      Scaffold(body: GameWidget<RaClipGame>(game: game)),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(game.camera.viewport, isA<MaxViewport>());
    expect(game.camera.viewfinder.zoom, closeTo(402 / 720, 0.001));
    expect(game.worldWidth, closeTo(874 / (402 / 720), 2));
    expect(game.midX, closeTo(game.worldWidth * 0.5, 1));
  });

  testWidgets('GameDesignStage contain-fits without stretching', (
    WidgetTester tester,
  ) async {
    await pumpAt(
      tester,
      const Size(1000, 400),
      const GameDesignStage(
        child: ColoredBox(color: Color(0xFFFF0000)),
      ),
    );

    final Size design = GameDesignStage.designSize;
    final double scale = 400 / design.height;
    final double fittedW = design.width * scale;
    final double fittedH = design.height * scale;
    expect(fittedW, lessThanOrEqualTo(1000));
    expect(fittedH, closeTo(400, 0.5));
    expect(fittedW / fittedH, closeTo(design.width / design.height, 0.01));
  });

  test('runnerZoomFor fits height on wide and width on tall', () {
    final double wideZ = runnerZoomFor(const Size(874, 402));
    expect(wideZ, closeTo(402 / 720, 0.001));
    final Size wideWorld = runnerWorldSize(const Size(874, 402));
    expect(wideWorld.height, closeTo(720, 0.5));
    expect(wideWorld.width, greaterThan(1280));
    // 160 design units → ~89 logical px at this zoom (not ~170).
    expect(160 * wideZ, closeTo(89.3, 1));

    final double tallZ = runnerZoomFor(const Size(1024, 768));
    expect(tallZ, closeTo(1024 / 1280, 0.001));
    final Size tallWorld = runnerWorldSize(const Size(1024, 768));
    expect(tallWorld.width, closeTo(1280, 0.5));
    expect(tallWorld.height, greaterThan(720));
  });
}
