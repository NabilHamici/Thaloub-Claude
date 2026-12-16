import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/app/navigation/adventure_launch_route.dart';
import 'package:osratouna_fatha/core/localization/home_strings.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/fatha_path/path_step_data.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_step_card.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';
import 'package:osratouna_fatha/features/ra_run/ra_clip_screen.dart';
import 'package:osratouna_fatha/features/sa_balloons/sa_balloon_screen.dart';

/// The Lingokids-style adventure entry (full motion, not reduced).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(874 * 3, 402 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Finder cardFor(int id) => find.byWidgetPredicate((Widget w) => w is PathStepCard && w.step.id == id);

  Finder launchTitle(String title) => find.descendant(
        of: find.byKey(AdventureLaunchRoute.overlayKey),
        matching: find.text(title),
      );

  for (final (int progress, Type screen) in <(int, Type)>[(0, RaClipScreen), (3, SaBalloonScreen)]) {
    testWidgets('step ${progress + 1}: card → sheet + tile + title → activity → back', (WidgetTester tester) async {
      phone(tester);
      await tester.pumpWidget(OsratounaApp(home: AdventurePathScreen(initialProgress: progress, forceReduceMotion: false)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      final PathStepData step = RasamaPath.steps[progress];

      await tester.tap(cardFor(step.id));
      // Double tap during the entry never pushes a second route.
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tap(cardFor(step.id), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(screen), findsOneWidget, reason: 'activity mounted under the sheet');
      expect(launchTitle(step.title), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1100));
      expect(find.byType(screen), findsOneWidget);
      // The entry overlay is gone once the activity is live.
      expect(launchTitle(step.title), findsNothing);
      final NavigatorState nav = tester.state<NavigatorState>(find.byType(Navigator).first);

      // Leave the activity: reverse entry back to the path.
      nav.pop(false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 950));
      expect(find.byType(screen), findsNothing);
      expect(find.byType(AdventurePathScreen), findsOneWidget);

      // The launch is re-armed: the same card opens again.
      await tester.tap(cardFor(step.id));
      for (int k = 0; k < 20; k++) {
        await tester.pump(const Duration(milliseconds: 90));
      }
      expect(find.byType(screen), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 6));
    });
  }

  testWidgets('Home launch: CTA flies into the Adventure Path, no adventure word', (WidgetTester tester) async {
    phone(tester);
    await tester.pumpWidget(const OsratounaApp(home: HomeScreen(forceReduceMotion: false)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text(HomeStrings.cta));
    bool sawOverlay = false;
    for (int i = 0; i < 16; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      sawOverlay |= find.byKey(AdventureLaunchRoute.overlayKey).evaluate().isNotEmpty;
      // Home never shows adventure words on the Lingokids entry overlay.
      for (final String w in <String>[HomeStrings.wordRasama, HomeStrings.wordMasaka, HomeStrings.wordDafaa, HomeStrings.wordWaqafa]) {
        expect(
          find.descendant(of: find.byKey(AdventureLaunchRoute.overlayKey), matching: find.textContaining(w)),
          findsNothing,
          reason: '$w at ${i * 50} ms',
        );
      }
    }
    expect(sawOverlay, isTrue);
    await tester.pump(const Duration(seconds: 2));
    // CTA opens the separate nine-step path, not a game screen.
    expect(find.byType(AdventurePathScreen), findsOneWidget);
    expect(find.byType(RaClipScreen), findsNothing);
    expect(find.byType(PathStepCard), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  test('LaunchSpec defaults to the illustrations\' landscape aspect', () {
    const LaunchSpec spec = LaunchSpec(sourceRect: Rect.zero, palette: LaunchPalette.brand, tile: SizedBox());
    expect(spec.tileAspect, closeTo(1.85, 0.01));
    expect(spec.title, isNull, reason: 'Home passes no title (VOCAB-01)');
  });
}
