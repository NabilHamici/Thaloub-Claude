import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/app/open_progress.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/design_system/design_system.dart';
import 'package:osratouna_fatha/domain/progress/progress_models.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/fatha_path/path_step_data.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_step_card.dart';
import 'package:osratouna_fatha/features/ra_run/ra_runner_screen.dart';

/// Device restart check, run 1 of 2 (SAVE-01 step level, REWARD-01).
/// Uses the real on-device SQLite store. Completes step 1 through the path
/// and leaves step 2 open when the process ends; run 2 (a new app process)
/// checks what was saved.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('run 1: finish step 1, then leave step 2 open', (WidgetTester tester) async {
    final ProgressRepository repo = (await openDeviceProgress())!;
    expect(repo.store.isPersistent, isTrue);
    // A clean slate on this simulator: remove profiles left by earlier runs.
    for (final ChildProfile p in repo.profiles.toList()) {
      await repo.deleteChild(p.childId);
    }
    expect(repo.profiles, hasLength(1));
    expect(repo.pathProgress, 0);
    debugPrint('[RestartCheck] run 1 child ${repo.activeChild!.childId}');

    await tester.pumpWidget(OsratounaApp(progress: repo, home: const AdventurePathScreen(forceReduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(RasamaPath.steps[0].title));
    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final RaClipGame g = tester.widget<GameWidget<RaClipGame>>(find.byType(GameWidget<RaClipGame>)).game!;
    g.onComplete!();
    for (int i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.widget<PathCardRail>(find.byType(PathCardRail)).progress, 1);
    expect(tester.widget<StarChipNabil>(find.byType(StarChipNabil)).count, 1);

    // Open step 2 and end the process mid-game (no completion, no home).
    final Finder step2 = find.text(RasamaPath.steps[1].title);
    await tester.ensureVisible(step2);
    await tester.tap(step2);
    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(RaRunnerScreen), findsOneWidget);
    debugPrint('[RestartCheck] run 1 done: progress ${repo.pathProgress}, stars ${repo.pathStars}; step 2 left open');
  });
}
