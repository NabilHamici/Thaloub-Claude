import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/data/local_store/memory_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/attempt/cold_read_probe.dart';
import 'package:osratouna_fatha/domain/attempt/learning_export.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';
import 'package:osratouna_fatha/features/observer/child_learning_results_screen.dart';
import 'package:osratouna_fatha/features/profiles/adult_gate.dart';
import 'package:osratouna_fatha/features/profiles/profiles_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => AudioManager.instance.debugVoicePlayHook = (String _) async {});
  tearDown(AudioManager.instance.resetSessionForTest);

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('adult gate → results lists evidence and copies a JSON export for that child only', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ProgressRepository repo = ProgressRepository(MemoryProgressStore());
    await repo.init();
    final String child = repo.activeChild!.childId;
    final String? sid = await repo.beginColdRead();
    expect(sid, isNotNull);
    expect(await repo.finishColdRead(sessionId: sid!, observerScore: 1, durationMs: 1200, assistance: 'مساعدة قصيرة', note: 'ملاحظة'), isTrue);

    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (MethodCall call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });

    await tester.pumpWidget(OsratounaApp(progress: repo, home: const HomeScreen(forceReduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 200));

    AdultGate.debugNextQuestion = (21, 14);
    await tester.longPress(find.byKey(const Key('home_gear_hold')));
    await settle(tester);
    await tester.tap(find.byKey(Key('adult-gate-option-${AdultGate.debugCurrentAnswer!}')));
    await settle(tester);
    expect(find.byType(ProfilesScreen), findsOneWidget);
    expect(find.byKey(const Key('learning-results-open')), findsOneWidget);

    await tester.tap(find.byKey(const Key('learning-results-open')));
    await settle(tester);
    expect(find.byType(ChildLearningResultsScreen), findsOneWidget);
    expect(find.byKey(const Key('learning-results-empty')), findsNothing);
    expect(find.textContaining(ColdReadProbe.itemId), findsWidgets);
    expect(find.byKey(Key('learning-evidence-score-${ColdReadProbe.id}')), findsOneWidget);
    expect(find.text('1'), findsWidgets);

    await tester.ensureVisible(find.byKey(const Key('learning-results-copy')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('learning-results-copy')));
    await settle(tester);
    expect(find.byKey(const Key('learning-results-copied')), findsOneWidget);
    expect(clipboard, isNotNull);
    expect(clipboard, contains(LearningExport.format));
    expect(clipboard, contains(child));
    expect(clipboard, contains(ColdReadProbe.id));
    expect(clipboard, contains('"observerScore": 1'));
    expect(clipboard, isNot(contains('other-child')));

    // Baseline stays optional: path progress is still 0 after scoring.
    expect(repo.pathProgress, 0);
    await tester.pumpWidget(const SizedBox());
  });
}
