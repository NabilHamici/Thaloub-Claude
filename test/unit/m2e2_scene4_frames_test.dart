import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/character/thaloob/thaloob_assets.dart';
import 'package:osratouna_fatha/character/thaloob/thaloob_rig.dart';
import 'package:osratouna_fatha/character/thaloob/thaloob_rig_painter.dart';
import 'package:osratouna_fatha/engines/clip/clip_constants.dart';
import 'package:osratouna_fatha/engines/clip/clip_easing.dart';
import 'package:osratouna_fatha/engines/clip/clip_scene_paint.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';

const String _dir = 'docs/m2e2_frames';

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
  g.particles.render(canvas);
  paint.introHome();
  paint.stingers(g.stingerQ);
  await _png(rec.endRecording(), g.worldWidth.round(), 720, name);
}

Future<void> _html(String name, double t, String pose, double jy) async {
  final ui.PictureRecorder rec = ui.PictureRecorder();
  final ui.Canvas canvas = ui.Canvas(rec);
  final ClipScenePaint paint = ClipScenePaint(canvas, stageW: 1280);
  paint.background();
  paint.shapes(t, ClipCam());
  paint.blob(t, 4);
  paint.letter(t, 4);
  paint.uiChrome(t);
  final ThaloobScene scene = ThaloobScene()
    ..heroFit = false
    ..x = 330
    ..y = 590
    ..u = 2
    ..jy = jy
    ..pose = pose
    ..view = 'front'
    ..facing = 1;
  final ThaloobJoints joints = ThaloobJoints();
  applyPose(pose, 0.4, joints, scene);
  paintThaloobRig(
    canvas,
    view: 'front',
    parts: renderParts('front', joints, scene),
  );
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

  test('M2-E.2 scene 4 frames and HTML success reference', () async {
    final RaClipGame g = RaClipGame(reduceMotion: true);
    g.worldWidth = 1560;

    g.debugPose(IntroPhase.scene4Turn, local: 0);
    await _native(g, '01_scene4_idle');

    g.debugPose(IntroPhase.scene4Turn, local: 0.4);
    await _native(g, '02_your_turn');

    g.debugPose(IntroPhase.scene4Letter, local: 0);
    await _native(g, '03_ra_pulse');

    g.debugPose(IntroPhase.scene4Letter, local: 0.22);
    await _native(g, '04_ra_ring');

    g.debugPose(IntroPhase.scene4Success, local: 0.18);
    expect(g.thaloob.performance, 'celebrate');
    await _native(g, '05_success_entrance');

    g.debugPose(IntroPhase.scene4Success, local: 2.8);
    expect(g.thaloob.actor.airborne, isFalse);
    await _native(g, '06_success_hold');

    g.debugPose(IntroPhase.slideOut, local: 2.8, slideK: 0.28);
    await _native(g, '07_exit_wipe');

    await _html('ref_html_your_turn', 12.8, 'point', 0);
    await _html(
      'ref_html_success',
      14.58,
      'celebrate',
      htmlSuccessJump(14.58 - 14.4),
    );

    expect(File('$_dir/01_scene4_idle.png').lengthSync(), greaterThan(1000));
    expect(File('$_dir/05_success_entrance.png').existsSync(), isTrue);
    expect(File('$_dir/07_exit_wipe.png').existsSync(), isTrue);
    expect(File('$_dir/ref_html_success.png').existsSync(), isTrue);
  });
}
