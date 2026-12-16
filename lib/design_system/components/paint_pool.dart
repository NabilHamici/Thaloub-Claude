import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../tokens/nabil_spacing.dart';

/// Glowing paint pool under Thaloob (`#pool`).
class PaintPool extends StatelessWidget {
  const PaintPool({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? NabilSpacing.poolW,
      height: height ?? NabilSpacing.poolH,
      child: SvgPicture.asset(
        'assets/ui/paint_pool.svg',
        fit: BoxFit.fill,
        excludeFromSemantics: true,
      ),
    );
  }
}
