import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

enum PathStopKind { clip, game, mix }

enum PathStopState { done, current, locked }

enum PathStopGlyph { letter, play, number }

class PathStopData {
  const PathStopData({
    required this.id,
    required this.kind,
    required this.state,
    required this.letterGroup,
    required this.caption,
    this.label,
    this.glyph = PathStopGlyph.letter,
  });

  final int id;
  final PathStopKind kind;
  final PathStopState state;
  /// ر / س / م / magic
  final String letterGroup;
  /// UI caption under the node (مقطع / لعبة / …).
  final String caption;
  final String? label;
  final PathStopGlyph glyph;
}

/// Glass 9-step path bar — RTL, step 1 on the right (HTML `#path`).
class PathTrail extends StatefulWidget {
  const PathTrail({
    super.key,
    required this.stops,
    this.reduceMotion = false,
    this.width,
    this.height = 128,
    this.useBlur = true,
  }) : assert(stops.length == 9);

  final List<PathStopData> stops;
  final bool reduceMotion;
  final double? width;
  final double height;
  final bool useBlur;

  /// رَسَمَ path matching Home HTML `P` array.
  static List<PathStopData> rasamaStarter({int currentIndex = 0}) {
    const List<
        ({
          PathStopKind kind,
          String g,
          String? label,
          PathStopGlyph glyph,
          String caption
        })> steps = <({
      PathStopKind kind,
      String g,
      String? label,
      PathStopGlyph glyph,
      String caption
    })>[
      (kind: PathStopKind.clip, g: 'ر', label: null, glyph: PathStopGlyph.play, caption: 'مقطع'),
      (kind: PathStopKind.game, g: 'ر', label: 'رَ', glyph: PathStopGlyph.letter, caption: 'لعبة'),
      (kind: PathStopKind.clip, g: 'س', label: null, glyph: PathStopGlyph.play, caption: 'مقطع'),
      (kind: PathStopKind.game, g: 'س', label: 'سَ', glyph: PathStopGlyph.letter, caption: 'لعبة'),
      (kind: PathStopKind.clip, g: 'م', label: null, glyph: PathStopGlyph.play, caption: 'مقطع'),
      (kind: PathStopKind.game, g: 'م', label: 'مَ', glyph: PathStopGlyph.letter, caption: 'لعبة'),
      (kind: PathStopKind.mix, g: 'ر', label: '٧', glyph: PathStopGlyph.number, caption: 'تمييز'),
      (kind: PathStopKind.mix, g: 'س', label: '٨', glyph: PathStopGlyph.number, caption: 'وصل'),
      (kind: PathStopKind.mix, g: 'م', label: '٩', glyph: PathStopGlyph.number, caption: 'قراءة'),
    ];
    return List<PathStopData>.generate(9, (int i) {
      final PathStopState state;
      if (i < currentIndex) {
        state = PathStopState.done;
      } else if (i == currentIndex) {
        state = PathStopState.current;
      } else {
        state = PathStopState.locked;
      }
      final step = steps[i];
      return PathStopData(
        id: i + 1,
        kind: step.kind,
        state: state,
        letterGroup: step.g,
        caption: step.caption,
        label: step.label,
        glyph: step.glyph,
      );
    });
  }

  @override
  State<PathTrail> createState() => _PathTrailState();
}

class _PathTrailState extends State<PathTrail>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: AppMotion.pulse);
    if (!widget.reduceMotion) {
      _pulse.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant PathTrail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _pulse
        ..stop()
        ..value = 0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Color _fill(PathStopData s) {
    switch (s.letterGroup) {
      case 'ر':
        return AppColors.letterRa;
      case 'س':
        return AppColors.letterSin;
      case 'م':
        return AppColors.letterMim;
      default:
        return AppColors.letterMagic;
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget panel = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(44),
        gradient: AppColors.glassFill,
        border: Border.all(color: AppColors.glassBorder, width: 1.5),
        boxShadow: AppShadows.glassDeep,
      ),
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (BuildContext context, Widget? child) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(34, 0, 34, 0),
            child: Stack(
              children: <Widget>[
                // Rail
                Positioned(
                  left: 28,
                  right: 28,
                  top: 44,
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      color: AppColors.white.withValues(alpha: 0.14),
                    ),
                  ),
                ),
                // Nodes — RTL: first stop on the right via row Directionality
                Positioned.fill(
                  child: Row(
                    textDirection: TextDirection.rtl,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      for (int i = 0; i < widget.stops.length; i++)
                        _Node(
                          stop: widget.stops[i],
                          color: _fill(widget.stops[i]),
                          pulse: widget.reduceMotion ? 0 : _pulse.value,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (widget.useBlur) {
      panel = ClipRRect(
        borderRadius: BorderRadius.circular(44),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: panel,
        ),
      );
    }

    return SizedBox(
      width: widget.width ?? double.infinity,
      height: widget.height,
      child: panel,
    );
  }
}

class _Node extends StatelessWidget {
  const _Node({
    required this.stop,
    required this.color,
    required this.pulse,
  });

  final PathStopData stop;
  final Color color;
  final double pulse;

  @override
  Widget build(BuildContext context) {
    final bool current = stop.state == PathStopState.current;
    final bool locked = stop.state == PathStopState.locked;
    final double scale = current ? 1.28 : 1.0;
    final double ring = current ? (0.8 + pulse * 0.7) : 0;

    return SizedBox(
      width: 76,
      child: Column(
        children: <Widget>[
          const SizedBox(height: 19),
          SizedBox(
            width: 62,
            height: 62,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: <Widget>[
                if (current)
                  Transform.scale(
                    scale: ring,
                    child: Container(
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: color.withValues(alpha: 1 - pulse),
                          width: 3,
                        ),
                      ),
                    ),
                  ),
                Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 62,
                    height: 62,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.35, -0.5),
                        colors: <Color>[
                          AppColors.white.withValues(alpha: 0.55),
                          color,
                          Color.lerp(color, AppColors.ink, 0.5)!,
                        ],
                        stops: const <double>[0, 0.45, 1],
                      ),
                      boxShadow: <BoxShadow>[
                        if (current)
                          BoxShadow(
                            color: color.withValues(alpha: 0.85),
                            blurRadius: 30,
                            spreadRadius: 4,
                          ),
                        if (current)
                          BoxShadow(
                            color: AppColors.white.withValues(alpha: 0.9),
                            blurRadius: 0,
                            spreadRadius: 5,
                          ),
                        BoxShadow(
                          color: AppColors.ink.withValues(alpha: 0.3),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Opacity(
                      opacity: locked ? 0.7 : 1,
                      child: locked
                          ? ColorFiltered(
                              colorFilter: const ColorFilter.matrix(<double>[
                                0.35, 0.35, 0.35, 0, 0,
                                0.35, 0.35, 0.35, 0, 0,
                                0.35, 0.35, 0.35, 0, 0,
                                0, 0, 0, 1, 0,
                              ]),
                              child: _glyph(stop),
                            )
                          : _glyph(stop),
                    ),
                  ),
                ),
                if (locked)
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: AppColors.lockBadge,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.white.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.lock_rounded,
                        size: 11,
                        color: AppColors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            stop.caption,
            style: AppTypography.label.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: current ? AppColors.white : AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _glyph(PathStopData stop) {
    if (stop.glyph == PathStopGlyph.play) {
      return const Icon(
        Icons.play_arrow_rounded,
        color: AppColors.white,
        size: 30,
      );
    }
    return Text(
      stop.label ?? '',
      style: AppTypography.displayLg.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w900,
        color: AppColors.white,
        height: 1.1,
      ),
    );
  }
}
