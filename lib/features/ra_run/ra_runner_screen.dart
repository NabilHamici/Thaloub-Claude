import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../design_system/design_system.dart';
import '../../core/analytics/learning_events.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../../engines/common/design_camera.dart';
import '../../engines/thaloob_run/thaloob_run_game.dart';

/// S2 — native Flame jungle رَ runner (HTML is reference only).
///
/// Full-bleed landscape: the [GameWidget] fills the entire screen (including
/// under the notch). [applyRunnerCamera] height-locks design units so
/// `scale = screenH / 720` and `worldWidth = screenW / scale`. HUD chrome is
/// inset by [MediaQuery.padding] inside the game; the world ignores safe area.
class RaRunnerScreen extends StatefulWidget {
  const RaRunnerScreen({super.key, this.reduceMotion = false, this.resume, this.onCheckpoint, this.events});

  final bool reduceMotion;

  /// Saved position to continue from (SAVE-01, RUN-01).
  final GameCheckpoint? resume;

  /// Where the game's checkpoints go (the path saves them for the child).
  final CheckpointSink? onCheckpoint;

  /// Where the game reports attempts and learning events (Stage 3).
  final LearningEventSink? events;

  @override
  State<RaRunnerScreen> createState() => _RaRunnerScreenState();
}

class _RaRunnerScreenState extends State<RaRunnerScreen> {
  /// Matches the jungle sky wash so no scaffold pixel can flash green-wrong.
  static const Color _stageWash = Color(0xFF86E08E);

  /// Start-overlay wash (same as idle world fill).
  static const Color _startWash = Color(0xFF150C33);

  late final ThaloobRunGame _game = ThaloobRunGame(
    reduceMotion: widget.reduceMotion,
    resume: widget.resume,
    onCheckpoint: widget.onCheckpoint,
    events: widget.events,
    onComplete: () {
      _game.stopRunnerAudio();
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    },
    onHome: () {
      _game.stopRunnerAudio();
      if (mounted) {
        Navigator.of(context).maybePop(false);
      }
    },
  );
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // Simulator verification only (`--dart-define=RA_RUN_AUTOPLAY=1`): press
    // the start button after a beat, as a child would.
    if (ThaloobRunGame.autoplay) {
      Future<void>.delayed(const Duration(milliseconds: 1500), () {
        if (mounted && !_started) {
          setState(() => _started = true);
          _game.start();
        }
      });
    }
  }

  @override
  void dispose() {
    _game.stopRunnerAudio();
    super.dispose();
  }

  void _syncSafeInsets(BuildContext context) {
    final EdgeInsets pad = MediaQuery.paddingOf(context);
    _game.safeInsets = pad;
  }

  @override
  Widget build(BuildContext context) {
    _syncSafeInsets(context);
    return Scaffold(
      backgroundColor: _started ? _stageWash : _startWash,
      body: SizedBox.expand(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size screen = Size(
              constraints.maxWidth,
              constraints.maxHeight,
            );
            final double zoom = runnerZoomFor(screen);
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                GameWidget<ThaloobRunGame>(game: _game),
                if (!_started)
                  Positioned.fill(
                    child: ColoredBox(
                      color: const Color(0xEE1B1040),
                      child: Center(
                        child: Transform.scale(
                          scale: zoom,
                          child: BigCtaButton(
                            label: 'هَيّا نَبْدَأ',
                            height: 100,
                            minWidth: 360,
                            onPressed: () {
                              setState(() => _started = true);
                              _game.start();
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
