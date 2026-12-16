import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pump(
    WidgetTester tester, {
    required Size size,
    double safeLeft = 0,
    bool debug = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(left: safeLeft);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);

    await tester.pumpWidget(
      OsratounaApp(
        home: HomeScreen(forceReduceMotion: true, debugLayout: debug),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('Home golden iPhone 844x390', (WidgetTester tester) async {
    await pump(tester, size: const Size(844, 390), safeLeft: 59);
    await expectLater(
      find.byType(HomeScreen),
      matchesGoldenFile('goldens/home_thaloob_844x390.png'),
    );
  }, skip: true); // Enable with --update-goldens once CI baselines exist.

  testWidgets('Home golden iPad 1024x768', (WidgetTester tester) async {
    await pump(tester, size: const Size(1024, 768));
    await expectLater(
      find.byType(HomeScreen),
      matchesGoldenFile('goldens/home_thaloob_1024x768.png'),
    );
  }, skip: true);

  testWidgets('Home golden iPhone with DEBUG_LAYOUT', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      size: const Size(844, 390),
      safeLeft: 59,
      debug: true,
    );
    await expectLater(
      find.byType(HomeScreen),
      matchesGoldenFile('goldens/home_thaloob_844x390_debug.png'),
    );
  }, skip: true);
}
