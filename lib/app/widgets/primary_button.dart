import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Glossy orange CTA pill (HTML `#cta`) with light sweep + pulse.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.showChevron = false,
    this.pulse = false,
    this.reduceMotion = false,
    this.width,
    this.height = 94,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool showChevron;
  final bool pulse;
  final bool reduceMotion;
  final double? width;
  final double height;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton>
    with TickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _pulse;
  late final AnimationController _sweep;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _sweep = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    _sync();
  }

  @override
  void didUpdateWidget(covariant PrimaryButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final bool run =
        widget.pulse && !widget.reduceMotion && widget.onPressed != null;
    if (run) {
      if (!_pulse.isAnimating) {
        _pulse.repeat(reverse: true);
      }
      if (!_sweep.isAnimating) {
        _sweep.repeat();
      }
    } else {
      _pulse
        ..stop()
        ..value = 0;
      _sweep
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_pulse, _sweep]),
      builder: (BuildContext context, Widget? child) {
        final double scale = widget.pulse && !widget.reduceMotion && !_pressed
            ? 1 + (_pulse.value * 0.04)
            : 1;
        return Transform.scale(scale: scale, child: child);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onPressed == null
            ? null
            : (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onPressed?.call();
        },
        child: AnimatedContainer(
          duration: AppMotion.press,
          curve: AppMotion.snappy,
          width: widget.width,
          height: math.max(widget.height, AppSpacing.touchPrimary.toDouble()),
          transform: Matrix4.translationValues(0, _pressed ? 7 : 0, 0),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: AppColors.ctaGradient,
            borderRadius: AppRadii.pillRadius,
            border: Border.all(
              color: AppColors.white.withValues(alpha: 0.25),
              width: 2,
            ),
            boxShadow: _pressed ? AppShadows.ctaPressed : AppShadows.ctaRest,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              // Top gloss
              const IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: AppRadii.pillRadius,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.center,
                      colors: <Color>[
                        Color(0x8CFFFFFF),
                        Color(0x00FFFFFF),
                      ],
                    ),
                  ),
                ),
              ),
              if (!widget.reduceMotion)
                AnimatedBuilder(
                  animation: _sweep,
                  builder: (BuildContext context, Widget? child) {
                    final double w = widget.width ?? 440;
                    final double x = -140 + _sweep.value * (w + 280);
                    return Positioned(
                      left: x,
                      top: 0,
                      bottom: 0,
                      width: 90,
                      child: Transform(
                        transform: Matrix4.skewX(-0.35),
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: <Color>[
                                Color(0x00FFFFFF),
                                Color(0x8CFFFFFF),
                                Color(0x00FFFFFF),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (widget.showChevron) ...<Widget>[
                      Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          color: AppColors.white,
                          shape: BoxShape.circle,
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: Color(0x59B83C00),
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.chevron_left_rounded,
                          color: AppColors.ctaEnd,
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 18),
                    ],
                    if (widget.icon != null) ...<Widget>[
                      Icon(widget.icon, color: AppColors.white, size: 28),
                      const SizedBox(width: 12),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        textAlign: TextAlign.center,
                        style: AppTypography.button.copyWith(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          height: 1.8,
                          shadows: const <Shadow>[
                            Shadow(
                              color: Color(0x73963C00),
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
