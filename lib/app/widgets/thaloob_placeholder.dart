import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Static Thaloob from preview PNG (front crop). Idle bob + blink transforms only.
///
/// `FTH-01-THALOOB-BODY-FRONT.svg` is a layered *part sheet*, not an assembled
/// character, so we use the preview PNG front pose. No `flutter_svg`.
class ThaloobPlaceholder extends StatefulWidget {
  const ThaloobPlaceholder({
    super.key,
    this.reduceMotion = false,
    this.height = 280,
  });

  final bool reduceMotion;
  final double height;

  static const String assetPath =
      'assets/packs/fatha_1_0_0/art/thaloob/FTH-01-THALOOB-PREVIEW.png';

  @override
  State<ThaloobPlaceholder> createState() => _ThaloobPlaceholderState();
}

class _ThaloobPlaceholderState extends State<ThaloobPlaceholder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: AppMotion.breath);
    if (!widget.reduceMotion) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant ThaloobPlaceholder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _ctrl
        ..stop()
        ..value = 0.5;
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (BuildContext context, Widget? child) {
        final double bob = widget.reduceMotion ? 0 : (_ctrl.value - 0.5) * 10;
        // Soft "blink": brief scaleY dip near the end of the cycle.
        final double blink =
            (!widget.reduceMotion && _ctrl.value > 0.92 && _ctrl.value < 0.97)
                ? 0.92
                : 1.0;
        return Transform.translate(
          offset: Offset(0, bob),
          child: Transform.scale(
            scaleY: blink,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        );
      },
      child: SizedBox(
        height: widget.height,
        // Front character is roughly the left third of the 3-pose sheet.
        child: AspectRatio(
          aspectRatio: 0.55,
          child: ClipRect(
            child: Align(
              alignment: const Alignment(-0.92, 0),
              widthFactor: 0.34,
              heightFactor: 0.92,
              child: Image.asset(
                ThaloobPlaceholder.assetPath,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                errorBuilder: (BuildContext context, Object error, StackTrace? st) {
                  return Container(
                    color: AppColors.paper.withValues(alpha: 0.7),
                    alignment: Alignment.center,
                    child: const Text(
                      'Thaloob\nplaceholder',
                      textAlign: TextAlign.center,
                      style: AppTypography.label,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
