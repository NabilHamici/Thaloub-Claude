import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// Throwaway M0.x spike — **not** product UI.
///
/// Proves: (1) FRONT SVG assembly via `flutter_svg` 2.2.3 vs preview PNG,
/// (2) code-driven puppet transforms on extracted Inkscape layers.
class ThaloobSpikeScreen extends StatefulWidget {
  const ThaloobSpikeScreen({super.key});

  static const String frontFull =
      'assets/dev/thaloob_spike/front_full.svg';
  static const String previewPng =
      'assets/packs/fatha_1_0_0/art/thaloob/FTH-01-THALOOB-PREVIEW.png';
  static const String bodyFrontPack =
      'assets/packs/fatha_1_0_0/art/thaloob/FTH-01-THALOOB-BODY-FRONT.svg';
  static const String bodyQ3 =
      'assets/packs/fatha_1_0_0/art/thaloob/FTH-01-THALOOB-BODY-Q3-SIDE.svg';
  static const String bodySide =
      'assets/packs/fatha_1_0_0/art/thaloob/FTH-01-THALOOB-BODY-SIDE.svg';

  @override
  State<ThaloobSpikeScreen> createState() => _ThaloobSpikeScreenState();
}

class _ThaloobSpikeScreenState extends State<ThaloobSpikeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _idle;
  late final AnimationController _blink;
  late final AnimationController _talk;
  late final AnimationController _reach;

  /// 0 = front puppet, 1 = q3 sheet, 2 = side sheet, 3 = side mirrored
  int _view = 0;
  Offset? _tapLocal;
  double _reachAngle = 0;

  @override
  void initState() {
    super.initState();
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);
    _blink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();
    _talk = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _reach = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _idle.dispose();
    _blink.dispose();
    _talk.dispose();
    _reach.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails d, Size box) {
    setState(() {
      _tapLocal = d.localPosition;
      // Shoulder approx in layout space (right arm = left of character art).
      final Offset shoulder = Offset(box.width * 0.38, box.height * 0.42);
      _reachAngle = math.atan2(
        d.localPosition.dy - shoulder.dy,
        d.localPosition.dx - shoulder.dx,
      );
    });
    _reach
      ..value = 0
      ..forward();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1238),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Text(
                'ThaloobSpike (temporary QA — not product)',
                style: TextStyle(
                  color: Color(0xFFEEE8FF),
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'flutter_svg 2.2.3 — render client SVG layers without redrawing',
                style: TextStyle(color: Color(0xFFB7A8E0), fontSize: 11),
              ),
              const SizedBox(height: 8),
              Expanded(
                flex: 5,
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: _Panel(
                          title: 'A · Full FRONT SVG (pack)',
                          child: SvgPicture.asset(
                            ThaloobSpikeScreen.bodyFrontPack,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _Panel(
                          title: 'B · Preview PNG (reference sheet)',
                          child: Image.asset(
                            ThaloobSpikeScreen.previewPng,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: <Widget>[
                    _chip('Front puppet', 0),
                    const SizedBox(width: 6),
                    _chip('¾ side sheet', 1),
                    const SizedBox(width: 6),
                    _chip('Side sheet', 2),
                    const SizedBox(width: 6),
                    _chip('Side mirrored', 3),
                    const SizedBox(width: 6),
                    ActionChip(
                      label: const Text('Talk pulse'),
                      onPressed: () {
                        _talk
                          ..value = 0
                          ..repeat(reverse: true);
                        Future<void>.delayed(
                          const Duration(milliseconds: 1200),
                          () {
                            if (mounted) {
                              _talk
                                ..stop()
                                ..value = 0;
                            }
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 6,
                child: _Panel(
                  title: 'C · Code puppet — tap to reach',
                  child: LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints c) {
                      final Size box = Size(c.maxWidth, c.maxHeight);
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (TapDownDetails d) => _onTapDown(d, box),
                        child: AnimatedBuilder(
                          animation: Listenable.merge(<Listenable>[
                            _idle,
                            _blink,
                            _talk,
                            _reach,
                          ]),
                          builder: (BuildContext context, Widget? child) {
                            return Stack(
                              fit: StackFit.expand,
                              children: <Widget>[
                                if (_view == 0)
                                  _FrontPuppet(
                                    idle: _idle.value,
                                    blink: _blink.value,
                                    talk: _talk.value,
                                    reachT: _reach.value,
                                    reachAngle: _reachAngle,
                                  )
                                else
                                  Transform(
                                    alignment: Alignment.center,
                                    transform: Matrix4.identity()
                                      ..scaleByDouble(
                                        _view == 3 ? -1.0 : 1.0,
                                        1.0,
                                        1.0,
                                        1.0,
                                      ),
                                    child: SvgPicture.asset(
                                      _view == 1
                                          ? ThaloobSpikeScreen.bodyQ3
                                          : ThaloobSpikeScreen.bodySide,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                if (_tapLocal != null)
                                  Positioned(
                                    left: _tapLocal!.dx - 6,
                                    top: _tapLocal!.dy - 6,
                                    child: Container(
                                      width: 12,
                                      height: 12,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: const Color(0xFFFFD36B),
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, int view) {
    return ChoiceChip(
      label: Text(label),
      selected: _view == view,
      onSelected: (_) => setState(() => _view = view),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF2A1B54),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x55FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
            child: Text(
              title,
              style: const TextStyle(
                color: Color(0xFFEEE8FF),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: ColoredBox(
                  color: const Color(0xFF120A3E),
                  child: child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Layer pivots in SVG viewBox space (0‥143.76 × 0‥150.10).
abstract final class _Pivots {
  static const Size vb = Size(143.76499735514324, 150.0950050354004);
  static const Offset tail = Offset(72, 92);
  static const Offset head = Offset(94.5, 28.5);
  static const Offset earL = Offset(104, 15);
  static const Offset earR = Offset(79, 20);
  static const Offset eye = Offset(94.8, 21.3);
  static const Offset mouth = Offset(97.7, 37.6);
  static const Offset shoulderR = Offset(70, 52);
}

class _FrontPuppet extends StatelessWidget {
  const _FrontPuppet({
    required this.idle,
    required this.blink,
    required this.talk,
    required this.reachT,
    required this.reachAngle,
  });

  final double idle;
  final double blink;
  final double talk;
  final double reachT;
  final double reachAngle;

  static const String _dir = 'assets/dev/thaloob_spike/front';

  @override
  Widget build(BuildContext context) {
    final double breath = 1 + (idle - 0.5) * 0.03;
    final double bob = (idle - 0.5) * 4;
    final double blinkY =
        (blink > 0.92 && blink < 0.97) ? 0.12 : 1.0;
    final double tailRot = math.sin(idle * math.pi * 2) * 0.18;
    final double earL = math.sin(idle * math.pi * 2 + 1.2) * 0.12;
    final double earR = math.sin(idle * math.pi * 2 + 2.4) * -0.1;
    final double mouthScale = 1 + talk * 0.12;
    final double armRot = reachAngle * reachT;

    return Transform.translate(
      offset: Offset(0, bob),
      child: Transform.scale(
        scale: breath,
        alignment: Alignment.bottomCenter,
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: _Pivots.vb.width,
            height: _Pivots.vb.height,
            child: Builder(
              builder: (BuildContext context) {
                Widget part(
                  String name, {
                  Offset? pivot,
                  double rot = 0,
                  double scaleY = 1,
                  double opacity = 1,
                }) {
                  final Widget svg = SvgPicture.asset(
                    '$_dir/$name.svg',
                    fit: BoxFit.fill,
                    width: _Pivots.vb.width,
                    height: _Pivots.vb.height,
                  );
                  Widget w = svg;
                  if (pivot != null) {
                    w = Transform.translate(
                      offset: pivot,
                      child: Transform.rotate(
                        angle: rot,
                        child: Transform.scale(
                          scaleY: scaleY,
                          alignment: Alignment.center,
                          child: Transform.translate(
                            offset: -pivot,
                            child: svg,
                          ),
                        ),
                      ),
                    );
                  } else if (scaleY != 1) {
                    w = Transform.scale(scaleY: scaleY, child: svg);
                  }
                  if (opacity < 1) {
                    w = Opacity(opacity: opacity, child: w);
                  }
                  return w;
                }

                return Stack(
                  children: <Widget>[
                    part('Tail', pivot: _Pivots.tail, rot: tailRot),
                    part(
                      'Arm_Left_Upper',
                      pivot: const Offset(115, 52),
                      rot: math.sin(idle * math.pi * 2) * 0.04,
                    ),
                    part('Arm_Left_Lower'),
                    part('Arm_Left_Hand'),
                    part('Body'),
                    part('Leg_Right_Upper'),
                    part('Leg_Right_Lower'),
                    part('Leg_Right_Foot'),
                    part('Leg_Left_Upper'),
                    part('Leg_Left_Lower'),
                    part('Leg_Left_Foot'),
                    part('Ear_Right', pivot: _Pivots.earR, rot: earR),
                    part('Ear_Left', pivot: _Pivots.earL, rot: earL),
                    part(
                      'Head',
                      pivot: _Pivots.head,
                      rot: math.sin(idle * math.pi) * 0.03,
                    ),
                    part('Eyes', pivot: _Pivots.eye, scaleY: blinkY),
                    part(
                      'Mouth',
                      pivot: _Pivots.mouth,
                      scaleY: mouthScale,
                      opacity: 0.85 + talk * 0.15,
                    ),
                    part(
                      'Arm_Right_Upper',
                      pivot: _Pivots.shoulderR,
                      rot: armRot,
                    ),
                    part(
                      'Arm_Right_Lower',
                      pivot: _Pivots.shoulderR,
                      rot: armRot,
                    ),
                    part(
                      'Arm_Right_Hand',
                      pivot: _Pivots.shoulderR,
                      rot: armRot,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
