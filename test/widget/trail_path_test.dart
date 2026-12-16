import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/localization/path_strings.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_step_card.dart';
import 'package:osratouna_fatha/features/trail/trail_screen.dart';

/// Step 9 (the last) from the nine-step path: opens the sound trail; finishing it
/// completes the path (9 of 9); the home button returns without.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<TrailGame> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const OsratounaApp(home: AdventurePathScreen(initialProgress: 8, forceReduceMotion: true)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final Finder card = find.text(PathStrings.titleTrail);
    expect(card, findsOneWidget);
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byType(TrailScreen), findsOneWidget);
    return tester.widget<GameWidget<TrailGame>>(find.byType(GameWidget<TrailGame>)).game!;
  }

  int progress(WidgetTester tester) => tester.widget<PathCardRail>(find.byType(PathCardRail, skipOffstage: false)).progress;

  testWidgets('finishing step 9 completes the whole path (progress 9 of 9)', (WidgetTester tester) async {
    final TrailGame g = await open(tester);
    expect(progress(tester), 8);
    g.onComplete!();
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(TrailScreen), findsNothing);
    expect(progress(tester), 9);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('the home button leaves without completing the step', (WidgetTester tester) async {
    final TrailGame g = await open(tester);
    g.onHome!();
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(TrailScreen), findsNothing);
    expect(progress(tester), 8);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  });
}
