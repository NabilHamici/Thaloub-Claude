import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/engines/thaloob_run/run_world_paint.dart';
import 'package:osratouna_fatha/features/ra_run/ra_run_config.dart';

/// Key world positions for M2-C environment parity stills.
/// Moments map to the M2-C verification list (countdown → finish).
const List<({String id, double u, double tt, double sunset})> kMoments =
    <({String id, double u, double tt, double sunset})>[
  (id: '01_countdown', u: 0, tt: 1.2, sunset: 0),
  (id: '02_forest_run', u: 900, tt: 4.0, sunset: 0),
  (id: '03_first_obstacles', u: 1500, tt: 6.5, sunset: 0),
  (id: '04_detailed_env', u: 4200, tt: 14.0, sunset: 0),
  (id: '05_orbs_platform', u: 5000, tt: 17.0, sunset: 0),
  (id: '06_paper_pass', u: 7500, tt: 24.0, sunset: 0),
  (id: '07_approaching_finish', u: 11800, tt: 38.0, sunset: 0.55),
  (id: '08_finish_gate', u: 13300, tt: 42.0, sunset: 1.0),
];

Future<void> _writePng(String path, Image image) async {
  final ByteData? bytes =
      await image.toByteData(format: ImageByteFormat.png);
  expect(bytes, isNotNull);
  await File(path).writeAsBytes(bytes!.buffer.asUint8List());
  image.dispose();
}

double _sx(double foxX, double u, double w) =>
    foxX + RaRunConfig.dir * (w - u);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final FontLoader loader = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();
  });

  test('render M2-C runner environment PNGs at parity moments', () async {
    final Directory out = Directory('docs/m2c_frames/native');
    await out.create(recursive: true);

    final math.Random rng = math.Random(7);
    final List<RunAmbientP> ff = <RunAmbientP>[];
    final List<RunAmbientP> lv = <RunAmbientP>[];
    RunWorldPaint.ensureFireflies(ff, rng);
    RunWorldPaint.ensureLeaves(lv, rng);

    final List<RaRunObj> objs = buildRaLevel();
    final double foxX =
        RaRunConfig.dir < 0 ? RaRunConfig.foxX : 1280 - RaRunConfig.foxX;

    for (final ({String id, double u, double tt, double sunset}) m
        in kMoments) {
      final double sunset = m.sunset > 0
          ? m.sunset
          : ((m.u - RaRunConfig.paperW1 + 400) / 2200).clamp(0.0, 1.0);

      final PictureRecorder recorder = PictureRecorder();
      final Canvas canvas = Canvas(recorder);
      final RunWorldPaint paint = RunWorldPaint(canvas);

      paint.sky();
      paint.sunsetSky(sunset);
      paint.sunAndRays(m.tt, sunset);
      paint.forest(m.u, RaRunConfig.dir);
      paint.scenery(m.u, RaRunConfig.dir, m.tt);
      paint.lane(m.u, RaRunConfig.dir);
      paint.fireflies(ff, m.tt, m.u, RaRunConfig.dir);
      paint.sunsetOrange(sunset);
      paint.paperPass(
        m.u,
        RaRunConfig.dir,
        (double w) => _sx(foxX, m.u, w),
      );

      // Sample ribbon
      final List<({double w, double y, Color c})> rib =
          <({double w, double y, Color c})>[
        for (int i = 0; i < 40; i++)
          (
            w: m.u - i * 18,
            y: RaRunConfig.groundY + 6 - 105,
            c: RaRunConfig.ribColors[0],
          ),
      ];
      paint.drawRibbon(
        rib,
        RaRunConfig.groundY + 6 - 105,
        foxX,
        RaRunConfig.dir,
        (double w) => _sx(foxX, m.u, w),
      );

      for (final RaRunObj o in objs) {
        final double x = _sx(foxX, m.u, o.w);
        if (x < -400 || x > 1700) {
          continue;
        }
        if (o.kind == RaRunObjKind.plat) {
          paint.drawPlat(x, o.top, o.wid);
        } else if (o.kind == RaRunObjKind.sign) {
          paint.drawSign(x, o.text);
        }
      }
      for (final RaRunObj o in objs) {
        final double x = _sx(foxX, m.u, o.w);
        if (x < -400 || x > 1700) {
          continue;
        }
        if (kRaObstacles.containsKey(o.kind)) {
          paint.drawOb(o.kind.name, x, 0);
        } else if (o.kind == RaRunObjKind.coin && !o.done) {
          final double cyb = o.y + math.sin(m.tt * 4 + o.bob) * 5;
          paint.drawCoin(x, cyb, m.tt + o.bob);
        } else if (o.kind == RaRunObjKind.orb && !o.done) {
          final double by = o.y + math.sin(m.tt * 3 + o.bob) * 8;
          paint.drawOrb(x, by, m.tt);
        }
      }

      if (m.id.contains('finish')) {
        paint.drawGate(_sx(foxX, m.u, m.u + 400));
      }

      // Thaloub position marker (rig captured on simulator)
      canvas.drawCircle(
        Offset(foxX, RaRunConfig.groundY - 90),
        48,
        Paint()..color = const Color(0x88FF6844),
      );

      paint.leaves(lv, m.tt, m.u, RaRunConfig.dir);

      final Picture picture = recorder.endRecording();
      final Image image = await picture.toImage(1280, 720);
      picture.dispose();
      await _writePng('${out.path}/${m.id}.png', image);
    }

    expect(out.listSync().length, kMoments.length);
    expect(RaRunConfig.ribColors.first, const Color(0xFFFFC93C));
  });
}
