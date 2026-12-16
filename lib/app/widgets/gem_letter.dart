import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Glossy floating letter orb (HTML `.gem`).
class GemLetter extends StatefulWidget {
  const GemLetter({
    super.key,
    required this.letter,
    required this.color,
    this.size = 86,
    this.reduceMotion = false,
    this.phase = 0,
  });

  final String letter;
  final Color color;
  final double size;
  final bool reduceMotion;
  final double phase;

  @override
  State<GemLetter> createState() => _GemLetterState();
}

class _GemLetterState extends State<GemLetter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _float;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4400),
    );
    if (!widget.reduceMotion) {
      _float.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant GemLetter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _float
        ..stop()
        ..value = 0;
    } else if (!_float.isAnimating) {
      _float.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _float.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _float,
      builder: (BuildContext context, Widget? child) {
        final double t = widget.reduceMotion ? 0 : (_float.value + widget.phase) % 1;
        final double dy = widget.reduceMotion ? 0 : -16 * t;
        final double rot = widget.reduceMotion ? 0 : 0.087 * t; // ~5deg
        return Transform.translate(
          offset: Offset(0, dy),
          child: Transform.rotate(angle: rot, child: child),
        );
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-0.4, -0.5),
            colors: <Color>[
              AppColors.white.withValues(alpha: 0.85),
              AppColors.white.withValues(alpha: 0.15),
              widget.color,
              Color.lerp(widget.color, AppColors.ink, 0.45)!,
            ],
            stops: const <double>[0, 0.14, 0.55, 1],
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: widget.color.withValues(alpha: 0.7),
              blurRadius: 36,
            ),
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 8),
              spreadRadius: -4,
            ),
          ],
        ),
        child: Text(
          widget.letter,
          style: AppTypography.displayLg.copyWith(
            fontSize: widget.size * 0.58,
            fontWeight: FontWeight.w900,
            color: AppColors.white,
            height: 1.0,
            shadows: const <Shadow>[
              Shadow(color: Color(0x40000000), offset: Offset(0, 3)),
            ],
          ),
        ),
      ),
    );
  }
}
