import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/engines/clip/clip_constants.dart';
import 'package:osratouna_fatha/engines/clip/clip_scene_paint.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_world.dart';
import 'package:osratouna_fatha/engines/ma_intro/ma_intro_paint.dart';
import 'package:osratouna_fatha/engines/paint/paint_art.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_world.dart';
import 'package:osratouna_fatha/engines/seen_clip/seen_stage_paint.dart';
import 'package:osratouna_fatha/engines/thaloob_run/run_world_paint.dart';
import 'package:osratouna_fatha/features/ra_run/ra_run_config.dart';

/// Background library capture (not part of the normal suite).
///
/// Run with `BG_OUT=docs/background_library flutter test test/capture/`.
/// Each environment is rendered by calling ONLY the game's own environment
/// painters, in the game's layer order, with the same parameters the game
/// passes; characters, targets, equipment and UI are simply never drawn.
/// No game code is changed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final String out = Platform.environment['BG_OUT'] ?? '';

  /// Two compositions per environment: the 1280×720 design stage (16:9) at
  /// 3× = 3840×2160, and the iPhone 17 Pro landscape stage (874×402 pt →
  /// 1565.4×720 world) at 2.5× = 3913×1800.
  const List<(String, double, double)> formats = <(String, double, double)>[
    ('', 1280, 3),
    ('_wide', 874 / 402 * 720, 2.5),
  ];

  final List<String> index = <String>[];

  Future<void> shoot(String step, String name, void Function(Canvas c, double w) paint) async {
    for (final (String suffix, double w, double scale) in formats) {
      final int pw = (w * scale).round(), ph = (720 * scale).round();
      final ui.PictureRecorder rec = ui.PictureRecorder();
      final Canvas c = Canvas(rec);
      c.scale(scale);
      c.clipRect(Rect.fromLTWH(0, 0, w, 720));
      paint(c, w);
      final ui.Image img = await rec.endRecording().toImage(pw, ph);
      final ByteData? b = await img.toByteData(format: ui.ImageByteFormat.png);
      final File f = File('$out/$step/$name$suffix.png')..createSync(recursive: true);
      f.writeAsBytesSync(b!.buffer.asUint8List());
      index.add('$step/$name$suffix.png\t${pw}x$ph');
    }
  }

  test('render the background library', () async {
    final FontLoader loader = FontLoader('Cairo')..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();

    // —— Step 1: «إِسْمَعْ رَ» (Ra listening clip) ——
    await shoot('step_01', 'intro_background', (Canvas c, double w) {
      final ClipScenePaint p = ClipScenePaint(c, stageW: w);
      p.background();
      c.save();
      c.translate(w * .5 - 640, 0);
      p.shapes(10, ClipCam());
      c.restore();
    });

    // —— Step 2: «لُعْبَة رَ» (Thaloub Run) — three environments along the run ——
    void run(Canvas c, double w, double u) {
      const double tt = 8;
      final double sunset = ((u - RaRunConfig.paperW1 + 400) / 2200).clamp(0.0, 1.0);
      final double foxX = w * (RaRunConfig.foxX / RaRunConfig.stage.width);
      double sx(double wx) => foxX + RaRunConfig.dir * (wx - u);
      final List<RunAmbientP> ff = <RunAmbientP>[], lv = <RunAmbientP>[];
      RunWorldPaint.ensureFireflies(ff, math.Random(1), stageW: w);
      RunWorldPaint.ensureLeaves(lv, math.Random(2), stageW: w);
      final RunWorldPaint p = RunWorldPaint(c, stageW: w, stageTop: 0, stageBottom: 720);
      p.sky();
      p.sunsetSky(sunset);
      p.sunAndRays(tt, sunset);
      p.forest(u, RaRunConfig.dir);
      p.scenery(u, RaRunConfig.dir, tt);
      p.lane(u, RaRunConfig.dir);
      p.fireflies(ff, tt, u, RaRunConfig.dir);
      p.sunsetOrange(sunset);
      p.paperPass(u, RaRunConfig.dir, sx);
      p.leaves(lv, tt, u, RaRunConfig.dir);
    }

    await shoot('step_02', 'gameplay_background_forest_day', (Canvas c, double w) => run(c, w, 2400));
    await shoot('step_02', 'gameplay_background_paper_notebook', (Canvas c, double w) => run(c, w, 8800));
    await shoot('step_02', 'gameplay_background_forest_sunset', (Canvas c, double w) => run(c, w, 14500));

    // —— Step 3: «إِسْمَعْ سَ» (Seen listening clip: the pond) ——
    await shoot('step_03', 'intro_background', (Canvas c, double w) {
      final Size s = Size(w, 720);
      final SeenLayout L = SeenLayout(w, 720);
      SeenStagePaint.sky(c, s, 10);
      SeenStagePaint.land(c, s, L);
      SeenStagePaint.pond(c, L, 10);
    });

    // —— Step 4: «لُعْبَة سَ» (Lantern Rooftops at Dusk) ——
    void roofs(Canvas c, double w, double scroll) {
      const double t = 10;
      final Size s = Size(w, 720);
      SaBalloonWorld.sky(c, s, t);
      SaBalloonWorld.far(c, s, scroll);
      SaBalloonWorld.mid(c, s, scroll, t);
      SaBalloonWorld.near(c, s, scroll);
      // Terraces and lantern strings exactly as the game lays them out
      // (the balloon tie-post, balloons and targets are left out).
      final double gap = w + 120, tw = 400;
      for (int k = -1; k <= 4; k++) {
        final double x = k * gap - scroll - 20;
        if (x > w || x + tw < 0) {
          continue;
        }
        SaBalloonWorld.terrace(c, s, x, t, width: tw);
        SaBalloonWorld.lanterns(c, x + 20, x + tw + 40, 150, t + k);
      }
    }

    await shoot('step_04', 'intro_and_gameplay_background_rooftop_terrace', (Canvas c, double w) => roofs(c, w, 0));
    await shoot('step_04', 'gameplay_background_flight_between_rooftops', (Canvas c, double w) => roofs(c, w, (w + 120) * .5));

    // —— Step 5: «إِسْمَعْ مَ» (the Sleeping Letter Machine's room) ——
    void room(Canvas c, double w, {required double glow, required double door}) {
      final MaIntroLayout L = MaIntroLayout(w, 720);
      MaIntroPaint.room(c, L, 10, glow: glow, doorOpen: door);
      MaIntroPaint.conveyor(c, L, 10, 0);
    }

    await shoot('step_05', 'intro_background_room_asleep', (Canvas c, double w) => room(c, w, glow: 0, door: 0));
    await shoot('step_05', 'intro_background_room_awake_gate_open', (Canvas c, double w) => room(c, w, glow: 1, door: 1));

    // —— Step 6: «لُعْبَة مَ» (the Letter Factory) — two halls ——
    void hall(Canvas c, double w, MaHall h) {
      const double t = 10, scroll = 2600;
      final Size s = Size(w, 720);
      MaFactoryWorld.back(c, s, h, scroll, t);
      MaFactoryWorld.mid(c, s, h, scroll, t);
      MaFactoryWorld.near(c, s, h, scroll, t);
      MaFactoryWorld.floorBelt(c, s, h, scroll);
      MaFactoryWorld.ceiling(c, s, h, scroll, t);
      MaFactoryWorld.lamps(c, s, h, scroll, t);
    }

    await shoot('step_06', 'gameplay_background_cube_hall', (Canvas c, double w) => hall(c, w, MaHall.cubes));
    await shoot('step_06', 'gameplay_background_fruit_hall', (Canvas c, double w) => hall(c, w, MaHall.fruit));

    // —— Step 7: «لُعْبَة التَّمْييز» (Thaloub's magic painting: the workshop) ——
    await shoot('step_07', 'intro_and_gameplay_background_workshop', (Canvas c, double w) {
      final PaintLayout L = PaintLayout(w, 720);
      PaintArt.workshop(c, L, 10);
      PaintArt.lanterns(c, L, 10);
      PaintArt.workshopFront(c, L, 10);
    });

    File('$out/_render_list.txt').writeAsStringSync('${index.join('\n')}\n');
  }, skip: out.isEmpty ? 'set BG_OUT to render the background library' : false);
}
