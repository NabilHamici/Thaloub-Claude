import 'dart:math' as math;
import 'dart:ui';

/// What the guiding hand shows.
enum GuideKind {
  /// Touch the start, slide along the path, lift (Step 9: read a word
  /// right to left; Step 8: drag ink from one stone to the next).
  slide,

  /// Tap each point in turn (e.g. "touch a stone to hear it").
  taps,
}

/// A friendly animated hand that demonstrates a gesture (index finger
/// extended, the other fingers folded), shared by the step 8 and step 9
/// games. Each game gives it its own gesture paths and timing.
///
/// It is purely visual: it never touches the game's input, never counts as
/// an answer, and stops the moment the child acts (the game calls [stop]).
///
/// One loop: fade in above the start → press (squash, glowing fingertip,
/// ripple) → move along the path with an eased speed, leaving a dotted
/// trail with an arrowhead showing the direction → lift → short pause →
/// fade out; then repeat [repeats] times.
class HandGuide {
  GuideKind kind = GuideKind.slide;
  List<Offset> path = const <Offset>[];
  double moveSecs = 1.4;
  int repeats = 1;

  /// Called as the fingertip passes along a slide (0 → 1, once per loop),
  /// and at each tap (index / count). Lets a game light letters as the
  /// demonstration passes — display only, never an answer.
  void Function(double u)? onProgress;

  double _t = -1, _delay = 0;
  int _loop = 0;
  String tag = '';

  /// A demonstration is playing (or about to).
  bool get active => _t >= 0;

  /// Times a demonstration has been started (tests).
  int shown = 0;

  static const double _in = .35, _press = .22, _lift = .22, _hold = .25, _out = .3, _gap = .55;

  double get _loopSecs => kind == GuideKind.slide ? _in + _press + moveSecs + _lift + _hold + _out + _gap : _in + path.length * (_press + .45) + _out + _gap;

  /// Starts a demonstration (replacing any other).
  void show(List<Offset> points, {GuideKind kind = GuideKind.slide, double moveSecs = 1.4, int repeats = 1, double delay = 0, String tag = '', void Function(double u)? onProgress}) {
    if (points.isEmpty) {
      return;
    }
    path = List<Offset>.of(points);
    this.kind = kind;
    this.moveSecs = moveSecs;
    this.repeats = math.max(1, repeats);
    this.onProgress = onProgress;
    this.tag = tag;
    _t = 0;
    _delay = delay;
    _loop = 0;
    _lastU = -1;
    shown++;
  }

  /// Stops at once (the child has started, the round changed, the app
  /// paused, the player left).
  void stop() {
    _t = -1;
    onProgress = null;
  }

  double _lastU = -1;

  void update(double dt) {
    if (_t < 0) {
      return;
    }
    if (_delay > 0) {
      _delay -= dt;
      return;
    }
    _t += dt;
    if (_t >= _loopSecs) {
      _loop++;
      _lastU = -1;
      if (_loop >= repeats) {
        stop();
        return;
      }
      _t = 0;
    }
    final double u = _progress;
    if (onProgress != null && u >= 0 && u != _lastU) {
      onProgress!(u);
      _lastU = u;
    }
  }

  /// Fingertip progress this loop (−1 while waiting or before touching).
  double get progress => _t < 0 || _delay > 0 ? -1 : _progress;

  /// Fingertip progress along the path this loop (−1 before touching).
  double get _progress {
    if (kind == GuideKind.slide) {
      final double m = _t - _in - _press;
      if (m < 0) {
        return _t >= _in ? 0 : -1;
      }
      return _ease((m / moveSecs).clamp(0.0, 1.0));
    }
    final double m = _t - _in;
    if (m < 0) {
      return -1;
    }
    final int i = (m / (_press + .45)).floor();
    return i >= path.length ? 1 : i / math.max(1, path.length);
  }

  static double _ease(double u) => u < .5 ? 2 * u * u : 1 - math.pow(-2 * u + 2, 2) / 2;

  Offset _along(double u) {
    if (path.length == 1) {
      return path.first;
    }
    // Arc-length along the polyline.
    double total = 0;
    final List<double> seg = <double>[];
    for (int i = 1; i < path.length; i++) {
      final double d = (path[i] - path[i - 1]).distance;
      seg.add(d);
      total += d;
    }
    double want = total * u.clamp(0.0, 1.0);
    for (int i = 0; i < seg.length; i++) {
      if (want <= seg[i] || i == seg.length - 1) {
        return Offset.lerp(path[i], path[i + 1], seg[i] == 0 ? 0 : (want / seg[i]).clamp(0.0, 1.0))!;
      }
      want -= seg[i];
    }
    return path.last;
  }

  void render(Canvas c, {double scale = 1}) {
    if (_t < 0 || _delay > 0) {
      return;
    }
    if (kind == GuideKind.slide) {
      _renderSlide(c, scale);
    } else {
      _renderTaps(c, scale);
    }
  }

  void _renderSlide(Canvas c, double s) {
    final double t = _t;
    final double fadeIn = (t / _in).clamp(0.0, 1.0);
    final double end = _in + _press + moveSecs + _lift + _hold;
    final double fadeOut = 1 - ((t - end) / _out).clamp(0.0, 1.0);
    final double a = math.min(fadeIn, fadeOut);
    if (a <= 0) {
      return;
    }
    final double u = _progress;
    final bool touching = t >= _in && t < _in + _press + moveSecs + _lift * .3;
    final double pressK = t < _in ? 0 : (t < _in + _press ? (t - _in) / _press : (t < _in + _press + moveSecs ? 1 : 1 - ((t - _in - _press - moveSecs) / _lift).clamp(0.0, 1.0)));
    // The whole intended path, faint and dotted, with the direction.
    _dotted(c, path, Color.fromRGBO(255, 255, 255, .45 * a), 3 * s, 10 * s);
    _arrowHead(c, path, Color.fromRGBO(255, 255, 255, .55 * a), 14 * s);
    // The part already travelled: brighter.
    if (u > 0) {
      final List<Offset> done = <Offset>[path.first];
      const int n = 24;
      for (int i = 1; i <= n; i++) {
        done.add(_along(u * i / n));
      }
      _dotted(c, done, Color.fromRGBO(255, 236, 150, .95 * a), 5 * s, 9 * s);
    }
    final Offset tip = u < 0 ? path.first + Offset(0, -26 * s * (1 - fadeIn)) : _along(u);
    if (touching) {
      // Glowing fingertip and a ripple on contact.
      c.drawCircle(tip, 26 * s, Paint()..shader = Gradient.radial(tip, 26 * s, <Color>[Color.fromRGBO(255, 244, 190, .75 * a * pressK), const Color(0x00FFF4BE)]));
      final double r = ((t - _in) / .5).clamp(0.0, 1.0);
      if (r < 1) {
        c.drawCircle(path.first, (14 + 34 * r) * s, Paint()
          ..color = Color.fromRGBO(255, 255, 255, .7 * (1 - r) * a)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * s);
      }
    }
    drawHand(c, tip, s, alpha: a, press: pressK);
  }

  void _renderTaps(Canvas c, double s) {
    final double t = _t;
    final double fadeIn = (t / _in).clamp(0.0, 1.0);
    const double per = _press + .45;
    final double end = _in + path.length * per;
    final double a = math.min(fadeIn, 1 - ((t - end) / _out).clamp(0.0, 1.0));
    if (a <= 0) {
      return;
    }
    final double m = math.max(0, t - _in);
    final int i = math.min(path.length - 1, (m / per).floor());
    final double k = (m - i * per) / per;
    // Hop between points: press on each, a small arc in between.
    final Offset from = i == 0 ? path.first + Offset(0, -30 * s) : path[i - 1];
    final double mv = (k / .4).clamp(0.0, 1.0);
    final Offset tip = Offset.lerp(from, path[i], _ease(mv))! + Offset(0, -math.sin(mv * math.pi) * 34 * s);
    final double press = k > .4 && k < .4 + _press / per ? 1 : 0;
    if (press > 0 || (k > .4 && k < .9)) {
      final double r = ((k - .4) / .5).clamp(0.0, 1.0);
      c.drawCircle(path[i], (12 + 32 * r) * s, Paint()
        ..color = Color.fromRGBO(255, 255, 255, .7 * (1 - r) * a)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * s);
      c.drawCircle(path[i], 24 * s, Paint()..shader = Gradient.radial(path[i], 24 * s, <Color>[Color.fromRGBO(255, 244, 190, .6 * a * (1 - r)), const Color(0x00FFF4BE)]));
    }
    drawHand(c, tip, s, alpha: a, press: press);
  }

  static void _dotted(Canvas c, List<Offset> pts, Color col, double r, double step) {
    if (pts.length < 2) {
      return;
    }
    final Paint p = Paint()..color = col;
    double carry = 0;
    for (int i = 1; i < pts.length; i++) {
      final Offset a = pts[i - 1], b = pts[i];
      final double d = (b - a).distance;
      double x = carry;
      while (x <= d) {
        c.drawCircle(Offset.lerp(a, b, d == 0 ? 0 : x / d)!, r, p);
        x += step;
      }
      carry = x - d;
    }
  }

  static void _arrowHead(Canvas c, List<Offset> pts, Color col, double size) {
    if (pts.length < 2) {
      return;
    }
    final Offset b = pts.last, a = pts[pts.length - 2];
    final double ang = math.atan2(b.dy - a.dy, b.dx - a.dx);
    c.save();
    c.translate(b.dx, b.dy);
    c.rotate(ang);
    c.drawPath(
        Path()
          ..moveTo(size * .6, 0)
          ..lineTo(-size * .6, -size * .6)
          ..lineTo(-size * .3, 0)
          ..lineTo(-size * .6, size * .6)
          ..close(),
        Paint()..color = col);
    c.restore();
  }

  /// The hand itself, its index fingertip at [tip]: a warm, rounded cartoon
  /// hand seen from the back, pointing up-left, the other fingers curled,
  /// the thumb tucked; outlined like the game's other characters. [press]
  /// 0 → 1 squashes it as it touches.
  static void drawHand(Canvas c, Offset tip, double s, {double alpha = 1, double press = 0}) {
    if (alpha <= 0) {
      return;
    }
    c.save();
    c.translate(tip.dx, tip.dy);
    c.scale(s);
    // Pointing slightly up-left; pressing tips it forward a little.
    c.rotate(-.32 + .06 * press);
    c.scale(1 - .06 * press, 1 + .04 * press);
    if (alpha < 1) {
      c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    }
    const Color skin = Color(0xFFFFD9BE), skinDeep = Color(0xFFF2AE86), line = Color(0xFF7A4A3A), nail = Color(0xFFFFF1E8);
    final Paint fill = Paint()..shader = Gradient.linear(const Offset(-20, 0), const Offset(34, 80), const <Color>[Color(0xFFFFE6D4), skin, skinDeep], const <double>[0, .55, 1]);
    final Paint stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeJoin = StrokeJoin.round;
    // Soft shadow on the ground.
    c.drawOval(const Rect.fromLTWH(-6, 76, 66, 16), Paint()..color = const Color(0x22000000));
    // Index finger (pointing up), its tip at the origin.
    final RRect finger = RRect.fromRectAndRadius(const Rect.fromLTWH(-9, -2, 19, 54), const Radius.circular(10));
    // Palm with curled fingers.
    final Path palm = Path()
      ..moveTo(-10, 38)
      ..cubicTo(-14, 52, -12, 72, 2, 84)
      ..cubicTo(14, 94, 40, 94, 50, 82)
      ..cubicTo(58, 72, 58, 54, 52, 42)
      ..cubicTo(46, 34, 30, 32, 10, 36)
      ..close();
    c.drawPath(palm, fill);
    c.drawPath(palm, stroke);
    // Curled middle, ring and little fingers (knuckles).
    for (int i = 0; i < 3; i++) {
      final Rect k = Rect.fromLTWH(10 + i * 13.5, 36 + i * 2.5, 15, 22);
      c.drawRRect(RRect.fromRectAndRadius(k, const Radius.circular(8)), fill);
      c.drawRRect(RRect.fromRectAndRadius(k, const Radius.circular(8)), stroke);
    }
    // The thumb, tucked across the front.
    final Path thumb = Path()
      ..moveTo(-8, 62)
      ..cubicTo(-22, 56, -24, 44, -14, 40)
      ..cubicTo(-6, 38, 2, 48, 6, 58)
      ..close();
    c.drawPath(thumb, fill);
    c.drawPath(thumb, stroke);
    c.drawRRect(finger, fill);
    c.drawRRect(finger, stroke);
    // Nail and knuckle creases.
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-5, 2, 11, 10), const Radius.circular(5)), Paint()..color = nail);
    final Paint crease = Paint()
      ..color = line.withValues(alpha: .55)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(-4, 24), const Offset(5, 24), crease);
    c.drawLine(const Offset(-3, 31), const Offset(4, 31), crease);
    // Sleeve cuff.
    final RRect cuff = RRect.fromRectAndRadius(const Rect.fromLTWH(4, 80, 48, 18), const Radius.circular(8));
    c.drawRRect(cuff, Paint()..color = const Color(0xFF9A6BFF));
    c.drawRRect(cuff, stroke);
    if (alpha < 1) {
      c.restore();
    }
    c.restore();
  }
}
