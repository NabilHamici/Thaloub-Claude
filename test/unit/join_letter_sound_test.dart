import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/join/join_game.dart';
import 'package:osratouna_fatha/engines/join/join_voice.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart';

/// Step 8 (الوَصْل): سَ is pronounced where the child learns from it — in
/// the demo (the question, then سَ, then مَ) and after every link that
/// holds سَ (the pair is heard, then the praise). Every one of those سَ
/// reaches the voice channel as the approved `GamePlay2/LetterSA.m4a`.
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

  test('سَ is heard in the demo and after every link that holds it', timeout: const Timeout(Duration(minutes: 3)), () async {
    double clock = 0;
    final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
    final List<(double, VoiceLine)> heard = <(double, VoiceLine)>[];
    VoiceLineDirector.debugPlay = (VoiceLine v) {
      heard.add((clock, v));
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future;
    };
    final JoinGame g = JoinGame(onComplete: () {})..autoPlay = true;
    await g.onLoad();
    await g.backdropLoaded;
    g.onGameResize(Vector2(874, 402));
    g.start();
    final List<(double, String)> beats = <(double, String)>[];
    int seenBeats = 0;
    while (clock < 300 && g.phase != JoinPhase.done) {
      g.update(1 / 60);
      clock += 1 / 60;
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
      await Future<void>.delayed(Duration.zero);
      for (; seenBeats < g.beats.length; seenBeats++) {
        beats.add((clock, g.beats[seenBeats]));
      }
    }
    expect(PaintSound.sa.path, 'assets/GamePlay2/LetterSA.m4a', reason: 'the approved recording');
    final List<VoiceLine> lines = <VoiceLine>[for (final (double, VoiceLine) h in heard) h.$2];
    // Demo: «…» then سَ then مَ.
    final int demo = lines.indexOf(JoinVoice.demoJoin);
    expect(demo, greaterThanOrEqualTo(0));
    expect(lines.sublist(demo + 1, demo + 3), <VoiceLine>[PaintSound.sa, PaintSound.ma]);
    // Every link holding سَ: the pair is heard (سَ included) within 3 s,
    // before the praise.
    final List<(double, String)> joins = beats.where(((double, String) b) => b.$2.startsWith('join:') && b.$2.contains('sa')).toList();
    expect(joins, isNotEmpty);
    for (final (double at, String name) in joins) {
      final List<VoiceLine> after = <VoiceLine>[for (final (double, VoiceLine) h in heard) if (h.$1 >= at && h.$1 <= at + 3) h.$2];
      expect(after, contains(PaintSound.sa), reason: '$name at ${at.toStringAsFixed(1)} s: سَ is pronounced');
      final int sa = after.indexOf(PaintSound.sa);
      final int praise = after.indexWhere((VoiceLine l) => l == JoinVoice.demoJoined || l == JoinVoice.joined1 || l == JoinVoice.joined2);
      if (praise >= 0) {
        expect(sa, lessThan(praise), reason: '$name: the pair is heard before the praise');
      }
    }
    expect(lines.where((VoiceLine l) => l == PaintSound.sa).length, greaterThanOrEqualTo(joins.length + 1));
  });
}
