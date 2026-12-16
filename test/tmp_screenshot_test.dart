import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> capture(
    WidgetTester tester, {
    required Size logical,
    required String path,
    bool debug = false,
    double safeL = 0,
    double safeR = 0,
  }) async {
    tester.view.physicalSize = logical;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(left: safeL, right: safeR);
    tester.view.viewPadding = FakeViewPadding(left: safeL, right: safeR);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);

    await tester.pumpWidget(
      OsratounaApp(
        home: HomeScreen(forceReduceMotion: true, debugLayout: debug),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).first,
    );
    // Prefer capturing the full DesignStage / scaffold via the view.
    final Element root = tester.element(find.byType(HomeScreen));
    final RenderObject? ro = root.renderObject;
    late final ui.Image image;
    // toImage / toByteData are real engine work. Awaited directly in the
    // test's fake-async zone, the body never completes after they resolve
    // (the old hang: the PNG was written, then the test stayed open).
    // runAsync runs them in the real zone and returns to the fake one.
    await tester.runAsync(() async {
      if (ro is RenderRepaintBoundary) {
        image = await ro.toImage(pixelRatio: 1);
      } else {
        // Walk up to a boundary or use the first large one.
        image = await boundary.toImage(pixelRatio: 1);
      }
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    // ignore: avoid_print
    print('WROTE $path ${image.width}x${image.height}');
  }

  testWidgets('shot 1024 debug', (tester) async {
    await capture(
      tester,
      logical: const Size(1024, 768),
      path: 'docs/screenshots/home_layout_1024x768_debug.png',
      debug: true,
    );
  });

  testWidgets('shot 1024 clean', (tester) async {
    await capture(
      tester,
      logical: const Size(1024, 768),
      path: 'docs/screenshots/home_layout_1024x768.png',
      debug: false,
    );
  });
}
