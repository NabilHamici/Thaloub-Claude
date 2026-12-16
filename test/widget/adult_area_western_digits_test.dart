import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/localization/profile_strings.dart';
import 'package:osratouna_fatha/data/local_store/memory_progress_store.dart';
import 'package:osratouna_fatha/data/repositories/progress_repository.dart';
import 'package:osratouna_fatha/domain/progress/progress_ids.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';
import 'package:osratouna_fatha/features/observer/child_learning_results_screen.dart';
import 'package:osratouna_fatha/features/observer/cold_read_screen.dart';
import 'package:osratouna_fatha/features/observer/retention_review_screen.dart';
import 'package:osratouna_fatha/features/profiles/adult_gate.dart';
import 'package:osratouna_fatha/features/profiles/profiles_screen.dart';

/// The adult area (gear long-press) shows Western digits 1, 2, 3…, not the
/// Eastern Arabic-Indic ١ ٢ ٣ (which read like Roman I, II, III).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => AudioManager.instance.debugVoicePlayHook = (String _) async {});
  tearDown(AudioManager.instance.resetSessionForTest);

  final RegExp eastern = RegExp('[٠-٩۰-۹]');

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  // [within]: the gate is a dialog over Home, whose child-facing star chip
  // keeps its own digits, so only the dialog is checked there.
  List<String> visibleTexts(WidgetTester tester, Finder? within) => tester
      .widgetList<Text>(within == null ? find.byType(Text) : find.descendant(of: within, matching: find.byType(Text)))
      .map((Text t) => t.data ?? t.textSpan?.toPlainText() ?? '')
      .toList();

  Future<void> reveal(WidgetTester tester, String key) async {
    await tester.scrollUntilVisible(find.byKey(Key(key)), 120, scrollable: find.byType(Scrollable).first);
    await settle(tester);
  }

  void expectNoEasternDigits(WidgetTester tester, String where, {Finder? within}) {
    final List<String> bad = visibleTexts(tester, within).where(eastern.hasMatch).toList();
    expect(bad, isEmpty, reason: '$where still shows Eastern digits: $bad');
  }

  test('helpers: adult area gets Western digits, child picker keeps its own', () {
    expect(ProfileStrings.westernDigits(12), '12');
    expect(ProfileStrings.childN(2, western: true), 'طفل 2');
    expect(ProfileStrings.childN(2), 'طفل ٢');
  });

  for (final Size size in const <Size>[Size(1280, 720), Size(667, 375)]) {
    testWidgets('gate, profiles and observer screens use 1 2 3 at ${size.width.toInt()}x${size.height.toInt()}', (WidgetTester tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ProgressRepository repo = ProgressRepository(MemoryProgressStore());
      await repo.init();
      await repo.addChild(avatarKey: FathaIds.avatars[1]);

      await tester.pumpWidget(OsratounaApp(progress: repo, home: const HomeScreen(forceReduceMotion: true)));
      await tester.pump(const Duration(milliseconds: 200));

      AdultGate.debugNextQuestion = (21, 14);
      await tester.longPress(find.byKey(const Key('home_gear_hold')));
      await settle(tester);
      expect(find.text('21 + 14 = ؟'), findsOneWidget);
      expect(find.byKey(const Key('adult-gate-option-35')), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('adult-gate-option-35')), matching: find.text('35')), findsOneWidget);
      expectNoEasternDigits(tester, 'adult gate', within: find.byKey(const Key('adult-gate')));

      await tester.tap(find.byKey(Key('adult-gate-option-${AdultGate.debugCurrentAnswer!}')));
      await settle(tester);
      expect(find.byType(ProfilesScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(find.text('طفل 2'), findsOneWidget);
      expect(find.textContaining('${ProfileStrings.stars}: 0 / ${FathaIds.steps.length}'), findsWidgets);
      expectNoEasternDigits(tester, 'profiles screen (tiles)', within: find.byType(ProfilesScreen));
      await reveal(tester, 'learning-results-open');
      expect(find.text('قراءة باردة قبل الخطوة 1'), findsOneWidget);
      expect(find.text('مراجعة بعد 48 ساعة'), findsOneWidget);
      expectNoEasternDigits(tester, 'profiles screen (buttons)', within: find.byType(ProfilesScreen));

      await tester.tap(find.byKey(const Key('cold-read-open')));
      await settle(tester);
      expect(find.byType(ColdReadScreen), findsOneWidget);
      expectNoEasternDigits(tester, 'cold read', within: find.byType(ColdReadScreen));
      Navigator.of(tester.element(find.byType(ColdReadScreen))).pop();
      await settle(tester);

      await reveal(tester, 'retention-open');
      await tester.tap(find.byKey(const Key('retention-open')));
      await settle(tester);
      expect(find.byType(RetentionReviewScreen), findsOneWidget);
      expect(find.text('مراجعة الاحتفاظ (48 ساعة)'), findsOneWidget);
      expectNoEasternDigits(tester, 'retention review', within: find.byType(RetentionReviewScreen));
      Navigator.of(tester.element(find.byType(RetentionReviewScreen))).pop();
      await settle(tester);

      await reveal(tester, 'learning-results-open');
      await tester.tap(find.byKey(const Key('learning-results-open')));
      await settle(tester);
      expect(find.byType(ChildLearningResultsScreen), findsOneWidget);
      expect(find.byKey(const Key('learning-results-progress')), findsOneWidget);
      expect(
        find.descendant(of: find.byType(ChildLearningResultsScreen), matching: find.textContaining('${ProfileStrings.stars}: 0 / ${FathaIds.steps.length}')),
        findsOneWidget,
      );
      expectNoEasternDigits(tester, 'learning results', within: find.byType(ChildLearningResultsScreen));
      expect(LearningResultsStrings.kindLabel('retention_48h'), 'مراجعة 48 ساعة');
      expect(tester.takeException(), isNull);
    });
  }
}
