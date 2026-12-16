import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/engines/thaloob_run/run_world_paint.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_run_config.dart';
import 'package:osratouna_fatha/features/ra_run/ra_runner_screen.dart';

Future<void> _writePng(String path, ui.Image image) async {
  final ByteData? bytes =
      await image.toByteData(format: ui.ImageByteFormat.png);
  expect(bytes, isNotNull);
  await File(path).writeAsBytes(bytes!.buffer.asUint8List());
  image.dispose();
}

double _sx(double foxX, double u, double w) =>
    foxX + RaRunConfig.dir * (w - u);

Future<void> _paintWorldFrame({
  required String path,
  required double stageW,
  required double u,
  required double tt,
  required double sunset,
  bool showBurst = false,
  bool showOrb = false,
  bool showGate = false,
  bool countdown = false,
}) async {
  final math.Random rng = math.Random(11);
  final List<RunAmbientP> ff = <RunAmbientP>[];
  final List<RunAmbientP> lv = <RunAmbientP>[];
  RunWorldPaint.ensureFireflies(ff, rng, stageW: stageW);
  RunWorldPaint.ensureLeaves(lv, rng, stageW: stageW);

  final double foxX = stageW * (RaRunConfig.foxX / RaRunConfig.stage.width);
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final ui.Canvas canvas = ui.Canvas(recorder);
  final RunWorldPaint paint = RunWorldPaint(canvas, stageW: stageW);

  paint.sky();
  paint.sunsetSky(sunset);
  paint.sunAndRays(tt, sunset);
  paint.forest(u, RaRunConfig.dir);
  paint.scenery(u, RaRunConfig.dir, tt);
  paint.lane(u, RaRunConfig.dir);
  paint.fireflies(ff, tt, u, RaRunConfig.dir);
  paint.sunsetOrange(sunset);
  paint.paperPass(u, RaRunConfig.dir, (double w) => _sx(foxX, u, w));

  if (showOrb) {
    final double ox = _sx(foxX, u, 5000);
    paint.drawPlat(ox, 170, 320);
    paint.drawOrb(ox, RaRunConfig.groundY - 255, tt);
  }
  if (showGate) {
    paint.drawGate(_sx(foxX, u, u + 420));
  }

  canvas.drawCircle(
    Offset(foxX, RaRunConfig.groundY - 90),
    48,
    ui.Paint()..color = const Color(0x88FF6844),
  );

  if (countdown) {
    final ui.ParagraphBuilder b = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        textAlign: TextAlign.center,
        fontFamily: 'Cairo',
        fontSize: 120,
        fontWeight: FontWeight.w900,
      ),
    )
      ..pushStyle(
        ui.TextStyle(
          color: const Color(0xFFFFFFFF),
          fontFamily: 'Cairo',
          fontSize: 120,
          fontWeight: FontWeight.w900,
        ),
      )
      ..addText('٢');
    final ui.Paragraph p = b.build()
      ..layout(const ui.ParagraphConstraints(width: 400));
    canvas.drawParagraph(p, Offset(stageW * 0.5 - p.width / 2, 200));
  }

  if (showBurst) {
    canvas.save();
    canvas.translate(stageW * 0.5, 290);
    canvas.drawCircle(
      Offset.zero,
      150,
      ui.Paint()..color = const Color(0xFFFFFFFF),
    );
    canvas.restore();
  }

  paint.leaves(lv, tt, u, RaRunConfig.dir);

  // Outer border so comparison docs show full canvas bounds.
  canvas.drawRect(
    Rect.fromLTWH(0, 0, stageW, 720),
    ui.Paint()
      ..color = const Color(0x33000000)
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 4,
  );

  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(stageW.round(), 720);
  picture.dispose();
  await _writePng(path, image);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final FontLoader loader = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();
  });

  test('render M2-C.2 full-width world frames (wide + narrow)', () async {
    final Directory out = Directory('docs/m2c2_frames/native');
    await out.create(recursive: true);

    // iPhone 17 Pro landscape safe-ish aspect ≈ 19.5:9 → ~1560×720
    const double wideW = 1560;
    // Exact 16:9 reference
    const double narrowW = 1280;

    final List<
        ({
          String id,
          double u,
          double tt,
          double sunset,
          bool orb,
          bool gate,
          bool burst,
          bool count
        })> moments = <
        ({
          String id,
          double u,
          double tt,
          double sunset,
          bool orb,
          bool gate,
          bool burst,
          bool count
        })>[
      (
        id: '01_countdown',
        u: 0,
        tt: 1.2,
        sunset: 0,
        orb: false,
        gate: false,
        burst: false,
        count: true
      ),
      (
        id: '02_forest_run',
        u: 900,
        tt: 4.0,
        sunset: 0,
        orb: false,
        gate: false,
        burst: false,
        count: false
      ),
      (
        id: '03_letter_collect',
        u: 5000,
        tt: 17.0,
        sunset: 0,
        orb: true,
        gate: false,
        burst: true,
        count: false
      ),
      (
        id: '04_finish_gate',
        u: 13300,
        tt: 42.0,
        sunset: 1.0,
        orb: false,
        gate: true,
        burst: false,
        count: false
      ),
    ];

    for (final moment in moments) {
      await _paintWorldFrame(
        path: '${out.path}/wide_${moment.id}.png',
        stageW: wideW,
        u: moment.u,
        tt: moment.tt,
        sunset: moment.sunset,
        showOrb: moment.orb,
        showGate: moment.gate,
        showBurst: moment.burst,
        countdown: moment.count,
      );
      await _paintWorldFrame(
        path: '${out.path}/narrow_${moment.id}.png',
        stageW: narrowW,
        u: moment.u,
        tt: moment.tt,
        sunset: moment.sunset,
        showOrb: moment.orb,
        showGate: moment.gate,
        showBurst: moment.burst,
        countdown: moment.count,
      );
    }

    expect(File('${out.path}/wide_02_forest_run.png').existsSync(), isTrue);
    expect(File('${out.path}/narrow_02_forest_run.png').existsSync(), isTrue);
  });

  testWidgets('RaRunnerScreen expands world width on iPhone-like landscape', (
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
    expect(game.worldWidth, greaterThan(1280));
    expect(game.camera.visibleWorldRect.height, closeTo(720, 2));
    expect(
      game.foxX,
      closeTo(game.worldWidth * ThaloobRunGame.foxFrac, 1),
    );
  });
}
