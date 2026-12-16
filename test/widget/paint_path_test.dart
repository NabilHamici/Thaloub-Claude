import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/localization/path_strings.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_step_card.dart';
import 'package:osratouna_fatha/features/paint/paint_screen.dart';

/// Step 7 from the nine-step path: opens the magic painting; finishing it
/// returns to the path with progress 7; the home button returns without.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<PaintGame> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const OsratounaApp(home: AdventurePathScreen(initialProgress: 6, forceReduceMotion: true)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final Finder card = find.text(PathStrings.titleMix);
    expect(card, findsOneWidget);
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byType(PaintScreen), findsOneWidget);
    return tester.widget<GameWidget<PaintGame>>(find.byType(GameWidget<PaintGame>)).game!;
  }

  int progress(WidgetTester tester) => tester.widget<PathCardRail>(find.byType(PathCardRail, skipOffstage: false)).progress;

  testWidgets('finishing step 7 returns to the path at progress 7', (WidgetTester tester) async {
    final PaintGame g = await open(tester);
    expect(progress(tester), 6);
    g.onComplete!();
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(PaintScreen), findsNothing);
    expect(progress(tester), 7);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('the home button leaves without completing the step', (WidgetTester tester) async {
    final PaintGame g = await open(tester);
    g.onHome!();
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(PaintScreen), findsNothing);
    expect(progress(tester), 6);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  });
}
