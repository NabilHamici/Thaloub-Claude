import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/data/local_store/memory_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/attempt/cold_read_probe.dart';
import 'package:osratouna_fatha/domain/progress/progress_ids.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';
import 'package:osratouna_fatha/features/observer/cold_read_screen.dart';
import 'package:osratouna_fatha/features/profiles/adult_gate.dart';
import 'package:osratouna_fatha/features/profiles/profiles_screen.dart';

/// Stage 4 UI (PDF p7, p14, p29 OBS-01 / PROBE-01): the cold read is not on
/// the path, a normal tap cannot open it, and the screen does not teach.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AudioManager.instance.debugVoicePlayHook = (String _) async {};
  });
  tearDown(() => AudioManager.instance.resetSessionForTest());

  void screen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> settle(WidgetTester tester, [int frames = 8]) async {
    for (int i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<ProgressRepository> home(WidgetTester tester) async {
    final MemoryProgressStore store = MemoryProgressStore();
    final ProgressRepository repo = ProgressRepository(store);
    await repo.init();
    await tester.pumpWidget(OsratounaApp(progress: repo, home: const HomeScreen(forceReduceMotion: true)));
    await tester.pump(const Duration(milliseconds: 200));
    return repo;
  }

  Future<void> openAdult(WidgetTester tester, {required bool right}) async {
    AdultGate.debugNextQuestion = (21, 14);
    await tester.longPress(find.byKey(const Key('home_gear_hold')));
    await settle(tester);
    final int answer = AdultGate.debugCurrentAnswer!;
    final Finder option = right
        ? find.byKey(Key('adult-gate-option-$answer'))
        : find.byWidgetPredicate((Widget w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('adult-gate-option-') && !(w.key! as ValueKey<String>).value.endsWith('$answer')).first;
    await tester.tap(option);
    await settle(tester);
  }

  testWidgets('a normal tap or a wrong sum does not open the cold read; the path does not contain it', (WidgetTester tester) async {
    screen(tester);
    final ProgressRepository repo = await home(tester);
    await tester.tap(find.byKey(const Key('home_gear')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ColdReadScreen), findsNothing);
    expect(find.byKey(const Key('adult-gate')), findsNothing);
    await openAdult(tester, right: false);
    expect(find.byType(ProfilesScreen), findsNothing);
    expect(find.byType(ColdReadScreen), findsNothing);

    await tester.pumpWidget(OsratounaApp(progress: repo, home: const AdventurePathScreen(forceReduceMotion: true)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ColdReadScreen), findsNothing);
    expect(FathaIds.steps.first, 'ra_clip');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('after the adult gate the word is shown with no audio, picture, or answer, then the score is kept', (WidgetTester tester) async {
    screen(tester);
    final ProgressRepository repo = await home(tester);
    await openAdult(tester, right: true);
    expect(find.byType(ProfilesScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('cold-read-open')));
    await settle(tester, 12);
    expect(find.byType(ColdReadScreen), findsOneWidget);
    expect(find.byKey(const Key('cold-read-word')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('cold-read-word'))).data, ColdReadProbe.itemId);
    expect(find.text(ObserverStrings.rules), findsOneWidget);
    expect(find.byIcon(Icons.volume_up_rounded), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(find.textContaining('قل الكلمة'), findsNothing);
    expect(find.byKey(const Key('cold-read-score-3')), findsNothing);

    await tester.tap(find.byKey(const Key('cold-read-score-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('cold-read-save')));
    await settle(tester);
    expect(find.byKey(const Key('cold-read-recorded')), findsOneWidget);
    expect((await repo.store.readingEvidence(repo.activeChild!.childId)).single.observerScore, 2);
    expect(await repo.store.attempts(repo.activeChild!.childId), isEmpty);

    Navigator.of(tester.element(find.byType(ColdReadScreen))).pop();
    await settle(tester);
    await tester.tap(find.byKey(const Key('cold-read-open')));
    await settle(tester, 12);
    expect(find.byKey(const Key('cold-read-word')), findsNothing);
    expect(find.text(ObserverStrings.already), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('after step 1 the baseline word is not offered', (WidgetTester tester) async {
    screen(tester);
    final MemoryProgressStore store = MemoryProgressStore();
    final ProgressRepository repo = ProgressRepository(store);
    await repo.init();
    await repo.completeStep(0, await repo.beginStep(0));
    await tester.pumpWidget(OsratounaApp(progress: repo, home: const ColdReadScreen()));
    await settle(tester, 12);
    expect(find.byKey(const Key('cold-read-blocked')), findsOneWidget);
    expect(find.byKey(const Key('cold-read-word')), findsNothing);
    expect(await store.readingEvidence(repo.activeChild!.childId), isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  // D-VOCAB-05: the baseline is a cold read of an unseen word. The path
  // shows «رَسَمَ», so the baseline must come before the child first opens it.
  testWidgets('first run in order: baseline before the path; nothing is heard; returning, it is not repeated', (WidgetTester tester) async {
    screen(tester);
    final List<String> heard = <String>[];
    AudioManager.instance.debugVoicePlayHook = (String p) async => heard.add(p);
    AudioManager.instance.debugPackPlayHook = heard.add;
    AudioManager.instance.debugAdventurePlayHook = (String p) async => heard.add(p);
    final ProgressRepository repo = await home(tester);
    expect(await repo.pathSeen(), isFalse);
    await openAdult(tester, right: true);
    await tester.tap(find.byKey(const Key('cold-read-open')));
    await settle(tester, 12);
    expect(find.byKey(const Key('cold-read-word')), findsOneWidget);
    expect(heard, isEmpty, reason: 'no audio of any kind while the word is shown');
    await tester.tap(find.byKey(const Key('cold-read-score-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('cold-read-save')));
    await settle(tester);
    expect(heard, isEmpty);
    expect(await repo.store.readingEvidence(repo.activeChild!.childId), hasLength(1));

    // Back to Home, then the child's real way in: the CTA opens the Adventure Path.
    Navigator.of(tester.element(find.byType(ColdReadScreen))).pop();
    await settle(tester);
    Navigator.of(tester.element(find.byType(ProfilesScreen))).pop();
    await settle(tester);
    // Same side-effect as tapping the CTA: adventureOpened() marks the path seen.
    await repo.adventureOpened();
    expect(await repo.pathSeen(), isTrue);

    // Returning (later visit): the completed baseline is shown, never re-run.
    await tester.pumpWidget(OsratounaApp(progress: repo, home: const ColdReadScreen()));
    await settle(tester, 12);
    expect(find.text(ObserverStrings.already), findsOneWidget);
    expect(find.byKey(const Key('cold-read-word')), findsNothing);
    expect(find.byKey(const Key('cold-read-blocked')), findsNothing, reason: 'a done baseline is "already recorded", not an error');
    expect(await repo.store.readingEvidence(repo.activeChild!.childId), hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('if the child opens the path first (step 1 not done), the baseline is no longer offered', (WidgetTester tester) async {
    screen(tester);
    final ProgressRepository repo = await home(tester);
    final String child = repo.activeChild!.childId;
    // Home's CTA calls adventureOpened() before any step finishes. That alone
    // closes the baseline (D-VOCAB-05 / pathSeen), even when pathProgress is 0.
    await repo.adventureOpened();
    expect(await repo.pathSeen(), isTrue);
    expect(repo.pathProgress, 0, reason: 'step 1 is not done: the old rule alone would still allow it');
    await openAdult(tester, right: true);
    await tester.tap(find.byKey(const Key('cold-read-open')));
    await settle(tester, 12);
    expect(find.byKey(const Key('cold-read-blocked')), findsOneWidget);
    expect(find.byKey(const Key('cold-read-word')), findsNothing);
    expect(await repo.store.readingEvidence(child), isEmpty);
    expect((await repo.store.events(child)).where((dynamic e) => e.name == 'observer_open'), isEmpty);
    await tester.pumpWidget(const SizedBox());
  });
}
