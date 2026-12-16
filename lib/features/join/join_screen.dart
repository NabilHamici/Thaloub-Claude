import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/analytics/learning_events.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../../engines/join/join_game.dart';

/// Path step 8 — «جِسْرُ الحُروف» (intro + five rounds).
/// Pops `true` when it finishes, `false` from the home button.
class JoinScreen extends StatefulWidget {
  const JoinScreen({super.key, this.reduceMotion = false, this.resume, this.onCheckpoint, this.events});

  final bool reduceMotion;

  /// Saved position to continue from (SAVE-01).
  final GameCheckpoint? resume;

  /// Where the game's checkpoints go (the path saves them for the child).
  final CheckpointSink? onCheckpoint;

  /// Where the game reports attempts and learning events (Stage 3).
  final LearningEventSink? events;

  @override
  State<JoinScreen> createState() => _JoinScreenState();
}

class _JoinScreenState extends State<JoinScreen> {
  late final JoinGame _game = JoinGame(
    reduceMotion: widget.reduceMotion,
    resume: widget.resume,
    onCheckpoint: widget.onCheckpoint,
    events: widget.events,
    onComplete: () => _leave(true),
    onHome: () => _leave(false),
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
      backgroundColor: const Color(0xFF9FD2FF),
      body: SizedBox.expand(child: GameWidget<JoinGame>(game: _game)),
    );
  }
}
