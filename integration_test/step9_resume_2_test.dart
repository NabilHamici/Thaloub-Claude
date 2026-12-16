import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox, debugPrint;
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';

import 'resume_harness.dart';

/// Step 9 device check, run 2 of 2: a new process restores the saved round
/// and the valley, then plays to the end.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('step 9 run 2: restore the saved round, then finish', (WidgetTester tester) async {
    final ResumeHarness h = ResumeHarness(8);
    final (ProgressRepository repo, GameCheckpoint cp) = await h.setUpRun2(tester);
    await h.launchStep(tester, repo);
    final TrailGame g = tester.widget<GameWidget<TrailGame>>(find.byType(GameWidget<TrailGame>)).game!;
    final int k = cp.nextRound;
    expect(g.beats, contains('restored:$k'));
    expect(g.beats, isNot(contains('arrive')), reason: 'no opening story');
    expect(g.stars, k);
    expect(g.awake.where((double v) => v == 1).length, k.clamp(0, 4));
    if (k == 3) {
      expect(<String>[for (final TrailCard c in g.cards) c.letters.map((PaintLetter l) => l.name).join('-')], cp.state['card_order']);
    }
    debugPrint('[ResumeCheck] run 2: restored round ${k + 1}, stars ${g.stars}, monuments awake ${g.awake}');
    g.autoPlay = true;
    final bool done = await h.waitFor(tester, () async => repo.pathProgress == 9, const Duration(minutes: 4));
    expect(done, isTrue, reason: 'played to the end after the restore');
    await h.frames(tester, const Duration(seconds: 2));
    await h.verifyFinished(tester, repo);
    await tester.pumpWidget(const SizedBox());
    await h.frames(tester, const Duration(seconds: 1));
  }, timeout: const Timeout(Duration(minutes: 6)));
}
