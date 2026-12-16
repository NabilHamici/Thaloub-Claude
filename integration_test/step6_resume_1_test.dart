import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';

import 'resume_harness.dart';

/// Step 6 device check, run 1 of 2 (SAVE-01): play until a checkpoint at
/// mid-round point (two caught, or the "say it" pause) is saved, then the
/// process ends.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('step 6 run 1: play until a checkpoint, then end the process', (WidgetTester tester) async {
    final ResumeHarness h = ResumeHarness(5);
    final ProgressRepository repo = await h.setUpRun1();
    await h.launchStep(tester, repo);
    final MaFactoryGame g = tester.widget<GameWidget<MaFactoryGame>>(find.byType(GameWidget<MaFactoryGame>)).game!;
    g.autoPush = true; // plays through the same input paths as a child
    // One round since VOCAB-01: stop mid-round (two caught) or at the
    // "say it" pause, not at the finale.
    await h.waitForCheckpoint(tester, repo, 0, when: (GameCheckpoint c) => c.state['stage'] == 'say' || ((c.state['found'] as int?) ?? 0) >= 2, const Duration(minutes: 4));
    await h.endRun1(tester);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
