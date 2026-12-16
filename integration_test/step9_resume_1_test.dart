import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';

import 'resume_harness.dart';

/// Step 9 device check, run 1 of 2 (SAVE-01): play into round 4 (the find
/// round), then the process ends.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('step 9 run 1: play until a round-4 checkpoint, then end the process', (WidgetTester tester) async {
    final ResumeHarness h = ResumeHarness(8);
    final ProgressRepository repo = await h.setUpRun1();
    await h.launchStep(tester, repo);
    final TrailGame g = tester.widget<GameWidget<TrailGame>>(find.byType(GameWidget<TrailGame>)).game!;
    g.autoPlay = true; // plays through the same input paths as a child
    await h.waitForCheckpoint(tester, repo, 3, const Duration(minutes: 4));
    await h.endRun1(tester);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
