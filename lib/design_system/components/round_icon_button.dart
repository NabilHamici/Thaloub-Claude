import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../tokens/nabil_colors.dart';
import '../tokens/nabil_motion.dart';
import '../tokens/nabil_shadows.dart';
import '../tokens/nabil_spacing.dart';

/// Glass round control (`.round`) — sound / parents / restart.
class RoundIconButton extends StatefulWidget {
  const RoundIconButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.semanticLabel,
    this.dimmed = false,
    this.useBlur = true,
    this.size = NabilSpacing.round,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final String? semanticLabel;
  final bool dimmed;
  final bool useBlur;
  final double size;

  @override
  State<RoundIconButton> createState() => _RoundIconButtonState();
}

class _RoundIconButtonState extends State<RoundIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final double side = widget.size < NabilSpacing.touchMin
        ? NabilSpacing.touchMin
        : widget.size;

    Widget body = AnimatedContainer(
      duration: NabilMotion.roundPress,
      width: side,
      height: side,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: NabilColors.glassFill,
        border: Border.all(color: NabilColors.glassBorder, width: 2),
        boxShadow: NabilShadows.round,
      ),
      alignment: Alignment.center,
      child: Opacity(
        opacity: widget.dimmed ? 0.4 : 1,
        child: IconTheme(
          data: const IconThemeData(color: NabilColors.white, size: 30),
          child: widget.child,
        ),
      ),
    );

    if (widget.useBlur) {
      body = ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: body,
        ),
      );
    }

    return Semantics(
      button: true,
      label: widget.semanticLabel,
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
        child: AnimatedScale(
          scale: _pressed ? 0.9 : 1,
          duration: NabilMotion.roundPress,
          child: body,
        ),
      ),
    );
  }
}
