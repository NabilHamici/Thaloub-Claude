import 'package:material_ui/material_ui.dart';

import '../../core/localization/home_strings.dart';
import '../design_system.dart';

/// Debug showcase for Nabil design-system pieces.
class DesignSystemShowcase extends StatelessWidget {
  const DesignSystemShowcase({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NabilColors.night,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            const Text('Design system', style: NabilTypography.sectionTitle),
            const SizedBox(height: 16),
            const SizedBox(
              height: 200,
              child: ClipRRect(
                borderRadius: BorderRadius.all(Radius.circular(16)),
                child: SceneBackgroundNabil(reduceMotion: true),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: <Widget>[
                AdventureCard(
                  state: AdventureCardState.open,
                  word: HomeStrings.wordRasama,
                  artAsset: 'assets/ui/card_rasama_art.svg',
                  reduceMotion: true,
                  onTap: () {},
                ),
                const SizedBox(width: 16),
                AdventureCard(
                  state: AdventureCardState.locked,
                  word: HomeStrings.wordMasaka,
                  artAsset: 'assets/ui/card_locked_masaka.svg',
                  reduceMotion: true,
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 16),
            BigCtaButton(
              label: HomeStrings.cta,
              onPressed: () {},
              reduceMotion: true,
            ),
            const SizedBox(height: 16),
            GlassPill(
              useBlur: false,
              children: <Widget>[
                RoundIconButton(
                  useBlur: false,
                  onPressed: () {},
                  child: const Icon(Icons.volume_up_rounded),
                ),
                const StarChipNabil(count: 0),
                RoundIconButton(
                  useBlur: false,
                  onPressed: () {},
                  child: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const SpeechBubble(text: HomeStrings.bubblePlay, reduceMotion: true),
            const SizedBox(height: 16),
            const PaintPool(),
            const SizedBox(height: 16),
            const LetterBubble(
              letter: HomeStrings.letterRa,
              light: Color(0xFFB38AFF),
              deep: Color(0xFF6B2FD6),
              stroke: Color(0xFF4B1FA8),
            ),
          ],
        ),
      ),
    );
  }
}
