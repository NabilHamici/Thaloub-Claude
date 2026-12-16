import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/data/content_pack/content_pack.dart';

/// PDF p27: preload before audio-sensitive interaction; a failure gives a
/// retry and never freezes the session.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(AudioManager.instance.resetSessionForTest);

  final List<String> letters = <String>[for (final LetterSpec l in ContentCatalog.fatha.letters.values) l.audio];

  test('loads the letter recordings', () async {
    List<String>? got;
    AudioManager.instance.debugPreloadHook = (List<String> p) async => got = p;
    expect(await AudioManager.instance.preload(letters), isTrue);
    expect(got, letters);
  });

  test('a stalled load is abandoned after the timeout (play then loads on demand)', () async {
    AudioManager.instance.debugPreloadHook = (List<String> p) => Completer<void>().future; // never completes
    final Stopwatch sw = Stopwatch()..start();
    expect(await AudioManager.instance.preload(letters, timeout: const Duration(milliseconds: 200)), isFalse);
    expect(sw.elapsedMilliseconds, lessThan(1500));
  });

  test('a failing load never throws', () async {
    AudioManager.instance.debugPreloadHook = (List<String> p) async => throw StateError('disk');
    expect(await AudioManager.instance.preload(letters), isFalse);
  });
}
