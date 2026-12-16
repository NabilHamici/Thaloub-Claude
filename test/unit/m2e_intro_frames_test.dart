import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/character/thaloob/thaloob_assets.dart';
import 'package:osratouna_fatha/engines/clip/clip_constants.dart';
import 'package:osratouna_fatha/engines/clip/clip_scene_paint.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';

const String _dir = 'docs/m2e1_frames';

Future<void> _png(ui.Picture picture, int w, int h, String name) async {
  final ui.Image image = await picture.toImage(w, h);
  picture.dispose();
  final ByteData? bytes =
      await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  final File file = File('$_dir/$name.png');
  await file.parent.create(recursive: true);
  await file.writeAsBytes(bytes!.buffer.asUint8List());
}

Future<void> _native(RaClipGame g, String name) async {
  final ui.PictureRecorder rec = ui.PictureRecorder();
  final ui.Canvas canvas = ui.Canvas(rec);
  final ClipScenePaint paint = ClipScenePaint(canvas, stageW: g.worldWidth);
  paint.background();
  canvas.save();
  canvas.translate(g.midX - 640, 0);
  paint.shapes(g.decorT, ClipCam());
  canvas.restore();
  g.renderDirector(canvas);
  g.thaloob.render(canvas);
  paint.introHome();
  paint.stingers(g.stingerQ);
  await _png(rec.endRecording(), g.worldWidth.round(), 720, name);
}

Future<void> _html(String name, void Function(ClipScenePaint paint) draw) async {
  final ui.PictureRecorder rec = ui.PictureRecorder();
  final ui.Canvas canvas = ui.Canvas(rec);
  final ClipScenePaint paint = ClipScenePaint(canvas, stageW: 1280);
  paint.background();
  draw(paint);
  await _png(rec.endRecording(), 1280, 720, name);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final FontLoader loader = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();
    await ThaloobAssets.preloadAll();
  });

  test('M2-E.1 intro frames and HTML reference', () async {
    final RaClipGame g = RaClipGame(reduceMotion: true);
    g.worldWidth = 1560;

    g.debugPose(IntroPhase.scene1Walk, local: 0.45);
    await _native(g, '01_entrance_stinger');

    g.debugPose(IntroPhase.scene1Walk, local: 1.5);
    await _native(g, '02_walk_no_voice');

    g.debugPose(IntroPhase.scene1Present, local: 0);
    await _native(g, '03_wave_this_is_letter');

    g.debugPose(IntroPhase.slideTo2, slideK: 0.22);
    await _native(g, '04a_slide_1_to_2_enter');

    g.debugPose(IntroPhase.slideTo2, slideK: 0.46);
    await _native(g, '04_slide_1_to_2');

    g.debugPose(IntroPhase.slideTo2, slideK: 0.85);
    await _native(g, '04b_slide_1_to_2_leave');

    g.debugPose(IntroPhase.scene2Says, local: 0);
    await _native(g, '05_says_ra_pulse');

    g.debugPose(IntroPhase.scene2Letter, local: 0);
    await _native(g, '06_letter_ra_1');

    g.debugPose(IntroPhase.scene2Letter, local: 0.16);
    await _native(g, '07_letter_ra_2');

    g.debugPose(IntroPhase.scene2Letter, local: 0.32);
    await _native(g, '08_letter_ra_3');

    g.debugPose(IntroPhase.slideTo3, slideK: 0.46);
    await _native(g, '09_slide_2_to_3');

    g.debugPose(IntroPhase.scene3Voice, local: 0);
    await _native(g, '10_rasama_lead_pulse');

    g.debugPose(IntroPhase.scene3Voice, local: 0.18);
    await _native(g, '10b_rasama_lead_ring');

    g.debugPose(IntroPhase.scene3Hold, local: 1.6);
    await _native(g, '11_rasama_after_audio');

    await _html('ref_html_letter_pulse', (ClipScenePaint p) {
      p.letter(5.5, 2);
    });
    await _html('ref_html_word_pulse', (ClipScenePaint p) {
      p.fruitAndWord(9.55, 3);
    });
    await _html('ref_html_stinger', (ClipScenePaint p) {
      p.stingers(0.55);
    });

    expect(File('$_dir/03_wave_this_is_letter.png').lengthSync(),
        greaterThan(1000));
    expect(File('$_dir/10_rasama_lead_pulse.png').existsSync(), isTrue);
    expect(File('$_dir/ref_html_stinger.png').existsSync(), isTrue);
  });
}
