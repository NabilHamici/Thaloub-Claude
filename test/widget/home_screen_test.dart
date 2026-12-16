import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/app/navigation/adventure_launch_route.dart';
import 'package:osratouna_fatha/character/thaloob/thaloob_view.dart';
import 'package:osratouna_fatha/core/localization/home_strings.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/design_system/components/adventure_card.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_step_card.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';
import 'package:osratouna_fatha/features/home/widgets/home_world.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpHome(
    WidgetTester tester, {
    ProgressRepository? progress,
  }) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      OsratounaApp(
        progress: progress,
        home: const HomeScreen(forceReduceMotion: true),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('Home shows exactly four adventure cards: one open, three locked', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester);

    final List<AdventureCard> cards = tester
        .widgetList<AdventureCard>(find.byType(AdventureCard, skipOffstage: false))
        .toList();
    expect(cards, hasLength(4));
    expect(cards.where((AdventureCard c) => c.state == AdventureCardState.open), hasLength(1));
    expect(cards.where((AdventureCard c) => c.state == AdventureCardState.locked), hasLength(3));
    expect(cards.first.artAsset, 'assets/ui/path_cards/step_01_listen_ra.png');
    expect(cards[1].artAsset, 'assets/ui/path_cards/step_03_listen_sa.png');
    expect(cards[2].artAsset, 'assets/ui/path_cards/step_05_listen_ma.png');
    expect(cards[3].artAsset, 'assets/ui/path_cards/step_04_play_sa.png');
    for (final AdventureCard c in cards) {
      expect(c.artAsset, isNotEmpty);
      expect(c.showArt, isTrue, reason: 'every Home card shows its illustration');
      expect(c.artAsset.contains('step_07'), isFalse);
      expect(c.artAsset.contains('step_08'), isFalse);
      expect(c.artAsset.contains('step_09'), isFalse);
    }
  });

  testWidgets('Home cards are horizontal rectangles (~1.85∶1)', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester);
    final AdventureCard card = tester.widgetList<AdventureCard>(find.byType(AdventureCard)).first;
    expect(card.width / card.height, closeTo(HomeScreen.cardAspect, 0.05));
    expect(card.width, greaterThan(card.height));
  });

  testWidgets('locked card tap shows قَريبًا!', (WidgetTester tester) async {
    await pumpHome(tester);

    final Finder locked = find.byWidgetPredicate(
      (Widget w) => w is AdventureCard && w.state == AdventureCardState.locked,
    );
    expect(locked, findsWidgets);
    await tester.ensureVisible(locked.first);
    await tester.tap(locked.first);
    await tester.pump();
    expect(find.text(HomeStrings.bubbleSoon), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2000));
  });

  testWidgets('CTA «هَيّا نُكْمِل» is visible and opens the Adventure Path', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester);

    final Finder cta = find.text(HomeStrings.cta);
    expect(cta, findsOneWidget);

    await tester.tap(cta);
    await tester.pump();
    await tester.tap(cta, warnIfMissed: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AdventurePathScreen), findsOneWidget);
    expect(find.byType(PathStepCard), findsWidgets);

    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('sound toggle dims and flips state', (WidgetTester tester) async {
    await pumpHome(tester);

    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.volume_up_rounded));
    await tester.pump();
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
  });

  testWidgets('open card keeps journey pips; locked cards keep illustrated art', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester);
    final List<AdventureCard> cards = tester
        .widgetList<AdventureCard>(find.byType(AdventureCard, skipOffstage: false))
        .toList();
    expect(cards.first.journeyDone, isNotNull);
    expect(cards.first.showArt, isTrue);
    expect(cards.skip(1).every((AdventureCard c) => c.showArt && c.state == AdventureCardState.locked), isTrue);
  });

  testWidgets('Home shows no adventure word: not رَسَمَ, not future words', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const OsratounaApp(home: HomeScreen(forceReduceMotion: false)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    for (final String w in <String>[
      HomeStrings.wordRasama,
      HomeStrings.wordMasaka,
      HomeStrings.wordDafaa,
      HomeStrings.wordWaqafa,
    ]) {
      expect(find.textContaining(w, skipOffstage: false), findsNothing, reason: w);
    }
    for (final AdventureCard c in tester.widgetList<AdventureCard>(find.byType(AdventureCard))) {
      expect(c.word, isEmpty);
    }

    await tester.tap(find.text(HomeStrings.cta));
    bool sawLaunch = false;
    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      sawLaunch |= find.byKey(AdventureLaunchRoute.overlayKey).evaluate().isNotEmpty;
      expect(
        find.descendant(
          of: find.byKey(AdventureLaunchRoute.overlayKey),
          matching: find.textContaining(HomeStrings.wordRasama),
        ),
        findsNothing,
        reason: 'launch overlay at ${i * 50} ms',
      );
    }
    expect(sawLaunch, isTrue);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(AdventurePathScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('immersive world fills the screen edge to edge', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(900, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const OsratounaApp(home: HomeScreen(forceReduceMotion: true)),
    );
    await tester.pump();

    final Rect bg = tester.getRect(find.byType(HomeWorldBackground));
    expect(bg.left, closeTo(0, 1));
    expect(bg.right, closeTo(900, 1));
    expect(bg.bottom, closeTo(400, 1));
  });

  testWidgets('Thaloub stands left of the four adventure cards', (
    WidgetTester tester,
  ) async {
    await pumpHome(tester);
    final Rect fox = tester.getRect(find.byType(ThaloobView));
    final List<Rect> cards = <Rect>[
      for (final Element e in find.byType(AdventureCard).evaluate())
        tester.getRect(find.byWidget(e.widget)),
    ];
    expect(cards, hasLength(4));
    for (final Rect c in cards) {
      expect(c.left, greaterThan(fox.right - 2));
    }
    expect(find.text(HomeStrings.cta), findsOneWidget);
    expect(find.byType(HomeWorldBackground), findsOneWidget);
  });
}
