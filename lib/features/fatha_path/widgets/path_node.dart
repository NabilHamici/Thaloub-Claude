import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../design_system/tokens/nabil_colors.dart';
import '../../../design_system/tokens/nabil_motion.dart';
import '../../../design_system/tokens/nabil_typography.dart';
import '../path_step_data.dart';

enum PathNodeVisualState { done, current, locked }

/// Single trail node — clip (round + letter + play) or game (rounded square + icon).
class PathNode extends StatefulWidget {
  const PathNode({
    super.key,
    required this.step,
    required this.state,
    required this.onTap,
    this.reduceMotion = false,
    this.wobbleToken = 0,
    this.popToken = 0,
    this.introDelay = Duration.zero,
    this.intro = false,
  });

  final PathStepData step;
  final PathNodeVisualState state;
  final VoidCallback onTap;
  final bool reduceMotion;
  final int wobbleToken;
  final int popToken;
  final Duration introDelay;
  final bool intro;

  @override
  State<PathNode> createState() => _PathNodeState();
}

class _PathNodeState extends State<PathNode> with TickerProviderStateMixin {
  late final AnimationController _bob;
  late final AnimationController _ring;
  late final AnimationController _wobble;
  late final AnimationController _pop;
  late final AnimationController _intro;
  Timer? _introTimer;
  bool _pressed = false;

  bool get _isClip => widget.step.kind == PathStepKind.clip;
  double get _body => _isClip ? 76.0 : 88.0;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _ring = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    _wobble = AnimationController(
      vsync: this,
      duration: NabilMotion.wobble,
    );
    _pop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _syncLoops();
    if (widget.intro && !widget.reduceMotion) {
      _introTimer = Timer(widget.introDelay, () {
        if (mounted) {
          _intro.forward();
        }
      });
    } else {
      _intro.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant PathNode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state ||
        oldWidget.reduceMotion != widget.reduceMotion) {
      _syncLoops();
    }
    if (oldWidget.wobbleToken != widget.wobbleToken && widget.wobbleToken > 0) {
      _wobble
        ..value = 0
        ..forward();
    }
    if (oldWidget.popToken != widget.popToken && widget.popToken > 0) {
      _pop
        ..value = 0
        ..forward();
    }
  }

  void _syncLoops() {
    final bool cur =
        widget.state == PathNodeVisualState.current && !widget.reduceMotion;
    if (cur) {
      if (!_bob.isAnimating) {
        _bob.repeat(reverse: true);
      }
      if (!_ring.isAnimating) {
        _ring.repeat();
      }
    } else {
      _bob
        ..stop()
        ..value = 0;
      _ring
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _introTimer?.cancel();
    _bob.dispose();
    _ring.dispose();
    _wobble.dispose();
    _pop.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PathNodePalette pal = widget.step.palette;
    final bool locked = widget.state == PathNodeVisualState.locked;
    final bool done = widget.state == PathNodeVisualState.done;
    final bool current = widget.state == PathNodeVisualState.current;

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _bob,
        _ring,
        _wobble,
        _pop,
        _intro,
      ]),
      builder: (BuildContext context, Widget? child) {
        double scale = 1;
        if (_pop.value > 0 && _pop.value < 1) {
          // 0→.7, .6→1.25, 1→1
          final double t = _pop.value;
          if (t < 0.6) {
            scale = 0.7 + (1.25 - 0.7) * (t / 0.6);
          } else {
            scale = 1.25 + (1 - 1.25) * ((t - 0.6) / 0.4);
          }
        } else if (current && !widget.reduceMotion) {
          scale = 1.1 + _bob.value * 0.04;
        } else if (_pressed && !locked) {
          scale = 0.94;
        }

        double dy = 0;
        if (current && !widget.reduceMotion) {
          dy = -5 * _bob.value;
        }

        double dx = 0;
        if (_wobble.isAnimating || (_wobble.value > 0 && _wobble.value < 1)) {
          final double t = _wobble.value;
          if (t < 0.25) {
            dx = -7 * (t / 0.25);
          } else if (t < 0.6) {
            dx = -7 + 14 * ((t - 0.25) / 0.35);
          } else {
            dx = 7 * (1 - (t - 0.6) / 0.4);
          }
        }

        final double introT = CurvedAnimation(
          parent: _intro,
          curve: const Cubic(0.2, 1.6, 0.4, 1),
        ).value;
        final double introScale = 0.2 + 0.8 * introT;

        return Opacity(
          opacity: introT.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(dx, dy),
            child: Transform.scale(
              scale: scale * introScale,
              child: SizedBox(
                width: 124,
                height: 124,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    if (current)
                      CustomPaint(
                        size: const Size(124, 124),
                        painter: _RingPainter(
                          progress: _ring.value,
                          reduceMotion: widget.reduceMotion,
                        ),
                      ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (_) => setState(() => _pressed = true),
                      onTapCancel: () => setState(() => _pressed = false),
                      onTapUp: (_) => setState(() => _pressed = false),
                      onTap: widget.onTap,
                      child: Opacity(
                        opacity: locked ? 0.62 : 1,
                        child: locked
                            ? ColorFiltered(
                                colorFilter: const ColorFilter.matrix(<double>[
                                  0.35, 0.35, 0.35, 0, 0,
                                  0.35, 0.35, 0.35, 0, 0,
                                  0.35, 0.35, 0.35, 0, 0,
                                  0, 0, 0, 1, 0,
                                ]),
                                child: _bodyWidget(pal),
                              )
                            : _bodyWidget(pal),
                      ),
                    ),
                    if (done)
                      Positioned(
                        left: (_isClip ? 12.0 : 8.0),
                        top: (_isClip ? 12.0 : 8.0),
                        child: _badge(
                          color: NabilColors.white,
                          child: CustomPaint(
                            size: const Size(18, 18),
                            painter: _CheckPainter(),
                          ),
                        ),
                      ),
                    if (locked)
                      Positioned(
                        left: (_isClip ? 14.0 : 10.0),
                        top: (_isClip ? 14.0 : 10.0),
                        child: _badge(
                          color: NabilColors.lockBadge,
                          border: true,
                          size: 30,
                          child: const Icon(
                            Icons.lock_rounded,
                            size: 16,
                            color: NabilColors.gold,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _bodyWidget(PathNodePalette pal) {
    return Container(
      width: _body,
      height: _body,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_isClip ? 999 : 30),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[pal.c1, pal.c2],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(color: pal.edge, offset: const Offset(0, 7)),
          const BoxShadow(
            color: Color(0x73080420),
            blurRadius: 18,
            offset: Offset(0, 14),
          ),
          const BoxShadow(
            color: Color(0x66FFFFFF),
            offset: Offset(0, 3),
            blurRadius: 0,
            spreadRadius: 0,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          if (_isClip)
            Text(
              widget.step.letter ?? '',
              style: NabilTypography.letterBubble.copyWith(
                fontSize: 40,
                height: 1.3,
                shadows: const <Shadow>[
                  Shadow(offset: Offset(0, 3), color: Color(0x47000000)),
                ],
              ),
            )
          else
            _GameIcon(icon: widget.step.icon!),
          if (_isClip && widget.state != PathNodeVisualState.done)
            Positioned(
              left: (_body - 76) / 2 + 16,
              top: (_body - 76) / 2 + 16,
              child: Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: NabilColors.white,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Color(0x4D28145A),
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.play_arrow_rounded,
                  size: 16,
                  color: NabilColors.violet,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _badge({
    required Color color,
    required Widget child,
    bool border = false,
    double size = 32,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: border
            ? Border.all(color: NabilColors.white.withValues(alpha: 0.5), width: 2)
            : null,
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x4D28145A), offset: Offset(0, 3)),
        ],
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.reduceMotion});

  final double progress;
  final bool reduceMotion;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double t = reduceMotion ? 0.35 : progress;
    final double scale = 0.8 + 0.45 * t;
    final double opacity = 1 - t;
    canvas.drawCircle(
      c,
      62 * scale,
      Paint()
        ..color = NabilColors.gold.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(
      c,
      62 * scale,
      Paint()
        ..color = NabilColors.gold.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _CheckPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint p = Paint()
      ..color = NabilColors.sa
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Path path = Path()
      ..moveTo(4, 10.5)
      ..lineTo(8, 14.5)
      ..lineTo(16, 5.5);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GameIcon extends StatelessWidget {
  const _GameIcon({required this.icon});

  final PathGameIcon icon;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(46, 46),
      painter: _GameIconPainter(icon),
    );
  }
}

class _GameIconPainter extends CustomPainter {
  _GameIconPainter(this.icon);

  final PathGameIcon icon;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..color = NabilColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final Paint fill = Paint()..color = NabilColors.white;
    final double s = size.width / 40;
    canvas.save();
    canvas.scale(s, s);

    switch (icon) {
      case PathGameIcon.run:
        canvas.drawLine(const Offset(5, 34), const Offset(35, 34), stroke);
        canvas.drawPath(
          Path()
            ..moveTo(8, 28)
            ..cubicTo(14, 6, 28, 6, 33, 26),
          stroke,
        );
        canvas.drawCircle(const Offset(20, 9), 4, fill);
        canvas.drawPath(
          Path()
            ..moveTo(28, 22)
            ..lineTo(33, 27)
            ..lineTo(37, 20),
          stroke,
        );
      case PathGameIcon.balloon:
        canvas.drawOval(const Rect.fromLTWH(10, 3, 20, 24), fill);
        canvas.drawPath(
          Path()
            ..moveTo(20, 27)
            ..cubicTo(15, 31, 24, 33, 19, 37),
          stroke..strokeWidth = 3.5,
        );
      case PathGameIcon.basket:
        canvas.drawPath(
          Path()
            ..moveTo(6, 20)
            ..lineTo(34, 20)
            ..lineTo(30, 35)
            ..lineTo(10, 35)
            ..close(),
          fill,
        );
        canvas.drawPath(
          Path()
            ..moveTo(12, 20)
            ..cubicTo(14, 11, 26, 11, 28, 20),
          stroke..strokeWidth = 3.5,
        );
        canvas.drawCircle(const Offset(14, 8), 3, fill);
        canvas.drawCircle(const Offset(27, 6), 3, fill);
      case PathGameIcon.three:
        canvas.drawCircle(
          const Offset(11, 26),
          8,
          Paint()
            ..color = const Color(0xFFB38AFF)
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          const Offset(29, 26),
          8,
          Paint()..color = const Color(0xFF58E6B2),
        );
        canvas.drawCircle(
          const Offset(20, 12),
          8,
          Paint()..color = const Color(0xFFFFC27A),
        );
        for (final Offset c in <Offset>[
          const Offset(11, 26),
          const Offset(29, 26),
          const Offset(20, 12),
        ]) {
          canvas.drawCircle(
            c,
            8,
            Paint()
              ..color = NabilColors.white
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
        }
      case PathGameIcon.join:
        canvas.drawCircle(const Offset(10, 20), 6, fill);
        canvas.drawCircle(const Offset(30, 20), 6, fill);
        canvas.drawLine(const Offset(14, 20), const Offset(26, 20), stroke);
      case PathGameIcon.trail:
        final Paint dash = Paint()
          ..color = NabilColors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(
          Path()
            ..moveTo(35, 28)
            ..cubicTo(28, 6, 20, 34, 12, 14),
          dash,
        );
        canvas.drawCircle(const Offset(8, 12), 5, fill);
        canvas.drawPath(
          Path()
            ..moveTo(33, 31)
            ..lineTo(36, 25)
            ..lineTo(29, 26),
          stroke,
        );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GameIconPainter oldDelegate) {
    return oldDelegate.icon != icon;
  }
}
