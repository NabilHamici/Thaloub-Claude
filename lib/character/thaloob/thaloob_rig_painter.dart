import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'thaloob_assets.dart';
import 'thaloob_rig.dart';

/// Shared canvas paint for Claude's hierarchical SVG puppet (Home + Flame).
void paintThaloobRig(
  Canvas canvas, {
  required String view,
  required Map<String, Matrix4> parts,
  Size? viewBox,
}) {
  final Size vb = viewBox ??
      (view == 'side' ? ThaloobAssets.sideViewBox : ThaloobAssets.frontViewBox);
  for (final String name in kPaintOrder) {
    final Matrix4? matrix = parts[name];
    final PictureInfo? info = ThaloobAssets.pictureFor(view, name);
    if (matrix == null || info == null) {
      continue;
    }
    canvas.save();
    canvas.transform(matrix.storage);
    final double sx = vb.width / info.size.width;
    final double sy = vb.height / info.size.height;
    if (sx != 1 || sy != 1) {
      canvas.scale(sx, sy);
    }
    canvas.drawPicture(info.picture);
    canvas.restore();
  }
}

/// Widget [CustomPainter] wrapper used by [ThaloobView].
class ThaloobRigPainter extends CustomPainter {
  ThaloobRigPainter({
    required this.view,
    required this.viewBox,
    required this.parts,
  });

  final String view;
  final Size viewBox;
  final Map<String, Matrix4> parts;

  @override
  void paint(Canvas canvas, Size size) {
    paintThaloobRig(canvas, view: view, parts: parts, viewBox: viewBox);
  }

  @override
  bool shouldRepaint(covariant ThaloobRigPainter oldDelegate) => true;
}
