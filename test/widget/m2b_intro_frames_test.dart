import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/engines/clip/clip_constants.dart';
import 'package:osratouna_fatha/engines/clip/clip_particles.dart';
import 'package:osratouna_fatha/engines/clip/clip_scene_paint.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';

const List<double> kTimes = <double>[
  0.5,
  1.3,
  2.0,
  3.3,
  3.7,
  5.4,
  6.2,
  7.0,
  8.55,
  9.1,
  9.5,
  10.5,
  11.6,
  12.0,
  14.4,
  15.6,
];

Future<void> _writePng(String path, ui.Image image) async {
  final ByteData? bytes =
      await image.toByteData(format: ui.ImageByteFormat.png);
  expect(bytes, isNotNull);
  await File(path).writeAsBytes(bytes!.buffer.asUint8List());
  image.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final FontLoader loader = FontLoader('Cairo')
      ..addFont(
        rootBundle.load('assets/fonts/Cairo.ttf'),
      );
    await loader.load();
  });

  test('render M2-B intro scene PNGs at parity timestamps', () async {
    final Directory out = Directory('docs/m2b_frames/native');
    await out.create(recursive: true);

    final RaClipGame logic = RaClipGame(reduceMotion: true);
    final ClipParticles parts = ClipParticles();

    for (final double t in kTimes) {
      logic.seek(t);
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final ui.Canvas canvas = ui.Canvas(recorder);
      final ClipScenePaint p = ClipScenePaint(canvas);
      p.background();
      p.shapes(t, logic.cam);
      p.applyCamera(logic.cam, () {
        final int sh = logic.shotOf(t);
        p.blob(t, sh);
        p.letter(t, sh);
        p.fruitAndWord(t, sh);
        p.wavesAndToken(t, sh);
        // Pose marker (Thaloob SVG captured separately on simulator).
        final ui.Paint mark = ui.Paint()..color = const ui.Color(0x88FF6844);
        canvas.drawCircle(
          ui.Offset(logic.thaloob.worldX, logic.thaloob.worldGround - 80),
          40 * logic.thaloob.worldU,
          mark,
        );
        parts.render(canvas);
      });
      p.uiChrome(t);
      p.stingers(logic.stingerQ);

      final ui.Picture picture = recorder.endRecording();
      final ui.Image image = await picture.toImage(1280, 720);
      picture.dispose();
      final String name = t.toStringAsFixed(2).replaceAll('.', '_');
      await _writePng('${out.path}/t_${name}s.png', image);
    }

    expect(out.listSync().length, kTimes.length);
    expect(ClipConst.shapes.length, 14);
  });
}
