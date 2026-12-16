import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox, debugPrint;
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';

import 'resume_harness.dart';

/// Step 6 device check, run 2 of 2: a new process restores the saved
/// position, then plays to the end.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('step 6 run 2: restore the saved position, then finish', (WidgetTester tester) async {
    final ResumeHarness h = ResumeHarness(5);
    final (ProgressRepository repo, GameCheckpoint cp) = await h.setUpRun2(tester);
    await h.launchStep(tester, repo);
    final MaFactoryGame g = tester.widget<GameWidget<MaFactoryGame>>(find.byType(GameWidget<MaFactoryGame>)).game!;
    final int k = cp.nextRound;
    expect(g.restoredAt, '$k:${cp.state['stage']}:${cp.state['found']}');
    expect(g.stage, 0, reason: 'one hall since VOCAB-01');
    if (cp.state['stage'] == 'play' && k < 1) {
      expect(g.cargo.length, cp.state['found']);
      expect(g.dist.round(), cp.state['dist']);
    }
    debugPrint('[ResumeCheck] run 2: restored ${g.restoredAt}, hall ${g.stage + 1}, cargo ${g.cargo.length}, cart at ${g.dist.round()}');
    g.autoPush = true;
    final bool done = await h.waitFor(tester, () async => repo.pathProgress == 6, const Duration(minutes: 4));
    expect(done, isTrue, reason: 'played to the end after the restore');
    await h.frames(tester, const Duration(seconds: 2));
    await h.verifyFinished(tester, repo);
    await tester.pumpWidget(const SizedBox());
    await h.frames(tester, const Duration(seconds: 1));
  }, timeout: const Timeout(Duration(minutes: 7)));
}
