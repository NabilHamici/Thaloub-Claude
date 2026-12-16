import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';

import 'resume_harness.dart';

/// Step 7 device check, run 1 of 2 (SAVE-01): play until a checkpoint at
/// round 3 or later is saved, then the process ends.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('step 7 run 1: play until a checkpoint, then end the process', (WidgetTester tester) async {
    final ResumeHarness h = ResumeHarness(6);
    final ProgressRepository repo = await h.setUpRun1();
    await h.launchStep(tester, repo);
    final PaintGame g = tester.widget<GameWidget<PaintGame>>(find.byType(GameWidget<PaintGame>)).game!;
    g.autoPlay = true; // plays through the same input paths as a child
    await h.waitForCheckpoint(tester, repo, 2, const Duration(minutes: 4));
    await h.endRun1(tester);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
