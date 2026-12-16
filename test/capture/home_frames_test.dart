import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/features/fatha_path/path_step_data.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';

/// Home captures (not part of the normal suite).
/// `HOME_OUT=<dir> flutter test test/capture/home_frames_test.dart`
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final String out = Platform.environment['HOME_OUT'] ?? '';

  Future<void> loadFonts() async {
    for (final (String family, String file) in <(String, String)>[
      ('Cairo', 'assets/fonts/Cairo.ttf'),
      ('NotoKufiArabic', 'assets/fonts/NotoKufiArabic.ttf'),
      ('MaterialIcons', '/Users/mostarlens/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'),
    ]) {
      final File f = File(file);
      if (f.existsSync()) {
        await (FontLoader(family)..addFont(Future<ByteData>.value(ByteData.sublistView(f.readAsBytesSync())))).load();
      }
    }
  }

  for (final (String name, Size size, double safe) in <(String, Size, double)>[
    ('iphone', const Size(874, 402), 62),
    ('ipad', const Size(1180, 820), 0),
  ]) {
    for (final int progress in <int>[0, 3, 9]) {
      testWidgets('home $name p$progress', (WidgetTester tester) async {
        if (out.isEmpty) {
          return;
        }
        await tester.runAsync(loadFonts);
        tester.view.physicalSize = size * 2;
        tester.view.devicePixelRatio = 2;
        tester.view.viewPadding = FakeViewPadding(left: safe * 2, right: safe * 2);
        tester.view.padding = FakeViewPadding(left: safe * 2, right: safe * 2);
        addTearDown(tester.view.reset);
        final ProgressRepository repo = ProgressRepository.qa(completedSteps: progress);
        final GlobalKey root = GlobalKey();
        await tester.pumpWidget(RepaintBoundary(key: root, child: OsratounaApp(progress: repo, home: const HomeScreen(forceReduceMotion: false))));
        await tester.pump();
        final BuildContext ctx = tester.element(find.byType(HomeScreen));
        await tester.runAsync(() async {
          for (final PathStepData s in RasamaPath.steps) {
            await precacheImage(AssetImage(s.artAsset), ctx);
          }
          await precacheImage(const AssetImage('assets/ui/path_cards/home/step_08_join_home.png'), ctx);
          await precacheImage(const AssetImage('assets/ui/path_cards/home/step_09_trail_home.png'), ctx);
        });
        await tester.pump(const Duration(milliseconds: 900));
        final RenderRepaintBoundary b = root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final ui.Image img = await b.toImage(pixelRatio: 1);
          final ByteData? d = await img.toByteData(format: ui.ImageByteFormat.png);
          File('$out/home_${name}_p$progress.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(d!.buffer.asUint8List());
        });
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
      });
    }
  }
}
