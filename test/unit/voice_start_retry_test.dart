import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';

/// The real-iPhone failure behind the silent سَ in steps 7 and 8: a voice
/// `play` whose audio item never becomes ready (iOS log: "setUpPlayerItem
/// StatusObservation leaked its continuation"). The plugin is mocked at its
/// channels so the first player stalls exactly that way; the line must be
/// replayed on a fresh player, be heard, and finish — not wait out the
/// safety timer in silence.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final TestDefaultBinaryMessenger m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<String> created;
  late Map<String, MockStreamHandlerEventSink> sinks;
  late List<String> resumed;
  late Directory tmp;

  setUp(() {
    created = <String>[];
    sinks = <String, MockStreamHandlerEventSink>{};
    resumed = <String>[];
    tmp = Directory.systemTemp.createTempSync('voice_retry');
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.voiceRetryCount = 0;
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (MethodCall c) async => tmp.path);
    m.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (MethodCall c) async => null);
    m.setMockStreamHandler(const EventChannel('xyz.luan/audioplayers.global/events'), MockStreamHandler.inline(onListen: (Object? a, MockStreamHandlerEventSink s) {}));
    m.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (MethodCall c) async {
      final String id = (c.arguments as Map<Object?, Object?>)['playerId']! as String;
      switch (c.method) {
        case 'create':
          created.add(id);
          m.setMockStreamHandler(EventChannel('xyz.luan/audioplayers/events/$id'), MockStreamHandler.inline(onListen: (Object? a, MockStreamHandlerEventSink s) => sinks[id] = s));
        case 'setSourceUrl':
          // The first player stalls like the iPhone: never "prepared".
          if (created.indexOf(id) > 0) {
            scheduleMicrotask(() => sinks[id]?.success(<String, Object?>{'event': 'audio.onPrepared', 'value': true}));
          }
        case 'resume':
          resumed.add(id);
          Timer(const Duration(milliseconds: 300), () => sinks[id]?.success(<String, Object?>{'event': 'audio.onComplete'}));
      }
      return null;
    });
  });

  tearDown(() {
    m.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), null);
    m.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), null);
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), null);
    AudioManager.instance.resetSessionForTest();
    tmp.deleteSync(recursive: true);
  });

  test('a stalled letter (سَ) is replayed on a fresh player and heard, not skipped in silence', () async {
    final Stopwatch sw = Stopwatch()..start();
    final bool ok = await AudioManager.instance.playIntroVoice('assets/GamePlay2/LetterSA.m4a', fallback: const Duration(milliseconds: 1046));
    sw.stop();
    expect(ok, isTrue);
    expect(AudioManager.instance.voiceRetryCount, 1, reason: 'the stuck start was detected once');
    expect(created.length, greaterThanOrEqualTo(2), reason: 'a fresh player was made');
    expect(resumed, <String>[created[1]], reason: 'the letter actually started on the fresh player (and only there)');
    // Guard (0.9 s) + the letter (0.3 s here), far from the silent fallback
    // (1.046 s + 4 s) the iPhone used to wait out.
    expect(sw.elapsedMilliseconds, lessThan(2500));
  });

  test('a normal start is not retried', () async {
    // Make the first player behave: it is "prepared" right away.
    created.add('warm-up');
    final bool ok = await AudioManager.instance.playIntroVoice('assets/GamePlay2/LetterSA.m4a', fallback: const Duration(milliseconds: 1046));
    expect(ok, isTrue);
    expect(AudioManager.instance.voiceRetryCount, 0);
    expect(resumed, hasLength(1));
  });
}
