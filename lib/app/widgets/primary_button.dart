import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Chunky orange CTA pill. Min height 72. Presses down 4–6 dp.
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.pulse = false,
    this.reduceMotion = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool pulse;
  final bool reduceMotion;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: AppMotion.pulse);
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant PrimaryButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncPulse();
  }

  void _syncPulse() {
    final bool run = widget.pulse && !widget.reduceMotion && widget.onPressed != null;
    if (run) {
      if (!_pulse.isAnimating) {
        _pulse.repeat(reverse: true);
      }
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (BuildContext context, Widget? child) {
        final double scale = widget.pulse && !widget.reduceMotion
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
          transform: Matrix4.translationValues(
            0,
            _pressed ? AppSpacing.buttonPressTravel : 0,
            0,
          ),
          constraints: const BoxConstraints(minHeight: AppSpacing.touchPrimary),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            gradient: AppColors.ctaGradient,
            borderRadius: AppRadii.pillRadius,
            boxShadow: _pressed ? AppShadows.ctaPressed : AppShadows.ctaRest,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              if (widget.icon != null) ...<Widget>[
                Icon(widget.icon, color: AppColors.white, size: 28),
                const SizedBox(width: AppSpacing.sm),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: AppTypography.button,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
