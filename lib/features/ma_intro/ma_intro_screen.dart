import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../engines/ma_intro/ma_intro_game.dart';
import '../common/intro_skip.dart';

/// Path step 5 — the Letter مَ intro, "The Sleeping Letter Machine".
/// Pops `true` when it finishes, `false` from the home button.
class MaIntroScreen extends StatefulWidget {
  const MaIntroScreen({super.key, this.reduceMotion = false, this.skippable = false});

  /// The child has completed this intro before: show the skip button
  /// (replays only; the first time it plays in full).
  final bool skippable;


  final bool reduceMotion;

  @override
  State<MaIntroScreen> createState() => _MaIntroScreenState();
}

class _MaIntroScreenState extends State<MaIntroScreen> {
  late final MaIntroGame _game = MaIntroGame(
    reduceMotion: widget.reduceMotion,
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
      backgroundColor: const Color(0xFF3B3F86),
      body: IntroSkip(
        enabled: widget.skippable,
        onSkip: () => _leave(false),
        child: SizedBox.expand(child: GameWidget<MaIntroGame>(game: _game)),
      ),
    );
  }
}
