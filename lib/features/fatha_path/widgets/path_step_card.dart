import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../design_system/tokens/nabil_colors.dart';
import '../../../design_system/tokens/nabil_motion.dart';
import '../../../design_system/tokens/nabil_spacing.dart';
import '../../../design_system/tokens/nabil_typography.dart';
import '../path_step_data.dart';
import 'path_node.dart' show PathNodeVisualState;

/// Lingokids-style path step card — stacked colour tile + framed illustration.
/// Sized like Home [AdventureCard] (default 256×320).
class PathStepCard extends StatefulWidget {
  const PathStepCard({
    super.key,
    required this.step,
    required this.state,
    required this.onTap,
    this.reduceMotion = false,
    this.wobbleToken = 0,
    this.width = NabilSpacing.cardW,
    this.height = NabilSpacing.cardH,
  });

  final PathStepData step;
  final PathNodeVisualState state;
  final VoidCallback onTap;
  final bool reduceMotion;
  final int wobbleToken;
  final double width;
  final double height;

  @override
  State<PathStepCard> createState() => _PathStepCardState();
}

class _PathStepCardState extends State<PathStepCard>
    with TickerProviderStateMixin {
  late final AnimationController _bob;
  late final AnimationController _wobble;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _wobble = AnimationController(vsync: this, duration: NabilMotion.wobble);
    _syncBob();
  }

  @override
  void didUpdateWidget(covariant PathStepCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state ||
        oldWidget.reduceMotion != widget.reduceMotion) {
      _syncBob();
    }
    if (oldWidget.wobbleToken != widget.wobbleToken && widget.wobbleToken > 0) {
      _wobble
        ..value = 0
        ..forward();
    }
  }

  void _syncBob() {
    final bool cur =
        widget.state == PathNodeVisualState.current && !widget.reduceMotion;
    if (cur) {
      if (!_bob.isAnimating) {
        _bob.repeat(reverse: true);
      }
    } else {
      _bob
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    _wobble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool locked = widget.state == PathNodeVisualState.locked;
    final bool done = widget.state == PathNodeVisualState.done;
    final bool current = widget.state == PathNodeVisualState.current;
    final PathNodePalette pal = widget.step.palette;
    final double w = widget.width;
    final double h = widget.height;
    final double s = w / NabilSpacing.cardW;

    final Widget face = _CardFace(
      step: widget.step,
      palette: pal,
      width: w,
      height: h,
      locked: locked,
      done: done,
      current: current,
    );

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_bob, _wobble]),
      builder: (BuildContext context, Widget? child) {
        double dx = 0;
        double rot = 0;
        if (_wobble.value > 0 && _wobble.value < 1) {
          final double t = _wobble.value;
          dx = 9 * math.sin(t * math.pi * 4) * (1 - t);
          rot = 0.04 * math.sin(t * math.pi * 4) * (1 - t);
        }
        final double lift = current ? -6 - 4 * _bob.value : 0;
        final double scale = _pressed && !locked
            ? 0.95
            : (current ? 1.03 + 0.012 * _bob.value : 1);

        return Transform.translate(
          offset: Offset(dx, lift),
          child: Transform.rotate(
            angle: rot,
            child: Transform.scale(
              scale: scale,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (_) => setState(() => _pressed = true),
                onTapCancel: () => setState(() => _pressed = false),
                onTapUp: (_) => setState(() => _pressed = false),
                onTap: widget.onTap,
                child: SizedBox(
                  width: w,
                  height: h,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      if (current)
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30 * s),
                              boxShadow: <BoxShadow>[
                                BoxShadow(
                                  color: NabilColors.gold.withValues(
                                    alpha: 0.38 + 0.22 * _bob.value,
                                  ),
                                  blurRadius: 26 + 10 * _bob.value,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        ),
                      child!,
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      child: RepaintBoundary(child: face),
    );
  }
}

/// Icon that tells a pre-reader what kind of step a card is.
IconData pathStepIcon(PathStepData step) {
  if (step.kind == PathStepKind.clip) {
    return Icons.play_arrow_rounded;
  }
  switch (step.icon) {
    case PathGameIcon.run:
      return Icons.directions_run_rounded;
    case PathGameIcon.balloon:
      return Icons.bubble_chart_rounded;
    case PathGameIcon.basket:
      return Icons.shopping_basket_rounded;
    case PathGameIcon.three:
      return Icons.palette_rounded;
    case PathGameIcon.join:
      return Icons.link_rounded;
    case PathGameIcon.trail:
      return Icons.auto_stories_rounded;
    case null:
      return Icons.sports_esports_rounded;
  }
}

/// The card illustration as the launch transition shows it (full art).
Widget pathStepArt(PathStepData step) {
  return Image.asset(
    step.artAsset,
    fit: BoxFit.cover,
    filterQuality: FilterQuality.medium,
    errorBuilder: (BuildContext context, Object e, StackTrace? st) {
      return ColoredBox(
        color: step.palette.c1,
        child: Center(
          child: Text(
            step.letter ?? step.irisWord,
            style: NabilTypography.letterBubble.copyWith(
              fontSize: 64,
              color: step.palette.c2,
            ),
          ),
        ),
      );
    },
  );
}

/// Lingokids-style tile: a stacked back layer, a colour body in the step's
/// palette with a floor band and soft confetti, a framed illustration, the
/// title, and a status pill (play / done / locked).
class _CardFace extends StatelessWidget {
  const _CardFace({
    required this.step,
    required this.palette,
    required this.width,
    required this.height,
    required this.locked,
    required this.done,
    required this.current,
  });

  final PathStepData step;
  final PathNodePalette palette;
  final double width;
  final double height;
  final bool locked;
  final bool done;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final double s = width / NabilSpacing.cardW;
    final double r = 30 * s;
    final double pad = 12 * s;
    final double artW = width - 2 * pad;
    // Illustration keeps (almost) its own 1.85:1 shape — no portrait crop.
    final double artH = math.min(artW / 1.5, height * 0.5);
    final double backH = 14 * s;
    final double titleSize = (26 * s).clamp(15.0, 26.0);
    final double pillH = (40 * s).clamp(30.0, 44.0);

    Widget body = Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        // Back layer (deck depth, as on the reference cards).
        Positioned(
          left: width * 0.07,
          right: width * 0.07,
          top: -backH,
          height: height * 0.5,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color.lerp(palette.c2, palette.edge, 0.35),
              borderRadius: BorderRadius.circular(r * 0.85),
            ),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _TileBodyPainter(
              palette: palette,
              radius: r,
              floorTop: pad + artH + height * 0.04,
              seed: step.id,
            ),
          ),
        ),
        // Framed illustration.
        Positioned(
          left: pad,
          right: pad,
          top: pad,
          height: artH,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r * 0.7),
              boxShadow: <BoxShadow>[
                BoxShadow(color: palette.edge.withValues(alpha: 0.55), offset: Offset(0, 5 * s)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(r * 0.7),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  pathStepArt(step),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(r * 0.7),
                      border: Border.all(color: NabilColors.white, width: 4 * s),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Step-kind chip (overlaps the art's top start corner).
        Positioned(
          top: pad - 8 * s,
          right: pad - 8 * s,
          child: _Chip(
            size: 40 * s,
            icon: pathStepIcon(step),
            fill: palette.c2,
          ),
        ),
        // Title.
        Positioned(
          left: pad,
          right: pad,
          top: pad + artH + 6 * s,
          bottom: pillH + 16 * s,
          child: Center(
            child: Text(
              step.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: NabilTypography.sectionTitle.copyWith(
                fontSize: titleSize,
                height: 1.35,
                shadows: <Shadow>[
                  Shadow(color: palette.edge, offset: Offset(0, 3 * s)),
                ],
              ),
            ),
          ),
        ),
        // Status pill.
        Positioned(
          left: 0,
          right: 0,
          bottom: 12 * s,
          height: pillH,
          child: Center(
            child: _StatusPill(
              height: pillH,
              state: done
                  ? _Pill.done
                  : current
                      ? _Pill.play
                      : _Pill.locked,
              edge: palette.edge,
            ),
          ),
        ),
      ],
    );

    if (locked) {
      // Locked: muted, cooler, still recognisable (not grey mush).
      body = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          // 70 % cool slate-violet + 30 % original: one consistent locked
          // look across warm and cool palettes.
          0.4155, 0.2118, 0.0578, 0, 28,
          0.1050, 0.4925, 0.0525, 0, 21,
          0.1365, 0.2503, 0.3683, 0, 49,
          0, 0, 0, 1, 0,
        ]),
        child: body,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Positioned.fill(child: body),
        if (current)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(r),
                  border: Border.all(color: NabilColors.gold, width: 4.5 * s),
                ),
              ),
            ),
          ),
        if (locked)
          Positioned(
            left: pad,
            right: pad,
            top: pad,
            height: artH,
            child: Center(
              child: Container(
                width: 62 * s,
                height: 62 * s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: NabilColors.lockBadge,
                  border: Border.all(color: NabilColors.white.withValues(alpha: 0.7), width: 3 * s),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(color: Color(0x66080420), blurRadius: 12, offset: Offset(0, 4)),
                  ],
                ),
                child: Icon(Icons.lock_rounded, color: NabilColors.gold, size: 32 * s),
              ),
            ),
          ),
        if (done)
          Positioned(
            top: -10 * s,
            left: -8 * s,
            child: Container(
              width: 42 * s,
              height: 42 * s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: NabilColors.starPillGradient,
                border: Border.all(color: NabilColors.white, width: 3 * s),
                boxShadow: const <BoxShadow>[
                  BoxShadow(color: NabilColors.ctaEdge, offset: Offset(0, 3)),
                ],
              ),
              child: Icon(Icons.star_rounded, color: NabilColors.white, size: 26 * s),
            ),
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.size, required this.icon, required this.fill});

  final double size;
  final IconData icon;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(color: NabilColors.white, width: size * 0.08),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x55080420), blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Icon(icon, color: NabilColors.white, size: size * 0.6),
    );
  }
}

enum _Pill { play, done, locked }

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.height, required this.state, required this.edge});

  final double height;
  final _Pill state;
  final Color edge;

  @override
  Widget build(BuildContext context) {
    final double iconSize = height * 0.62;
    switch (state) {
      case _Pill.play:
        return Container(
          height: height,
          width: height * 2.3,
          decoration: BoxDecoration(
            gradient: NabilColors.ctaGradient,
            borderRadius: BorderRadius.circular(height),
            border: Border.all(color: NabilColors.white, width: height * 0.07),
            boxShadow: const <BoxShadow>[
              BoxShadow(color: NabilColors.ctaEdge, offset: Offset(0, 4)),
            ],
          ),
          child: Icon(Icons.play_arrow_rounded, color: NabilColors.white, size: iconSize * 1.15),
        );
      case _Pill.done:
        return Container(
          height: height,
          width: height * 2.3,
          decoration: BoxDecoration(
            color: NabilColors.sa,
            borderRadius: BorderRadius.circular(height),
            border: Border.all(color: NabilColors.white, width: height * 0.07),
            boxShadow: const <BoxShadow>[
              BoxShadow(color: Color(0xFF0B6B49), offset: Offset(0, 4)),
            ],
          ),
          child: Icon(Icons.check_rounded, color: NabilColors.white, size: iconSize),
        );
      case _Pill.locked:
        return Container(
          height: height,
          width: height * 2.3,
          decoration: BoxDecoration(
            color: const Color(0x8C140A3C),
            borderRadius: BorderRadius.circular(height),
          ),
          child: Icon(Icons.lock_rounded, color: NabilColors.white.withValues(alpha: 0.8), size: iconSize * 0.85),
        );
    }
  }
}

/// Colour body: vertical gradient, Lingokids floor band, soft confetti.
class _TileBodyPainter extends CustomPainter {
  _TileBodyPainter({
    required this.palette,
    required this.radius,
    required this.floorTop,
    required this.seed,
  });

  final PathNodePalette palette;
  final double radius;
  final double floorTop;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final RRect rr = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    canvas.drawRRect(
      rr.shift(const Offset(0, 6)),
      Paint()
        ..color = const Color(0x66080420)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color.lerp(palette.c1, palette.c2, 0.25)!,
            palette.c2,
          ],
        ).createShader(Offset.zero & size),
    );
    // Floor band.
    canvas.drawRect(
      Rect.fromLTWH(0, floorTop, size.width, size.height - floorTop),
      Paint()..color = palette.edge.withValues(alpha: 0.28),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, floorTop - 6, size.width, 6),
      Paint()..color = NabilColors.white.withValues(alpha: 0.16),
    );
    // Soft confetti dots / sparkles.
    final math.Random rng = math.Random(seed * 31);
    for (int i = 0; i < 9; i++) {
      final Offset o = Offset(
        rng.nextDouble() * size.width,
        floorTop + rng.nextDouble() * (size.height - floorTop),
      );
      canvas.drawCircle(
        o,
        2 + rng.nextDouble() * 3,
        Paint()..color = NabilColors.white.withValues(alpha: 0.18),
      );
    }
    // Glossy rim.
    canvas.drawRRect(
      rr.deflate(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = NabilColors.white.withValues(alpha: 0.22),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _TileBodyPainter old) =>
      old.palette != palette || old.radius != radius || old.floorTop != floorTop;
}

/// Horizontal RTL card rail with dotted connectors (Lingokids path).
class PathCardRail extends StatefulWidget {
  const PathCardRail({
    super.key,
    required this.progress,
    required this.onCardTap,
    required this.cardKeys,
    this.reduceMotion = false,
    this.wobbleTokens = const <int>[],
  });

  final int progress;
  final void Function(int index) onCardTap;
  final List<GlobalKey> cardKeys;
  final bool reduceMotion;
  final List<int> wobbleTokens;

  @override
  State<PathCardRail> createState() => PathCardRailState();
}

class PathCardRailState extends State<PathCardRail> {
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PathCardRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      WidgetsBinding.instance.addPostFrameCallback((_) => scrollToCurrent());
    }
  }

  void scrollToCurrent() {
    if (!_scroll.hasClients) {
      return;
    }
    final double railW = _scroll.position.viewportDimension;
    final double cardW = _cardWidthFor(railW);
    const double gap = NabilSpacing.gap;
    final int i = widget.progress.clamp(0, RasamaPath.stepCount - 1);
    final double target = i * (cardW + gap);
    _scroll.animateTo(
      target.clamp(0, _scroll.position.maxScrollExtent),
      duration: widget.reduceMotion
          ? const Duration(milliseconds: 1)
          : const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  /// Same formula as Home adventure rail: ~3 full + peek of 4th.
  double _cardWidthFor(double railW) {
    return ((railW - 3 * NabilSpacing.gap) / 3.35)
        .clamp(NabilSpacing.cardMinW, NabilSpacing.cardMaxW);
  }

  PathNodeVisualState _state(int i) {
    if (i < widget.progress) {
      return PathNodeVisualState.done;
    }
    if (RasamaPath.unlockAllCards) {
      // Dev QA: no lock badges — treat remaining steps as open.
      return PathNodeVisualState.current;
    }
    if (i == widget.progress && widget.progress < RasamaPath.stepCount) {
      return PathNodeVisualState.current;
    }
    return PathNodeVisualState.locked;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double railW = constraints.maxWidth;
        final double railH = constraints.maxHeight;
        final double cardW = _cardWidthFor(railW);
        // Match Home: 4:5 cards, never stretch to fill the rail.
        // 4:5.4 tiles; taller rails get taller cards (up to 360).
        final double cardH =
            math.min(cardW * 1.35, railH - 48).clamp(180.0, 360.0);
        const double gap = NabilSpacing.gap;
        final double vPad = math.max(8.0, (railH - cardH) / 2);

        return Stack(
          alignment: Alignment.center,
          children: <Widget>[
            Positioned(
              left: 24,
              right: 24,
              height: 12,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _DotsPainter(progress: widget.progress),
                ),
              ),
            ),
            Directionality(
              textDirection: TextDirection.rtl,
              child: ListView.separated(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  math.max(28, railW * 0.04),
                  vPad,
                  math.max(28, railW * 0.04),
                  vPad,
                ),
                itemCount: RasamaPath.stepCount,
                separatorBuilder: (BuildContext context, int index) {
                  return SizedBox(
                    width: gap,
                    child: Center(
                      child: CustomPaint(
                        size: const Size(gap, 10),
                        painter: _ConnectorPainter(
                          lit: index < widget.progress,
                        ),
                      ),
                    ),
                  );
                },
                itemBuilder: (BuildContext context, int i) {
                  return PathStepCard(
                    key: widget.cardKeys[i],
                    step: RasamaPath.steps[i],
                    state: _state(i),
                    reduceMotion: widget.reduceMotion,
                    wobbleToken: i < widget.wobbleTokens.length
                        ? widget.wobbleTokens[i]
                        : 0,
                    width: cardW,
                    height: cardH,
                    onTap: () => widget.onCardTap(i),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ConnectorPainter extends CustomPainter {
  _ConnectorPainter({required this.lit});

  final bool lit;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint p = Paint()
      ..color = lit ? NabilColors.gold : NabilColors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    const double r = 3.2;
    final double y = size.height / 2;
    for (double x = 4; x < size.width - 4; x += 10) {
      canvas.drawCircle(Offset(x, y), r, p);
    }
  }

  @override
  bool shouldRepaint(covariant _ConnectorPainter oldDelegate) {
    return oldDelegate.lit != lit;
  }
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter({required this.progress});

  final int progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint p = Paint()
      ..color = NabilColors.white.withValues(alpha: 0.16)
      ..style = PaintingStyle.fill;
    final double y = size.height / 2;
    for (double x = 0; x < size.width; x += 14) {
      canvas.drawCircle(Offset(x, y + math.sin(x * 0.04) * 2), 2.2, p);
    }
  }

  @override
  bool shouldRepaint(covariant _DotsPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
