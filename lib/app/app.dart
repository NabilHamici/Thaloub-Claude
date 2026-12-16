import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/repositories/progress_repository.dart';
import '../design_system/showcase/design_system_showcase.dart';
import '../features/fatha_path/adventure_path_screen.dart';
import '../features/home/design_gallery_screen.dart';
import '../features/home/home_screen.dart';
import '../features/profiles/profile_gate.dart';
import '../features/ra_run/ra_runner_screen.dart';
import '../features/sa_clip/sa_clip_screen.dart';
import '../features/splash/splash_gate.dart';
import '../features/thaloob_spike/thaloob_spike_screen.dart';
import 'progress_scope.dart';
import 'theme/app_theme.dart';

/// Root application widget (M0.2 shell — Home entry).
///
/// [progress] is the child's saved progress (opened in `main`). Without it —
/// widget tests, or any developer launch flag — the app uses an isolated
/// in-memory QA repository, so nothing reaches a real child's database.
class OsratounaApp extends StatefulWidget {
  const OsratounaApp({super.key, this.home, this.progress});

  /// Override for tests.
  final Widget? home;

  /// The real repository (SQLite). Ignored when a developer flag is set.
  final ProgressRepository? progress;

  /// Steps already done when a developer flag opens the path part-way
  /// (null when no developer flag is set).
  static int? get devLaunchProgress {
    if (openTrailFromEnvironment) return 8;
    if (openJoinFromEnvironment) return 7;
    if (openPaintFromEnvironment) return 6;
    if (openMaFactoryFromEnvironment) return 5;
    if (openMaIntroFromEnvironment) return 4;
    if (openSaBalloonFromEnvironment) return 3;
    if (openSaClipFromEnvironment) return 2;
    if (openRaRunFromEnvironment) return 1;
    if (openRaClipFromEnvironment ||
        openPathFromEnvironment ||
        openThaloobSpikeFromEnvironment ||
        openDesignSystemFromEnvironment ||
        openGalleryFromEnvironment) {
      return 0;
    }
    return null;
  }

  /// `--dart-define=DESIGN_GALLERY=1` opens the temporary gallery (QA / capture).
  static bool get openGalleryFromEnvironment =>
      const String.fromEnvironment('DESIGN_GALLERY') == '1';

  /// `--dart-define=THALOOB_SPIKE=1` opens the throwaway ThaloobSpike screen.
  static bool get openThaloobSpikeFromEnvironment =>
      const String.fromEnvironment('THALOOB_SPIKE') == '1';

  /// `--dart-define=DESIGN_SYSTEM=1` opens the Nabil component showcase.
  static bool get openDesignSystemFromEnvironment =>
      const String.fromEnvironment('DESIGN_SYSTEM') == '1';

  /// `--dart-define=PATH_SCREEN=1` opens the رَسَمَ adventure path directly.
  static bool get openPathFromEnvironment =>
      const String.fromEnvironment('PATH_SCREEN') == '1';

  /// `--dart-define=RA_CLIP=1` opens the رَسَمَ path and auto-starts the
  /// letter intro. When the intro exits it returns to the path (not black).
  static bool get openRaClipFromEnvironment =>
      const String.fromEnvironment('RA_CLIP') == '1';

  /// `--dart-define=RA_RUN=1` opens the native Thaloob Run Flame scene.
  static bool get openRaRunFromEnvironment =>
      const String.fromEnvironment('RA_RUN') == '1';

  /// `--dart-define=SA_CLIP=1` opens the native Letter س intro (visual only).
  static bool get openSaClipFromEnvironment =>
      const String.fromEnvironment('SA_CLIP') == '1';

  /// `--dart-define=SA_BALLOON=1` opens the path at step 4 and launches the
  /// Letter س balloon game; finishing returns to the path with step 4 done.
  static bool get openSaBalloonFromEnvironment =>
      const String.fromEnvironment('SA_BALLOON') == '1';

  /// `--dart-define=MA_INTRO=1` / `MA_FACTORY=1` open the path at step 5 / 6
  /// and launch the Letter مَ intro / factory game.
  static bool get openMaIntroFromEnvironment =>
      const String.fromEnvironment('MA_INTRO') == '1';
  static bool get openMaFactoryFromEnvironment =>
      const String.fromEnvironment('MA_FACTORY') == '1';

  /// `--dart-define=PAINT=1` opens the path at step 7 and launches the magic
  /// painting (intro + game).
  static bool get openPaintFromEnvironment =>
      const String.fromEnvironment('PAINT') == '1';

  /// `--dart-define=JOIN=1` opens the path at step 8 and launches the letter
  /// bridge (intro + game).
  static bool get openJoinFromEnvironment =>
      const String.fromEnvironment('JOIN') == '1';

  /// `--dart-define=TRAIL=1` opens the path at step 9 and launches the
  /// sound-and-reading trail (the last step).
  static bool get openTrailFromEnvironment =>
      const String.fromEnvironment('TRAIL') == '1';

  @override
  State<OsratounaApp> createState() => _OsratounaAppState();
}

class _OsratounaAppState extends State<OsratounaApp> {
  late final ProgressRepository _progress =
      (OsratounaApp.devLaunchProgress == null ? widget.progress : null) ??
      ProgressRepository.qa(
        completedSteps: OsratounaApp.devLaunchProgress ?? 0,
      );

  @override
  Widget build(BuildContext context) {
    final Widget initial =
        widget.home ??
        (OsratounaApp.openTrailFromEnvironment
            ? const AdventurePathScreen(
                initialProgress: 8,
                autoLaunchFirstStep: true,
              )
            : OsratounaApp.openJoinFromEnvironment
            ? const AdventurePathScreen(
                initialProgress: 7,
                autoLaunchFirstStep: true,
              )
            : OsratounaApp.openPaintFromEnvironment
            ? const AdventurePathScreen(
                initialProgress: 6,
                autoLaunchFirstStep: true,
              )
            : OsratounaApp.openMaIntroFromEnvironment
            ? const AdventurePathScreen(
                initialProgress: 4,
                autoLaunchFirstStep: true,
              )
            : OsratounaApp.openMaFactoryFromEnvironment
            ? const AdventurePathScreen(
                initialProgress: 5,
                autoLaunchFirstStep: true,
              )
            : OsratounaApp.openSaBalloonFromEnvironment
            ? const AdventurePathScreen(
                initialProgress: 3,
                autoLaunchFirstStep: true,
              )
            : OsratounaApp.openSaClipFromEnvironment
            ? const SaClipScreen()
            : OsratounaApp.openRaRunFromEnvironment
            ? const RaRunnerScreen()
            : OsratounaApp.openRaClipFromEnvironment
            ? const AdventurePathScreen(autoLaunchFirstStep: true)
            : OsratounaApp.openPathFromEnvironment
            ? const AdventurePathScreen()
            : OsratounaApp.openThaloobSpikeFromEnvironment
            ? const ThaloobSpikeScreen()
            : OsratounaApp.openDesignSystemFromEnvironment
            ? const DesignSystemShowcase()
            : OsratounaApp.openGalleryFromEnvironment
            ? const DesignGalleryScreen()
            : const HomeScreen());

    return ProgressScope(
      repository: _progress,
      child: ProviderScope(
        child: MaterialApp(
          title: 'Osratouna Fatha',
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar'),
          supportedLocales: const <Locale>[Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (BuildContext context, Widget? child) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: child ?? const SizedBox.shrink(),
            );
          },
          theme: AppTheme.light(),
          // Cold-start splash, then a child profile, then Home / path.
          // Disabled when tests pass [home] or a developer dart-define opens
          // a step directly — those paths must not wait on the opening.
          home: SplashGate(
            enabled:
                widget.home == null && OsratounaApp.devLaunchProgress == null,
            child: ProfileGate(child: initial),
          ),
        ),
      ),
    );
  }
}
