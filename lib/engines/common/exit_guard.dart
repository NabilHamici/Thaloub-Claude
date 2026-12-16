import 'dart:math' as math;
import 'dart:ui';

/// The in-game home button needs two taps within [window] (PDF p5: a simple
/// exit the child does not press by accident). The first tap only arms it
/// (a pulsing ring shows); a second tap inside the window leaves. A single
/// stray tap does nothing.
class ExitGuard {
  ExitGuard({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  static const Duration window = Duration(seconds: 2);

  final DateTime Function() _clock;
  DateTime? _armedAt;

  /// Call on a tap of the home button. True when this tap confirms the exit.
  bool tap() {
    final DateTime now = _clock();
    final DateTime? a = _armedAt;
    if (a != null && now.difference(a) <= window) {
      _armedAt = null;
      return true;
    }
    _armedAt = now;
    return false;
  }

  /// 1 just after the first tap, fading to 0 when the window ends.
  double get armed {
    final DateTime? a = _armedAt;
    if (a == null) {
      return 0;
    }
    final double u = _clock().difference(a).inMilliseconds / window.inMilliseconds;
    return u >= 1 ? 0 : 1 - u;
  }

  /// The armed ring around the home button at [c] with radius [r].
  void paint(Canvas canvas, Offset c, double r) {
    final double k = armed;
    if (k <= 0) {
      return;
    }
    final double pulse = .5 + .5 * math.sin(DateTime.now().millisecondsSinceEpoch / 90);
    canvas.drawCircle(
      c,
      r + 7 + 3 * pulse,
      Paint()
        ..color = Color.fromRGBO(255, 214, 74, .95 * k)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
  }
}
