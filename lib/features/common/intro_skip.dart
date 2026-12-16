import 'package:material_ui/material_ui.dart';

/// Letter intros play in full the first time (PDF p8, p27 §10.2: "first time
/// only by default; replay skippable"). When a child replays an intro they
/// have already completed, this adds a skip button (56 dp, top right, away
/// from the in-game home button) that returns to the path.
class IntroSkip extends StatelessWidget {
  const IntroSkip({super.key, required this.enabled, required this.onSkip, required this.child});

  final bool enabled;
  final VoidCallback onSkip;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!enabled) {
      return child;
    }
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    return Stack(
      children: <Widget>[
        Positioned.fill(child: child),
        Positioned(
          top: safe.top + 12,
          right: safe.right + 12,
          child: Semantics(
            button: true,
            label: 'تخطّي',
            child: Material(
              color: const Color(0xE6FFFFFF),
              shape: const CircleBorder(),
              elevation: 2,
              child: InkWell(
                key: const Key('intro-skip'),
                customBorder: const CircleBorder(),
                onTap: onSkip,
                child: const SizedBox(width: 56, height: 56, child: Icon(Icons.skip_next_rounded, size: 34, color: Color(0xFF4B1FA8))),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
