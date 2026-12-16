import 'dart:ui';

import 'package:flame/components.dart';

/// A pack skin's placeholder colour laid over an engine's scene background
/// (PDF p9: the skin comes from data; p26: a fixture may use placeholder
/// colours). Only the background is tinted, never the letters or the HUD.
/// A skin without a tint (every FTH-01 skin) draws nothing.
abstract final class SkinTint {
  static void paint(Canvas canvas, Rect area, int? tint) {
    if (tint == null) {
      return;
    }
    canvas.drawRect(
      area,
      Paint()
        ..color = Color(tint).withValues(alpha: .55)
        ..blendMode = BlendMode.color,
    );
  }
}

/// The tint as a world component, placed just above a game's background.
class SkinTintLayer extends Component {
  SkinTintLayer(this.tint, this.size);

  final int? tint;
  final Size Function() size;

  @override
  void render(Canvas canvas) {
    final Size s = size();
    SkinTint.paint(canvas, Rect.fromLTWH(-s.width, -s.height, s.width * 3, s.height * 3), tint);
  }
}
