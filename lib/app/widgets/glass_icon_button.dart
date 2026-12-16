import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Round glass HUD control (HTML `.gbtn`).
class GlassIconButton extends StatefulWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.off = false,
    this.useBlur = true,
    this.size,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool off;
  final bool useBlur;
  final double? size;

  @override
  State<GlassIconButton> createState() => _GlassIconButtonState();
}

class _GlassIconButtonState extends State<GlassIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final double size = widget.size ?? 68;
    Widget face = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.glassFill,
        border: Border.all(color: AppColors.glassBorder, width: 1.5),
        boxShadow: AppShadows.glassDeep,
      ),
      child: Icon(
        widget.icon,
        color: widget.off
            ? AppColors.white.withValues(alpha: 0.45)
            : AppColors.white,
        size: size * 0.44,
      ),
    );

    if (widget.useBlur) {
      face = ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: face,
        ),
      );
    }

    final Widget button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onPressed == null
          ? null
          : (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onPressed?.call();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1,
        duration: AppMotion.press,
        child: SizedBox(width: size, height: size, child: face),
      ),
    );

    if (widget.tooltip == null) {
      return button;
    }
    return Tooltip(message: widget.tooltip!, child: button);
  }
}
