import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/app/widgets/design_stage.dart';
import 'package:osratouna_fatha/character/thaloob/thaloob.dart';
import 'package:osratouna_fatha/design_system/tokens/nabil_spacing.dart';
import 'package:osratouna_fatha/design_system/components/adventure_card.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';
import 'package:osratouna_fatha/character/thaloob/thaloob_view.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpHome(
    WidgetTester tester, {
    required Size logical,
    required double safeLeft,
  }) async {
    tester.view.physicalSize = logical;
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(left: safeLeft);
    tester.view.viewPadding = FakeViewPadding(left: safeLeft);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);

    await tester.pumpWidget(
      const OsratounaApp(home: HomeScreen(forceReduceMotion: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
  }

  // Home placement on every device (Thaloob large on his pad, clear of the
  // nine-card grid, bubble above his head) lives in thaloob_stage_test.dart.

  test('zone width is 372 + safe inset', () {
    expect(ThaloobStage.zoneContentWidth(), 372);
    expect(ThaloobStage.zoneWidth(safeLeft: 100), 472);
    expect(NabilSpacing.kThaloobZoneContentW, 372);
  });

  test('layout seats feet from real bounds, not column centre', () {
    final ThaloobStageLayout layout = ThaloobStageLayout.resolve(
      stageSize: const Size(1558, 720),
      safePadding: const EdgeInsets.only(left: 100),
      topBarHeight: 102,
      bounds: CodeThaloobController.kVisibleBounds,
      feet: CodeThaloobController.kFeetAnchor,
      head: CodeThaloobController.kHeadAnchor,
    );
    expect(layout.zone.width, 472);
    expect(layout.poolRect.center.dx, closeTo(layout.feetInZone.dx, 0.5));
    // Feet are not at content-column centre (that was the old bug).
    final double contentCenter = 100 + 372 / 2;
    expect(layout.feetInZone.dx, isNot(closeTo(contentCenter, 0.5)));
    // Fox height ~330+ at stage 720.
    expect(layout.puppetSize.height, greaterThanOrEqualTo(320));
    expect(layout.artScale, closeTo(348 / 162, 0.05));
    // Puppet must not touch the zone's right edge.
    expect(layout.puppetRect.right, lessThan(layout.zone.width - 1));
  });

  test('DesignStage wide phone keeps height 720', () {
    final Size c = DesignStage.canvasFor(const Size(844, 390));
    expect(c.height, 720);
    expect(c.width, greaterThan(1280));
  });

  testWidgets('the grid starts after Thaloob zone (iPhone with notch)', (WidgetTester tester) async {
    await pumpHome(tester, logical: const Size(844, 390), safeLeft: 59);
    final Rect fox = tester.getRect(find.byType(ThaloobView));
    for (final Element e in find.byType(AdventureCard).evaluate()) {
      expect(tester.getRect(find.byWidget(e.widget)).left, greaterThan(fox.right - 2));
    }
    expect(NabilSpacing.stageH, 720);
  });
}
