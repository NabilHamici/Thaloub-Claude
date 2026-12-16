import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../design_system/tokens/nabil_colors.dart';
import '../../../design_system/tokens/nabil_motion.dart';
import '../../../design_system/tokens/nabil_typography.dart';
import '../../fatha_path/path_step_data.dart';
import '../../fatha_path/widgets/path_node.dart' show PathNodeVisualState;
import '../../fatha_path/widgets/path_step_card.dart' show pathStepIcon;

/// The illustration Home shows for [step].
///
/// Steps 8 and 9 have the written word «رَسَمَ» painted into their art. Home
/// never shows the target word (PDF p7, p14; VOCAB-01), so until step 9 is
/// done Home uses copies where the word is covered by a "mystery" sparkle
/// (`assets/ui/path_cards/home/`). The path and the activities are unchanged.
String homeStepArtAsset(PathStepData step, int progress) {
  if (progress >= RasamaPath.stepCount) {
    return step.artAsset;
  }
  return switch (step.id) {
    8 => 'assets/ui/path_cards/home/step_08_join_home.png',
    9 => 'assets/ui/path_cards/home/step_09_trail_home.png',
    _ => step.artAsset,
  };
}

/// The card state for step [i] given the child's [progress].
PathNodeVisualState homeStepState(int i, int progress) {
  if (i < progress) {
    return PathNodeVisualState.done;
  }
  if (RasamaPath.unlockAllCards || (i == progress && progress < RasamaPath.stepCount)) {
    return PathNodeVisualState.current;
  }
  return PathNodeVisualState.locked;
}

/// Image widget for a Home card's art (also flown by the launch tile).
Widget homeStepArt(PathStepData step, int progress) {
  return Image.asset(
    homeStepArtAsset(step, progress),
    fit: BoxFit.cover,
    filterQuality: FilterQuality.medium,
    gaplessPlayback: true,
    errorBuilder: (BuildContext context, Object e, StackTrace? st) => ColoredBox(color: step.palette.c1),
  );
}

/// One step of the journey on Home: framed illustration, title band,
/// step-kind chip and a clear state (play / done / locked).
class HomeStepCard extends StatefulWidget {
  const HomeStepCard({
    super.key,
    required this.step,
    required this.state,
    required this.art,
    required this.width,
    required this.height,
    required this.onTap,
    this.reduceMotion = false,
    this.wobbleToken = 0,
  });

  final PathStepData step;
  final PathNodeVisualState state;

  /// Asset path of the illustration (see [homeStepArtAsset]).
  final String art;
  final double width;
  final double height;
  final VoidCallback onTap;
  final bool reduceMotion;
  final int wobbleToken;

  @override
  State<HomeStepCard> createState() => _HomeStepCardState();
}

class _HomeStepCardState extends State<HomeStepCard> with TickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  late final AnimationController _wobble = AnimationController(vsync: this, duration: NabilMotion.wobble);
  bool _pressed = false;

  bool get _current => widget.state == PathNodeVisualState.current;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(covariant HomeStepCard old) {
    super.didUpdateWidget(old);
    if (old.state != widget.state || old.reduceMotion != widget.reduceMotion) {
      _sync();
    }
    if (old.wobbleToken != widget.wobbleToken && widget.wobbleToken > 0) {
      _wobble
        ..value = 0
        ..forward();
    }
  }

  void _sync() {
    if (_current && !widget.reduceMotion) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _wobble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget face = RepaintBoundary(child: _face());
    return Semantics(
      button: true,
      label: widget.step.title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: Listenable.merge(<Listenable>[_pulse, _wobble]),
          builder: (BuildContext context, Widget? child) {
            final double p = _pulse.value;
            double dx = 0, rot = 0;
            if (_wobble.value > 0 && _wobble.value < 1) {
              final double u = _wobble.value;
              dx = 8 * math.sin(u * math.pi * 4) * (1 - u);
              rot = 0.035 * math.sin(u * math.pi * 4) * (1 - u);
            }
            final double scale = _pressed ? 0.95 : (_current ? 1.0 + 0.025 * p : 1.0);
            return Transform.translate(
              offset: Offset(dx, _current ? -3 * p : 0),
              child: Transform.rotate(
                angle: rot,
                child: Transform.scale(
                  scale: scale,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      if (_current)
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(widget.height * 0.16),
                              boxShadow: <BoxShadow>[
                                BoxShadow(color: NabilColors.gold.withValues(alpha: 0.35 + 0.3 * p), blurRadius: 18 + 14 * p, spreadRadius: 1 + 3 * p),
                              ],
                            ),
                          ),
                        ),
                      child!,
                    ],
                  ),
                ),
              ),
            );
          },
          child: SizedBox(width: widget.width, height: widget.height, child: face),
        ),
      ),
    );
  }

  Widget _face() {
    final PathStepData step = widget.step;
    final PathNodePalette pal = step.palette;
    final bool locked = widget.state == PathNodeVisualState.locked;
    final bool done = widget.state == PathNodeVisualState.done;
    final double h = widget.height;
    final double r = h * 0.16;
    final double frame = math.max(4, h * 0.035);
    final double band = h * 0.27;
    final double titleSize = (h * 0.13).clamp(12.0, 26.0);
    final double chip = (h * 0.21).clamp(22.0, 44.0);

    Widget art = Image.asset(
      widget.art,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      errorBuilder: (BuildContext context, Object e, StackTrace? st) => ColoredBox(color: pal.c1),
    );
    if (locked) {
      // Still the real picture: cooler and softer, never a blank block.
      art = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.52, 0.22, 0.06, 0, 18, //
          0.12, 0.58, 0.06, 0, 14,
          0.14, 0.26, 0.52, 0, 34,
          0, 0, 0, 1, 0,
        ]),
        child: art,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        // Hanging tab above the frame (reference: the card's clip).
        Positioned(
          top: -h * 0.06,
          left: widget.width * 0.36,
          right: widget.width * 0.36,
          height: h * 0.1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: locked ? const Color(0xFF4A3A86) : pal.edge,
              borderRadius: BorderRadius.circular(h * 0.05),
              border: Border.all(color: NabilColors.white.withValues(alpha: locked ? 0.35 : 0.8), width: 2),
            ),
          ),
        ),
        // Frame: palette body with a white rim and a drop shadow.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: locked
                    ? const <Color>[Color(0xFF7A6CB8), Color(0xFF4A3A86)]
                    : <Color>[pal.c1, pal.c2],
              ),
              border: Border.all(color: NabilColors.white.withValues(alpha: locked ? 0.55 : 1), width: frame * 0.6),
              boxShadow: <BoxShadow>[
                BoxShadow(color: (locked ? const Color(0xFF2A1468) : pal.edge).withValues(alpha: 0.8), offset: Offset(0, h * 0.04)),
                const BoxShadow(color: Color(0x66080420), blurRadius: 16, offset: Offset(0, 10)),
              ],
            ),
          ),
        ),
        // Illustration + title band.
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.all(frame),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(r - frame * 0.6),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  art,
                  if (locked) const ColoredBox(color: Color(0x33140A3C)),
                  // Gloss.
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment(0, -0.2),
                        colors: <Color>[Color(0x33FFFFFF), Color(0x00FFFFFF)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: band,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            (locked ? const Color(0xFF2A1468) : pal.edge).withValues(alpha: 0),
                            (locked ? const Color(0xFF2A1468) : pal.edge).withValues(alpha: 0.92),
                          ],
                          stops: const <double>[0, 0.45],
                        ),
                      ),
                      child: Align(
                        alignment: const Alignment(0, 0.55),
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: chip * 0.4),
                          child: Text(
                            step.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: NabilTypography.sectionTitle.copyWith(
                              fontSize: titleSize,
                              height: 1.35,
                              color: NabilColors.white.withValues(alpha: locked ? 0.85 : 1),
                              shadows: const <Shadow>[Shadow(color: Color(0x99080420), offset: Offset(0, 2), blurRadius: 4)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (widget.state == PathNodeVisualState.current)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(r),
                  border: Border.all(color: NabilColors.gold, width: frame * 1.1),
                ),
              ),
            ),
          ),
        // Step-kind chip (start corner = right in RTL).
        Positioned(
          top: -chip * 0.22,
          right: -chip * 0.22,
          child: _Badge(
            size: chip,
            fill: locked ? const Color(0xFF4A3A86) : pal.c2,
            icon: pathStepIcon(step),
          ),
        ),
        // State badge (end corner = left in RTL).
        if (done)
          Positioned(
            top: -chip * 0.22,
            left: -chip * 0.22,
            child: _Badge(size: chip, gradient: NabilColors.starPillGradient, icon: Icons.star_rounded, edge: NabilColors.ctaEdge),
          ),
        if (widget.state == PathNodeVisualState.current)
          Positioned(
            left: -chip * 0.15,
            bottom: -chip * 0.25,
            child: _Badge(size: chip * 1.3, gradient: NabilColors.ctaGradient, icon: Icons.play_arrow_rounded, edge: NabilColors.ctaEdge),
          ),
        if (locked)
          Positioned.fill(
            child: Align(
              alignment: const Alignment(0, -0.18),
              child: Container(
                width: h * 0.34,
                height: h * 0.34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: NabilColors.lockBadge,
                  border: Border.all(color: NabilColors.white.withValues(alpha: 0.75), width: 2.5),
                  boxShadow: const <BoxShadow>[BoxShadow(color: Color(0x66080420), blurRadius: 10, offset: Offset(0, 4))],
                ),
                child: Icon(Icons.lock_rounded, color: NabilColors.gold, size: h * 0.19),
              ),
            ),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.size, required this.icon, this.fill, this.gradient, this.edge});

  final double size;
  final IconData icon;
  final Color? fill;
  final Gradient? gradient;
  final Color? edge;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        gradient: gradient,
        border: Border.all(color: NabilColors.white, width: size * 0.08),
        boxShadow: <BoxShadow>[
          if (edge != null) BoxShadow(color: edge!, offset: const Offset(0, 3)),
          const BoxShadow(color: Color(0x55080420), blurRadius: 6, offset: Offset(0, 3)),
        ],
      ),
      child: Icon(icon, color: NabilColors.white, size: size * 0.62),
    );
  }
}

/// The child's journey under the grid: nine pips on a track (gold = done),
/// the current one ringed with a bobbing marker. Reads right → left (RTL).
class JourneyTrack extends StatefulWidget {
  const JourneyTrack({super.key, required this.progress, required this.width, required this.height, this.reduceMotion = false});

  final int progress;
  final double width;
  final double height;
  final bool reduceMotion;

  @override
  State<JourneyTrack> createState() => _JourneyTrackState();
}

class _JourneyTrackState extends State<JourneyTrack> with SingleTickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));

  @override
  void initState() {
    super.initState();
    if (!widget.reduceMotion) {
      _bob.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: RepaintBoundary(
        child: CustomPaint(painter: _TrackPainter(progress: widget.progress, bob: _bob)),
      ),
    );
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({required this.progress, required this.bob}) : super(repaint: bob);

  final int progress;
  final Animation<double> bob;

  @override
  void paint(Canvas canvas, Size size) {
    const int n = RasamaPath.stepCount;
    final double h = size.height;
    final double y = h * 0.66;
    final double pad = h * 0.45;
    double xOf(int i) => size.width - pad - (size.width - 2 * pad) * i / (n - 1);

    // Track bed (pill) and the filled part.
    final RRect bed = RRect.fromLTRBR(pad * 0.4, y - h * 0.14, size.width - pad * 0.4, y + h * 0.14, Radius.circular(h));
    canvas.drawRRect(bed, Paint()..color = const Color(0x99140A3C));
    canvas.drawRRect(
      bed,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = NabilColors.white.withValues(alpha: 0.25),
    );
    final int lit = progress.clamp(0, n);
    if (lit > 0) {
      final double x0 = xOf(math.min(lit, n - 1));
      canvas.drawRRect(
        RRect.fromLTRBR(x0, y - h * 0.07, size.width - pad, y + h * 0.07, Radius.circular(h)),
        Paint()..shader = const LinearGradient(colors: <Color>[NabilColors.cta2, NabilColors.gold]).createShader(Rect.fromLTRB(x0, 0, size.width, h)),
      );
    }
    for (int i = 0; i < n; i++) {
      final Offset c = Offset(xOf(i), y);
      final bool done = i < progress;
      final bool cur = i == progress && progress < n;
      final double r = h * (cur ? 0.2 : 0.15);
      if (cur) {
        canvas.drawCircle(c, r * 1.7, Paint()..color = NabilColors.gold.withValues(alpha: 0.25 + 0.2 * bob.value));
      }
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = (done || cur
                  ? const RadialGradient(center: Alignment(-0.3, -0.4), colors: <Color>[Color(0xFFFFF0B0), NabilColors.gold, NabilColors.cta2])
                  : const RadialGradient(colors: <Color>[Color(0xFF6A5AA8), Color(0xFF3A2A78)]))
              .createShader(Rect.fromCircle(center: c, radius: r)),
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = NabilColors.white.withValues(alpha: done || cur ? 0.95 : 0.35),
      );
      if (done) {
        _star(canvas, c, r * 0.55, Paint()..color = NabilColors.white);
      }
    }
    // Marker above the current pip: a gold pin with a star, bobbing.
    if (progress < n) {
      final Offset c = Offset(xOf(progress), y - h * 0.5 - bob.value * h * 0.08);
      final double r = h * 0.2;
      final Path pin = Path()
        ..addOval(Rect.fromCircle(center: c, radius: r))
        ..moveTo(c.dx - r * 0.55, c.dy + r * 0.7)
        ..lineTo(c.dx, c.dy + r * 1.6)
        ..lineTo(c.dx + r * 0.55, c.dy + r * 0.7)
        ..close();
      canvas.drawPath(pin.shift(const Offset(0, 2)), Paint()..color = const Color(0x66080420));
      canvas.drawPath(pin, Paint()..color = NabilColors.cta2);
      canvas.drawCircle(c, r * 0.78, Paint()..color = NabilColors.gold);
      _star(canvas, c, r * 0.55, Paint()..color = NabilColors.white);
    }
  }

  void _star(Canvas c, Offset o, double r, Paint p) {
    final Path s = Path();
    for (int k = 0; k < 10; k++) {
      final double a = -math.pi / 2 + k * math.pi / 5;
      final double rr = k.isEven ? r : r * 0.45;
      final Offset q = o + Offset(math.cos(a) * rr, math.sin(a) * rr);
      if (k == 0) {
        s.moveTo(q.dx, q.dy);
      } else {
        s.lineTo(q.dx, q.dy);
      }
    }
    s.close();
    c.drawPath(s, p);
  }

  @override
  bool shouldRepaint(covariant _TrackPainter old) => old.progress != progress;
}
