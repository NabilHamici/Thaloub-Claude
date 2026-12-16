import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/home_strings.dart';
import '../tokens/nabil_colors.dart';
import '../tokens/nabil_motion.dart';
import '../tokens/nabil_radii.dart';
import '../tokens/nabil_shadows.dart';
import '../tokens/nabil_spacing.dart';
import '../tokens/nabil_typography.dart';
import 'letter_bubble.dart';

enum AdventureCardState { open, locked }

/// Adventure carousel card (`.card.open` / `.card.locked`).
class AdventureCard extends StatefulWidget {
  const AdventureCard({
    super.key,
    required this.state,
    required this.word,
    required this.artAsset,
    this.width = NabilSpacing.cardW,
    this.height = NabilSpacing.cardH,
    this.ghostAccent = NabilColors.ma,
    this.onTap,
    this.wobbleToken = 0,
    this.reduceMotion = false,
    this.showArt = true,
    this.journeyDone,
    this.journeyTotal = 9,
  });

  final AdventureCardState state;
  final String word;
  final String artAsset;
  final double width;
  final double height;
  final Color ghostAccent;
  final VoidCallback? onTap;
  final int wobbleToken;
  final bool reduceMotion;

  /// When false the artwork is not drawn: the card keeps its paper ground,
  /// frame, letter bubbles and tag. Used for the open FTH-01 card, whose art
  /// (an easel, a painting and a brush) shows the meaning of «رَسَمَ» before
  /// the child has read it (PDF p3, p13, p14; D-VOCAB-04).
  final bool showArt;

  /// Steps of this adventure the child has finished (open card only). When
  /// set, a pip strip shows the learning journey at the card's foot.
  final int? journeyDone;
  final int journeyTotal;

  @override
  State<AdventureCard> createState() => _AdventureCardState();
}

class _AdventureCardState extends State<AdventureCard>
    with TickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _glow;
  late final AnimationController _wobble;

  @override
  void initState() {
    super.initState();
    _glow = AnimationController(vsync: this, duration: NabilMotion.openGlow);
    _wobble = AnimationController(vsync: this, duration: NabilMotion.wobble);
    if (widget.state == AdventureCardState.open && !widget.reduceMotion) {
      _glow.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant AdventureCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.wobbleToken != widget.wobbleToken && widget.wobbleToken > 0) {
      _wobble
        ..value = 0
        ..forward();
    }
    if (widget.state == AdventureCardState.open && !widget.reduceMotion) {
      if (!_glow.isAnimating) {
        _glow.repeat(reverse: true);
      }
    } else {
      _glow.stop();
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    _wobble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_glow, _wobble]),
      builder: (BuildContext context, Widget? child) {
        double rot = 0;
        double tx = 0;
        if (_wobble.isAnimating || _wobble.value > 0 && _wobble.value < 1) {
          final double t = _wobble.value;
          if (t < 0.2) {
            rot = -3 * (t / 0.2) * math.pi / 180;
            tx = 6 * (t / 0.2);
          } else if (t < 0.45) {
            final double u = (t - 0.2) / 0.25;
            rot = (-3 + 6 * u) * math.pi / 180;
            tx = 6 - 12 * u;
          } else if (t < 0.7) {
            final double u = (t - 0.45) / 0.25;
            rot = (3 - 4.5 * u) * math.pi / 180;
            tx = -6 + 6 * u;
          } else {
            final double u = (t - 0.7) / 0.3;
            rot = (-1.5 + 1.5 * u) * math.pi / 180;
            tx = 0;
          }
        }

        final bool open = widget.state == AdventureCardState.open;
        final double glowT = open ? _glow.value : 0;
        final List<BoxShadow> shadows = <BoxShadow>[
          ...NabilShadows.card,
          if (open)
            BoxShadow(
              color: NabilColors.gold.withValues(alpha: 0.35 + 0.2 * glowT),
              blurRadius: 30 + 30 * glowT,
              spreadRadius: 2 + 6 * glowT,
            ),
        ];

        final Widget card = Transform.translate(
          offset: Offset(tx, _pressed ? 0 : (open ? -2 * glowT : 0)),
          child: Transform.rotate(
            angle: rot,
            child: Transform.scale(scale: _pressed ? 0.96 : 1, child: child),
          ),
        );

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) {
            setState(() => _pressed = false);
            widget.onTap?.call();
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              // Deck depth: a second card peeking above (Lingokids cue).
              Positioned(
                left: widget.width * 0.08,
                right: widget.width * 0.08,
                top: -14 * _s,
                height: widget.height * 0.4,
                child: Transform.translate(
                  offset: Offset(tx * 0.5, 0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: open
                          ? const Color(0xFF8B5CF6)
                          : const Color(0xFF3B2A78),
                      borderRadius: BorderRadius.circular(NabilRadii.adventureCard * 0.8),
                      border: Border.all(
                        color: NabilColors.white.withValues(alpha: open ? 0.55 : 0.18),
                        width: 3 * _s,
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedContainer(
            duration: NabilMotion.cardHover,
            curve: NabilMotion.cardSpring,
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: NabilRadii.adventureCardRadius,
              boxShadow: shadows,
            ),
            child: card,
          ),
            ],
          ),
        );
      },
      child: _cardBody(),
    );
  }

  bool get _isSvg => widget.artAsset.toLowerCase().endsWith('.svg');

  /// Scale letter/lock chrome to the shorter card edge so landscape cards
  /// do not grow huge badges.
  double get _s => math.min(widget.width, widget.height) / 256;

  Widget _artImage() {
    if (_isSvg) {
      return SvgPicture.asset(widget.artAsset, fit: BoxFit.cover);
    }
    return Image.asset(
      widget.artAsset,
      fit: BoxFit.cover,
      alignment: Alignment.center,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
        return ColoredBox(color: widget.ghostAccent.withValues(alpha: 0.35));
      },
    );
  }

  Widget _cardBody() {
    final bool locked = widget.state == AdventureCardState.locked;
    final double s = _s;
    // Raster adventure covers already paint letters/scenes — skip the SVG
    // letter-bubble chrome so the illustration stays readable.
    final bool letterChrome = !locked && _isSvg;
    Widget art = widget.showArt ? _artImage() : const ColoredBox(color: NabilColors.paper);
    if (locked && widget.showArt) {
      // Soft cool tint on the illustration only — lock badge stays crisp.
      art = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.72, 0.12, 0.06, 0, 8, //
          0.10, 0.70, 0.08, 0, 6,
          0.12, 0.16, 0.78, 0, 18,
          0, 0, 0, 1, 0,
        ]),
        child: art,
      );
    }
    return ClipRRect(
      borderRadius: NabilRadii.adventureCardRadius,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          art,
          if (letterChrome) ..._openOverlays(s),
          if (!locked && widget.journeyDone != null)
            Positioned(
              left: 18 * s,
              right: 18 * s,
              bottom: 18 * s,
              child: _JourneyPips(
                done: widget.journeyDone!,
                total: widget.journeyTotal,
                scale: s,
              ),
            ),
          if (locked) ..._lockedOverlays(s),
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: NabilRadii.adventureCardRadius,
                border: Border.all(color: NabilColors.white, width: 5 * s),
              ),
              child: const SizedBox.expand(),
            ),
          ),
          // No word (content policy): no tab.
          if (widget.word.isNotEmpty)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(34 * s, 10 * s, 22 * s, 12 * s),
                decoration: BoxDecoration(
                  color: locked ? NabilColors.lockedTabBg : NabilColors.paper,
                  borderRadius: NabilRadii.tabRadius,
                  boxShadow: NabilShadows.tab,
                ),
                child: Text(
                  widget.word,
                  style: NabilTypography.cardTab.copyWith(
                    fontSize: 34 * s,
                    color: locked ? NabilColors.lockedTabFg : NabilColors.ink,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _openOverlays(double s) {
    // Tag at top-END (left in RTL card coords = free corner). Mim clear of it.
    const double tagTop = 16;
    const double tagH = 32;
    const double mimTop = tagTop + tagH + 8; // ≥8px clear of the tag
    return <Widget>[
      Positioned(
        left: (52 - 36) * s,
        top: (110 - 36) * s,
        child: LetterBubble(
          letter: HomeStrings.letterRa,
          light: const Color(0xFFB38AFF),
          deep: const Color(0xFF6B2FD6),
          stroke: const Color(0xFF4B1FA8),
          diameter: 72 * s,
        ),
      ),
      Positioned(
        left: (206 - 38) * s,
        top: (150 - 38) * s,
        child: LetterBubble(
          letter: HomeStrings.letterSin,
          light: const Color(0xFF58E6B2),
          deep: const Color(0xFF0E8F62),
          stroke: const Color(0xFF0B6B49),
          diameter: 76 * s,
        ),
      ),
      Positioned(
        left: (128 - 30) * s,
        top: mimTop * s,
        child: LetterBubble(
          letter: HomeStrings.letterMim,
          light: const Color(0xFFFFC27A),
          deep: const Color(0xFFE56F0C),
          stroke: const Color(0xFFB04F00),
          diameter: 60 * s,
          fontSize: 38 * s,
        ),
      ),
      Positioned(
        top: tagTop * s,
        left: 16 * s,
        child: Container(
          padding: EdgeInsets.fromLTRB(18 * s, 5 * s, 18 * s, 7 * s),
          decoration: BoxDecoration(
            gradient: NabilColors.tagGradient,
            borderRadius: BorderRadius.circular(NabilRadii.tag),
            boxShadow: const <BoxShadow>[
              BoxShadow(color: NabilColors.tagEdge, offset: Offset(0, 4)),
            ],
          ),
          child: Text(
            HomeStrings.tagNew,
            style: NabilTypography.tagNew.copyWith(fontSize: 20 * s),
          ),
        ),
      ),
    ];
  }

  List<Widget> _lockedOverlays(double s) {
    final double badge = (64 * s).clamp(40.0, 72.0);
    return <Widget>[
      // Light veil so the lock reads, without erasing the illustration.
      const ColoredBox(color: Color(0x33140A3C)),
      if (widget.word.isNotEmpty)
        Center(
          child: Opacity(
            opacity: 0.22,
            child: Text(
              widget.word,
              style: NabilTypography.cardTab.copyWith(
                fontSize: 72 * s,
                height: 1.2,
                color: NabilColors.white,
              ),
            ),
          ),
        ),
      Center(
        child: Container(
          width: badge,
          height: badge,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: NabilColors.lockBadge.withValues(alpha: 0.92),
            border: Border.all(
              color: NabilColors.white.withValues(alpha: 0.7),
              width: 3 * s,
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(color: Color(0x66080420), blurRadius: 10, offset: Offset(0, 4)),
            ],
          ),
          alignment: Alignment.center,
          child: Icon(
            Icons.lock_rounded,
            color: NabilColors.gold,
            size: badge * 0.5,
          ),
        ),
      ),
    ];
  }
}

/// The child's steps through this adventure, as pips (gold = done, white
/// ring = the next one). No numbers: pre-readers read the dots.
class _JourneyPips extends StatelessWidget {
  const _JourneyPips({required this.done, required this.total, required this.scale});

  final int done;
  final int total;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final double d = 15 * scale;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10 * scale, vertical: 8 * scale),
      decoration: BoxDecoration(
        color: const Color(0xB31B1040),
        borderRadius: BorderRadius.circular(40 * scale),
        border: Border.all(color: NabilColors.white.withValues(alpha: 0.5), width: 2 * scale),
      ),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            for (int i = 0; i < total; i++)
              Container(
                width: d,
                height: d,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i < done ? NabilColors.gold : NabilColors.white.withValues(alpha: 0.18),
                  border: i == done
                      ? Border.all(color: NabilColors.white, width: 2.5 * scale)
                      : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
