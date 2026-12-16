import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/audio/audio_manager.dart';
import '../../design_system/tokens/nabil_colors.dart';
import '../../design_system/tokens/nabil_motion.dart';
import '../../design_system/tokens/nabil_typography.dart';

/// Same-screen iris (expand → hold → shrink) used when a path step "plays".
///
/// Matches Home [IrisPageRoute] timing/curve; does not push a route.
class IrisOverlayController {
  IrisOverlayController();

  _IrisOverlayState? _state;
  bool _busy = false;
  bool get busy => _busy;

  void _attach(_IrisOverlayState s) => _state = s;
  void _detach(_IrisOverlayState s) {
    if (_state == s) {
      _state = null;
    }
  }

  /// Plays iris from [originGlobal]. Calls [onHold] around 40% (900 ms).
  Future<void> play({
    required Offset originGlobal,
    String? label,
    VoidCallback? onHold,
    bool reduceMotion = false,
  }) async {
    if (_busy || _state == null) {
      return;
    }
    _busy = true;
    AudioManager.instance.play(UiSfx.uiGo);
    AudioManager.instance.play(UiSfx.uiPop);
    await _state!._run(
      originGlobal: originGlobal,
      label: label,
      onHold: onHold,
      reduceMotion: reduceMotion,
    );
    _busy = false;
  }
}

class IrisOverlay extends StatefulWidget {
  const IrisOverlay({super.key, required this.controller});

  final IrisOverlayController controller;

  @override
  State<IrisOverlay> createState() => _IrisOverlayState();
}

class _IrisOverlayState extends State<IrisOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  Offset _origin = Offset.zero;
  String? _label;
  bool _reduce = false;
  VoidCallback? _onHold;
  bool _holdFired = false;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: NabilMotion.iris);
    _ctrl.addListener(_tick);
    widget.controller._attach(this);
  }

  @override
  void dispose() {
    widget.controller._detach(this);
    _ctrl
      ..removeListener(_tick)
      ..dispose();
    super.dispose();
  }

  void _tick() {
    if (!_holdFired && _ctrl.value >= 0.4) {
      _holdFired = true;
      _onHold?.call();
    }
    setState(() {});
  }

  Future<void> _run({
    required Offset originGlobal,
    String? label,
    VoidCallback? onHold,
    bool reduceMotion = false,
  }) async {
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    Offset local = originGlobal;
    if (box != null && box.hasSize) {
      local = box.globalToLocal(originGlobal);
    }
    _origin = local;
    _label = label;
    _reduce = reduceMotion;
    _onHold = onHold;
    _holdFired = false;
    _visible = true;
    _ctrl.duration =
        reduceMotion ? NabilMotion.reducedCrossFade : NabilMotion.iris;
    _ctrl.value = 0;
    setState(() {});
    await _ctrl.forward();
    _visible = false;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) {
      return const SizedBox.shrink();
    }

    if (_reduce) {
      return Positioned.fill(
        child: IgnorePointer(
          child: Opacity(
            opacity: (1 - (_ctrl.value - 0.5).abs() * 2).clamp(0.0, 1.0),
            child: ColoredBox(
              color: NabilColors.iris,
              child: Center(
                child: _label == null
                    ? const SizedBox.shrink()
                    : Text(_label!, style: NabilTypography.irisLabel),
              ),
            ),
          ),
        ),
      );
    }

    final double t = CurvedAnimation(
      parent: _ctrl,
      curve: NabilMotion.irisCurve,
    ).value;
    final Size size = MediaQuery.sizeOf(context);
    // Prefer local stage size from parent
    final RenderBox? box = context.findRenderObject() as RenderBox?;
    final Size stage = box?.hasSize == true ? box!.size : size;

    double radius;
    Offset centre = _origin;
    if (t <= 0.4) {
      radius = (t / 0.4) * _cover(stage, _origin);
    } else if (t <= 0.7) {
      radius = _cover(stage, _origin);
    } else {
      final double u = (t - 0.7) / 0.3;
      final Offset mid = Offset(stage.width / 2, stage.height / 2);
      centre = Offset.lerp(_origin, mid, u)!;
      radius = (1 - u) * _cover(stage, centre);
    }

    double labelOpacity = 0;
    if (t >= 0.45 && t <= 0.65) {
      labelOpacity = 1;
    } else if (t > 0.35 && t < 0.45) {
      labelOpacity = (t - 0.35) / 0.1;
    } else if (t > 0.65 && t < 0.75) {
      labelOpacity = 1 - (t - 0.65) / 0.1;
    }

    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _IrisFillPainter(centre: centre, radius: radius),
          child: Center(
            child: Opacity(
              opacity: labelOpacity.clamp(0.0, 1.0),
              child: _label == null
                  ? const SizedBox.shrink()
                  : Text(
                      _label!,
                      textAlign: TextAlign.center,
                      style: NabilTypography.irisLabel.copyWith(fontSize: 72),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  static double _cover(Size size, Offset origin) {
    final double dx = math.max(origin.dx, size.width - origin.dx);
    final double dy = math.max(origin.dy, size.height - origin.dy);
    return math.sqrt(dx * dx + dy * dy) * 1.05;
  }
}

class _IrisFillPainter extends CustomPainter {
  _IrisFillPainter({required this.centre, required this.radius});

  final Offset centre;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      centre,
      math.max(0, radius),
      Paint()..color = NabilColors.iris,
    );
  }

  @override
  bool shouldRepaint(covariant _IrisFillPainter oldDelegate) {
    return oldDelegate.centre != centre || oldDelegate.radius != radius;
  }
}
