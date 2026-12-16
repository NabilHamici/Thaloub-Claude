import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox, debugPrint;
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_game.dart';

import 'resume_harness.dart';

/// Step 4 device check, run 2 of 2: a new process restores the saved
/// position, then plays to the end.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('step 4 run 2: restore the saved position, then finish', (WidgetTester tester) async {
    final ResumeHarness h = ResumeHarness(3);
    final (ProgressRepository repo, GameCheckpoint cp) = await h.setUpRun2(tester);
    await h.launchStep(tester, repo);
    final SaBalloonGame g = tester.widget<GameWidget<SaBalloonGame>>(find.byType(GameWidget<SaBalloonGame>)).game!;
    final int k = cp.nextRound;
    expect(g.restoredAt, '$k:${cp.state['stage']}:${cp.state['found']}');
    expect(g.round, 0, reason: 'one roof since VOCAB-01');
    expect(g.scroll, closeTo(0, 1e-6), reason: 'over the right roof');
    debugPrint('[ResumeCheck] run 2: restored ${g.restoredAt}, roof ${g.round + 1}, found ${g.found}');
    g.autoTaps = true;
    final bool done = await h.waitFor(tester, () async => repo.pathProgress == 4, const Duration(minutes: 4));
    expect(done, isTrue, reason: 'played to the end after the restore');
    await h.frames(tester, const Duration(seconds: 2));
    await h.verifyFinished(tester, repo);
    await tester.pumpWidget(const SizedBox());
    await h.frames(tester, const Duration(seconds: 1));
  }, timeout: const Timeout(Duration(minutes: 7)));
}
