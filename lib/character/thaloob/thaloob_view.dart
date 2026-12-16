import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/debug/debug_layout.dart';
import 'code_thaloob_controller.dart';
import 'thaloob_assets.dart';
import 'thaloob_controller.dart';
import 'thaloob_rig_painter.dart';

/// Renders Claude's hierarchical SVG rig via [CodeThaloobController].
class ThaloobView extends StatefulWidget {
  const ThaloobView({
    super.key,
    required this.controller,
    this.width = 230,
    this.height = 300,
    this.onTap,
    this.enableReach = true,
    this.playGiggleOnTap = true,
  });

  final CodeThaloobController controller;
  final double width;
  final double height;
  final VoidCallback? onTap;

  /// When false, taps do not trigger [CodeThaloobController.reactToTarget].
  final bool enableReach;

  /// When false, parent [onTap] owns giggle (e.g. Home speech + SFX).
  final bool playGiggleOnTap;

  @override
  State<ThaloobView> createState() => _ThaloobViewState();
}

class _ThaloobViewState extends State<ThaloobView> {
  bool _ready = false;
  final GlobalKey _paintKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    widget.controller.setStageFit(Size(widget.width, widget.height));
    _preload();
  }

  @override
  void didUpdateWidget(covariant ThaloobView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.width != widget.width || oldWidget.height != widget.height) {
      widget.controller.setStageFit(Size(widget.width, widget.height));
    }
  }

  Future<void> _preload() async {
    await ThaloobAssets.preloadAll();
    if (mounted) {
      setState(() => _ready = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          widget.onTap?.call();
          if (widget.playGiggleOnTap) {
            widget.controller.play(ThaloobState.giggle);
          }
        },
        onTapDown: (TapDownDetails d) {
          final Size box = Size(widget.width, widget.height);
          final Offset local = d.localPosition;
          final Offset norm = Offset(
            ((local.dx / box.width) - 0.5) * 2,
            ((local.dy / box.height) - 0.45) * 2,
          );
          widget.controller.lookAt(norm);
          if (widget.enableReach) {
            widget.controller.reactToTarget(local, radius: 28);
          }
        },
        child: AnimatedBuilder(
          animation: widget.controller,
          builder: (BuildContext context, Widget? child) {
            if (!_ready) {
              return const SizedBox.expand();
            }
            final CodeThaloobController c = widget.controller;
            final Map<String, Matrix4> parts = c.parts;
            if (parts.isEmpty) {
              return const SizedBox.expand();
            }
            final String view = c.scene.view;
            final Size vb = view == 'side'
                ? ThaloobAssets.sideViewBox
                : ThaloobAssets.frontViewBox;

            return Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: <Widget>[
                RepaintBoundary(
                  key: _paintKey,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Positioned(
                        left: widget.width * 0.22,
                        right: widget.width * 0.22,
                        bottom: 2,
                        height: 14,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.all(Radius.circular(99)),
                            gradient: RadialGradient(
                              colors: <Color>[
                                Color(0x99000000),
                                Color(0x00000000),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Opacity(
                        opacity: c.viewFade.clamp(0.0, 1.0),
                        child: _PuppetLayer(
                          view: view,
                          viewBox: vb,
                          parts: parts,
                          width: widget.width,
                          height: widget.height,
                        ),
                      ),
                    ],
                  ),
                ),
                if (DebugLayout.enabled)
                  _PaintedBoundsOutline(boundaryKey: _paintKey),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PuppetLayer extends StatelessWidget {
  const _PuppetLayer({
    required this.view,
    required this.viewBox,
    required this.parts,
    required this.width,
    required this.height,
  });

  final String view;
  final Size viewBox;
  final Map<String, Matrix4> parts;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    // Draw with canvas.transform, not Transform widgets. On Impeller a
    // RenderTransform under DesignStage's FittedBox shifts the puppet by
    // about the feet translation (~223 design px) even though the matrix
    // itself is correct (widget tests rasterize it in the right place).
    return CustomPaint(
      size: Size(width, height),
      painter: ThaloobRigPainter(
        view: view,
        viewBox: viewBox,
        parts: parts,
      ),
    );
  }
}

/// DEBUG_LAYOUT: one-shot alpha scan of the puppet, drawn as a white outline.
class _PaintedBoundsOutline extends StatefulWidget {
  const _PaintedBoundsOutline({required this.boundaryKey});

  final GlobalKey boundaryKey;

  @override
  State<_PaintedBoundsOutline> createState() => _PaintedBoundsOutlineState();
}

class _PaintedBoundsOutlineState extends State<_PaintedBoundsOutline> {
  Rect? _bounds;
  int _tries = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _scan());
  }

  Future<void> _scan() async {
    if (!mounted || _bounds != null) return;
    final RenderObject? object =
        widget.boundaryKey.currentContext?.findRenderObject();
    if (object is! RenderRepaintBoundary || !object.hasSize) {
      _retry();
      return;
    }
    final ui.Image image = await object.toImage(pixelRatio: 1);
    final ByteData? data = await image.toByteData(
      format: ui.ImageByteFormat.rawRgba,
    );
    if (data == null || !mounted) return;
    final Uint8List raw = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    final int w = image.width;
    final int h = image.height;
    int minX = w, minY = h, maxX = 0, maxY = 0, n = 0;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final int i = (y * w + x) * 4;
        if (raw[i + 3] < 24) continue;
        if (raw[i] < 40 && raw[i + 1] < 40 && raw[i + 2] < 40) continue;
        n++;
        if (x < minX) minX = x;
        if (y < minY) minY = y;
        if (x > maxX) maxX = x;
        if (y > maxY) maxY = y;
      }
    }
    if (n < 20) {
      _retry();
      return;
    }
    if (!mounted) return;
    setState(() {
      _bounds = Rect.fromLTRB(
        minX.toDouble(),
        minY.toDouble(),
        maxX.toDouble(),
        maxY.toDouble(),
      );
    });
  }

  void _retry() {
    if (_tries++ > 8 || !mounted) return;
    Future<void>.delayed(const Duration(milliseconds: 200), _scan);
  }

  @override
  Widget build(BuildContext context) {
    final Rect? b = _bounds;
    if (b == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(
        painter: _PaintedBoundsPainter(b),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _PaintedBoundsPainter extends CustomPainter {
  _PaintedBoundsPainter(this.bounds);

  final Rect bounds;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xFFFFFFFF);
    canvas.drawRect(bounds, stroke);
  }

  @override
  bool shouldRepaint(covariant _PaintedBoundsPainter oldDelegate) {
    return oldDelegate.bounds != bounds;
  }
}

