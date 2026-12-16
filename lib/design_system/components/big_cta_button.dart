import 'package:material_ui/material_ui.dart';

import '../tokens/nabil_colors.dart';
import '../tokens/nabil_motion.dart';
import '../tokens/nabil_radii.dart';
import '../tokens/nabil_shadows.dart';
import '../tokens/nabil_spacing.dart';
import '../tokens/nabil_typography.dart';

/// Big orange CTA (`#cta`) — pulse, sheen, press-down.
class BigCtaButton extends StatefulWidget {
  const BigCtaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.reduceMotion = false,
    this.minWidth = NabilSpacing.ctaMinW,
    this.height = NabilSpacing.ctaH,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool reduceMotion;
  final double minWidth;
  final double height;

  @override
  State<BigCtaButton> createState() => _BigCtaButtonState();
}

class _BigCtaButtonState extends State<BigCtaButton>
    with TickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _pulse;
  late final AnimationController _sheen;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: NabilMotion.ctaPulse);
    _sheen = AnimationController(vsync: this, duration: NabilMotion.ctaSheen);
    _sync();
  }

  @override
  void didUpdateWidget(covariant BigCtaButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final bool run =
        !widget.reduceMotion && widget.onPressed != null && !_pressed;
    if (run) {
      if (!_pulse.isAnimating) {
        _pulse.repeat(reverse: true);
      }
      if (!_sheen.isAnimating) {
        _sheen.repeat();
      }
    } else {
      _pulse
        ..stop()
        ..value = 0;
      _sheen
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    _sheen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_pulse, _sheen]),
      builder: (BuildContext context, Widget? child) {
        final double scale = (!_pressed &&
                !widget.reduceMotion &&
                widget.onPressed != null)
            ? 1 + (_pulse.value * 0.035)
            : (_pressed ? 0.98 : 1);
        return Transform.translate(
          offset: Offset(0, _pressed ? 6 : 0),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onPressed == null
            ? null
            : (_) {
                setState(() => _pressed = true);
                _sync();
              },
        onTapCancel: () {
          setState(() => _pressed = false);
          _sync();
        },
        onTapUp: (TapUpDetails d) {
          setState(() => _pressed = false);
          _sync();
          widget.onPressed?.call();
        },
        child: SizedBox(
          width: widget.minWidth,
          height: widget.height,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: NabilRadii.ctaRadius,
              gradient: NabilColors.ctaGradient,
              boxShadow:
                  _pressed ? NabilShadows.ctaPressed : NabilShadows.ctaRest,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: NabilRadii.ctaRadius,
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
                    animation: _sheen,
                    builder: (BuildContext context, Widget? child) {
                      // 0–55% hold at -140; 55–100% sweep to 110%
                      final double t = _sheen.value;
                      final double prog =
                          t < 0.55 ? 0 : (t - 0.55) / 0.45;
                      final double x =
                          -140 + prog * (widget.minWidth + 280);
                      return Positioned(
                        left: x,
                        top: 0,
                        bottom: 0,
                        width: 90,
                        child: Transform(
                          transform: Matrix4.skewX(-0.314), // ~-18deg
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
                  padding: const EdgeInsets.symmetric(horizontal: 54),
                  child: Center(
                    child: Text(
                      widget.label,
                      textAlign: TextAlign.center,
                      style: NabilTypography.cta.copyWith(
                        shadows: NabilShadows.ctaText,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
