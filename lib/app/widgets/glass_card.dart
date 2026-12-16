import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Frosted glass panel (HTML `.glass` / `.card`).
///
/// Blur is optional and expensive — [useBlur] falls back to a translucent fill.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding = const EdgeInsets.all(26),
    this.borderRadius,
    this.useBlur = true,
  });

  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry padding;
  final BorderRadius? borderRadius;
  final bool useBlur;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius =
        borderRadius ?? BorderRadius.circular(AppRadii.card);
    final Widget body = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: AppColors.glassFill,
        border: Border.all(color: AppColors.glassBorder, width: 1.5),
        boxShadow: AppShadows.glassDeep,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: <Widget>[
            // Top highlight
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 80,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(-0.6, -1),
                      radius: 1.2,
                      colors: <Color>[
                        AppColors.glassHighlight,
                        Color(0x00000000),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );

    Widget panel = body;
    if (useBlur) {
      panel = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: body,
        ),
      );
    }

    return SizedBox(width: width, height: height, child: panel);
  }
}
