import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_manager.dart';
import '../../design_system/tokens/nabil_colors.dart';
import '../../design_system/tokens/nabil_motion.dart';
import '../../design_system/tokens/nabil_typography.dart';

/// Colours of one launch sheet: [light] / [deep] body, [edge] for depth.
@immutable
class LaunchPalette {
  const LaunchPalette({
    required this.light,
    required this.deep,
    required this.edge,
  });

  final Color light;
  final Color deep;
  final Color edge;

  /// Home (Fatha adventure) — the brand violet.
  static const LaunchPalette brand = LaunchPalette(
    light: Color(0xFFB38AFF),
    deep: Color(0xFF6B2FD6),
    edge: Color(0xFF3A1C99),
  );
}

/// What the launch shows: the card's art travelling to the centre of a
/// coloured sheet, with an optional title under it.
@immutable
class LaunchSpec {
  const LaunchSpec({
    required this.sourceRect,
    required this.palette,
    required this.tile,
    this.tileAspect = 1.85,
    this.title,
    this.watermark,
  });

  /// The tapped card, in global (screen) coordinates.
  final Rect sourceRect;
  final LaunchPalette palette;

  /// The tile's content (usually the card illustration). Built once and
  /// fitted with [BoxFit.cover] into a rect that morphs from [sourceRect] to
  /// the centred landing rect, so the cropped card art "opens up".
  final Widget tile;

  /// Width / height of the landed tile (the art's own aspect).
  final double tileAspect;

  /// Child-facing step title (never the Home adventure word: VOCAB-01).
  final String? title;

  /// Big faint letter behind the tile (Thaloub identity; optional).
  final String? watermark;
}

/// Global rect of the widget behind [key] (DesignStage scale included).
Rect? globalRectOf(GlobalKey key) {
  final BuildContext? ctx = key.currentContext;
  final RenderObject? ro = ctx?.findRenderObject();
  if (ro is! RenderBox || !ro.hasSize || !ro.attached) {
    return null;
  }
  return MatrixUtils.transformRect(
    ro.getTransformTo(null),
    Offset.zero & ro.size,
  );
}

/// Coordinates launches — one at a time (double taps never push twice).
class AdventureLaunchController {
  bool _busy = false;
  bool get busy => _busy;

  Future<T?> push<T extends Object?>(
    BuildContext context, {
    required WidgetBuilder builder,
    required LaunchSpec spec,
    bool reduceMotion = false,
  }) async {
    if (_busy) {
      return null;
    }
    _busy = true;
    unawaited(AudioManager.instance.play(UiSfx.uiGo));
    unawaited(AudioManager.instance.play(UiSfx.uiPop));
    final AdventureLaunchRoute<T> route = AdventureLaunchRoute<T>(
      builder: builder,
      spec: spec,
      reduceMotion: reduceMotion,
    );
    final Future<T?> result = Navigator.of(context).push<T>(route);
    // Unlocks when the entry finishes (no timer left behind).
    void onStatus(AnimationStatus s) {
      if (s == AnimationStatus.completed || s == AnimationStatus.dismissed) {
        _busy = false;
        route.animation?.removeStatusListener(onStatus);
      }
    }

    route.animation?.addStatusListener(onStatus);
    return result.whenComplete(() => _busy = false);
  }
}

/// Lingokids-style adventure entry, in Thaloub's colours.
///
/// Forward (1.6 s), measured against the reference recording:
///  * 0–8 %    the card lifts off where it sits (pop 1 → 1.05);
///  * 4–34 %   a full-screen sheet in the step's colours slides up from the
///             bottom; the tile rides up with it and springs (overshoot) to
///             the upper centre, morphing from the card's portrait shape to
///             the full landscape illustration;
///  * 22–44 %  the title rises in under the tile;
///  * 44–72 %  hold — the tile breathes and tilts, sparkles drift;
///  * 72–100 % the sheet and tile dissolve into the live activity.
/// Reverse (returning): the activity dissolves into the sheet, then the tile
/// flies back to its card while the sheet drops away.
class AdventureLaunchRoute<T> extends PageRoute<T> {
  AdventureLaunchRoute({
    required this.builder,
    required this.spec,
    this.reduceMotion = false,
  });

  static const Duration forward = Duration(milliseconds: 1600);
  static const Duration reverse = Duration(milliseconds: 900);

  /// Key of the sheet + tile overlay (tests, QA captures).
  static const ValueKey<String> overlayKey = ValueKey<String>('adventure_launch_overlay');

  final WidgetBuilder builder;
  final LaunchSpec spec;
  final bool reduceMotion;

  /// Opaque once the entry has finished: Flutter keeps the screen below
  /// visible while the route animates (the sheet rises over it, and the
  /// return reveals it), then takes it offstage so Home's animated world
  /// never paints behind a running game.
  @override
  bool get opaque => true;

  @override
  bool get barrierDismissible => false;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration =>
      reduceMotion ? NabilMotion.reducedCrossFade : forward;

  @override
  Duration get reverseTransitionDuration =>
      reduceMotion ? NabilMotion.reducedCrossFade : reverse;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (reduceMotion) {
      return FadeTransition(opacity: animation, child: child);
    }
    return _LaunchTransition(
      animation: animation,
      spec: spec,
      child: child,
    );
  }
}

class _LaunchTransition extends StatelessWidget {
  const _LaunchTransition({
    required this.animation,
    required this.spec,
    required this.child,
  });

  final Animation<double> animation;
  final LaunchSpec spec;
  final Widget child;

  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    // The tile content is built once and reused every frame.
    final Widget tileArt = RepaintBoundary(child: spec.tile);
    return AnimatedBuilder(
      animation: animation,
      builder: (BuildContext context, Widget? page) {
        final double t = animation.value;
        final bool back = animation.status == AnimationStatus.reverse;
        final _Frame f = back ? _reverseFrame(t) : _forwardFrame(t);
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints c) {
            final Size size = Size(c.maxWidth, c.maxHeight);
            final RenderBox? box = context.findRenderObject() as RenderBox?;
            Rect src = spec.sourceRect;
            if (box != null && box.hasSize && box.attached) {
              final Offset o = box.localToGlobal(Offset.zero);
              src = src.shift(-o);
            }
            final Rect land = _landingRect(size);
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                // The activity is built (and laid out) from the first frame,
                // but only painted once the sheet hides the page beneath,
                // and only touchable once the entry has fully dissolved
                // (a second tap during the entry never reaches the game).
                IgnorePointer(
                  ignoring: f.pageOpacity < 1 || f.overlayOpacity > 0,
                  child: Opacity(opacity: f.pageOpacity, child: page),
                ),
                if (f.overlayOpacity > 0)
                  IgnorePointer(
                    child: Opacity(
                      opacity: f.overlayOpacity,
                      // Transparent Material: proper text styling outside
                      // any Scaffold (no debug underline on the title).
                      child: Material(
                        key: AdventureLaunchRoute.overlayKey,
                        type: MaterialType.transparency,
                        child: _overlay(size, src, land, f, tileArt),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
      child: child,
    );
  }

  Rect _landingRect(Size size) {
    final double aspect = spec.tileAspect;
    double w = math.min(size.width * 0.44, size.height * 0.50 * aspect);
    w = math.max(w, 120);
    final double h = w / aspect;
    final double titleSpace = spec.title == null ? 0 : size.height * 0.13;
    final double cy = size.height * 0.46 - titleSpace * 0.35;
    return Rect.fromCenter(center: Offset(size.width / 2, cy), width: w, height: h);
  }

  _Frame _forwardFrame(double t) {
    // Sheet rises 0.04 → 0.30 (ease-out), like the reference's bottom sweep.
    final double sheet = Curves.easeOutCubic.transform(_seg(t, 0.04, 0.30));
    // Tile flight 0.06 → 0.40 with a spring overshoot (lands above, settles).
    final double fly = const Cubic(0.25, 1.35, 0.45, 1).transform(_seg(t, 0.06, 0.40));
    final double lift = _seg(t, 0, 0.08);
    final double title = Curves.easeOutBack.transform(_seg(t, 0.22, 0.44));
    final double hold = _seg(t, 0.40, 0.74);
    final double out = Curves.easeIn.transform(_seg(t, 0.72, 1.0));
    return _Frame(
      sheet: sheet,
      fly: fly,
      lift: math.sin(lift * math.pi) * 0.05,
      title: title,
      breath: hold,
      dissolve: out,
      overlayOpacity: 1 - out,
      // Page appears beneath once the sheet fully covers the screen.
      pageOpacity: t >= 0.30 ? 1 : 0,
      t: t,
    );
  }

  _Frame _reverseFrame(double t) {
    // t runs 1 → 0. 1.0–0.75: activity dissolves into the sheet + tile.
    final double inT = Curves.easeOut.transform(_seg(1 - t, 0, 0.25));
    // 0.75–0: tile flies home, sheet drops.
    final double home = Curves.easeInOutCubic.transform(_seg(t, 0.0, 0.72));
    return _Frame(
      sheet: Curves.easeInCubic.transform(_seg(t, 0.0, 0.55)),
      fly: home,
      lift: 0,
      title: _seg(t, 0.45, 0.72),
      breath: 0,
      dissolve: 0,
      overlayOpacity: inT,
      pageOpacity: t > 0.75 ? 1 : 0,
      // Card fades back in only at the very end (it is the real card).
      tileOpacity: _seg(t, 0.0, 0.08),
      t: t,
    );
  }

  Widget _overlay(Size size, Rect src, Rect land, _Frame f, Widget tileArt) {
    final LaunchPalette p = spec.palette;
    final double sheetTop = size.height * (1 - f.sheet);

    // Tile rect: card rect → landing rect (overshoot allowed by fly > 1).
    Rect tile = Rect.lerp(src, land, f.fly)!;
    final double breathe = math.sin(f.breath * math.pi * 2);
    final double scale = 1 + f.lift + 0.02 * breathe + 0.10 * f.dissolve;
    final double tilt = (-2.2 * math.sin(f.breath * math.pi * 1.5)) * math.pi / 180;
    tile = Rect.fromCenter(
      center: tile.center + Offset(0, -6 * breathe),
      width: tile.width * scale,
      height: tile.height * scale,
    );
    final double radius = 22 + 8 * f.fly.clamp(0.0, 1.0);
    final double border = 5 + 3 * f.fly.clamp(0.0, 1.0);

    return Stack(
      clipBehavior: Clip.hardEdge,
      children: <Widget>[
        // Sheet (rises from the bottom edge, rounded leading edge).
        Positioned(
          left: 0,
          right: 0,
          top: sheetTop,
          height: size.height + 40,
          child: CustomPaint(
            painter: _SheetPainter(
              palette: p,
              t: f.t,
              leadRadius: 40 * (1 - f.sheet),
              screenH: size.height,
            ),
          ),
        ),
        if (spec.watermark != null && f.sheet > 0.6)
          Positioned.fill(
            child: Align(
              alignment: const Alignment(0.72, 0.2),
              child: Opacity(
                opacity: 0.10 * ((f.sheet - 0.6) / 0.4),
                child: Text(
                  spec.watermark!,
                  style: NabilTypography.ghostLetter.copyWith(
                    fontSize: size.height * 0.62,
                    color: NabilColors.white,
                    height: 1.2,
                  ),
                ),
              ),
            ),
          ),
        // Title under the landed tile.
        if (spec.title != null && f.title > 0)
          Positioned(
            left: 24,
            right: 24,
            top: land.bottom + size.height * 0.035 + 24 * (1 - f.title),
            child: Opacity(
              opacity: f.title.clamp(0.0, 1.0),
              child: Text(
                spec.title!,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: NabilTypography.sectionTitle.copyWith(
                  fontSize: (size.height * 0.085).clamp(24.0, 60.0),
                  height: 1.5,
                  shadows: <Shadow>[
                    Shadow(color: p.edge.withValues(alpha: 0.85), offset: const Offset(0, 2), blurRadius: 8),
                    const Shadow(color: Color(0x80080420), offset: Offset(0, 8), blurRadius: 22),
                  ],
                ),
              ),
            ),
          ),
        // Loading dots (hold only).
        if (f.breath > 0 && f.dissolve == 0)
          Positioned(
            left: 0,
            right: 0,
            top: land.bottom + size.height * (spec.title == null ? 0.06 : 0.16),
            child: _Dots(t: f.breath, color: NabilColors.white),
          ),
        // The tile.
        Positioned.fromRect(
          rect: tile,
          child: Opacity(
            opacity: f.tileOpacity,
            child: Transform.rotate(
              angle: tilt,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(radius),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: p.edge.withValues(alpha: 0.55),
                      offset: Offset(0, 8 + 6 * f.fly.clamp(0.0, 1.0)),
                    ),
                    const BoxShadow(
                      color: Color(0x66080420),
                      blurRadius: 30,
                      offset: Offset(0, 18),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      ColoredBox(color: p.light),
                      FittedBox(
                        fit: BoxFit.cover,
                        clipBehavior: Clip.hardEdge,
                        child: SizedBox(
                          width: 330,
                          height: 330 / spec.tileAspect,
                          child: tileArt,
                        ),
                      ),
                      // Glossy top light.
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.center,
                            colors: <Color>[Color(0x40FFFFFF), Color(0x00FFFFFF)],
                          ),
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(radius),
                          border: Border.all(color: NabilColors.white, width: border),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

@immutable
class _Frame {
  const _Frame({
    required this.sheet,
    required this.fly,
    required this.lift,
    required this.title,
    required this.breath,
    required this.dissolve,
    required this.overlayOpacity,
    required this.pageOpacity,
    required this.t,
    this.tileOpacity = 1,
  });

  final double sheet;
  final double fly;
  final double lift;
  final double title;
  final double breath;
  final double dissolve;
  final double overlayOpacity;
  final double pageOpacity;
  final double tileOpacity;
  final double t;
}

/// Sheet: deep step colour, dark vignette at the top (as in the reference),
/// a soft glow behind the tile and drifting sparkles.
class _SheetPainter extends CustomPainter {
  _SheetPainter({
    required this.palette,
    required this.t,
    required this.leadRadius,
    required this.screenH,
  });

  final LaunchPalette palette;
  final double t;
  final double leadRadius;
  final double screenH;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect r = Offset.zero & size;
    final RRect body = RRect.fromRectAndCorners(
      r,
      topLeft: Radius.circular(leadRadius),
      topRight: Radius.circular(leadRadius),
    );
    canvas.save();
    canvas.clipRRect(body);
    final Rect screen = Rect.fromLTWH(0, 0, size.width, screenH);
    canvas.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color.lerp(palette.edge, const Color(0xFF0A0520), 0.35)!,
            palette.deep,
            Color.lerp(palette.deep, palette.light, 0.35)!,
          ],
          stops: const <double>[0, 0.42, 1],
        ).createShader(screen),
    );
    // Glow behind the tile.
    canvas.drawCircle(
      Offset(size.width / 2, screenH * 0.42),
      screenH * 0.55,
      Paint()
        ..shader = RadialGradient(
          colors: <Color>[
            palette.light.withValues(alpha: 0.45),
            palette.light.withValues(alpha: 0),
          ],
        ).createShader(
          Rect.fromCircle(center: Offset(size.width / 2, screenH * 0.42), radius: screenH * 0.55),
        ),
    );
    // Sparkles drift upward and twinkle.
    final math.Random rng = math.Random(11);
    for (int i = 0; i < 34; i++) {
      final double x = rng.nextDouble() * size.width;
      final double y0 = rng.nextDouble() * screenH;
      final double speed = 40 + rng.nextDouble() * 70;
      final double y = (y0 - t * speed) % screenH;
      final double tw = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 9 + i));
      final double rad = 1.4 + rng.nextDouble() * 2.8;
      final Paint p = Paint()
        ..color = (i % 5 == 0 ? NabilColors.gold : NabilColors.white)
            .withValues(alpha: 0.55 * tw);
      if (i % 7 == 0) {
        _star(canvas, Offset(x, y), rad * 2.4, p);
      } else {
        canvas.drawCircle(Offset(x, y), rad, p);
      }
    }
    canvas.restore();
  }

  void _star(Canvas c, Offset o, double r, Paint p) {
    final Path s = Path()
      ..moveTo(o.dx, o.dy - r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx + r, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + r)
      ..quadraticBezierTo(o.dx, o.dy, o.dx - r, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - r)
      ..close();
    c.drawPath(s, p);
  }

  @override
  bool shouldRepaint(covariant _SheetPainter old) =>
      old.t != t || old.leadRadius != leadRadius || old.palette != palette;
}

class _Dots extends StatelessWidget {
  const _Dots({required this.t, required this.color});

  final double t;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        for (int i = 0; i < 3; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Transform.translate(
              offset: Offset(0, -8 * math.max(0, math.sin((t * 2.6 - i * 0.18) * math.pi))),
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.9),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
