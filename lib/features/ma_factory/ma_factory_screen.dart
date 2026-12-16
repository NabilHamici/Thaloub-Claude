import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/analytics/learning_events.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../../engines/ma_factory/ma_factory_game.dart';

/// Path step 6 — the Letter مَ factory catching game.
/// Pops `true` when it finishes, `false` from the home button.
class MaFactoryScreen extends StatefulWidget {
  const MaFactoryScreen({super.key, this.reduceMotion = false, this.resume, this.onCheckpoint, this.events});

  final bool reduceMotion;

  /// Saved position to continue from (SAVE-01).
  final GameCheckpoint? resume;

  /// Where the game's checkpoints go (the path saves them for the child).
  final CheckpointSink? onCheckpoint;

  /// Where the game reports attempts and learning events (Stage 3).
  final LearningEventSink? events;

  @override
  State<MaFactoryScreen> createState() => _MaFactoryScreenState();
}

class _MaFactoryScreenState extends State<MaFactoryScreen> {
  late final MaFactoryGame _game = MaFactoryGame(
    reduceMotion: widget.reduceMotion,
    resume: widget.resume,
    onCheckpoint: widget.onCheckpoint,
    events: widget.events,
    onComplete: () => _leave(true),
    onHome: () => _leave(false),
    // The game plays each cue's effect itself; this only logs it.
    onCue: (MaFactoryCue cue) => debugPrint('[MaFactory] sfx cue: ${cue.name}'),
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
      backgroundColor: const Color(0xFF26517A),
      body: SizedBox.expand(child: GameWidget<MaFactoryGame>(game: _game)),
    );
  }
}
