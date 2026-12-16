import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/app/open_progress.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/domain/progress/progress_ids.dart';
import 'package:osratouna_fatha/domain/progress/progress_models.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/fatha_path/path_step_data.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_step_card.dart';

/// Shared steps for the Stage 2 device checks (SAVE-01): two separate app
/// processes on the real on-device SQLite store.
///
/// Run 1: a clean slate with child A (no nickname) at step [step] and child
/// B («ب») with its own progress and checkpoint; A plays step [step] until a
/// checkpoint at [minRound] or later is saved; the process then ends.
/// Run 2: a new process; A is picked in the launch picker; the step must
/// restore at the saved round; A plays to the end; the path star is granted
/// once; the checkpoint is cleared; B is untouched.
class ResumeHarness {
  ResumeHarness(this.step);

  final int step;
  String get stepId => FathaIds.steps[step];

  static const String bNick = 'ب';
  static const GameCheckpoint bCheckpoint = GameCheckpoint(stateVersion: 1, nextRound: 1, roundsCompleted: 1, state: <String, Object?>{'stars': 1, 'b': true});

  Future<ProgressRepository> open() async {
    AudioManager.instance.debugAdventurePlayHook = (String _) async {};
    final ProgressRepository repo = (await openDeviceProgress())!;
    expect(repo.store.isPersistent, isTrue);
    return repo;
  }

  ChildProfile childA(ProgressRepository r) => r.profiles.firstWhere((ChildProfile p) => p.nickname == null);
  ChildProfile childB(ProgressRepository r) => r.profiles.firstWhere((ChildProfile p) => p.nickname == bNick);

  /// Run 1 set-up: a clean slate with A and B.
  Future<ProgressRepository> setUpRun1() async {
    final ProgressRepository repo = await open();
    for (final ChildProfile p in repo.profiles.toList()) {
      await repo.deleteChild(p.childId);
    }
    final ChildProfile a = repo.profiles.single;
    final ChildProfile b = await repo.addChild(avatarKey: 'star', nickname: bNick);
    for (int i = 0; i < step; i++) {
      await repo.store.completeStep(childId: a.childId, stepId: FathaIds.steps[i]);
    }
    for (int i = 0; i < 3; i++) {
      await repo.store.completeStep(childId: b.childId, stepId: FathaIds.steps[i]);
    }
    await repo.store.saveCheckpoint(childId: b.childId, stepId: stepId, checkpoint: bCheckpoint);
    await repo.selectChild(a.childId);
    debugPrint('[ResumeCheck] run 1: child A ${a.childId} at step ${step + 1}; child B ${b.childId}');
    return repo;
  }

  Future<void> frames(WidgetTester tester, Duration d) async {
    final Stopwatch sw = Stopwatch()..start();
    while (sw.elapsed < d) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Opens the path and launches the step's card.
  Future<void> launchStep(WidgetTester tester, ProgressRepository repo) async {
    await tester.pumpWidget(OsratounaApp(progress: repo, home: const AdventurePathScreen(forceReduceMotion: true)));
    await frames(tester, const Duration(milliseconds: 600));
    final Finder card = find.text(RasamaPath.steps[step].title);
    final Finder rail = find.descendant(of: find.byType(PathCardRail), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(card, 220, scrollable: rail);
    await tester.pump();
    await tester.tap(card);
    await frames(tester, const Duration(seconds: 2));
  }

  /// Waits (real time) until [f] or [max]; returns whether it happened.
  Future<bool> waitFor(WidgetTester tester, Future<bool> Function() f, Duration max) async {
    final Stopwatch sw = Stopwatch()..start();
    while (sw.elapsed < max) {
      if (await f()) {
        return true;
      }
      await frames(tester, const Duration(milliseconds: 500));
    }
    return f();
  }

  /// Run 1: wait for a checkpoint at [minRound] or later for child A.
  Future<GameCheckpoint> waitForCheckpoint(WidgetTester tester, ProgressRepository repo, int minRound, Duration max, {bool Function(GameCheckpoint c)? when}) async {
    final ChildProfile a = childA(repo);
    GameCheckpoint? cp;
    final bool ok = await waitFor(tester, () async {
      cp = await repo.store.loadCheckpoint(childId: a.childId, stepId: stepId);
      return cp != null && cp!.nextRound >= minRound && (when == null || when(cp!));
    }, max);
    expect(ok, isTrue, reason: 'a checkpoint at round $minRound+ was saved');
    debugPrint('[ResumeCheck] run 1: checkpoint saved for A: $cp — ending the process now');
    return cp!;
  }

  /// Run 1 end: the widget tree goes away without the step finishing or
  /// being left (no outcome is written — exactly like the process being
  /// killed), then the process ends with the test.
  Future<void> endRun1(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await frames(tester, const Duration(seconds: 2));
  }

  /// Run 2 start: picks A in the launch picker (several profiles).
  Future<(ProgressRepository, GameCheckpoint)> setUpRun2(WidgetTester tester) async {
    final ProgressRepository repo = await open();
    expect(repo.activeChild, isNull, reason: 'several profiles: the picker asks who plays');
    expect(repo.interruptedAtLaunch, greaterThanOrEqualTo(1), reason: 'the killed session is closed as interrupted');
    final ChildProfile a = childA(repo);
    final GameCheckpoint? cp = await repo.store.loadCheckpoint(childId: a.childId, stepId: stepId);
    expect(cp, isNotNull, reason: 'the checkpoint survived the restart');
    await tester.pumpWidget(OsratounaApp(progress: repo, home: const AdventurePathScreen(forceReduceMotion: true)));
    await frames(tester, const Duration(milliseconds: 600));
    await tester.tap(find.byKey(Key('pick-${a.childId}')));
    await frames(tester, const Duration(milliseconds: 600));
    expect(repo.activeChild!.childId, a.childId);
    expect(repo.pathProgress, step, reason: 'the step is still the current card');
    debugPrint('[ResumeCheck] run 2: A ${a.childId}, interrupted ${repo.interruptedAtLaunch}, checkpoint $cp');
    return (repo, cp!);
  }

  /// Run 2 end: the step completed once, its checkpoint cleared, B untouched.
  Future<void> verifyFinished(WidgetTester tester, ProgressRepository repo) async {
    final ChildProfile a = childA(repo), b = childB(repo);
    final ChildProgress pa = await repo.store.progress(a.childId);
    expect(pa.isDone(stepId), isTrue);
    expect(pa.pathStars, step + 1, reason: 'exactly one new path star');
    expect(pa.steps[stepId]!.timesCompleted, 1);
    expect(await repo.store.loadCheckpoint(childId: a.childId, stepId: stepId), isNull, reason: 'cleared on completion');
    final ChildProgress pb = await repo.store.progress(b.childId);
    expect(pb.pathStars, 3, reason: "child B's progress is untouched");
    final GameCheckpoint? cb = await repo.store.loadCheckpoint(childId: b.childId, stepId: stepId);
    expect(cb?.state['b'], isTrue, reason: "child B's checkpoint is untouched");
    expect(tester.widget<PathCardRail>(find.byType(PathCardRail)).progress, step + 1);
    debugPrint('[ResumeCheck] run 2 passed: A progress ${repo.pathProgress}, stars ${pa.pathStars}; B stars ${pb.pathStars}, B checkpoint kept');
  }
}
