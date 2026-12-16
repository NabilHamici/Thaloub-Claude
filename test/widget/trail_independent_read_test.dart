import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/data/local_store/memory_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/attempt/learning_records.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';
import 'package:osratouna_fatha/features/profiles/adult_gate.dart';
import 'package:osratouna_fatha/features/trail/trail_screen.dart';

/// Step 9's independent reading (PDF p14 Game 4 + observer cold read, p28):
/// the adult reaches the score only through the gate; the game holds; the
/// score is saved once as reading evidence, before the meaning picture.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => AudioManager.instance.debugVoicePlayHook = (String _) async {});
  tearDown(AudioManager.instance.resetSessionForTest);

  // Saved at the start of round 5 (the canvas): the reading comes first.
  const GameCheckpoint atCanvas = GameCheckpoint(stateVersion: 1, nextRound: 4, roundsCompleted: 4, state: <String, Object?>{'stars': 4, 'readings': 4, 'total_wrongs': 0, 'total_hints': 0, 'replays': 0});

  Future<void> frames(WidgetTester tester, double secs) async {
    for (int i = 0; i < (secs * 20).round(); i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('long-press + adult sum → score 0/1/2 → saved once; the child cannot skip while the adult scores', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    expect(TrailGame.acceptsCheckpoint(atCanvas), isTrue);
    final ProgressRepository repo = ProgressRepository(MemoryProgressStore());
    await repo.init();
    final String? sid = await repo.beginStep(8);
    await tester.pumpWidget(OsratounaApp(
      progress: repo,
      home: TrailScreen(
        reduceMotion: true,
        resume: atCanvas,
        onIndependentScore: (int s, int ms, String? help) => repo.recordIndependentRead(sessionId: sid, observerScore: s, durationMs: ms, assistance: help),
      ),
    ));
    await frames(tester, 2);
    final TrailGame g = tester.widget<GameWidget<TrailGame>>(find.byType(GameWidget<TrailGame>)).game!;
    expect(g.phase, TrailPhase.readAlone, reason: 'restored before the canvas: the reading comes first');

    // A plain tap on the corner does nothing (OBS-01).
    await tester.tap(find.byKey(const Key('trail-observer-hold')));
    await frames(tester, .5);
    expect(find.byKey(const Key('adult-gate')), findsNothing);

    AdultGate.debugNextQuestion = (21, 14);
    await tester.longPress(find.byKey(const Key('trail-observer-hold')));
    await frames(tester, .5);
    expect(g.observerHold, isTrue, reason: 'the game holds while the adult scores');
    g.tapAt(g.continueButton);
    expect(g.phase, TrailPhase.readAlone, reason: 'the child cannot skip past');
    await tester.tap(find.byKey(Key('adult-gate-option-${AdultGate.debugCurrentAnswer!}')));
    await frames(tester, .5);
    await tester.tap(find.byKey(const Key('trail-score-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('trail-score-save')));
    await frames(tester, .5);
    expect(g.observerHold, isFalse);
    final List<ReadingEvidence> e = await repo.store.readingEvidence(repo.activeChild!.childId);
    expect(e.single.probeId, 'FTH-01-post-game4');
    expect(e.single.observerScore, 2);
    expect(g.paintDone, 0, reason: 'scored before the meaning picture');
    await frames(tester, 4);
    g.tapAt(g.continueButton);
    expect(g.phase, TrailPhase.round);
    expect(g.round, 4);
    await tester.pumpWidget(const SizedBox());
  });
}
