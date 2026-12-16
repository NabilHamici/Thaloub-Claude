import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../engines/clip/ra_clip_game.dart';
import '../common/intro_skip.dart';
import '../fatha_path/adventure_path_screen.dart';

/// S1 — native Flame letter intro (HTML is reference only).
///
/// Starts immediately on entry (no pre-intro CTA). The card tap that opens
/// this route is the user gesture for audio.
///
/// Layout: full-bleed [GameWidget] (no SafeArea, no contain-fit 1280 box).
/// Same height-locked expand camera as the runner.
class RaClipScreen extends StatefulWidget {
  const RaClipScreen({super.key, this.reduceMotion = false, this.skippable = false});

  /// The child has completed this intro before: show the skip button
  /// (replays only; the first time it plays in full).
  final bool skippable;


  final bool reduceMotion;

  @override
  State<RaClipScreen> createState() => _RaClipScreenState();
}

class _RaClipScreenState extends State<RaClipScreen> {
  static const Color _stageWash = Color(0xFFFFF7E6);

  late final RaClipGame _game = RaClipGame(
    reduceMotion: widget.reduceMotion,
    onComplete: () => _leave(completed: true),
    onHome: () => _leave(completed: false),
  );

  /// Pop back to the adventure path when pushed from it. If this screen is
  /// the root (e.g. `--dart-define=RA_CLIP=1`), replace with the path so the
  /// exit wipe never lands on a black empty navigator.
  void _leave({required bool completed}) {
    if (!mounted) {
      return;
    }
    final NavigatorState nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop(completed);
      return;
    }
    nav.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => AdventurePathScreen(
          initialProgress: completed ? 1 : 0,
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

  Future<void> _startWhenReady() async {
    await _game.loaded;
    if (!mounted || _game.started) {
      return;
    }
    _game.start();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _stageWash,
      body: IntroSkip(
        enabled: widget.skippable,
        onSkip: () => _leave(completed: false),
        child: SizedBox.expand(child: GameWidget<RaClipGame>(game: _game)),
      ),
    );
  }
}
