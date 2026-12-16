import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';

import 'resume_harness.dart';

/// Step 2 device check, run 1 of 2 (SAVE-01): play until a checkpoint at
/// round 3 or later is saved, then the process ends.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('step 2 run 1: play until a checkpoint, then end the process', (WidgetTester tester) async {
    final ResumeHarness h = ResumeHarness(1);
    final ProgressRepository repo = await h.setUpRun1();
    await h.launchStep(tester, repo);
    // The child presses «هَيّا نَبْدَأ».
    await tester.tap(find.text('هَيّا نَبْدَأ'));
    await h.frames(tester, const Duration(milliseconds: 500));
    final ThaloobRunGame g = tester.widget<GameWidget<ThaloobRunGame>>(find.byType(GameWidget<ThaloobRunGame>)).game!;
    g.autoPlay = true; // plays through the same input paths as a child
    await h.waitForCheckpoint(tester, repo, 2, const Duration(minutes: 4));
    await h.endRun1(tester);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
