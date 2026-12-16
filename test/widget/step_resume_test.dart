import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/data/local_store/memory_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/design_system/design_system.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/domain/progress/progress_ids.dart';
import 'package:osratouna_fatha/domain/progress/progress_models.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';
import 'package:osratouna_fatha/engines/join/join_game.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';
import 'package:osratouna_fatha/engines/ma_intro/ma_intro_game.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_game.dart';
import 'package:osratouna_fatha/engines/seen_clip/seen_clip_game.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/fatha_path/path_step_data.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_step_card.dart';
import 'package:osratouna_fatha/features/trail/trail_screen.dart';

/// Stage 2 wiring through the real path (SAVE-01 p29, REWARD-01): a saved
/// checkpoint reaches the game and is restored; the game's new checkpoints
/// are saved for that child; a kill → relaunch resumes again; finishing
/// clears the checkpoint and grants the path star once; another child is
/// never affected; a refused checkpoint is discarded.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void screen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<ProgressRepository> launch(MemoryProgressStore store, String child) async {
    final ProgressRepository r = ProgressRepository(store);
    await r.init();
    await r.selectChild(child);
    return r;
  }

  Future<void> frames(WidgetTester tester, [int n = 30]) async {
    for (int i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<TrailGame> openTrail(WidgetTester tester, ProgressRepository r) async {
    await tester.pumpWidget(OsratounaApp(progress: r, home: const AdventurePathScreen(forceReduceMotion: true)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final Finder card = find.text(RasamaPath.steps[8].title);
    final Finder rail = find.descendant(of: find.byType(PathCardRail), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(card, 220, scrollable: rail);
    await tester.pump();
    await tester.tap(card);
    await frames(tester, 18);
    expect(find.byType(TrailScreen), findsOneWidget);
    return tester.widget<GameWidget<TrailGame>>(find.byType(GameWidget<TrailGame>)).game!;
  }

  Future<void> kill(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  GameCheckpoint at(int k) => GameCheckpoint(
        stateVersion: TrailGame.checkpointVersion,
        nextRound: k,
        roundsCompleted: k,
        state: <String, Object?>{'stars': k, 'readings': k, 'total_wrongs': 0, 'total_hints': 0, 'replays': 0},
      );

  Future<(MemoryProgressStore, ChildProfile, ChildProfile)> twoChildren() async {
    final MemoryProgressStore store = MemoryProgressStore();
    final ChildProfile a = await store.createProfile(avatarKey: 'fox', nickname: 'ليلى');
    final ChildProfile b = await store.createProfile(avatarKey: 'star', nickname: 'عمر');
    for (final ChildProfile c in <ChildProfile>[a, b]) {
      for (int i = 0; i < 8; i++) {
        await store.completeStep(childId: c.childId, stepId: FathaIds.steps[i]);
      }
    }
    await store.saveCheckpoint(childId: b.childId, stepId: 'trail', checkpoint: at(1));
    return (store, a, b);
  }

  testWidgets('restore → kill → relaunch → restore again → finish: correct round, one star, checkpoint cleared, other child untouched', (WidgetTester tester) async {
    screen(tester);
    final (MemoryProgressStore store, ChildProfile a, ChildProfile b) = await twoChildren();
    await store.saveCheckpoint(childId: a.childId, stepId: 'trail', checkpoint: at(2));

    final ProgressRepository r1 = await launch(store, a.childId);
    final TrailGame g1 = await openTrail(tester, r1);
    expect(g1.beats, contains('restored:2'));
    expect(g1.round, 2);
    expect(g1.stars, 2);
    // The restored game saved its checkpoint again — for child A only.
    expect((await store.loadCheckpoint(childId: a.childId, stepId: 'trail'))!.nextRound, 2);
    await kill(tester);

    final ProgressRepository r2 = await launch(store, a.childId);
    expect(r2.interruptedAtLaunch, 1);
    expect(r2.pathProgress, 8, reason: 'step 9 is still current');
    final TrailGame g2 = await openTrail(tester, r2);
    expect(g2.beats, contains('restored:2'));
    expect(g2.awake.where((double v) => v == 1), hasLength(2));
    g2.onComplete!();
    await frames(tester);
    expect(tester.widget<PathCardRail>(find.byType(PathCardRail)).progress, 9);
    expect(tester.widget<StarChipNabil>(find.byType(StarChipNabil)).count, 9);
    expect(await store.loadCheckpoint(childId: a.childId, stepId: 'trail'), isNull, reason: 'a finished step never resumes half-way');
    expect((await store.progress(a.childId)).pathStars, 9);
    // Child B: untouched.
    expect((await store.loadCheckpoint(childId: b.childId, stepId: 'trail'))!.nextRound, 1);
    expect((await store.progress(b.childId)).pathStars, 8);
    await kill(tester);
  });

  testWidgets('a refused checkpoint (unknown version) is discarded and the step starts from its beginning', (WidgetTester tester) async {
    screen(tester);
    final (MemoryProgressStore store, ChildProfile a, _) = await twoChildren();
    await store.saveCheckpoint(
      childId: a.childId,
      stepId: 'trail',
      checkpoint: const GameCheckpoint(stateVersion: 99, nextRound: 2, roundsCompleted: 2, state: <String, Object?>{'stars': 2}),
    );
    final ProgressRepository r = await launch(store, a.childId);
    final TrailGame g = await openTrail(tester, r);
    expect(g.beats, isNot(contains('restored:2')));
    expect(g.beats.first, 'arrive');
    expect(await store.loadCheckpoint(childId: a.childId, stepId: 'trail'), isNull);
    await kill(tester);
  });

  /// Opens path card [step] for a child already at that step, returning the
  /// launched game.
  Future<Object> openStep(WidgetTester tester, ProgressRepository r, int step, {bool pressStart = false}) async {
    await tester.pumpWidget(OsratounaApp(progress: r, home: const AdventurePathScreen(forceReduceMotion: true)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final Finder card = find.text(RasamaPath.steps[step].title);
    final Finder rail = find.descendant(of: find.byType(PathCardRail), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(card, 220, scrollable: rail);
    await tester.pump();
    await tester.tap(card);
    await frames(tester, 18);
    if (pressStart) {
      await tester.tap(find.text('هَيّا نَبْدَأ'));
      await frames(tester, 3);
    }
    final GameWidget<dynamic> w = tester.widget<GameWidget<dynamic>>(find.byWidgetPredicate((Widget w) => w is GameWidget));
    return w.game! as Object;
  }

  Future<(MemoryProgressStore, ChildProfile)> childAt(int step) async {
    final MemoryProgressStore store = MemoryProgressStore();
    final ChildProfile a = await store.createProfile(avatarKey: 'fox');
    for (int i = 0; i < step; i++) {
      await store.completeStep(childId: a.childId, stepId: FathaIds.steps[i]);
    }
    return (store, a);
  }

  // A valid checkpoint for each round-based step, and how its game shows
  // that it restored it.
  final Map<int, (GameCheckpoint, String Function(Object))> cases = <int, (GameCheckpoint, String Function(Object))>{
    1: (
      const GameCheckpoint(stateVersion: 1, nextRound: 2, roundsCompleted: 2, state: <String, Object?>{'u': 9000, 'collected': 2, 'misses': 1, 'coins': 4}),
      (Object g) => '${(g as ThaloobRunGame).restoredAt}',
    ),
    3: (
      const GameCheckpoint(stateVersion: 1, nextRound: 0, roundsCompleted: 0, state: <String, Object?>{'stage': 'play', 'found': 2, 'pops': 9, 'hints': 0}),
      (Object g) => '${(g as SaBalloonGame).restoredAt}',
    ),
    5: (
      const GameCheckpoint(stateVersion: 1, nextRound: 1, roundsCompleted: 1, state: <String, Object?>{'stage': 'play', 'found': 1, 'dist': 3000, 'wrong_catches': 0, 'missed': 0, 'hints': 0}),
      (Object g) => '${(g as MaFactoryGame).restoredAt}',
    ),
    6: (
      const GameCheckpoint(stateVersion: 1, nextRound: 3, roundsCompleted: 3, state: <String, Object?>{'stars': 3, 'flips': 3, 'total_wrongs': 0, 'total_hints': 0, 'replays': 0, 'last_slot': 1}),
      // Step 7 replays its teaching intro first, then continues at the saved
      // round: `resumeAfterIntro:N` is the checkpoint reaching the game.
      (Object g) => (g as PaintGame).beats.firstWhere((String b) => b.startsWith('restored') || b.startsWith('resumeAfterIntro'), orElse: () => 'none'),
    ),
    7: (
      const GameCheckpoint(stateVersion: 1, nextRound: 2, roundsCompleted: 2, state: <String, Object?>{
        'stars': 2,
        'deck': <List<List<String>>>[<List<String>>[<String>['sa', 'ma']], <List<String>>[<String>['sa', 'ma']], <List<String>>[<String>['ma', 'sa']]],
        'joins': 3, 'snaps': 1, 'total_wrongs': 0, 'total_hints': 0, 'replays': 0, //
      }),
      (Object g) => (g as JoinGame).beats.firstWhere((String b) => b.startsWith('restored'), orElse: () => 'none'),
    ),
    8: (at(2), (Object g) => (g as TrailGame).beats.firstWhere((String b) => b.startsWith('restored'), orElse: () => 'none')),
  };
  // Steps 4 and 6 store v1 checkpoints (saved before VOCAB-01): step 4's
  // round-0 point is unchanged; step 6's banana-hall point (v1 1:play:1) is
  // migrated to the "say مَ" pause after the one مَ hall, never the banana hall.
  const Map<int, String> expectRestored = <int, String>{1: '2@9000', 3: '0:play:2', 5: '0:say:3', 6: 'resumeAfterIntro:3', 7: 'restored:2', 8: 'restored:2'};

  for (final int step in cases.keys) {
    testWidgets('step ${step + 1}: the saved checkpoint reaches its game through the path and is restored', (WidgetTester tester) async {
      screen(tester);
      final (MemoryProgressStore store, ChildProfile a) = await childAt(step);
      await store.saveCheckpoint(childId: a.childId, stepId: FathaIds.steps[step], checkpoint: cases[step]!.$1);
      final ProgressRepository r = await launch(store, a.childId);
      final Object g = await openStep(tester, r, step, pressStart: step == 1);
      expect(cases[step]!.$2(g), expectRestored[step]);
      await kill(tester);
    });

    testWidgets('step ${step + 1}: an invalid stored checkpoint is discarded and the game starts from its beginning', (WidgetTester tester) async {
      screen(tester);
      final (MemoryProgressStore store, ChildProfile a) = await childAt(step);
      await store.saveCheckpoint(childId: a.childId, stepId: FathaIds.steps[step], checkpoint: const GameCheckpoint(stateVersion: 99, nextRound: 1, roundsCompleted: 1, state: <String, Object?>{}));
      final ProgressRepository r = await launch(store, a.childId);
      final Object g = await openStep(tester, r, step, pressStart: step == 1);
      expect(cases[step]!.$2(g), anyOf('null', 'none'));
      expect(await store.loadCheckpoint(childId: a.childId, stepId: FathaIds.steps[step]), isNull);
      await kill(tester);
    });
  }

  for (final (int step, Type game) in <(int, Type)>[(0, RaClipGame), (2, SeenClipGame), (4, MaIntroGame)]) {
    testWidgets('intro step ${step + 1}: interrupted → recorded as interrupted, restarts from the beginning, one star when finished', (WidgetTester tester) async {
      screen(tester);
      final (MemoryProgressStore store, ChildProfile a) = await childAt(step);
      // Even a stray checkpoint for an intro is never used.
      await store.saveCheckpoint(childId: a.childId, stepId: FathaIds.steps[step], checkpoint: const GameCheckpoint(stateVersion: 1, nextRound: 1, roundsCompleted: 1, state: <String, Object?>{}));
      final ProgressRepository r1 = await launch(store, a.childId);
      final Object g1 = await openStep(tester, r1, step);
      expect(g1.runtimeType, game);
      await kill(tester);
      final ProgressRepository r2 = await launch(store, a.childId);
      expect(r2.interruptedAtLaunch, 1);
      expect(r2.pathProgress, step, reason: 'the intro is still the current card');
      expect(r2.pathStars, step, reason: 'no star for an interrupted intro');
      final Object g2 = await openStep(tester, r2, step);
      expect(identical(g1, g2), isFalse, reason: 'a fresh game, from the beginning');
      expect(await store.loadCheckpoint(childId: a.childId, stepId: FathaIds.steps[step]), isNull, reason: 'intros never resume half-way');
      final void Function()? complete = switch (g2) {
        final RaClipGame g => g.onComplete,
        final SeenClipGame g => g.onComplete,
        final MaIntroGame g => g.onComplete,
        _ => null,
      };
      complete!();
      await frames(tester);
      expect(r2.pathProgress, step + 1);
      expect(r2.pathStars, step + 1, reason: 'exactly one star');
      await kill(tester);
    });
  }
}

