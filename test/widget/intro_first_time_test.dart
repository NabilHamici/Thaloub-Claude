import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/localization/path_strings.dart';
import 'package:osratouna_fatha/data/local_store/memory_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/progress/progress_models.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/ra_run/ra_clip_screen.dart';

/// PDF p8, p27 §10.2: a letter intro plays in full the first time; a replay
/// of an intro the child has completed is skippable. Completion is per child.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => AudioManager.instance.debugVoicePlayHook = (String _) async {});
  tearDown(AudioManager.instance.resetSessionForTest);

  Future<void> frames(WidgetTester tester, double secs) async {
    for (int i = 0; i < (secs * 20).round(); i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> openStep1(WidgetTester tester, ProgressRepository repo) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(OsratounaApp(progress: repo, home: const AdventurePathScreen(forceReduceMotion: true)));
    // Let any unlock celebration finish (taps wait while the iris is busy).
    await frames(tester, 6);
    final Finder card = find.text(PathStrings.titleListenRa);
    await tester.ensureVisible(card);
    // The rail scrolls to the current card; bring step 1 into the view.
    for (int i = 0; i < 12 && tester.getCenter(card).dx > 1200; i++) {
      await tester.dragFrom(const Offset(640, 360), const Offset(-250, 0));
      await frames(tester, .3);
    }
    await tester.tap(card);
    await frames(tester, 2);
    expect(find.byType(RaClipScreen), findsOneWidget);
  }

  testWidgets('first visit: the intro plays with no skip button', (WidgetTester tester) async {
    final ProgressRepository repo = ProgressRepository(MemoryProgressStore());
    await repo.init();
    await openStep1(tester, repo);
    expect(find.byKey(const Key('intro-skip')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('interrupted visit: still not completed, so it plays in full again (no skip)', (WidgetTester tester) async {
    final ProgressRepository repo = ProgressRepository(MemoryProgressStore());
    await repo.init();
    await repo.abandonStep(await repo.beginStep(0)); // left half-way
    await openStep1(tester, repo);
    expect(find.byKey(const Key('intro-skip')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('returning after completing it: the replay can be skipped; nothing is re-granted', (WidgetTester tester) async {
    final ProgressRepository repo = ProgressRepository(MemoryProgressStore());
    await repo.init();
    await repo.completeStep(0, await repo.beginStep(0));
    final int stars = repo.pathStars;
    await openStep1(tester, repo);
    expect(find.byKey(const Key('intro-skip')), findsOneWidget);
    final Size btn = tester.getSize(find.byKey(const Key('intro-skip')));
    expect(btn.width, greaterThanOrEqualTo(48), reason: 'touch target ≥ 48 dp');
    await tester.tap(find.byKey(const Key('intro-skip')));
    await frames(tester, 2);
    expect(find.byType(RaClipScreen), findsNothing, reason: 'back on the path');
    expect(repo.pathProgress, greaterThanOrEqualTo(1));
    expect(repo.pathStars, stars, reason: 'no second reward');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('per child: after switching to a child who has not seen it, no skip', (WidgetTester tester) async {
    final ProgressRepository repo = ProgressRepository(MemoryProgressStore());
    await repo.init();
    await repo.completeStep(0, await repo.beginStep(0));
    final ChildProfile b = await repo.addChild(avatarKey: 'moon');
    await repo.selectChild(b.childId);
    await openStep1(tester, repo);
    expect(find.byKey(const Key('intro-skip')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
