import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart';

/// Step 7 (لُعْبَة التَّمْييز) — the teaching introduction before the child
/// plays: Thaloub explains, the bubbles sound, he asks the demo question and
/// the سَ recording follows at once, he walks to the سَ bubble and taps it
/// himself, «وَجَدْتُها!», «الآنَ دَوْرُك!» — and only then round 1.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AudioManager.instance.resetSessionForTest();
    SfxBank.debugHook = (String e, String p, double v) {};
  });
  tearDown(() {
    VoiceLineDirector.debugPlay = null;
    SfxBank.debugHook = null;
    AudioManager.instance.resetSessionForTest();
  });

  test('fresh start: explain → sounds → demo question + سَ → Thaloub taps سَ → your turn → round 1', timeout: const Timeout(Duration(minutes: 2)), () async {
    double clock = 0;
    final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
    final List<(double, VoiceLine)> heard = <(double, VoiceLine)>[];
    VoiceLineDirector.debugPlay = (VoiceLine v) {
      heard.add((clock, v));
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future;
    };
    final PaintGame g = PaintGame(onComplete: () {})..autoPlay = true;
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    double? tapAt, tapDist;
    while (clock < 120 && !g.beats.contains('round1:ra')) {
      g.update(1 / 60);
      clock += 1 / 60;
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
      await Future<void>.delayed(Duration.zero);
      if (tapAt == null && g.beats.contains('demoTap')) {
        tapAt = clock;
        final PaintBubble sa = g.bubbles.firstWhere((PaintBubble b) => b.letter == PaintLetter.sa);
        tapDist = (g.thaloob.worldX - sa.home.dx).abs();
      }
    }
    final List<VoiceLine> lines = <VoiceLine>[for (final (double, VoiceLine) h in heard) h.$2];
    // The teaching introduction, in order, before anything else.
    expect(lines.take(11).toList(), <VoiceLine>[
      PaintVoice.pull, PaintVoice.phew, PaintVoice.explain, PaintVoice.meet, //
      PaintSound.ra, PaintSound.sa, PaintSound.ma, // each bubble sounds
      PaintVoice.demo, PaintSound.sa, // «أَيْنَ الحَرْفُ الَّذي يَقولُ…» + سَ
      PaintVoice.found, PaintVoice.yourTurn,
    ]);
    // The سَ recording follows the demo question at once (no silence slot).
    final int demo = lines.indexOf(PaintVoice.demo);
    expect(lines[demo + 1], PaintSound.sa);
    final double demoEnd = heard[demo].$1 + PaintVoice.demo.duration.inMilliseconds / 1000;
    expect(heard[demo + 1].$1 - demoEnd, lessThan(.1), reason: 'سَ starts right after the question');
    // Thaloub demonstrates: walks to the سَ bubble and taps it, after سَ.
    expect(tapAt, isNotNull);
    expect(tapAt!, greaterThan(heard[demo + 1].$1), reason: 'he answers after hearing سَ');
    expect(tapDist!, lessThan(120), reason: 'he went to the سَ bubble (distance $tapDist)');
    // Only after «الآنَ دَوْرُك» does the child's first round start.
    final int yourTurn = lines.indexOf(PaintVoice.yourTurn);
    final int firstFind = lines.indexWhere((VoiceLine l) => l == PaintVoice.find1 || l == PaintVoice.find2 || l == PaintVoice.find3);
    expect(firstFind, greaterThan(yourTurn));
    // Every round prompt is followed by its letter recording.
    for (int i = 0; i < lines.length - 1; i++) {
      if (lines[i] == PaintVoice.find1 || lines[i] == PaintVoice.find2 || lines[i] == PaintVoice.find3 || lines[i] == PaintVoice.hint) {
        expect(lines[i + 1], isA<PaintSound>(), reason: '${lines[i]} is followed by the letter');
      }
    }
  });

  test('a wrong tap while سَ is still sounding: the reminder is followed by سَ (never silence)', timeout: const Timeout(Duration(minutes: 2)), () async {
    double clock = 0;
    final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
    final List<(double, VoiceLine)> heard = <(double, VoiceLine)>[];
    VoiceLineDirector.debugPlay = (VoiceLine v) {
      heard.add((clock, v));
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future;
    };
    final PaintGame g = PaintGame(onComplete: () {})..autoPlay = false;
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    Future<void> step() async {
      g.update(1 / 60);
      clock += 1 / 60;
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
      await Future<void>.delayed(Duration.zero);
    }

    // Round 1 (سَ): wait until its own سَ is sounding after the prompt.
    while (clock < 90 && !(g.beats.contains('round0:sa') && g.voice.now == PaintSound.sa)) {
      await step();
    }
    expect(g.voice.now, PaintSound.sa, reason: 'reached round 1 while سَ sounds');
    final int from = heard.length;
    final PaintBubble wrong = g.bubbles.firstWhere((PaintBubble b) => b.letter != PaintLetter.sa && b.state != 'gone');
    g.choose(wrong);
    for (int i = 0; i < 60 * 8; i++) {
      await step();
    }
    final List<VoiceLine> after = <VoiceLine>[for (final (double, VoiceLine) h in heard.skip(from)) h.$2];
    final int reminder = after.indexWhere((VoiceLine l) => l == PaintVoice.wrong || l == PaintVoice.onlyOne);
    expect(reminder, greaterThanOrEqualTo(0), reason: 'Thaloub reminds: $after');
    expect(after.length, greaterThan(reminder + 1), reason: 'something follows the reminder: $after');
    expect(after[reminder + 1], PaintSound.sa, reason: '«نَحْنُ نُريدُ…» is followed by سَ: $after');
  });
}
