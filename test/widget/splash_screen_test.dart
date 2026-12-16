import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';
import 'package:osratouna_fatha/features/splash/splash_gate.dart';
import 'package:osratouna_fatha/features/splash/splash_scene.dart';
import 'package:osratouna_fatha/features/splash/splash_timeline.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SplashGate.resetForTest();
  });

  Future<void> pumpSplash(
    WidgetTester tester, {
    required Widget child,
    bool forceReduceMotion = true,
    bool enabled = true,
  }) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: SplashGate(
          enabled: enabled,
          forceReduceMotion: forceReduceMotion,
          sound: false,
          child: child,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('cold start shows the splash above the child', (WidgetTester tester) async {
    await pumpSplash(
      tester,
      child: const ColoredBox(color: Colors.black, child: SizedBox.expand(key: Key('under-splash'))),
    );

    expect(find.byKey(const Key('splash')), findsOneWidget);
    expect(find.bySemanticsLabel(kSplashWord), findsOneWidget);
    // Child is in the tree but offstage while the opening plays.
    expect(find.byKey(const Key('under-splash'), skipOffstage: false), findsOneWidget);
  });

  testWidgets('tap skips the splash into the child', (WidgetTester tester) async {
    await pumpSplash(
      tester,
      child: const Center(child: Text('after', key: Key('after-splash'))),
    );

    await tester.tap(find.byKey(const Key('splash')));
    await tester.pump();
    await tester.pump(Duration(milliseconds: (SplashBeats.skipFade * 1000).ceil() + 50));

    expect(find.byKey(const Key('splash')), findsNothing);
    expect(find.byKey(const Key('after-splash')), findsOneWidget);
    expect(find.text('after'), findsOneWidget);
  });

  testWidgets('reduced-motion path finishes without hanging', (WidgetTester tester) async {
    await pumpSplash(
      tester,
      forceReduceMotion: true,
      child: const Center(child: Text('ready', key: Key('ready'))),
    );

    expect(find.byKey(const Key('splash')), findsOneWidget);

    final int ms = (SplashBeats.reducedTotal * 1000).ceil() + 80;
    await tester.pump(Duration(milliseconds: ms));

    expect(find.byKey(const Key('splash')), findsNothing);
    expect(find.byKey(const Key('ready')), findsOneWidget);
  });

  testWidgets('splash does not replay in the same process', (WidgetTester tester) async {
    await pumpSplash(
      tester,
      child: const Center(child: Text('one')),
    );
    await tester.tap(find.byKey(const Key('splash')));
    await tester.pump();
    await tester.pump(Duration(milliseconds: (SplashBeats.skipFade * 1000).ceil() + 50));
    expect(SplashGate.playedThisProcess, isTrue);

    // Rebuild without resetForTest — cold-start flag stays set.
    await tester.pumpWidget(
      const MaterialApp(
        home: SplashGate(
          enabled: true,
          forceReduceMotion: true,
          sound: false,
          child: Center(child: Text('two', key: Key('second'))),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('splash')), findsNothing);
    expect(find.byKey(const Key('second')), findsOneWidget);
  });

  testWidgets('OsratounaApp cold start: splash then Home; progress unchanged', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ProgressRepository repo = ProgressRepository.qa(completedSteps: 3);
    final int before = repo.pathProgress;

    await tester.pumpWidget(OsratounaApp(progress: repo));
    await tester.pump();

    expect(find.byKey(const Key('splash')), findsOneWidget);
    expect(find.bySemanticsLabel(kSplashWord), findsOneWidget);

    await tester.tap(find.byKey(const Key('splash')));
    await tester.pump();
    await tester.pump(Duration(milliseconds: (SplashBeats.skipFade * 1000).ceil() + 80));

    expect(find.byKey(const Key('splash')), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(repo.pathProgress, before);
    expect(repo.pathProgress, 3);
  });

  testWidgets('OsratounaApp with home override never shows splash', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const OsratounaApp(home: HomeScreen(forceReduceMotion: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byKey(const Key('splash')), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
