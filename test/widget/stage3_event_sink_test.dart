import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/core/analytics/learning_events.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/join/join_game.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_game.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';
import 'package:osratouna_fatha/features/join/join_screen.dart';
import 'package:osratouna_fatha/features/ma_factory/ma_factory_screen.dart';
import 'package:osratouna_fatha/features/paint/paint_screen.dart';
import 'package:osratouna_fatha/features/ra_run/ra_runner_screen.dart';
import 'package:osratouna_fatha/features/sa_balloons/sa_balloon_screen.dart';
import 'package:osratouna_fatha/features/trail/trail_screen.dart';

/// The path builds each round-based screen with `events: rec`
/// (`adventure_path_screen.dart`). This checks the screen then gives that
/// same sink to the Flame game, which is what actually calls `events?.`.
class _Sink implements LearningEventSink {
  @override
  void prompt(String promptId, {String? item}) {}

  @override
  void attempt(String promptId, {required String choice, required bool correct}) {}

  @override
  void hint(String promptId, {String kind = 'idle'}) {}

  @override
  void event(String name, [Map<String, Object?> payload = const <String, Object?>{}]) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AudioManager.instance.debugVoicePlayHook = (String _) async {};
  });
  tearDown(() => AudioManager.instance.resetSessionForTest());

  Future<void> expectSink<G extends FlameGame>(WidgetTester tester, Widget screen, _Sink sink, LearningEventSink? Function(G game) read) async {
    await tester.pumpWidget(MaterialApp(home: screen));
    final G? game = tester.widget<GameWidget<G>>(find.byType(GameWidget<G>)).game;
    expect(game, isNotNull);
    expect(read(game as G), same(sink));
    await tester.pumpWidget(const SizedBox());
  }

  testWidgets('the six round screens pass the event sink into their games', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final _Sink run = _Sink();
    await expectSink<ThaloobRunGame>(tester, RaRunnerScreen(reduceMotion: true, events: run), run, (ThaloobRunGame g) => g.events);
    final _Sink balloons = _Sink();
    await expectSink<SaBalloonGame>(tester, SaBalloonScreen(reduceMotion: true, events: balloons), balloons, (SaBalloonGame g) => g.events);
    final _Sink factory = _Sink();
    await expectSink<MaFactoryGame>(tester, MaFactoryScreen(reduceMotion: true, events: factory), factory, (MaFactoryGame g) => g.events);
    final _Sink paint = _Sink();
    await expectSink<PaintGame>(tester, PaintScreen(reduceMotion: true, events: paint), paint, (PaintGame g) => g.events);
    final _Sink join = _Sink();
    await expectSink<JoinGame>(tester, JoinScreen(reduceMotion: true, events: join), join, (JoinGame g) => g.events);
    final _Sink trail = _Sink();
    await expectSink<TrailGame>(tester, TrailScreen(reduceMotion: true, events: trail), trail, (TrailGame g) => g.events);
  });
}
