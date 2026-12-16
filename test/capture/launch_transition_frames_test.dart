import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/design_system/design_system.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/fatha_path/path_step_data.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_step_card.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';

/// Frame strip of the adventure launch (not part of the normal suite).
///
/// `LAUNCH_OUT=<dir> flutter test test/capture/launch_transition_frames_test.dart`
/// writes the path screen, then the entry at fixed times, for several cards.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final String out = Platform.environment['LAUNCH_OUT'] ?? '';

  Future<void> loadFonts() async {
    for (final (String family, String file) in <(String, String)>[
      ('Cairo', 'assets/fonts/Cairo.ttf'),
      ('NotoKufiArabic', 'assets/fonts/NotoKufiArabic.ttf'),
      ('MaterialIcons', '/Users/mostarlens/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'),
    ]) {
      final File f = File(file);
      if (!f.existsSync()) {
        continue;
      }
      final FontLoader l = FontLoader(family)..addFont(Future<ByteData>.value(ByteData.sublistView(f.readAsBytesSync())));
      await l.load();
    }
  }

  Future<void> shot(WidgetTester tester, GlobalKey key, String name) async {
    final RenderRepaintBoundary b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final ui.Image img = await b.toImage(pixelRatio: 1);
      final ByteData? d = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/$name.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(d!.buffer.asUint8List());
    });
  }

  for (final int step in <int>[0, 3, 7]) {
    testWidgets('launch frames step ${step + 1}', (WidgetTester tester) async {
      if (out.isEmpty) {
        return;
      }
      await tester.runAsync(loadFonts);
      tester.view.physicalSize = const Size(874 * 2, 402 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final GlobalKey root = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: root,
        child: OsratounaApp(home: AdventurePathScreen(initialProgress: step, forceReduceMotion: false)),
      ));
      await tester.pump();
      final BuildContext ctx = tester.element(find.byType(AdventurePathScreen));
      await tester.runAsync(() async {
        for (final PathStepData s in RasamaPath.steps) {
          await precacheImage(AssetImage(s.artAsset), ctx);
        }
      });
      await tester.pump(const Duration(milliseconds: 800));
      await shot(tester, root, 'step${step + 1}/00_path');
      final Finder card = find.byWidgetPredicate((Widget w) => w is PathStepCard && w.step.id == step + 1);
      await tester.tap(card);
      int ms = 0;
      for (final int at in <int>[60, 160, 260, 360, 480, 640, 900, 1150, 1300, 1450, 1600]) {
        await tester.pump(Duration(milliseconds: at - ms));
        ms = at;
        await shot(tester, root, 'step${step + 1}/${at.toString().padLeft(4, '0')}ms');
      }
      // Leave the activity: reverse transition back to the path.
      Navigator.of(tester.element(find.byType(AdventurePathScreen)), rootNavigator: true).pop(false);
      ms = 0;
      for (final int at in <int>[100, 250, 400, 550, 700, 900]) {
        await tester.pump(Duration(milliseconds: at - ms));
        ms = at;
        await shot(tester, root, 'step${step + 1}/back_${at.toString().padLeft(4, '0')}ms');
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 6));
    });
  }

  testWidgets('launch frames Home', (WidgetTester tester) async {
    if (out.isEmpty) {
      return;
    }
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = const Size(874 * 2, 402 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final GlobalKey root = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: root, child: const OsratounaApp(home: HomeScreen(forceReduceMotion: false))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    await shot(tester, root, 'home/00_home');
    await tester.tap(find.byType(AdventureCard).first);
    int ms = 0;
    for (final int at in <int>[120, 260, 400, 640, 1000, 1300, 1600]) {
      await tester.pump(Duration(milliseconds: at - ms));
      ms = at;
      await shot(tester, root, 'home/${at.toString().padLeft(4, '0')}ms');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });
}
