import 'package:material_ui/material_ui.dart';

import '../tokens/nabil_colors.dart';
import '../tokens/nabil_motion.dart';
import '../tokens/nabil_radii.dart';
import '../tokens/nabil_shadows.dart';
import '../tokens/nabil_typography.dart';

/// Speech bubble `#say` with pop-in on text change.
class SpeechBubble extends StatefulWidget {
  const SpeechBubble({
    super.key,
    required this.text,
    this.reduceMotion = false,
    this.maxWidth = 230,
  });

  final String text;
  final bool reduceMotion;
  final double maxWidth;

  @override
  State<SpeechBubble> createState() => _SpeechBubbleState();
}

class _SpeechBubbleState extends State<SpeechBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop;

  @override
  void initState() {
    super.initState();
    _pop = AnimationController(vsync: this, duration: NabilMotion.bubblePop);
    _run();
  }

  @override
  void didUpdateWidget(covariant SpeechBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _run();
    }
  }

  void _run() {
    if (widget.reduceMotion) {
      _pop.value = 1;
      return;
    }
    _pop
      ..value = 0
      ..forward();
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Animation<double> curved = CurvedAnimation(
      parent: _pop,
      curve: NabilMotion.bubbleSpring,
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (BuildContext context, Widget? child) {
        final double t = curved.value.clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.scale(
            alignment: Alignment.bottomCenter,
            scale: 0.2 + 0.8 * t,
            child: child,
          ),
        );
      },
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.fromLTRB(28, 12, 28, 16),
              decoration: const BoxDecoration(
                color: NabilColors.white,
                borderRadius: NabilRadii.speechRadius,
                boxShadow: NabilShadows.speech,
              ),
              child: Text(
                widget.text,
                textAlign: TextAlign.center,
                maxLines: 2,
                softWrap: true,
                style: NabilTypography.speech,
              ),
            ),
            // Tail points straight down at the head (centered under the bubble).
            Positioned(
              bottom: -14,
              child: Transform.rotate(
                angle: 0.785,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: NabilColors.white,
                    borderRadius: BorderRadius.only(
                      bottomRight: Radius.circular(8),
                    ),
                    boxShadow: NabilShadows.speech,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
