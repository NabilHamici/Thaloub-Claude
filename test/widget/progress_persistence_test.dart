import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/app/progress_scope.dart';
import 'package:osratouna_fatha/data/local_store/memory_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/design_system/design_system.dart';
import 'package:osratouna_fatha/domain/progress/progress_ids.dart';
import 'package:osratouna_fatha/domain/progress/progress_models.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/fatha_path/path_step_data.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_node.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_step_card.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';
import 'package:osratouna_fatha/features/profiles/adult_gate.dart';
import 'package:osratouna_fatha/features/profiles/profile_gate.dart';
import 'package:osratouna_fatha/features/profiles/profiles_screen.dart';
import 'package:osratouna_fatha/features/sa_balloons/sa_balloon_screen.dart';
import 'package:osratouna_fatha/features/trail/trail_screen.dart';

/// Stage 1 persistence through the real UI: the path and Home read the
/// saved progress; completing, leaving, interrupting and restarting; the
/// nine cards; the production lock; profiles and the adult area.
///
/// "Restart" = a new [ProgressRepository] over the same store, then a new
/// app widget tree (the SQLite file-level restart is covered in
/// `test/unit/progress_store_test.dart`).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void screen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<ProgressRepository> launch(MemoryProgressStore store) async {
    final ProgressRepository r = ProgressRepository(store);
    await r.init();
    return r;
  }

  Future<void> settle(WidgetTester tester, [int frames = 30]) async {
    for (int i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpPath(WidgetTester tester, ProgressRepository r) async {
    await tester.pumpWidget(OsratounaApp(progress: r, home: const AdventurePathScreen(forceReduceMotion: true)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> done(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  int railProgress(WidgetTester tester) => tester.widget<PathCardRail>(find.byType(PathCardRail)).progress;
  int pathStarChip(WidgetTester tester) => tester.widget<StarChipNabil>(find.byType(StarChipNabil)).count;

  Future<void> completeFirst(ProgressRepository r, int n) async {
    for (int i = 0; i < n; i++) {
      await r.completeStep(i, await r.beginStep(i));
    }
  }

  Future<TrailGame> openTrail(WidgetTester tester) async {
    final Finder card = find.text(RasamaPath.steps[8].title);
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byType(TrailScreen), findsOneWidget);
    return tester.widget<GameWidget<TrailGame>>(find.byType(GameWidget<TrailGame>)).game!;
  }

  testWidgets('finishing a step is saved: after a restart the card is done, the next is current, the star is kept', (WidgetTester tester) async {
    screen(tester);
    final MemoryProgressStore store = MemoryProgressStore();
    final ProgressRepository r1 = await launch(store);
    await completeFirst(r1, 8);
    await pumpPath(tester, r1);
    expect(railProgress(tester), 8);
    expect(pathStarChip(tester), 8);
    final TrailGame g = await openTrail(tester);
    g.onComplete!();
    await settle(tester);
    expect(railProgress(tester), 9);
    expect(pathStarChip(tester), 9);
    await done(tester);
    // Restart.
    final ProgressRepository r2 = await launch(store);
    expect(r2.interruptedAtLaunch, 0);
    await pumpPath(tester, r2);
    expect(railProgress(tester), 9);
    expect(pathStarChip(tester), 9);
    await done(tester);
  });

  testWidgets('a game interrupted by the app being killed: the step stays current, no star, the session is marked interrupted', (WidgetTester tester) async {
    screen(tester);
    final MemoryProgressStore store = MemoryProgressStore();
    final ProgressRepository r1 = await launch(store);
    await completeFirst(r1, 8);
    await pumpPath(tester, r1);
    await openTrail(tester);
    // The app is killed mid-game: the widget tree goes away, nothing returns.
    await done(tester);
    final ProgressRepository r2 = await launch(store);
    expect(r2.interruptedAtLaunch, 1);
    await pumpPath(tester, r2);
    expect(railProgress(tester), 8, reason: 'step 9 is still the current card');
    expect(pathStarChip(tester), 8);
    await done(tester);
  });

  testWidgets('leaving with the home button completes nothing and closes the session as abandoned', (WidgetTester tester) async {
    screen(tester);
    final MemoryProgressStore store = MemoryProgressStore();
    final ProgressRepository r1 = await launch(store);
    await completeFirst(r1, 8);
    await pumpPath(tester, r1);
    final TrailGame g = await openTrail(tester);
    g.onHome!();
    await settle(tester);
    expect(find.byType(TrailScreen), findsNothing);
    expect(railProgress(tester), 8);
    expect(await store.closeOpenSessionsAsInterrupted(), 0, reason: 'the session was already closed (abandoned)');
    await done(tester);
  });

  testWidgets('all nine cards show exactly the saved progress, for every level 0–9', (WidgetTester tester) async {
    screen(tester);
    for (int level = 0; level <= 9; level++) {
      final MemoryProgressStore store = MemoryProgressStore();
      final ProgressRepository r = await launch(store);
      await completeFirst(r, level);
      await pumpPath(tester, r);
      expect(railProgress(tester), level);
      expect(pathStarChip(tester), level);
      // The rail builds its cards lazily: start at the first card and
      // scroll through to each one.
      final Finder rail = find.descendant(of: find.byType(PathCardRail), matching: find.byType(Scrollable)).first;
      tester.state<ScrollableState>(rail).position.jumpTo(0);
      await tester.pump();
      for (int i = 0; i < 9; i++) {
        final Finder title = find.text(RasamaPath.steps[i].title);
        await tester.scrollUntilVisible(title, 220, scrollable: rail);
        await tester.pump();
        final PathStepCard card = tester.widget<PathStepCard>(find.ancestor(of: title, matching: find.byType(PathStepCard)));
        final PathNodeVisualState want = i < level ? PathNodeVisualState.done : (i == level ? PathNodeVisualState.current : PathNodeVisualState.locked);
        expect(card.state, want, reason: 'level $level, card ${i + 1}');
      }
      await done(tester);
    }
  });

  testWidgets('production lock: a locked card does not launch its step', (WidgetTester tester) async {
    screen(tester);
    final ProgressRepository r = await launch(MemoryProgressStore());
    await pumpPath(tester, r);
    final Finder locked = find.text(RasamaPath.steps[3].title);
    await tester.ensureVisible(locked);
    await tester.tap(locked);
    await settle(tester, 20);
    expect(find.byType(SaBalloonScreen), findsNothing);
    expect(railProgress(tester), 0);
    await done(tester);
  });

  testWidgets('Home shows the saved path stars of the active child', (WidgetTester tester) async {
    screen(tester);
    final ProgressRepository r = await launch(MemoryProgressStore());
    await completeFirst(r, 3);
    await tester.pumpWidget(OsratounaApp(progress: r, home: const HomeScreen(forceReduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(pathStarChip(tester), 3);
    await done(tester);
  });

  testWidgets('launch with several profiles shows the picker; choosing a child opens their own progress', (WidgetTester tester) async {
    screen(tester);
    final MemoryProgressStore store = MemoryProgressStore();
    final ChildProfile a = await store.createProfile(avatarKey: 'fox', nickname: 'ليلى');
    final ChildProfile b = await store.createProfile(avatarKey: 'star', nickname: 'عمر');
    await store.completeStep(childId: b.childId, stepId: 'ra_clip');
    await store.completeStep(childId: b.childId, stepId: 'ra_run');
    final ProgressRepository r = await launch(store);
    expect(r.activeChild, isNull);
    await tester.pumpWidget(OsratounaApp(progress: r, home: const HomeScreen(forceReduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ProfilePickerScreen), findsOneWidget);
    expect(find.text('ليلى'), findsOneWidget);
    await tester.tap(find.byKey(Key('pick-${b.childId}')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ProfilePickerScreen), findsNothing);
    expect(r.activeChild!.childId, b.childId);
    expect(pathStarChip(tester), 2);
    expect(r.activeChild!.childId, isNot(a.childId));
    await done(tester);
  });

  Future<void> openAdultArea(WidgetTester tester, {required bool answerRight}) async {
    AdultGate.debugNextQuestion = (21, 14);
    await tester.longPress(find.byKey(const Key('home_gear_hold')));
    await settle(tester, 6);
    expect(find.byKey(const Key('adult-gate')), findsOneWidget);
    final int answer = AdultGate.debugCurrentAnswer!;
    expect(answer, 35);
    final Finder option = answerRight
        ? find.byKey(Key('adult-gate-option-$answer'))
        : find.byWidgetPredicate((Widget w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('adult-gate-option-') && (w.key! as ValueKey<String>).value != 'adult-gate-option-$answer').first;
    await tester.tap(option);
    await settle(tester, 8);
  }

  testWidgets('switching child is adult-protected: a plain tap or a wrong answer does not open the adult area', (WidgetTester tester) async {
    screen(tester);
    final MemoryProgressStore store = MemoryProgressStore();
    final ChildProfile a = await store.createProfile(avatarKey: 'fox', nickname: 'ليلى');
    final ChildProfile b = await store.createProfile(avatarKey: 'star', nickname: 'عمر');
    await store.completeStep(childId: b.childId, stepId: 'ra_clip');
    final ProgressRepository r = await launch(store);
    await r.selectChild(a.childId);
    await tester.pumpWidget(OsratounaApp(progress: r, home: const HomeScreen(forceReduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('home_gear')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('adult-gate')), findsNothing, reason: 'an ordinary tap never opens it');
    await openAdultArea(tester, answerRight: false);
    expect(find.byType(ProfilesScreen), findsNothing);
    await openAdultArea(tester, answerRight: true);
    expect(find.byType(ProfilesScreen), findsOneWidget);
    await tester.tap(find.byKey(Key('profile-play-${b.childId}')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(r.activeChild!.childId, b.childId);
    expect(pathStarChip(tester), 1);
    await done(tester);
  });

  testWidgets('reset: the default deletes everything; keeping evidence needs its own explicit confirmation', (WidgetTester tester) async {
    screen(tester);
    final MemoryProgressStore store = MemoryProgressStore();
    final ProgressRepository r = await launch(store);
    await completeFirst(r, 4);
    final String child = r.activeChild!.childId;
    await tester.pumpWidget(OsratounaApp(progress: r, home: const HomeScreen(forceReduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 200));
    await openAdultArea(tester, answerRight: true);
    // Keep-evidence route, then back out: nothing changes.
    await tester.tap(find.byKey(Key('profile-reset-$child')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('reset-keep')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('keep-dialog')), findsOneWidget);
    await tester.tap(find.text('رجوع'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(r.pathStars, 4);
    expect((await store.counts(child))['sessions'], 4);
    // Default reset: everything of the child goes.
    await tester.tap(find.byKey(Key('profile-reset-$child')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('reset-all')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(r.pathStars, 0);
    expect(r.pathProgress, 0);
    expect((await store.counts(child))['sessions'], 0);
    expect(r.activeChild!.progressEpoch, 2);
    await done(tester);
  });

  testWidgets('delete: the child and all its data go; the other child is untouched; the picker rule applies again', (WidgetTester tester) async {
    screen(tester);
    final MemoryProgressStore store = MemoryProgressStore();
    final ChildProfile a = await store.createProfile(avatarKey: 'fox', nickname: 'ليلى');
    final ChildProfile b = await store.createProfile(avatarKey: 'star', nickname: 'عمر');
    await store.completeStep(childId: b.childId, stepId: 'ra_clip');
    final ProgressRepository r = await launch(store);
    await r.selectChild(a.childId);
    await completeFirst(r, 2);
    await tester.pumpWidget(OsratounaApp(progress: r, home: const HomeScreen(forceReduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 200));
    await openAdultArea(tester, answerRight: true);
    await tester.tap(find.byKey(Key('profile-delete-${a.childId}')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('delete-dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('delete-confirm')));
    await tester.pump(const Duration(milliseconds: 600));
    expect((await store.counts(a.childId)).total, 0);
    expect((await store.counts(b.childId))['rewards'], 1);
    expect(r.profiles.map((ChildProfile p) => p.childId), <String>[b.childId]);
    expect(r.activeChild!.childId, b.childId, reason: 'one profile left: it is opened');
    await done(tester);
  });

  testWidgets('the adult area fits a phone in landscape (874×402) with three profiles', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(874 * 3, 402 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final MemoryProgressStore store = MemoryProgressStore();
    for (final String nick in <String>['ليلى', 'عمر', 'نور']) {
      await store.createProfile(avatarKey: 'fox', nickname: nick);
    }
    final ProgressRepository r = await launch(store);
    await r.selectChild(r.profiles.first.childId);
    await tester.pumpWidget(OsratounaApp(progress: r, home: const HomeScreen(forceReduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 200));
    await openAdultArea(tester, answerRight: true);
    expect(find.byType(ProfilesScreen), findsOneWidget);
    expect(tester.takeException(), isNull, reason: 'no overflow');
    await done(tester);
  });

  testWidgets('without a real repository (tests, developer flags) the app runs on an isolated QA store', (WidgetTester tester) async {
    screen(tester);
    await tester.pumpWidget(const OsratounaApp(home: AdventurePathScreen(initialProgress: 8, forceReduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 200));
    final ProgressRepository r = tester.widget<ProgressScope>(find.byType(ProgressScope)).notifier!;
    expect(r.isQa, isTrue);
    expect(r.store.isPersistent, isFalse);
    expect(railProgress(tester), 8);
    expect(FathaIds.steps, hasLength(RasamaPath.stepCount));
    await done(tester);
  });
}
