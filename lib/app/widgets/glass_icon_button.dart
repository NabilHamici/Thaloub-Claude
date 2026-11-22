import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Round translucent glass control. Min touch 56.
class GlassIconButton extends StatefulWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  State<GlassIconButton> createState() => _GlassIconButtonState();
}

class _GlassIconButtonState extends State<GlassIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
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
      child: AnimatedContainer(
        duration: AppMotion.press,
        width: AppSpacing.touchSecondary,
        height: AppSpacing.touchSecondary,
        transform: Matrix4.translationValues(0, _pressed ? 3 : 0, 0),
        decoration: BoxDecoration(
          color: AppColors.glass,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.glassBorder, width: 1.5),
          boxShadow: AppShadows.glass,
        ),
        child: Transform.scale(
          scale: _pressed ? 0.96 : 1,
          child: Icon(widget.icon, color: AppColors.ink, size: 26),
        ),
      ),
    );

    if (widget.tooltip == null) {
      return button;
    }
    return Tooltip(message: widget.tooltip!, child: button);
  }
}
