import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/analytics/learning_events.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../../engines/sa_balloons/sa_balloon_game.dart';

/// Path step 4 — Letter س balloon game (native Flame, full-bleed landscape).
///
/// Pops `true` when the child finishes (the path marks step 4 complete) and
/// `false` from the home button.
class SaBalloonScreen extends StatefulWidget {
  const SaBalloonScreen({super.key, this.reduceMotion = false, this.resume, this.onCheckpoint, this.events});

  final bool reduceMotion;

  /// Saved position to continue from (SAVE-01).
  final GameCheckpoint? resume;

  /// Where the game's checkpoints go (the path saves them for the child).
  final CheckpointSink? onCheckpoint;

  /// Where the game reports attempts and learning events (Stage 3).
  final LearningEventSink? events;

  @override
  State<SaBalloonScreen> createState() => _SaBalloonScreenState();
}

class _SaBalloonScreenState extends State<SaBalloonScreen> {
  static const Color _stageWash = Color(0xFF2B2363);

  late final SaBalloonGame _game = SaBalloonGame(
    reduceMotion: widget.reduceMotion,
    resume: widget.resume,
    onCheckpoint: widget.onCheckpoint,
    events: widget.events,
    onComplete: () => _leave(true),
    onHome: () => _leave(false),
    // Voices are played by the game itself (GamePlay3). These cues are the
    // hooks for sound effects, which are not provided yet.
    onAudioCue: (SaBalloonCue cue) => debugPrint('[SaBalloon] sfx cue: ${cue.name}'),
  );

  bool _left = false;

  void _leave(bool completed) {
    _game.cancelForExit();
    if (_left || !mounted) {
      return;
    }
    _left = true;
    Navigator.of(context).maybePop(completed);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _game.loaded;
      if (mounted) {
        _game.start();
      }
    });
  }

  @override
  void dispose() {
    _game.cancelForExit();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _game.syncSafeInsets(context);
    return Scaffold(
      backgroundColor: _stageWash,
      body: SizedBox.expand(child: GameWidget<SaBalloonGame>(game: _game)),
    );
  }
}
