import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart' show Offset, SizedBox, debugPrint;
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';

import 'resume_harness.dart';

/// Step 2 device check, run 2 of 2: a new process restores the saved
/// position, then plays to the end.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('step 2 run 2: restore the saved position, then finish', (WidgetTester tester) async {
    final ResumeHarness h = ResumeHarness(1);
    final (ProgressRepository repo, GameCheckpoint cp) = await h.setUpRun2(tester);
    await h.launchStep(tester, repo);
    // The child presses «هَيّا نَبْدَأ».
    await tester.tap(find.text('هَيّا نَبْدَأ'));
    await h.frames(tester, const Duration(milliseconds: 500));
    final ThaloobRunGame g = tester.widget<GameWidget<ThaloobRunGame>>(find.byType(GameWidget<ThaloobRunGame>)).game!;
    final int k = cp.nextRound;
    expect(g.restoredAt, '$k@${cp.state['u']}');
    expect(g.collected, k);
    expect(g.u.round(), cp.state['u']);
    expect(g.slots.where((bool s) => s).length, k);
    debugPrint('[ResumeCheck] run 2: restored ${g.restoredAt}: ${g.collected} رَ caught, at ${g.u.round()}');
    g.autoPlay = true;
    final Stopwatch sw = Stopwatch()..start();
    while (!g.dockOn && sw.elapsed < const Duration(minutes: 3)) {
      await h.frames(tester, const Duration(milliseconds: 300));
    }
    expect(g.dockOn, isTrue, reason: 'the run reached the finish');
    // The child taps the «هَيّا نُكْمِل» dock: a real tap at the dock's place
    // on screen (world → screen through the game's camera), handled by the
    // game's own onTapDown.
    await h.frames(tester, const Duration(milliseconds: 600));
    final Vector2 inWidget = g.camera.localToGlobal(Vector2(g.midX, 640));
    final Offset origin = tester.getTopLeft(find.byType(GameWidget<ThaloobRunGame>));
    final Offset at = origin + Offset(inWidget.x, inWidget.y);
    debugPrint('[ResumeCheck] run 2: tapping the finish dock at $at');
    await tester.tapAt(at);
    await h.frames(tester, const Duration(milliseconds: 600));
    final bool done = await h.waitFor(tester, () async => repo.pathProgress == 2, const Duration(minutes: 4));
    expect(done, isTrue, reason: 'played to the end after the restore');
    await h.frames(tester, const Duration(seconds: 2));
    await h.verifyFinished(tester, repo);
    await tester.pumpWidget(const SizedBox());
    await h.frames(tester, const Duration(seconds: 1));
  }, timeout: const Timeout(Duration(minutes: 7)));
}
