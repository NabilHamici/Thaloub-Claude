import 'package:material_ui/material_ui.dart';

import '../../core/localization/home_strings.dart';
import '../../design_system/tokens/nabil_colors.dart';
import '../../design_system/tokens/nabil_typography.dart';

/// Temporary Mission destination so Iris can be verified end-to-end.
class MissionPlaceholderScreen extends StatelessWidget {
  const MissionPlaceholderScreen({
    super.key,
    this.word = HomeStrings.wordRasama,
  });

  final String word;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NabilColors.dusk,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            const DecoratedBox(
              decoration: BoxDecoration(gradient: NabilColors.stageBackground),
            ),
            Center(
              child: Text(word, style: NabilTypography.irisLabel.copyWith(
                color: NabilColors.white,
                fontSize: 72,
              )),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(
                  HomeStrings.back,
                  style: NabilTypography.sectionSub.copyWith(
                    color: NabilColors.white,
                    fontSize: 22,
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
