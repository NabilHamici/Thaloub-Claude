import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/widgets/widgets.dart';
import 'design_gallery_screen.dart';

/// MVP Home — forest scene, static Thaloob, path trail, CTA. No navigation yet.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.forceReduceMotion});

  /// Test override; when null, reads platform disable-animations.
  final bool? forceReduceMotion;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enter;
  bool _soundOn = true;

  bool get _reduceMotion {
    if (widget.forceReduceMotion != null) {
      return widget.forceReduceMotion!;
    }
    return MediaQuery.disableAnimationsOf(context);
  }

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(vsync: this, duration: AppMotion.entranceSlow);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (_reduceMotion) {
        _enter.value = 1;
      } else {
        _enter.forward();
      }
    });
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  Animation<double> _stagger(double begin, double end) {
    return CurvedAnimation(
      parent: _enter,
      curve: Interval(begin, end, curve: AppMotion.spring),
    );
  }

  void _onContinue() {
    debugPrint('[Home] هَيّا نُكْمِل pressed — no-op (no navigation yet)');
  }

  void _openGallery() {
    if (!kDebugMode) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const DesignGalleryScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool reduce = _reduceMotion;
    final List<PathStopData> stops = PathTrail.rasamaStarter();

    return Scaffold(
      body: SceneBackground(
        reduceMotion: reduce,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Column(
              children: <Widget>[
                // Top bar RTL: StarChip end (right), sound start (left)
                FadeTransition(
                  opacity: _stagger(0.0, 0.45),
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, -0.4),
                      end: Offset.zero,
                    ).animate(_stagger(0.0, 0.45)),
                    child: Row(
                      children: <Widget>[
                        GlassIconButton(
                          key: const Key('home_sound'),
                          icon: _soundOn
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          tooltip: 'صوت',
                          onPressed: () => setState(() => _soundOn = !_soundOn),
                        ),
                        const Spacer(),
                        StarChip(
                          key: const Key('home_stars'),
                          count: 0,
                          onLongPress: kDebugMode ? _openGallery : null,
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.86, end: 1).animate(
                      _stagger(0.15, 0.7),
                    ),
                    child: FadeTransition(
                      opacity: _stagger(0.15, 0.7),
                      child: Center(
                        child: ThaloobPlaceholder(
                          reduceMotion: reduce,
                          height: MediaQuery.sizeOf(context).height * 0.42,
                        ),
                      ),
                    ),
                  ),
                ),
                FadeTransition(
                  opacity: _stagger(0.35, 0.85),
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.25),
                      end: Offset.zero,
                    ).animate(_stagger(0.35, 0.85)),
                    child: PathTrail(
                      key: const Key('home_path'),
                      stops: stops,
                      reduceMotion: reduce,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                FadeTransition(
                  opacity: _stagger(0.5, 1.0),
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.35),
                      end: Offset.zero,
                    ).animate(_stagger(0.5, 1.0)),
                    child: PrimaryButton(
                      key: const Key('home_cta'),
                      label: 'هَيّا نُكْمِل',
                      pulse: true,
                      reduceMotion: reduce,
                      onPressed: _onContinue,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
