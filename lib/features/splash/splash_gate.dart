import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/widgets/design_stage.dart';
import '../../core/audio/audio_manager.dart';
import '../../design_system/tokens/nabil_colors.dart';
import '../home/widgets/home_world.dart';
import 'official_icon.dart';
import 'splash_scene.dart';
import 'splash_timeline.dart';

/// Plays the opening once per cold start, above [child] (the profile gate →
/// Home), then gets out of the way for good.
///
/// [child] is built underneath from the first frame but kept offstage: Home's
/// sky starts on the same frame as the splash's identical sky, its art is
/// decoded early, and its state survives the hand-off (same element, never
/// rebuilt). Returning Home, switching games or profiles, or resuming from
/// the background never shows the splash again: it is not a route, and the
/// once-per-process flag is set before the first frame.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.child, this.enabled = true, this.forceReduceMotion, this.sound = true});

  final Widget child;

  /// False for developer launch flags and test overrides.
  final bool enabled;
  final bool? forceReduceMotion;

  /// Sparkle + chord (respects the app's sound switch). Off in tests.
  final bool sound;

  static bool _playedThisProcess = false;

  /// Whether the opening already ran in this app process.
  static bool get playedThisProcess => _playedThisProcess;

  @visibleForTesting
  static void resetForTest() => _playedThisProcess = false;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  late bool _showing;
  bool _revealing = false;

  @override
  void initState() {
    super.initState();
    _showing = widget.enabled && !SplashGate._playedThisProcess;
    if (_showing) {
      SplashGate._playedThisProcess = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    // One fixed shape, so the child's element (Home's state) is never
    // rebuilt when the splash leaves.
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Offstage(
          offstage: _showing && !_revealing,
          child: ExcludeSemantics(excluding: _showing, child: widget.child),
        ),
        if (_showing)
          SplashSequence(
            forceReduceMotion: widget.forceReduceMotion,
            sound: widget.sound,
            onReveal: () {
              if (mounted && !_revealing) {
                setState(() => _revealing = true);
              }
            },
            onDone: () {
              if (mounted) {
                setState(() => _showing = false);
              }
            },
          ),
      ],
    );
  }
}

/// The opening itself: tile → dive → Thaloub → comet → «الفَتْحَة» → Home.
class SplashSequence extends StatefulWidget {
  const SplashSequence({
    super.key,
    required this.onReveal,
    required this.onDone,
    this.forceReduceMotion,
    this.sound = true,
  });

  /// Home may be shown under the splash from now on.
  final VoidCallback onReveal;

  /// The splash is gone.
  final VoidCallback onDone;
  final bool? forceReduceMotion;
  final bool sound;

  @override
  State<SplashSequence> createState() => SplashSequenceState();
}

@visibleForTesting
class SplashSequenceState extends State<SplashSequence> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  final ValueNotifier<double> clock = ValueNotifier<double>(0);
  Duration _last = Duration.zero;

  SplashSceneState? _scene;
  SplashText? _text;
  double? _textEm;

  /// Clock time when the child tapped to skip (null: not skipped).
  double? skippedAt;
  bool _revealed = false;
  bool _done = false;
  bool _launched = false;
  bool _rose = false;
  bool _landed = false;
  bool _cheered = false;

  bool get reduced => widget.forceReduceMotion ?? MediaQuery.disableAnimationsOf(context);

  double get _end {
    if (skippedAt != null) {
      return skippedAt! + SplashBeats.skipFade;
    }
    return reduced ? SplashBeats.reducedTotal : SplashBeats.total;
  }

  double get _revealAt {
    if (skippedAt != null) {
      return skippedAt!;
    }
    return reduced ? SplashBeats.reducedTotal - SplashBeats.reducedCross : SplashBeats.revealStart;
  }

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    clock.dispose();
    _text?.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final double dt = math.min(.1, (elapsed - _last).inMicroseconds / 1e6);
    _last = elapsed;
    final double t = elapsed.inMicroseconds / 1e6;
    final SplashSceneState? s = _scene;
    if (s != null && !reduced) {
      _direct(s, t);
      s.rig.settle(dt);
    }
    clock.value = t;
    if (!_revealed && t >= _revealAt) {
      _revealed = true;
      widget.onReveal();
    }
    if (!_done && t >= _end) {
      _done = true;
      _ticker.stop();
      widget.onDone();
    }
  }

  /// Cues for Thaloub and the sounds.
  void _direct(SplashSceneState s, double t) {
    if (!_rose && t >= SplashBeats.riseStart) {
      _rose = true;
      s.rig.play('hello');
    }
    if (!_launched && t >= SplashBeats.cometLaunch) {
      _launched = true;
      s.paw = s.livePaw;
      _sfx('assets/audio/thaloub_sfx/fox_sparkle.m4a', .55);
    }
    if (!_landed && t >= SplashBeats.land) {
      _landed = true;
      _sfx('assets/audio/trail_sfx/trail_word_chord.m4a', .7);
    }
    if (!_cheered && t >= SplashBeats.land + .05) {
      _cheered = true;
      s.rig.play('proud');
    }
  }

  void _sfx(String asset, double volume) {
    if (!widget.sound || !AudioManager.instance.enabled || skippedAt != null) {
      return;
    }
    unawaited(_SplashAudio.play(asset, volume));
  }

  void skip() {
    final double t = clock.value;
    if (skippedAt != null || _revealed) {
      return;
    }
    setState(() => skippedAt = t);
  }

  SplashSceneState _sceneFor(Size stage, EdgeInsets safe) {
    final SplashSceneState? s = _scene;
    if (s != null && s.g.stage == stage) {
      return s;
    }
    final SplashSceneState n = SplashSceneState(SplashGeometry.resolve(stage, safe));
    if (s != null) {
      // Re-laid out mid-performance (window resize): keep his act going.
      n.paw = null;
      if (_rose) {
        n.rig.play('hello');
      }
    }
    if (reduced) {
      n.rig.settle(.6);
    }
    _scene = n;
    if (_textEm != n.g.em) {
      _text?.dispose();
      _text = SplashText(n.g.em);
      _textEm = n.g.em;
    }
    return n;
  }

  static EdgeInsets _safeInDesign(Size screen, Size canvas, EdgeInsets viewPadding) {
    final double scale = math.min(screen.width / canvas.width, screen.height / canvas.height);
    if (scale <= 0) {
      return EdgeInsets.zero;
    }
    return EdgeInsets.only(
      left: viewPadding.left / scale,
      top: viewPadding.top / scale,
      right: viewPadding.right / scale,
      bottom: viewPadding.bottom / scale,
    );
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData mq = MediaQuery.of(context);
    final Size screen = mq.size;
    final Size canvas = DesignStage.canvasFor(screen);
    final EdgeInsets safe = _safeInDesign(screen, canvas, mq.viewPadding);
    final SplashSceneState scene = _sceneFor(canvas, safe);
    final SplashText text = _text!;
    final double toScreen = screen.width / canvas.width;
    final bool rm = reduced;

    final Widget world = DesignStage(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          HomeWorldBackground(reduceMotion: rm, zoneRight: scene.g.zoneRight),
          Positioned.fromRect(
            rect: scene.g.padRect,
            child: ValueListenableBuilder<double>(
              valueListenable: clock,
              builder: (BuildContext context, double t, Widget? child) {
                final double on = rm ? 1 : easeOutBack(span(t, SplashBeats.padOn, SplashBeats.padOn + .4), 1.6);
                return Opacity(
                  opacity: clamp01(on),
                  child: Transform.scale(scale: .55 + .45 * on, child: child),
                );
              },
              child: ThaloubLaunchPad(width: scene.g.padRect.width, height: scene.g.padRect.height, reduceMotion: rm),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: SplashScenePainter(clock: clock, scene: scene, reduced: rm, text: text),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      label: kSplashWord,
      button: true,
      onTap: skip,
      child: GestureDetector(
        key: const Key('splash'),
        behavior: HitTestBehavior.opaque,
        onTap: skip,
        child: ValueListenableBuilder<double>(
          valueListenable: clock,
          builder: (BuildContext context, double t, Widget? _) {
            return _compose(t, screen, world, scene.g, toScreen, rm);
          },
        ),
      ),
    );
  }

  Widget _compose(double t, Size screen, Widget world, SplashGeometry g, double toScreen, bool rm) {
    // --- the world layer (dive-in zoom, then the reveal) -------------------
    double worldOpacity;
    double zoom = 1;
    if (rm) {
      worldOpacity = span(t, SplashBeats.reducedTileHold, SplashBeats.reducedTileHold + SplashBeats.reducedCross);
    } else {
      final double p = span(t, SplashBeats.pushStart + .12, SplashBeats.pushEnd);
      worldOpacity = smooth(p);
      zoom = 1.16 - .16 * easeOutCubic(p);
    }
    Widget layer = Opacity(
      opacity: worldOpacity,
      child: Transform.scale(scale: zoom, child: world),
    );

    final double? skip = skippedAt;
    if (skip != null) {
      layer = Opacity(opacity: 1 - smooth(span(t, skip, skip + SplashBeats.skipFade)), child: layer);
    } else if (rm) {
      layer = Opacity(opacity: 1 - span(t, _revealAt, _end), child: layer);
    } else if (t >= SplashBeats.revealStart) {
      // Home shows through a soft hole that grows from the fatha.
      final Offset c = g.fatha.center * toScreen;
      final double r = g.revealRadius(t) * toScreen;
      final double f = g.revealFeather * toScreen;
      layer = ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (Rect b) => ui.Gradient.radial(
          c,
          math.max(1, r),
          const <Color>[Color(0x00000000), Color(0x00000000), Color(0xFF000000)],
          <double>[0, clamp01((r - f) / math.max(1, r)), 1],
        ),
        child: layer,
      );
    }

    // --- the official tile (the native launch frame) -----------------------
    final Offset centre = Offset(screen.width / 2, screen.height / 2);
    double tileScale = 1, tileOpacity = 1, blink = 0;
    if (skip != null && skip < SplashBeats.pushEnd) {
      tileOpacity = 1 - smooth(span(t, skip, skip + SplashBeats.skipFade * .6));
    }
    if (rm) {
      tileOpacity = 1 - span(t, SplashBeats.reducedTileHold, SplashBeats.reducedTileHold + SplashBeats.reducedCross);
    } else {
      // Anticipation (a small inhale), then the dive straight through it.
      final double inhale = math.sin(math.pi * span(t, .05, SplashBeats.pushStart)) * .045;
      final double dive = easeInCubic(span(t, SplashBeats.pushStart, SplashBeats.pushEnd));
      tileScale = (1 + inhale) * (1 - .06 * span(t, .25, SplashBeats.pushStart)) * (1 + dive * 9);
      tileOpacity *= 1 - smooth(span(t, SplashBeats.pushStart + .18, SplashBeats.pushEnd - .05));
      blink = math.sin(math.pi * span(t, SplashBeats.blinkAt, SplashBeats.blinkAt + .14));
    }

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // Before the sky fades in: the native launch screen's colour.
        if (worldOpacity < 1 && skip == null && t < _revealAt) const ColoredBox(color: NabilColors.pageBg2),
        layer,
        if (tileOpacity > 0)
          CustomPaint(
            painter: _TilePainter(
              rect: Rect.fromCenter(center: centre, width: OfficialIcon.launchSide * tileScale, height: OfficialIcon.launchSide * tileScale),
              blink: blink,
              opacity: tileOpacity,
            ),
          ),
      ],
    );
  }
}

class _TilePainter extends CustomPainter {
  const _TilePainter({required this.rect, required this.blink, required this.opacity});

  final Rect rect;
  final double blink;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) => OfficialIcon.paint(canvas, rect, blink: blink, opacity: opacity);

  @override
  bool shouldRepaint(_TilePainter old) => old.rect != rect || old.blink != blink || old.opacity != opacity;
}

/// Splash sounds on their own short-lived players (they outlive the splash
/// by a second or two and then release themselves).
abstract final class _SplashAudio {
  static Future<void> play(String asset, double volume) async {
    try {
      final AudioPlayer p = AudioPlayer();
      unawaited(p.onPlayerComplete.first.then((_) => p.dispose()));
      await p.play(AssetSource(asset.replaceFirst('assets/', '')), volume: volume);
    } catch (e) {
      debugPrint('[Splash] sound failed: $e');
    }
  }
}
