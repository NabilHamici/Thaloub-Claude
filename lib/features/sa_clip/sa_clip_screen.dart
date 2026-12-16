import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../engines/seen_clip/seen_clip_game.dart';
import '../common/intro_skip.dart';
import '../fatha_path/adventure_path_screen.dart';

/// Path 3 — native Flame Letter س intro (HTML is reference only).
///
/// GamePlay2 VO: ThisIsLetterSA → LetterSaSaysSA → LetterSA × 3 → JustLikeSamaka.
class SaClipScreen extends StatefulWidget {
  const SaClipScreen({super.key, this.reduceMotion = false, this.skippable = false});

  /// The child has completed this intro before: show the skip button
  /// (replays only; the first time it plays in full).
  final bool skippable;


  final bool reduceMotion;

  @override
  State<SaClipScreen> createState() => _SaClipScreenState();
}

class _SaClipScreenState extends State<SaClipScreen> {
  static const Color _stageWash = Color(0xFFFFF3DC);

  late final SeenClipGame _game = SeenClipGame(
    reduceMotion: widget.reduceMotion,
    onComplete: () => _leave(completed: true),
    onHome: () => _leave(completed: false),
  );

  void _leave({required bool completed}) {
    _game.cancelForExit();
    if (!mounted) {
      return;
    }
    final NavigatorState nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop(completed);
      return;
    }
    // Debug root (`SA_CLIP=1`): return to the path with step 3 done when ok.
    nav.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => AdventurePathScreen(
          initialProgress: completed ? 3 : 2,
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startWhenReady();
    });
  }

  @override
  void dispose() {
    _game.cancelForExit();
    super.dispose();
  }

  Future<void> _startWhenReady() async {
    await _game.loaded;
    if (!mounted || _game.started) {
      return;
    }
    _game.start();
  }

  @override
  Widget build(BuildContext context) {
    _game.syncSafeInsets(context);
    return Scaffold(
      backgroundColor: _stageWash,
      body: IntroSkip(
        enabled: widget.skippable,
        onSkip: () => _leave(completed: false),
        child: SizedBox.expand(child: GameWidget<SeenClipGame>(game: _game)),
      ),
    );
  }
}
