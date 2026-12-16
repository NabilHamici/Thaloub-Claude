import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/navigation/adventure_launch_route.dart';
import '../../app/navigation/iris_overlay.dart';
import '../../app/progress_scope.dart';
import '../../app/widgets/design_stage.dart';
import '../../core/audio/audio_manager.dart';
import '../../core/localization/path_strings.dart';
import '../../data/repositories/progress_repository.dart';
import '../../design_system/design_system.dart';
import 'path_step_data.dart';
import 'step_launcher.dart';
import 'widgets/path_step_card.dart';

/// رَسَمَ adventure path — Lingokids-style illustrated card rail on night world.
///
/// Steps 1–2 open the Ra letter clip + jungle runner; later steps still iris-stub.
class AdventurePathScreen extends StatefulWidget {
  const AdventurePathScreen({
    super.key,
    this.initialProgress = 0,
    this.forceReduceMotion,
    this.autoLaunchFirstStep = false,
  });

  final int initialProgress;
  final bool? forceReduceMotion;

  /// When true (e.g. `--dart-define=RA_CLIP=1`), open step 1 after the first
  /// frame so the letter intro still starts immediately, then returns here.
  final bool autoLaunchFirstStep;

  @override
  State<AdventurePathScreen> createState() => _AdventurePathScreenState();
}

class _AdventurePathScreenState extends State<AdventurePathScreen>
    with TickerProviderStateMixin {
  late final IrisOverlayController _iris;
  final StepLauncher _launcher = StepLauncher();
  late final AnimationController _confetti;
  final GlobalKey<PathCardRailState> _railKey = GlobalKey<PathCardRailState>();

  // Progress comes from the [ProgressRepository] (saved per child). Built
  // alone (tests), the screen uses its own isolated QA repository seeded
  // with [AdventurePathScreen.initialProgress].
  ProgressRepository? _repo;
  ProgressRepository? _ownRepo;
  ProgressRepository get _progressRepo => _repo!;
  int get _progress => _progressRepo.pathProgress;
  int get _stars => _progressRepo.pathStars;
  bool _celebrating = false;
  late List<int> _wobble;
  final List<Timer> _timers = <Timer>[];

  final List<GlobalKey> _cardKeys = List<GlobalKey>.generate(
    RasamaPath.stepCount,
    (_) => GlobalKey(),
  );

  bool get _reduceMotion {
    if (widget.forceReduceMotion != null) {
      return widget.forceReduceMotion!;
    }
    return MediaQuery.disableAnimationsOf(context);
  }

  bool get _done => _progress >= RasamaPath.stepCount;

  @override
  void initState() {
    super.initState();
    _wobble = List<int>.filled(RasamaPath.stepCount, 0);
    _iris = IrisOverlayController();
    _confetti = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _railKey.currentState?.scrollToCurrent();
      // Session flag lives on [AudioManager] — safe across screen rebuilds.
      unawaited(AudioManager.instance.playAdventureOpenOnce());
      // Opens the current step (step 1 for `RA_CLIP`; `SA_BALLOON`, `MA_INTRO`
      // and `MA_FACTORY` start the path at steps 4, 5 and 6).
      if (widget.autoLaunchFirstStep && !_done) {
        // Dev flags launch on the first frame: let the card art decode
        // first (capped) so the flying tile is never an empty frame.
        unawaited(
          Future.any(<Future<void>>[
            Future.wait(_artWarmUp),
            Future<void>.delayed(const Duration(milliseconds: 400)),
          ]).then((_) {
            if (mounted && !_done) {
              return _launchStep(_progress, _cardKeys[_progress]);
            }
          }),
        );
      }
    });
  }

  bool _artWarm = false;
  final List<Future<void>> _artWarmUp = <Future<void>>[];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decode the nine card illustrations up front so the cards and the
    // launch tile never show an empty frame (seen on a cold start).
    if (!_artWarm) {
      _artWarm = true;
      for (final PathStepData s in RasamaPath.steps) {
        _artWarmUp.add(precacheImage(AssetImage(s.artAsset), context, onError: (Object e, StackTrace? st) {}));
      }
    }
    final ProgressRepository? scoped = ProgressScope.maybeOf(context);
    final ProgressRepository next = scoped ??
        (_ownRepo ??= ProgressRepository.qa(
          completedSteps: widget.initialProgress.clamp(0, RasamaPath.stepCount),
        ));
    if (!identical(next, _repo)) {
      _repo = next;
      // Developer launch flags seed the isolated QA store only; the real
      // store ignores this.
      scoped?.seedQaSync(widget.initialProgress.clamp(0, RasamaPath.stepCount));
      unawaited(next.adventureOpened());
    }
  }

  @override
  void dispose() {
    for (final Timer t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _confetti.dispose();
    super.dispose();
  }

  void _later(Duration d, void Function() fn) {
    _timers.add(Timer(d, fn));
  }

  void _handleCardTap(int i) {
    unawaited(_onCard(i));
  }

  Future<void> _onCard(int i, {GlobalKey? originKey}) async {
    if (_iris.busy || _launcher.busy) {
      return;
    }
    // Dev QA: every card launches its step.
    if (RasamaPath.unlockAllCards) {
      await _launchStep(i, originKey ?? _cardKeys[i]);
      return;
    }
    if (i > _progress) {
      AudioManager.instance.play(UiSfx.uiNope);
      setState(() => _wobble[i]++);
      return;
    }
    if (i == _progress && !_done) {
      await _launchStep(i, originKey ?? _cardKeys[i]);
      return;
    }
    // A completed letter intro (steps 1, 3, 5) can be watched again; the
    // replay is skippable (PDF p8, p27). Completed games keep the iris only.
    if (StepLauncher.introSteps.contains(i)) {
      await _launchStep(i, originKey ?? _cardKeys[i]);
      return;
    }
    final Offset origin = _originOf(originKey ?? _cardKeys[i]);
    await _iris.play(
      originGlobal: origin,
      label: RasamaPath.steps[i].irisWord,
      reduceMotion: _reduceMotion,
    );
  }

  Future<void> _launchStep(int i, GlobalKey key) async {
    final PathStepData step = RasamaPath.steps[i];
    final (StepOutcome outcome, String? session) = await _launcher.run(
      context,
      repo: _progressRepo,
      i: i,
      isMounted: () => mounted,
      reduceMotion: _reduceMotion,
      sourceRect: globalRectOf(key) ?? Rect.fromCenter(center: _originOf(key), width: 200, height: 250),
    );
    switch (outcome) {
      case StepOutcome.finished:
        await _completeStep(i, session);
      case StepOutcome.left:
        break;
      case StepOutcome.noActivity:
        // A step without an activity: iris placeholder that completes it.
        if (!mounted) {
          return;
        }
        await _iris.play(
          originGlobal: _originOf(key),
          label: step.irisWord,
          reduceMotion: _reduceMotion,
          onHold: () {
            if (mounted) {
              unawaited(_completeStep(i, session));
            }
          },
        );
    }
  }

  /// Saves the completed step (and its one-time path star) first, then
  /// updates the path. Progress is derived from the saved steps, so
  /// replaying an earlier step can never move it backwards.
  Future<void> _completeStep(int i, String? session) async {
    final int before = _progress;
    final bool wasDone = _done;
    await _progressRepo.completeStep(i, session);
    if (!mounted) {
      return;
    }
    setState(() {});
    _railKey.currentState?.scrollToCurrent();
    unawaited(AudioManager.instance.play(UiSfx.uiPop));

    if (_progress != before &&
        (_progress == RasamaPath.unlockRa ||
            _progress == RasamaPath.unlockSa ||
            _progress == RasamaPath.unlockMa)) {
      unawaited(AudioManager.instance.play(UiSfx.uiGo));
    }
    if (_done && !wasDone) {
      _later(const Duration(milliseconds: 700), () {
        if (mounted) {
          _celebrate();
        }
      });
    }
  }

  void _celebrate() {
    setState(() => _celebrating = true);
    _confetti
      ..value = 0
      ..forward();
    AudioManager.instance.play(UiSfx.uiGo);
  }

  Offset _originOf(GlobalKey key) {
    final BuildContext? ctx = key.currentContext;
    if (ctx != null) {
      final RenderBox box = ctx.findRenderObject()! as RenderBox;
      return box.localToGlobal(box.size.center(Offset.zero));
    }
    return const Offset(NabilSpacing.stageW / 2, NabilSpacing.stageH / 2);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NabilColors.pageBg2,
      body: DesignStage(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size stage = Size(
              constraints.maxWidth,
              constraints.maxHeight,
            );
            const double topBand =
                NabilSpacing.topInset + NabilSpacing.topH;
            const double progressTop = topBand + 6;
            const double progressH = 36;
            final double railTop = progressTop + progressH + 10;

            return Stack(
              clipBehavior: Clip.hardEdge,
              children: <Widget>[
                RepaintBoundary(
                  child: SceneBackgroundNabil(reduceMotion: _reduceMotion),
                ),
                Positioned(
                  left: stage.width * 0.22,
                  right: stage.width * 0.22,
                  top: progressTop,
                  height: progressH,
                  child: _PathProgressBar(
                    progress: _progress,
                    total: RasamaPath.stepCount,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: railTop,
                  bottom: 20,
                  child: PathCardRail(
                    key: _railKey,
                    progress: _progress,
                    onCardTap: _handleCardTap,
                    cardKeys: _cardKeys,
                    reduceMotion: _reduceMotion,
                    wobbleTokens: _wobble,
                  ),
                ),
                _buildTop(),
                if (_celebrating && !_reduceMotion)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _confetti,
                        builder: (BuildContext context, Widget? child) {
                          return CustomPaint(
                            painter: _ConfettiPainter(
                              t: _confetti.value,
                              seed: 7,
                            ),
                            size: stage,
                          );
                        },
                      ),
                    ),
                  ),
                IrisOverlay(controller: _iris),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildTop() {
    return Positioned(
      left: NabilSpacing.topSide,
      right: NabilSpacing.topSide,
      top: NabilSpacing.topInset,
      height: NabilSpacing.topH,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Row(
            children: <Widget>[
              RoundIconButton(
                semanticLabel: PathStrings.ariaBack,
                onPressed: () {
                  AudioManager.instance.play(UiSfx.uiPop);
                  Navigator.of(context).maybePop();
                },
                child: const Icon(Icons.arrow_forward_ios_rounded, size: 22),
              ),
              const Spacer(),
              StarChipNabil(count: _stars),
            ],
          ),
          IgnorePointer(
            child: Text(
              PathStrings.wordRasama,
              style: NabilTypography.logo.copyWith(
                height: 1.5,
                shadows: NabilShadows.logoText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lingokids-style progress track under the top bar.
class _PathProgressBar extends StatelessWidget {
  const _PathProgressBar({required this.progress, required this.total});

  final int progress;
  final int total;

  @override
  Widget build(BuildContext context) {
    final double t = (progress / total).clamp(0.0, 1.0);
    return Row(
      children: <Widget>[
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: progress > 0 ? NabilColors.sa : NabilColors.glassFill,
            border: Border.all(color: NabilColors.white, width: 2),
          ),
          child: Icon(
            Icons.check_rounded,
            size: 18,
            color: progress > 0
                ? NabilColors.white
                : NabilColors.white.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 12,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  const ColoredBox(color: Color(0x33FFFFFF)),
                  FractionallySizedBox(
                    alignment: Alignment.centerRight,
                    widthFactor: t,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: <Color>[
                            NabilColors.sa,
                            Color(0xFF58E6B2),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: NabilColors.ctaGradient,
            border: Border.all(color: NabilColors.white, width: 2),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x44080420),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            '${progress.clamp(0, total)}',
            style: NabilTypography.tagNew.copyWith(
              fontSize: 14,
              height: 1,
              color: NabilColors.irisLabel,
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.t, required this.seed});

  final double t;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final math.Random rng = math.Random(seed);
    const List<Color> cols = <Color>[
      Color(0xFF7B3FE4),
      Color(0xFF13A777),
      Color(0xFFF5871F),
      Color(0xFFFFC93C),
      Color(0xFFFF6FA8),
      Color(0xFF52C8FF),
    ];
    for (int i = 0; i < 60; i++) {
      final double x = rng.nextDouble() * size.width;
      final double delay = rng.nextDouble() * 0.25;
      final double local = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
      final double y = -30 + local * (size.height + 90);
      final double rot = local * (rng.nextDouble() * 720 - 360) * math.pi / 180;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rot);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6, -9, 12, 18),
          const Radius.circular(3),
        ),
        Paint()..color = cols[i % cols.length],
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) {
    return oldDelegate.t != t;
  }
}
