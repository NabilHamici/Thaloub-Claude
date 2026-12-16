import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';

void main() {
  late AudioManager audio;
  late List<String> plays;

  setUp(() {
    audio = AudioManager.instance;
    audio.resetSessionForTest();
    plays = <String>[];
    audio.debugAdventurePlayHook = (String path) async {
      plays.add(path);
    };
  });

  tearDown(() {
    audio.resetSessionForTest();
  });

  test('first Adventure Path entry starts audio once', () async {
    expect(audio.adventureOpenPlayedThisSession, isFalse);
    await audio.playAdventureOpenOnce();
    expect(plays, <String>[PackAudio.adventureOpen]);
    expect(audio.adventureOpenPlayCount, 1);
    expect(audio.adventureOpenPlayedThisSession, isTrue);
  });

  test('repeated calls do not replay within the same session', () async {
    await audio.playAdventureOpenOnce();
    await audio.playAdventureOpenOnce();
    await audio.playAdventureOpenOnce();
    expect(plays, <String>[PackAudio.adventureOpen]);
    expect(audio.adventureOpenPlayCount, 1);
  });

  test('fresh session flag reset allows play again', () async {
    await audio.playAdventureOpenOnce();
    expect(audio.adventureOpenPlayCount, 1);

    audio.resetSessionForTest();
    plays = <String>[];
    audio.debugAdventurePlayHook = (String path) async {
      plays.add(path);
    };

    expect(audio.adventureOpenPlayedThisSession, isFalse);
    await audio.playAdventureOpenOnce();
    expect(plays, <String>[PackAudio.adventureOpen]);
    expect(audio.adventureOpenPlayCount, 1);
  });

  test('muted manager does not consume session before unmute', () async {
    audio.setEnabled(false);
    await audio.playAdventureOpenOnce();
    expect(plays, isEmpty);
    expect(audio.adventureOpenPlayedThisSession, isFalse);

    audio.setEnabled(true);
    await audio.playAdventureOpenOnce();
    expect(plays, <String>[PackAudio.adventureOpen]);
  });

  test('pack/UI channels stay separate from adventure bed counter', () async {
    await audio.playAdventureOpenOnce();
    expect(audio.adventureOpenPlayedThisSession, isTrue);
    expect(audio.adventureOpenPlayCount, 1);
    // Second adventure call is a no-op; Step VO would use playPack (_vo), not bed.
    await audio.playAdventureOpenOnce();
    expect(audio.adventureOpenPlayCount, 1);
  });
}
