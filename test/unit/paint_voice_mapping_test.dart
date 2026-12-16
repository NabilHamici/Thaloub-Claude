import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart';

/// Step 7: every one of the 22 guide recordings plays at its event (per
/// docs/step7_paint_voice_script.md), each prompt is followed by the right
/// letter recording, nothing overlaps, nothing once-only repeats.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the 22 lines at their events, in order, one at a time', timeout: const Timeout(Duration(minutes: 3)), () async {
    AudioManager.instance.resetSessionForTest();
    SfxBank.debugHook = (String e, String p, double v) {};
    addTearDown(() {
      VoiceLineDirector.debugPlay = null;
      SfxBank.debugHook = null;
      AudioManager.instance.resetSessionForTest();
    });
    double clock = 0;
    int inFlight = 0, maxInFlight = 0;
    final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
    // One timeline of story beats and lines, in the order they happen.
    final List<String> tl = <String>[];
    late final PaintGame g;
    int seen = 0;
    void flushBeats() {
      for (; seen < g.beats.length; seen++) {
        tl.add('B:${g.beats[seen]}');
      }
    }

    VoiceLineDirector.debugPlay = (VoiceLine v) {
      flushBeats();
      // A letter sound is labelled by the letter that owns that recording.
      tl.add(v is PaintVoice ? 'L:${v.name}' : 'S:${PaintLetter.values.firstWhere((PaintLetter l) => l.sound == v).name}');
      inFlight++;
      maxInFlight = inFlight > maxInFlight ? inFlight : maxInFlight;
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future.whenComplete(() => inFlight--);
    };
    g = PaintGame()..autoPlay = true;
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    while (clock < 400 && g.phase != PaintPhase.done) {
      g.update(1 / 60);
      clock += 1 / 60;
      flushBeats();
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
      await Future<void>.delayed(Duration.zero);
    }
    expect(g.phase, PaintPhase.done, reason: tl.join(' '));
    expect(maxInFlight, 1, reason: 'never two voices at once');

    final List<String> lines = tl.where((String e) => e.startsWith('L:')).toList();
    // Every one of the 22 recordings is used.
    expect(lines.toSet(), PaintVoice.values.map((PaintVoice v) => 'L:${v.name}').toSet());
    // Once-only lines play exactly once.
    for (final PaintVoice v in PaintVoice.values.where((PaintVoice v) => v.once)) {
      expect(lines.where((String l) => l == 'L:${v.name}').length, 1, reason: v.name);
    }

    int at(String e, [int from = 0]) {
      final int i = tl.indexOf(e, from);
      expect(i, greaterThanOrEqualTo(0), reason: '$e after $from: ${tl.sublist(from).take(40).join(' ')}');
      return i;
    }

    // Lines 1–7: the intro, in story order, each at its beat.
    int i = at('B:strain');
    i = at('L:pull', i);
    i = at('B:tired', i);
    i = at('L:phew', i);
    i = at('B:explain', i);
    i = at('L:explain', i);
    i = at('B:meet', i);
    i = at('L:meet', i);
    i = at('S:ra', i);
    i = at('S:sa', i);
    i = at('S:ma', i);
    i = at('B:demo', i);
    i = at('L:demo', i);
    expect(tl[i + 1], 'S:sa', reason: 'the demo asks for سَ, then plays it');
    i = at('B:demoTap', i);
    i = at('L:found', i);
    i = at('B:yourTurn', i);
    i = at('L:yourTurn', i);

    // Rounds: the prompt variant (8/9/10) then the asked letter at once;
    // the praise variant (11/12/13) after the letter is heard again.
    const List<String> finds = <String>['find1', 'find2', 'find3', 'find1', 'find2', 'find3'];
    const List<String> goods = <String>['good1', 'good2', 'good3', 'good1', 'good2', 'good3'];
    for (int r = 0; r < 6; r++) {
      final String letter = PaintGame.kRounds[r].$1.name;
      final int rs = at('B:round$r:${PaintGame.kRounds[r].$1.name}', i);
      final int f = at('L:${finds[r]}', rs);
      expect(tl[f + 1], 'S:$letter', reason: 'round $r prompt → letter');
      final int c = at('B:correct:${PaintGame.kRounds[r].$1.name}', f);
      final int good = at('L:${goods[r]}', c);
      expect(tl.sublist(c, good), contains('S:$letter'), reason: 'round $r: the letter again before the praise');
      i = at('B:flip', good);
      if (r == 1) {
        // First mistake (round 2): the bubble's own sound, line 14, the asked sound.
        final int w = at('B:wrong:ma', rs);
        // The next three voice entries (story beats such as the checkpoint
        // saved after a wrong tap are skipped).
        expect(tl.sublist(w + 1).where((String e) => !e.startsWith('B:')).take(3).toList(), <String>['S:ma', 'L:wrong', 'S:ra']);
        // Line 17 after round 2.
        final int st = at('B:stage', i);
        at('L:stage2', st);
      }
      if (r == 2) {
        // Line 16 after the quiet spell, then the asked sound.
        final int h = at('B:hint1', rs);
        final int hl = at('L:hint', h);
        expect(tl[hl + 1], 'S:ma');
      }
      if (r == 3) {
        final int st = at('B:stage', i);
        at('L:stage3', st);
      }
      if (r == 4) {
        // First mistake → line 14; second → line 15 (only the right bubble stays).
        final int w1 = tl.indexWhere((String e) => e.startsWith('B:wrong:'), rs);
        final int w2 = tl.indexWhere((String e) => e.startsWith('B:wrong:'), w1 + 1);
        expect(w1, greaterThan(rs));
        expect(w2, greaterThan(w1));
        expect(tl.sublist(w1, w2), contains('L:wrong'));
        final int simp = at('B:simplified', w2);
        final int only = at('L:onlyOne', simp);
        expect(tl[only + 1], 'S:ra');
      }
    }

    // Lines 19–22: the finale, in order; the champion line leads into رَ سَ مَ.
    i = at('B:finale', i);
    i = at('L:done', i);
    i = at('B:alive', i);
    i = at('L:alive', i);
    i = at('L:champion', i);
    expect(tl.sublist(i + 1).where((String e) => e.startsWith('S:')).take(3).toList(), <String>['S:ra', 'S:sa', 'S:ma']);
    i = at('B:bye', i);
    at('L:goodbye', i);
    g.cancelForExit();
  });
}
