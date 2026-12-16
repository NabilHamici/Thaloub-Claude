import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/data/local_store/memory_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/attempt/learning_records.dart';
import 'package:osratouna_fatha/domain/progress/progress_ids.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';
import 'package:osratouna_fatha/features/observer/retention_review_screen.dart';
import 'package:osratouna_fatha/features/profiles/adult_gate.dart';

/// The adult 48-hour review screen (PDF p3, p28; OBS-01).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const int hour = 3600000;
  late List<String> heard;

  setUp(() {
    heard = <String>[];
    AudioManager.instance.debugVoicePlayHook = (String p) async => heard.add(p);
    AudioManager.instance.debugPackPlayHook = heard.add;
    AudioManager.instance.debugAdventurePlayHook = (String p) async => heard.add(p);
  });
  tearDown(AudioManager.instance.resetSessionForTest);

  Future<void> settle(WidgetTester tester, [int n = 10]) async {
    for (int i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  void screen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<ProgressRepository> trained(bool finish) async {
    final ProgressRepository repo = ProgressRepository(MemoryProgressStore());
    await repo.init();
    if (finish) {
      for (int i = 0; i < FathaIds.steps.length; i++) {
        await repo.completeStep(i, await repo.beginStep(i));
      }
    }
    return repo;
  }

  testWidgets('reached only through the adult gate', (WidgetTester tester) async {
    screen(tester);
    final ProgressRepository repo = await trained(false);
    await tester.pumpWidget(OsratounaApp(progress: repo, home: const HomeScreen(forceReduceMotion: true)));
    await settle(tester, 4);
    expect(find.byKey(const Key('retention-open')), findsNothing);
    AdultGate.debugNextQuestion = (21, 14);
    await tester.longPress(find.byKey(const Key('home_gear_hold')));
    await settle(tester);
    await tester.tap(find.byKey(Key('adult-gate-option-${AdultGate.debugCurrentAnswer!}')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('retention-open')));
    await settle(tester);
    expect(find.byType(RetentionReviewScreen), findsOneWidget);
    expect(find.byKey(const Key('retention-not-scheduled')), findsOneWidget, reason: 'step 9 not done');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('pending before 48 h; due: one letter at a time, text only, scored and saved; transfer stays unavailable', (WidgetTester tester) async {
    screen(tester);
    final ProgressRepository repo = await trained(true);
    final int done = repo.trainingDoneAt!;
    await tester.pumpWidget(OsratounaApp(progress: repo, home: RetentionReviewScreen(now: () => done + 10 * hour)));
    await settle(tester);
    expect(find.byKey(const Key('retention-pending')), findsOneWidget);
    expect(find.byKey(const Key('retention-item')), findsNothing);
    await tester.pumpWidget(const SizedBox());

    int now = done + 48 * hour;
    await tester.pumpWidget(OsratounaApp(progress: repo, home: RetentionReviewScreen(now: () => now)));
    await settle(tester);
    expect(find.byKey(const Key('retention-transfer-unavailable')), findsOneWidget);
    for (final (String, int) s in <(String, int)>[('رَ', 2), ('سَ', 1), ('مَ', 0)]) {
      expect(tester.widget<Text>(find.byKey(const Key('retention-item'))).data, s.$1);
      expect(find.byType(Image), findsNothing);
      expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
      await tester.tap(find.byKey(Key('retention-score-${s.$2}')));
      await tester.pump();
      now += 2000;
      await tester.tap(find.byKey(const Key('retention-save')));
      await settle(tester);
    }
    expect(find.byKey(const Key('retention-completed')), findsOneWidget);
    expect(heard, isEmpty, reason: 'no audio model during the review');
    final List<ReadingEvidence> e = await repo.store.readingEvidence(repo.activeChild!.childId);
    expect(e.map((ReadingEvidence r) => r.observerScore).toList(), <int>[2, 1, 0]);
    expect(e.every((ReadingEvidence r) => r.durationMs == 2000), isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}
