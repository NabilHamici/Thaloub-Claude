import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../tokens/nabil_colors.dart';
import '../tokens/nabil_radii.dart';
import '../tokens/nabil_shadows.dart';

/// Bottom dock glass pill (`#dockpill`).
class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    required this.children,
    this.useBlur = true,
    this.gap = 26,
  });

  final List<Widget> children;
  final bool useBlur;
  final double gap;

  @override
  Widget build(BuildContext context) {
    Widget body = Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: NabilRadii.dockPillRadius,
        gradient: NabilColors.dockGradient,
        border: Border.all(
          color: NabilColors.white.withValues(alpha: 0.18),
          width: 2,
        ),
        boxShadow: NabilShadows.dock,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0) SizedBox(width: gap),
            children[i],
          ],
        ],
      ),
    );

    if (useBlur) {
      body = ClipRRect(
        borderRadius: NabilRadii.dockPillRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: body,
        ),
      );
    }
    return body;
  }
}
