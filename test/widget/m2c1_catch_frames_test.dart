import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/engines/thaloob_run/run_world_paint.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_run_config.dart';

Future<void> _writePng(String path, Image image) async {
  final ByteData? bytes =
      await image.toByteData(format: ImageByteFormat.png);
  expect(bytes, isNotNull);
  await File(path).writeAsBytes(bytes!.buffer.asUint8List());
  image.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final FontLoader loader = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();
  });

  test('render M2-C.1 catch sequence PNGs', () async {
    final Directory out = Directory('docs/m2c1_frames/native');
    await out.create(recursive: true);

    final math.Random rng = math.Random(3);
    final List<RunAmbientP> ff = <RunAmbientP>[];
    final List<RunAmbientP> lv = <RunAmbientP>[];
    RunWorldPaint.ensureFireflies(ff, rng);
    RunWorldPaint.ensureLeaves(lv, rng);

    const double u = 5000;
    const double foxX = RaRunConfig.foxX; // RTL
    final double orbX = foxX;
    final double orbY = RaRunConfig.groundY - 255;

    Future<void> frame(String id, void Function(Canvas, RunWorldPaint) extra) async {
      final PictureRecorder recorder = PictureRecorder();
      final Canvas canvas = Canvas(recorder);
      final RunWorldPaint paint = RunWorldPaint(canvas);
      paint.sky();
      paint.sunAndRays(8, 0);
      paint.forest(u, RaRunConfig.dir);
      paint.scenery(u, RaRunConfig.dir, 8);
      paint.lane(u, RaRunConfig.dir);
      paint.fireflies(ff, 8, u, RaRunConfig.dir);
      paint.drawPlat(orbX, 170, 320);
      paint.drawOrb(orbX, orbY, 8);
      // Thaloub marker
      canvas.drawCircle(
        Offset(foxX, RaRunConfig.groundY - 90),
        48,
        Paint()..color = const Color(0x88FF6844),
      );
      extra(canvas, paint);
      paint.leaves(lv, 8, u, RaRunConfig.dir);
      final Picture picture = recorder.endRecording();
      final Image image = await picture.toImage(1280, 720);
      picture.dispose();
      await _writePng('${out.path}/$id.png', image);
    }

    await frame('01_before_collect', (_, __) {});
    await frame('02_contact', (Canvas c, _) {
      c.drawCircle(
        Offset(orbX, orbY),
        40,
        Paint()
          ..color = const Color(0x66FFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6,
      );
    });
    await frame('03_main_burst', (Canvas c, _) {
      final ({double scale, double rot, double opacity}) a =
          burstAnim(0.4); // ~peak of bIn
      c.save();
      c.translate(640, 290);
      c.rotate(a.rot);
      c.scale(a.scale);
      c.saveLayer(
        const Rect.fromLTWH(-200, -200, 400, 400),
        Paint()..color = Color.fromRGBO(255, 255, 255, a.opacity),
      );
      final Paint cloud = Paint()..color = const Color(0xFFFFFFFF);
      c.drawCircle(Offset.zero, 150, cloud);
      for (int i = 0; i < 16; i++) {
        final double ang = i / 16 * math.pi * 2;
        c.drawCircle(
          Offset(math.cos(ang) * 148, math.sin(ang) * 148),
          34.0 + (i % 3) * 5,
          cloud,
        );
      }
      c.restore();
      c.restore();
    });
    await frame('04_slot_fly', (Canvas c, _) {
      final Offset dest = ThaloobRunGame.slotCenter(0);
      final Offset p = Offset.lerp(
        Offset(orbX, orbY),
        dest,
        0.45,
      )!;
      final RRect card = RRect.fromRectAndRadius(
        Rect.fromCenter(center: p, width: 60, height: 66),
        const Radius.circular(16),
      );
      c.drawRRect(card, Paint()..color = const Color(0xFFFFFFFF));
    });
    await frame('05_return_run', (_, __) {});

    expect(out.listSync().length, 5);
  });
}
