import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/navigation/adventure_launch_route.dart';
import '../../core/audio/audio_manager.dart';
import '../../data/content_pack/content_pack.dart';
import '../../data/repositories/progress_repository.dart';
import '../../data/repositories/session_recorder.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../../domain/progress/progress_ids.dart';
import '../../engines/join/join_game.dart';
import '../../engines/ma_factory/ma_factory_game.dart';
import '../../engines/paint/paint_game.dart';
import '../../engines/sa_balloons/sa_balloon_game.dart';
import '../../engines/thaloob_run/thaloob_run_game.dart';
import '../../engines/trail/trail_game.dart';
import '../join/join_screen.dart';
import '../ma_factory/ma_factory_screen.dart';
import '../ma_intro/ma_intro_screen.dart';
import '../paint/paint_screen.dart';
import '../ra_run/ra_clip_screen.dart';
import '../ra_run/ra_runner_screen.dart';
import '../sa_balloons/sa_balloon_screen.dart';
import '../sa_clip/sa_clip_screen.dart';
import '../trail/trail_screen.dart';
import 'path_step_data.dart';
import 'widgets/path_step_card.dart' show pathStepArt;

/// How a launched step ended.
enum StepOutcome {
  /// The child finished the activity: the caller saves the completion.
  finished,

  /// The child left early (or the screen went away): already abandoned.
  left,

  /// No activity exists for this step (the caller may play a placeholder).
  noActivity,
}

/// Opens one step of the رَسَمَ journey: session, checkpoint, recorder, the
/// step's screen, and the Lingokids-style entry from the tapped card.
///
/// Shared by Home's step grid and the adventure path, so both launch a step
/// exactly the same way. Progress rules live in [ProgressRepository]; this
/// class only sequences the calls the path screen always made.
class StepLauncher {
  StepLauncher();

  final AdventureLaunchController _launch = AdventureLaunchController();

  /// True while an entry is running (double taps are ignored).
  bool get busy => _launch.busy;

  /// Which checkpoints each step's game can restore (steps without
  /// round-level restore restart from the beginning).
  static final Map<int, bool Function(GameCheckpoint)> acceptsCheckpoint = <int, bool Function(GameCheckpoint)>{
    1: ThaloobRunGame.acceptsCheckpoint,
    3: SaBalloonGame.acceptsCheckpoint,
    5: MaFactoryGame.acceptsCheckpoint,
    6: PaintGame.acceptsCheckpoint,
    7: JoinGame.acceptsCheckpoint,
    8: TrailGame.acceptsCheckpoint,
  };

  /// Path indexes of the letter intros (steps 1, 3, 5): replayable.
  static const Set<int> introSteps = <int>{0, 2, 4};

  /// Runs step [i]. [isMounted] is the caller's `mounted`; [sourceRect] is
  /// the tapped card in global coordinates; [tileArt] overrides the flying
  /// illustration (Home passes its own variant of the art).
  Future<(StepOutcome, String?)> run(
    BuildContext context, {
    required ProgressRepository repo,
    required int i,
    required bool Function() isMounted,
    required bool reduceMotion,
    Rect? sourceRect,
    Widget? tileArt,
  }) async {
    final PathStepData step = RasamaPath.steps[i];

    // The session opens first, then the child's checkpoint for this step
    // (SAVE-01): a game resumes from it if it accepts it, and saves new ones
    // through [repo] at its safe points.
    // The letter recordings are the audio-sensitive part of every game:
    // they load during the entry, before the child can act (PDF p27). Not
    // awaited: a slow load never delays or freezes play.
    unawaited(AudioManager.instance.preload(<String>[for (final LetterSpec l in ContentCatalog.fatha.letters.values) l.audio]));
    final String? session = await repo.beginStep(i);
    if (!isMounted()) {
      await repo.abandonStep(session);
      return (StepOutcome.left, session);
    }
    GameCheckpoint? resume = await repo.checkpointFor(i);
    final bool Function(GameCheckpoint)? accepts = acceptsCheckpoint[i];
    if (resume != null && (accepts == null || !accepts(resume))) {
      await repo.discardCheckpoint(i);
      resume = null;
    }
    if (!isMounted() || !context.mounted) {
      await repo.abandonStep(session);
      return (StepOutcome.left, session);
    }
    void save(GameCheckpoint c) => unawaited(repo.saveCheckpoint(i, session, c));
    // Attempts and learning events of this session (PDF §9.3, §11.1).
    final SessionRecorder? rec = repo.recorderFor(i, session);
    rec?.event('engine_start', <String, Object?>{'resumed_round': resume?.nextRound});

    // An intro this child has already completed may be skipped on replay
    // (PDF p8, p27); the first and any interrupted visit play in full.
    final bool replay = repo.progress.isDone(FathaIds.steps[i]);

    final Widget? game = switch (i) {
      0 => RaClipScreen(reduceMotion: reduceMotion, skippable: replay),
      1 => RaRunnerScreen(reduceMotion: reduceMotion, resume: resume, onCheckpoint: save, events: rec),
      2 => SaClipScreen(reduceMotion: reduceMotion, skippable: replay),
      3 => SaBalloonScreen(reduceMotion: reduceMotion, resume: resume, onCheckpoint: save, events: rec),
      4 => MaIntroScreen(reduceMotion: reduceMotion, skippable: replay),
      5 => MaFactoryScreen(reduceMotion: reduceMotion, resume: resume, onCheckpoint: save, events: rec),
      6 => PaintScreen(reduceMotion: reduceMotion, resume: resume, onCheckpoint: save, events: rec),
      7 => JoinScreen(reduceMotion: reduceMotion, resume: resume, onCheckpoint: save, events: rec),
      8 => TrailScreen(
          reduceMotion: reduceMotion,
          resume: resume,
          onCheckpoint: save,
          events: rec,
          // The adult may score the independent reading (post-Game-4 cold read).
          onIndependentScore: (int score, int ms, String? help) => repo.recordIndependentRead(sessionId: session, observerScore: score, durationMs: ms, assistance: help),
        ),
      _ => null,
    };
    if (game == null) {
      return (StepOutcome.noActivity, session);
    }

    // The tapped card becomes the start of the entry: its art lifts off,
    // a sheet in the step's colours rises and the tile lands centre stage
    // before dissolving into the activity (Lingokids-style launch).
    final PathNodePalette pal = step.palette;
    final Size screen = MediaQuery.sizeOf(context);
    final bool? ok = await _launch.push<bool>(
      context,
      builder: (BuildContext context) => game,
      reduceMotion: reduceMotion,
      spec: LaunchSpec(
        sourceRect: sourceRect ?? Rect.fromCenter(center: screen.center(Offset.zero), width: 200, height: 150),
        palette: LaunchPalette(light: pal.c1, deep: pal.c2, edge: pal.edge),
        tile: tileArt ?? pathStepArt(step),
        title: step.title,
        watermark: step.letter,
      ),
    );
    // Recorded even if the caller is gone: the child finished the step.
    if (ok == true) {
      return (StepOutcome.finished, session);
    }
    await repo.abandonStep(session);
    return (StepOutcome.left, session);
  }
}
