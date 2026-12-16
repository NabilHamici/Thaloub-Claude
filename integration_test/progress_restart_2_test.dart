import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart' show SizedBox, debugPrint;
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/app/open_progress.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/design_system/design_system.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_step_card.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';

/// Device restart check, run 2 of 2: a new app process opens the same
/// on-device database and finds run 1's progress, its one star, and the
/// interrupted step 2 session.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('run 2: the saved progress is back after the restart', (WidgetTester tester) async {
    // Sound is not part of this check (and must not outlive the test):
    // Home turns sound on, so the path's opening sound is stubbed instead.
    AudioManager.instance.debugAdventurePlayHook = (String _) async {};
    final ProgressRepository repo = (await openDeviceProgress())!;
    debugPrint('[RestartCheck] run 2 child ${repo.activeChild?.childId}: progress ${repo.pathProgress}, stars ${repo.pathStars}, interrupted ${repo.interruptedAtLaunch}');
    expect(repo.profiles, hasLength(1));
    expect(repo.pathProgress, 1, reason: 'step 1 saved');
    expect(repo.pathStars, 1, reason: 'its one path star saved');
    expect(repo.interruptedAtLaunch, 1, reason: 'step 2 was open when the process ended');

    await tester.pumpWidget(OsratounaApp(progress: repo, home: const HomeScreen(forceReduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<StarChipNabil>(find.byType(StarChipNabil)).count, 1);

    await tester.pumpWidget(OsratounaApp(progress: repo, home: const AdventurePathScreen(forceReduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<PathCardRail>(find.byType(PathCardRail)).progress, 1, reason: 'step 2 is the current card again');
    debugPrint('[RestartCheck] run 2 passed');
    await tester.pumpWidget(const SizedBox());
    for (int i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  });
}
