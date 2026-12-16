import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox, debugPrint;
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';

import 'resume_harness.dart';

/// Step 7 device check, run 2 of 2: a new process restores the saved
/// position, then plays to the end.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('step 7 run 2: restore the saved position, then finish', (WidgetTester tester) async {
    final ResumeHarness h = ResumeHarness(6);
    final (ProgressRepository repo, GameCheckpoint cp) = await h.setUpRun2(tester);
    await h.launchStep(tester, repo);
    final PaintGame g = tester.widget<GameWidget<PaintGame>>(find.byType(GameWidget<PaintGame>)).game!;
    final int k = cp.nextRound;
    expect(g.beats, contains('restored:$k'));
    expect(g.stars, k);
    expect(g.painted.values.where((double v) => v >= 1).length, k, reason: 'the regions painted so far');
    expect(g.boardPlaced, isTrue);
    debugPrint('[ResumeCheck] run 2: restored round ${k + 1}, stars ${g.stars}, painted ${g.painted.length}');
    g.autoPlay = true;
    final bool done = await h.waitFor(tester, () async => repo.pathProgress == 7, const Duration(minutes: 4));
    expect(done, isTrue, reason: 'played to the end after the restore');
    await h.frames(tester, const Duration(seconds: 2));
    await h.verifyFinished(tester, repo);
    await tester.pumpWidget(const SizedBox());
    await h.frames(tester, const Duration(seconds: 1));
  }, timeout: const Timeout(Duration(minutes: 7)));
}
