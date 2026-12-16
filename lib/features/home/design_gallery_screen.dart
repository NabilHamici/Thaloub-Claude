import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/widgets/widgets.dart';
import 'font_test_screen.dart';

/// Temporary M0.2 design gallery — every component + states. RTL landscape.
class DesignGalleryScreen extends StatefulWidget {
  const DesignGalleryScreen({super.key});

  @override
  State<DesignGalleryScreen> createState() => _DesignGalleryScreenState();
}

class _DesignGalleryScreenState extends State<DesignGalleryScreen> {
  bool _reduceMotion = false;
  bool _buttonPressedDemo = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SceneBackground(
        reduceMotion: _reduceMotion,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: <Widget>[
              Text(
                'M0.2 Design Gallery (temporary — not product)',
                textDirection: TextDirection.ltr,
                style: AppTypography.title.copyWith(color: AppColors.paper),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Text('Reduce motion', style: AppTypography.label, textDirection: TextDirection.ltr),
                      Switch(
                        value: _reduceMotion,
                        onChanged: (bool v) => setState(() => _reduceMotion = v),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext context) =>
                              const FontTestScreen(focusFamily: 'Cairo'),
                        ),
                      );
                    },
                    child: const Text('FontTestScreen (Cairo)', textDirection: TextDirection.ltr),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                'PrimaryButton',
                PrimaryButton(
                  label: 'هَيَّا نُكْمِل',
                  pulse: true,
                  reduceMotion: _reduceMotion,
                  onPressed: () => setState(() => _buttonPressedDemo = !_buttonPressedDemo),
                ),
              ),
              if (_buttonPressedDemo)
                const Text('pressed callback ok', style: AppTypography.label, textDirection: TextDirection.ltr),
              const SizedBox(height: AppSpacing.md),
              _section(
                'GlassIconButton / StarChip / BadgePill',
                Row(
                  children: <Widget>[
                    GlassIconButton(
                      icon: Icons.volume_up_rounded,
                      onPressed: () {},
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const StarChip(count: 12),
                    const SizedBox(width: AppSpacing.sm),
                    const BadgePill(label: 'جديد'),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                'ContentCard',
                ContentCard(
                  label: 'رَسَمَ',
                  child: ColoredBox(
                    color: AppColors.letterRa.withValues(alpha: 0.25),
                    child: const Center(
                      child: Icon(Icons.brush_rounded, size: 48, color: AppColors.letterRa),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                'PathTrail (done / current / locked)',
                PathTrail(
                  reduceMotion: _reduceMotion,
                  stops: PathTrail.rasamaStarter(currentIndex: 2),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                'ThaloobPlaceholder',
                ThaloobPlaceholder(reduceMotion: _reduceMotion, height: 200),
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                'Color tokens',
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final MapEntry<String, Color> e in <MapEntry<String, Color>>[
                      const MapEntry('ر', AppColors.letterRa),
                      const MapEntry('س', AppColors.letterSin),
                      const MapEntry('م', AppColors.letterMim),
                      const MapEntry('cta', AppColors.ctaEnd),
                      const MapEntry('ink', AppColors.ink),
                      const MapEntry('paper', AppColors.paper),
                    ])
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: e.value,
                          borderRadius: AppRadii.smRadius,
                        ),
                        child: Text(
                          e.key,
                          style: AppTypography.badge.copyWith(
                            color: e.key == 'paper' ? AppColors.ink : AppColors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Back to Home', textDirection: TextDirection.ltr),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(title, textDirection: TextDirection.ltr, style: AppTypography.label),
        const SizedBox(height: AppSpacing.xs),
        child,
      ],
    );
  }
}
