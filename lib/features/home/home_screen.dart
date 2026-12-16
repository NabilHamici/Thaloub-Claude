import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/navigation/adventure_launch_route.dart';
import '../../app/progress_scope.dart';
import '../../app/widgets/design_stage.dart';
import '../../character/thaloob/thaloob.dart';
import '../../core/audio/audio_manager.dart';
import '../../core/debug/debug_layout.dart';
import '../../core/localization/home_strings.dart';
import '../../data/repositories/progress_repository.dart';
import '../../design_system/design_system.dart';
import '../fatha_path/adventure_path_screen.dart';
import '../fatha_path/path_step_data.dart';
import '../profiles/profiles_screen.dart';
import 'design_gallery_screen.dart';
import 'widgets/home_step_grid.dart' show JourneyTrack;
import 'widgets/home_world.dart';

/// One of the four Home adventure slots (only the first is playable in MVP).
@immutable
class HomeAdventureSlot {
  const HomeAdventureSlot({
    required this.artAsset,
    required this.ghostAccent,
    required this.open,
  });

  final String artAsset;
  final Color ghostAccent;
  final bool open;
}

/// Home — Thaloub's world (reference: `Screenshot 2026-12-14 at 1.44.48 PM`).
///
/// Left: Thaloub, large, on his glowing launch pad, with the speech bubble
/// and the big «هَيّا نُكْمِل» button. Right: four illustrated adventure cards
/// (one open, three locked). Behind: a layered night world.
///
/// The CTA and the open card open the separate nine-step [AdventurePathScreen]
/// with the Lingokids-style entry ([AdventureLaunchRoute]). Locked cards wobble
/// and Thaloub says «قَريبًا!». Step play stays on the path ([StepLauncher]).
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.forceReduceMotion, this.debugLayout = false});

  final bool? forceReduceMotion;

  /// Forces the layout debug overlay (also on via `--dart-define=DEBUG_LAYOUT=true`).
  final bool debugLayout;

  /// Landscape cover illustrations (path-card PNGs, ~1.85∶1).
  ///
  /// Uses letter/step scenes that do **not** paint the combined word «رَسَمَ»
  /// (no step 7–9 join/trail covers). Locked slots keep distinct scenes so
  /// each card still shows real artwork under the lock.
  static const List<HomeAdventureSlot> adventures = <HomeAdventureSlot>[
    HomeAdventureSlot(
      artAsset: 'assets/ui/path_cards/step_01_listen_ra.png',
      ghostAccent: NabilColors.ra,
      open: true,
    ),
    HomeAdventureSlot(
      artAsset: 'assets/ui/path_cards/step_03_listen_sa.png',
      ghostAccent: NabilColors.sa,
      open: false,
    ),
    HomeAdventureSlot(
      artAsset: 'assets/ui/path_cards/step_05_listen_ma.png',
      ghostAccent: NabilColors.ma,
      open: false,
    ),
    HomeAdventureSlot(
      artAsset: 'assets/ui/path_cards/step_04_play_sa.png',
      ghostAccent: NabilColors.gold,
      open: false,
    ),
  ];

  /// Width ÷ height for Home adventure cards (matches path-card PNGs).
  static const double cardAspect = 1.85;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final CodeThaloobController _thaloob;
  final AdventureLaunchController _launch = AdventureLaunchController();
  final GlobalKey _ctaKey = GlobalKey();
  final GlobalKey _zoneKey = GlobalKey();
  final GlobalKey _gridKey = GlobalKey();
  final GlobalKey _dockKey = GlobalKey();
  final GlobalKey _topKey = GlobalKey();
  final GlobalKey _openCardKey = GlobalKey();
  final List<int> _wobble = List<int>.filled(HomeScreen.adventures.length, 0);

  ProgressRepository? _ownRepo;

  String _bubble = HomeStrings.bubblePlay;
  int _bubbleGen = 0;
  bool _soundOn = true;

  bool get _reduceMotion {
    if (widget.forceReduceMotion != null) {
      return widget.forceReduceMotion!;
    }
    return MediaQuery.disableAnimationsOf(context);
  }

  /// The child's saved progress; alone (tests) an isolated QA store.
  ProgressRepository get _repo => ProgressScope.maybeOf(context) ?? (_ownRepo ??= ProgressRepository.qa(completedSteps: 0));

  int get _progress => _repo.pathProgress;

  @override
  void initState() {
    super.initState();
    _thaloob = CodeThaloobController(
      vsync: this,
      reduceMotion: widget.forceReduceMotion ?? false,
    );
    _thaloob.scene.lockFront = true;
    AudioManager.instance.setEnabled(true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (!_reduceMotion) {
        _thaloob.play(ThaloobState.wave, loop: true);
      }
      for (final HomeAdventureSlot slot in HomeScreen.adventures) {
        unawaited(
          precacheImage(
            AssetImage(slot.artAsset),
            context,
            onError: (Object e, StackTrace? st) {},
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _thaloob.dispose();
    super.dispose();
  }

  void _speak(String text, ThaloobState? pose, Duration hold) {
    setState(() {
      _bubble = text;
      _bubbleGen++;
    });
    if (pose != null) {
      _thaloob.play(pose);
    }
    final int gen = _bubbleGen;
    Future<void>.delayed(hold, () {
      if (!mounted || gen != _bubbleGen) {
        return;
      }
      setState(() => _bubble = HomeStrings.bubblePlay);
      if (!_reduceMotion) {
        _thaloob.play(ThaloobState.wave, loop: true);
      } else {
        _thaloob.play(ThaloobState.idle);
      }
    });
  }

  void _onThaloobTap() {
    AudioManager.instance.play(UiSfx.uiGiggle);
    _speak(
      HomeStrings.bubbleGiggle,
      ThaloobState.giggle,
      NabilMotion.giggleSpeak,
    );
  }

  void _onAvatar() {
    AudioManager.instance.play(UiSfx.uiPop);
    _speak(
      HomeStrings.bubbleHello,
      ThaloobState.giggle,
      NabilMotion.helloSpeak,
    );
  }

  void _onParent() {
    AudioManager.instance.play(UiSfx.uiNope);
    _speak(
      HomeStrings.bubbleParents,
      ThaloobState.hmm,
      NabilMotion.parentsSpeak,
    );
  }

  void _toggleSound() {
    setState(() => _soundOn = !_soundOn);
    AudioManager.instance.setEnabled(_soundOn);
    if (_soundOn) {
      AudioManager.instance.play(UiSfx.uiPop);
    }
  }

  void _onAdventureTap(int i) {
    if (_launch.busy) {
      return;
    }
    final HomeAdventureSlot slot = HomeScreen.adventures[i];
    if (slot.open) {
      unawaited(_openPath());
      return;
    }
    AudioManager.instance.play(UiSfx.uiNope);
    setState(() => _wobble[i]++);
    _speak(HomeStrings.bubbleSoon, ThaloobState.hmm, NabilMotion.soonSpeak);
  }

  /// CTA and the open card: Lingokids entry into the nine-step path.
  Future<void> _openPath() async {
    if (_launch.busy) {
      return;
    }
    final ProgressRepository repo = _repo;
    // Opening the path closes the baseline cold read (D-VOCAB-05).
    unawaited(repo.adventureOpened());
    final Size screen = MediaQuery.sizeOf(context);
    final Rect? src = globalRectOf(_openCardKey);
    await _launch.push<void>(
      context,
      reduceMotion: _reduceMotion,
      builder: (BuildContext context) {
        final Widget path = AdventurePathScreen(
          initialProgress: repo.pathProgress,
          forceReduceMotion: widget.forceReduceMotion,
        );
        // Alone (no app ProgressScope), share Home's QA store with the path.
        if (ProgressScope.maybeOf(context) != null) {
          return path;
        }
        return ProgressScope(repository: repo, child: path);
      },
      spec: LaunchSpec(
        sourceRect: src ?? Rect.fromCenter(center: screen.center(Offset.zero), width: 220, height: 120),
        palette: LaunchPalette.brand,
        tile: Image.asset(
          HomeScreen.adventures.first.artAsset,
          fit: BoxFit.cover,
          gaplessPlayback: true,
        ),
        tileAspect: HomeScreen.cardAspect,
        // Never the target word on the entry (VOCAB-01).
        title: null,
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  void _openGallery() {
    if (!kDebugMode) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const DesignGalleryScreen(),
      ),
    );
  }

  /// Convert hardware view padding into DesignStage canvas units.
  EdgeInsets _safeInDesign(Size screen, Size canvas, EdgeInsets viewPadding) {
    final double scale = math.min(
      screen.width / canvas.width,
      screen.height / canvas.height,
    );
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
    final int progress = _progress;

    return Scaffold(
      backgroundColor: NabilColors.pageBg2,
      body: DesignStage(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size stage = Size(constraints.maxWidth, constraints.maxHeight);
            final HomeLayout l = HomeLayout.resolve(stage, safe);

            return Listener(
              onPointerMove: (PointerMoveEvent e) {
                final Offset c = Offset(l.zone.width * 0.55, stage.height - l.zone.height * 0.35);
                final double dx = e.localPosition.dx - c.dx;
                final double dy = e.localPosition.dy - c.dy;
                final double d = math.max(1.0, math.sqrt(dx * dx + dy * dy));
                final double m = (d / math.max(stage.width, stage.height) * 0.55).clamp(0.0, 0.55);
                _thaloob.lookAt(Offset(dx / d * m, dy / d * m * 0.8));
              },
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: <Widget>[
                  Positioned.fill(
                    child: HomeWorldBackground(
                      reduceMotion: _reduceMotion,
                      zoneRight: l.zone.right / stage.width,
                    ),
                  ),
                  ThaloobStage(
                    key: _zoneKey,
                    controller: _thaloob,
                    stageSize: stage,
                    safePadding: safe,
                    bubbleText: _bubble,
                    bubbleKey: ValueKey<int>(_bubbleGen),
                    onTap: _onThaloobTap,
                    topBarHeight: l.topBarH,
                    reduceMotion: _reduceMotion,
                    debug: widget.debugLayout,
                    contentWidth: l.zoneContentW,
                    bottomMargin: l.padBottomMargin,
                    headroom: 92,
                    groundBuilder: (Rect r) => OverflowBox(
                      maxWidth: r.width * 1.12,
                      maxHeight: r.width * 1.12 * 0.42,
                      child: ThaloubLaunchPad(
                        width: r.width * 1.12,
                        height: r.width * 1.12 * 0.42,
                        reduceMotion: _reduceMotion,
                      ),
                    ),
                  ),
                  _buildTopBar(l, stage, key: _topKey),
                  Positioned.fromRect(
                    key: _gridKey,
                    rect: l.grid,
                    child: _buildCards(l, progress),
                  ),
                  Positioned.fromRect(
                    rect: l.track,
                    child: JourneyTrack(
                      progress: progress,
                      width: l.track.width,
                      height: l.track.height,
                      reduceMotion: _reduceMotion,
                    ),
                  ),
                  Positioned.fromRect(
                    key: _dockKey,
                    rect: l.cta,
                    child: Center(
                      child: BigCtaButton(
                        key: _ctaKey,
                        label: HomeStrings.cta,
                        reduceMotion: _reduceMotion,
                        minWidth: l.cta.width,
                        height: l.cta.height,
                        onPressed: () => unawaited(_openPath()),
                      ),
                    ),
                  ),
                  HomeLayoutDebugOverlay(
                    stageSize: stage,
                    safePadding: safe,
                    zone: l.zone,
                    carousel: l.grid,
                    dock: l.cta,
                    topBar: l.topBar,
                    force: widget.debugLayout,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(HomeLayout l, Size stage, {Key? key}) {
    return Positioned(
      key: key,
      left: l.topBar.left,
      top: l.topBar.top,
      width: l.topBar.width,
      height: l.topBar.height,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Row(
            textDirection: TextDirection.rtl,
            children: <Widget>[
              _AvatarButton(key: const Key('home_avatar'), onTap: _onAvatar),
              const SizedBox(width: 14),
              StarChipNabil(
                count: ProgressScope.maybeOf(context)?.pathStars ?? _repo.pathStars,
                onLongPress: _openGallery,
              ),
              const Spacer(),
              RoundIconButton(
                semanticLabel: HomeStrings.ariaSound,
                dimmed: !_soundOn,
                onPressed: _toggleSound,
                child: Icon(_soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded),
              ),
              const SizedBox(width: 14),
              GestureDetector(
                key: const Key('home_gear_hold'),
                onLongPress: () => openProfilesArea(context),
                child: RoundIconButton(
                  key: const Key('home_gear'),
                  semanticLabel: HomeStrings.ariaParents,
                  onPressed: _onParent,
                  child: const Icon(Icons.settings_rounded),
                ),
              ),
            ],
          ),
          Positioned(
            left: l.grid.left - l.topBar.left,
            width: l.grid.width,
            top: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Center(
                child: Text(
                  HomeStrings.sectionTitle,
                  maxLines: 1,
                  style: NabilTypography.sectionTitle.copyWith(
                    fontSize: 44,
                    shadows: NabilShadows.logoText,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCards(HomeLayout l, int progress) {
    Widget card(int i) {
      final HomeAdventureSlot slot = HomeScreen.adventures[i];
      return AdventureCard(
        key: slot.open ? _openCardKey : ValueKey<String>('home_adv_$i'),
        state: slot.open ? AdventureCardState.open : AdventureCardState.locked,
        // VOCAB-01: never print adventure words on Home.
        word: '',
        artAsset: slot.artAsset,
        ghostAccent: slot.ghostAccent,
        width: l.cardSize.width,
        height: l.cardSize.height,
        reduceMotion: _reduceMotion,
        wobbleToken: _wobble[i],
        showArt: true,
        journeyDone: slot.open ? progress : null,
        journeyTotal: RasamaPath.stepCount,
        onTap: () => _onAdventureTap(i),
      );
    }

    // 2 × 2, RTL: open adventure is the top-right card.
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: <Widget>[
        for (int row = 0; row < 2; row++)
          Row(
            textDirection: TextDirection.rtl,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: <Widget>[
              for (int col = 0; col < 2; col++) card(row * 2 + col),
            ],
          ),
      ],
    );
  }
}

/// Home's layout grid, in DesignStage units (one place for every edge).
@immutable
class HomeLayout {
  const HomeLayout({
    required this.topBar,
    required this.topBarH,
    required this.zone,
    required this.zoneContentW,
    required this.grid,
    required this.cardSize,
    required this.track,
    required this.cta,
    required this.padBottomMargin,
  });

  final Rect topBar;
  final double topBarH;

  /// Thaloub's zone (left), safe inset included.
  final Rect zone;
  final double zoneContentW;

  /// The 2 × 2 adventure-card grid and one card's size.
  final Rect grid;
  final Size cardSize;

  /// Journey track under the cards (progress through the open adventure).
  final Rect track;

  /// The continue button, under Thaloub's pad.
  final Rect cta;
  final double padBottomMargin;

  static HomeLayout resolve(Size stage, EdgeInsets safe) {
    final double leftEdge = safe.left + NabilSpacing.pageSide * 0.6;
    final double rightEdge = stage.width - safe.right - NabilSpacing.pageSide * 0.6;
    const double topBarH = NabilSpacing.topInset + NabilSpacing.topH;
    final Rect topBar = Rect.fromLTWH(leftEdge, NabilSpacing.topInset, rightEdge - leftEdge, NabilSpacing.topH);

    final double zoneContentW = (stage.width * 0.31).clamp(360.0, 500.0);
    final Rect zone = Rect.fromLTWH(0, topBarH, safe.left + zoneContentW, stage.height - topBarH);

    const double ctaH = 78;
    const double ctaBottom = 22;
    final double ctaW = math.min(320, zoneContentW - 40);
    final Rect cta = Rect.fromLTWH(safe.left + (zoneContentW - ctaW) / 2, stage.height - ctaBottom - ctaH, ctaW, ctaH);

    final double panelL = zone.right + 18;
    final double panelR = rightEdge;
    const double trackH = 64;
    final Rect track = Rect.fromLTRB(panelL + 20, stage.height - 18 - trackH, panelR - 20, stage.height - 18);
    final Rect gridArea = Rect.fromLTRB(panelL, topBarH + 14, panelR, track.top - 6);

    const double gapX = 22, gapY = 20;
    final double w0 = (gridArea.width - gapX) / 2;
    final double h0 = (gridArea.height - gapY) / 2;
    // Horizontal rectangular cards matching path-card illustrations (~1.85∶1).
    const double aspect = HomeScreen.cardAspect;
    double cardW = math.min(w0, h0 * aspect);
    double cardH = cardW / aspect;
    if (cardH > h0) {
      cardH = h0;
      cardW = cardH * aspect;
    }
    final double gridW = cardW * 2 + gapX * 3;
    final double gridH = cardH * 2 + gapY * 3;
    final Rect grid = Rect.fromCenter(
      center: gridArea.center,
      width: math.min(gridW, gridArea.width + gapX),
      height: math.min(gridH, gridArea.height + gapY),
    );

    return HomeLayout(
      topBar: topBar,
      topBarH: topBarH,
      zone: zone,
      zoneContentW: zoneContentW,
      grid: grid,
      cardSize: Size(cardW, cardH),
      track: track,
      cta: cta,
      padBottomMargin: ctaH + ctaBottom + 26,
    );
  }
}

class _AvatarButton extends StatelessWidget {
  const _AvatarButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: HomeStrings.ariaAvatar,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: NabilSpacing.avatar,
          height: NabilSpacing.avatar,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: NabilColors.avatarGradient,
            border: Border.fromBorderSide(
              BorderSide(color: NabilColors.white, width: 4),
            ),
            boxShadow: NabilShadows.avatar,
          ),
          clipBehavior: Clip.antiAlias,
          child: const Icon(
            Icons.face_rounded,
            size: 44,
            color: Color(0xFF5B2A12),
          ),
        ),
      ),
    );
  }
}
