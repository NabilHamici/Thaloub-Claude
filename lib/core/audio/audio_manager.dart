import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Named UI SFX events. Each maps to a CC0 effect already in the project
/// (see [AudioManager.assetPaths]; licences in the folders' CREDITS.md).
/// The old `assets/audio/ui/placeholder_*.wav` files were silent (−91 dB).
enum UiSfx { uiPop, uiGiggle, uiNope, uiGo }

/// Pack VO / SFX paths (all UNVERIFIED by ear until client approval).
abstract final class PackAudio {
  static const String ltrRa = 'assets/packs/fatha_1_0_0/audio/FTH-01-LTR-RA.m4a';
  static const String clipRa =
      'assets/packs/fatha_1_0_0/audio/FTH-01-CLIP-RA-PHRASE.m4a';
  static const String wordRasama =
      'assets/packs/fatha_1_0_0/audio/FTH-01-WORD-RASAMA.m4a';
  static const String turn = 'assets/packs/fatha_1_0_0/audio/FTH-01-TURN.m4a';
  static const String pickupRa =
      'assets/packs/fatha_1_0_0/audio/extra/FTH-01-PICKUP-RA.m4a';
  static const String successShort =
      'assets/packs/fatha_1_0_0/audio/FTH-01-SUCCESS-SHORT.m4a';
  static const String letsStart =
      'assets/packs/fatha_1_0_0/audio/extra/FTH-01-LETS-START.m4a';

  /// Adventure Path opening bed — once per app process session.
  static const String adventureOpen = 'assets/AdventureScreen/Adventure.m4a';
}

/// Step 1 letter-intro voice (GamePlay1). Durations measured with `afinfo`.
abstract final class IntroAudio {
  static const String thisIsLetterRa = 'assets/GamePlay1/ThisIsLetterRA.m4a';
  static const String saysRa = 'assets/GamePlay1/SaysRA.m4a';
  static const String letterRa = 'assets/GamePlay1/LetterRA.m4a';
  static const String justLikeRacama = 'assets/GamePlay1/JustLikeRacama.m4a';
  static const String itsYourTurn = 'assets/GamePlay1/ItsYourTurn.m4a';
  static const String seeYouNextTime = 'assets/GamePlay1/SeeYouNextTime.m4a';

  static const Duration thisIsLetterRaDur = Duration(milliseconds: 1748);
  static const Duration saysRaDur = Duration(milliseconds: 2601);
  static const Duration letterRaDur = Duration(milliseconds: 1001);
  static const Duration justLikeRacamaDur = Duration(milliseconds: 2068);

  /// `afinfo` estimated duration 1.342667 s.
  static const Duration itsYourTurnDur = Duration(milliseconds: 1343);

  /// `afinfo` estimated duration 3.134667 s.
  static const Duration seeYouNextTimeDur = Duration(milliseconds: 3135);

  // —— Path 3 Letter س intro (GamePlay2). Durations from `afinfo`. ——

  static const String thisIsLetterSa = 'assets/GamePlay2/ThisIsLetterSA.m4a';
  static const String letterSaSaysSa = 'assets/GamePlay2/LetterSaSaysSA.m4a';
  static const String letterSa = 'assets/GamePlay2/LetterSA.m4a';
  static const String justLikeSamaka = 'assets/GamePlay2/JustLikeSamaka.m4a';

  /// `afinfo` estimated duration 2.516 s.
  static const Duration thisIsLetterSaDur = Duration(milliseconds: 2516);

  /// `afinfo` estimated duration 2.324 s.
  static const Duration letterSaSaysSaDur = Duration(milliseconds: 2324);

  /// Energy peak of the final spoken "SA" inside [letterSaSaysSa] (~2.02 s).
  static const Duration letterSaSaysFinalSaAt = Duration(milliseconds: 2020);

  /// `afinfo` estimated duration 1.001 s.
  static const Duration letterSaDur = Duration(milliseconds: 1001);

  /// `afinfo` estimated duration 1.727 s.
  static const Duration justLikeSamakaDur = Duration(milliseconds: 1727);
}

/// Thaloob Run gameplay audio (GamePlay1). Durations measured with `afinfo`.
///
/// Footsteps ship as `.mp3` (there is no `FootSteps.m4a` in the pack).
abstract final class RunnerAudio {
  static const String letterRa = IntroAudio.letterRa;
  static const String backgroundMusic = 'assets/GamePlay1/BackGroundMusic.m4a';
  static const String footSteps = 'assets/GamePlay1/FootSteps.mp3';

  static const Duration letterRaDur = IntroAudio.letterRaDur;

  /// `afinfo` estimated duration 69.844 s — looped as bed music.
  static const Duration backgroundMusicDur = Duration(milliseconds: 69844);

  /// `afinfo` estimated duration 1.992 s — triggered per foot plant, not looped.
  static const Duration footStepsDur = Duration(milliseconds: 1992);
}

/// Letter س balloon game (GamePlay3) sound effects.
abstract final class BalloonAudio {
  /// Balloon burst (0.53 s), played on every pop.
  static const String pop = 'assets/GamePlay3/floraphonic-balloon-pop-2-190091.mp3';
}

/// Offline audio manager (audioplayers). No synth / no speechSynthesis.
///
/// Session-scoped flags live here (process memory) so destroyed/recreated
/// screens cannot reset once-per-session playback.
class AudioManager {
  AudioManager._() {
    // `--dart-define=AUDIO_DEBUG=1`: the audio plugin's own log (item
    // prepare / ready / errors) for device diagnosis. Off by default.
    if (const String.fromEnvironment('AUDIO_DEBUG') == '1') {
      AudioLogger.logLevel = AudioLogLevel.info;
    }
  }
  static final AudioManager instance = AudioManager._();

  AudioPlayer? _ui;
  AudioPlayer? _vo;
  AudioPlayer? _bed;
  /// Independent runner channels — must not steal the adventure bed or intro VO.
  AudioPlayer? _runMusic;
  AudioPlayer? _runFoot;
  AudioPlayer? _runFx;

  /// Small pool for balloon pops, so quick taps can overlap instead of
  /// cutting each other off.
  final List<AudioPlayer?> _pops = List<AudioPlayer?>.filled(3, null);
  int _popNext = 0;
  bool _enabled = true;
  bool get enabled => _enabled;

  /// When the last letter / voice recording was started.
  DateTime? _voiceStartedAt;

  /// True if a letter or voice recording started within [window]: character
  /// foley stays quiet then, so no effect ever covers a pronunciation.
  bool voiceStartedWithin(Duration window) {
    final DateTime? t = _voiceStartedAt;
    return t != null && DateTime.now().difference(t) < window;
  }

  /// In-memory only — resets when the process dies, never persisted.
  bool _adventureOpenPlayedThisSession = false;

  bool get adventureOpenPlayedThisSession => _adventureOpenPlayedThisSession;

  /// How many times [playAdventureOpenOnce] actually started playback.
  @visibleForTesting
  int adventureOpenPlayCount = 0;

  /// Runner bed started for the current gameplay session (not per update).
  bool _runnerMusicActive = false;
  bool _runnerMusicPaused = false;
  bool _runnerFootBusy = false;

  /// How many times [startRunnerMusic] actually started the bed this process.
  @visibleForTesting
  int runnerMusicStartCount = 0;

  /// How many times [playRunnerLetterRa] started LetterRA.
  @visibleForTesting
  int runnerLetterPlayCount = 0;

  /// How many times [playRunnerFootstep] started the footstep clip.
  @visibleForTesting
  int runnerFootPlayCount = 0;

  /// How many times [playBalloonPop] started the pop clip.
  @visibleForTesting
  int balloonPopPlayCount = 0;

  /// When set, adventure asset I/O is skipped (unit / widget tests).
  @visibleForTesting
  Future<void> Function(String assetPath)? debugAdventurePlayHook;

  /// When set, intro voice I/O is skipped and this future gates completion.
  @visibleForTesting
  Future<void> Function(String assetPath)? debugVoicePlayHook;

  /// When set, runner music / foot / letter I/O is skipped (unit tests).
  @visibleForTesting
  Future<void> Function(String assetPath, String channel)? debugRunnerPlayHook;

  /// When set, [playPack] I/O is skipped and the path is reported (tests
  /// that audit everything a child can hear).
  @visibleForTesting
  void Function(String assetPath)? debugPackPlayHook;

  /// True while tests have stubbed the game-audio I/O ([debugRunnerPlayHook]);
  /// other game channels (e.g. SfxBank) skip real players too.
  bool get ioStubbed => debugRunnerPlayHook != null;

  /// When true with [debugRunnerPlayHook], leave the footstep busy gate set so
  /// overlap can be asserted without real player I/O.
  @visibleForTesting
  bool debugHoldFootBusy = false;

  int _voiceToken = 0;

  /// Runs from the moment the current intro-voice line really starts
  /// playing (after the player has started) until it ends.
  final Stopwatch _voiceClock = Stopwatch();
  String? _voicePath;

  /// How long [path] has actually been audible, or null if it isn't playing
  /// (lets a game keep a character's mouth in time with the recording).
  Duration? voiceElapsed(String path) => _voicePath == path && _voiceClock.isRunning ? _voiceClock.elapsed : null;

  /// UI effects (all CC0, credited where they live). `uiGiggle` is a
  /// sparkle stand-in: a real Thaloub giggle is a vocal recording that needs
  /// approval (see docs/mvp_completion_checklist.md).
  static const Map<UiSfx, String> assetPaths = <UiSfx, String>{
    UiSfx.uiPop: 'assets/audio/paint_sfx/paint_select_pop.m4a',
    UiSfx.uiGiggle: 'assets/audio/thaloub_sfx/fox_sparkle.m4a',
    UiSfx.uiNope: 'assets/audio/ma_sfx/ma_wrong_cube.m4a',
    UiSfx.uiGo: 'assets/audio/join_sfx/join_whoosh.m4a',
  };

  /// UI effects sit well below speech (PDF p27: SFX quieter than voice).
  static const double uiVolume = 0.55;

  AudioPlayer get _uiPlayer => _ui ??= AudioPlayer();

  /// UI effects rotate over a small pool: two cues fired together (e.g.
  /// `uiGo` + `uiPop` on a launch) must not cancel each other on one iOS
  /// player (the second `play` resets the first while it is preparing).
  final List<AudioPlayer?> _uiPool = List<AudioPlayer?>.filled(3, null);
  int _uiNext = 0;
  AudioPlayer get _voPlayer => _vo ??= AudioPlayer();
  AudioPlayer get _bedPlayer => _bed ??= AudioPlayer();
  AudioPlayer get _runMusicPlayer => _runMusic ??= AudioPlayer();
  AudioPlayer get _runFootPlayer => _runFoot ??= AudioPlayer();
  AudioPlayer get _runFxPlayer => _runFx ??= AudioPlayer();

  void setEnabled(bool on) {
    _enabled = on;
    if (!on) {
      unawaitedStop();
    }
  }

  void toggle() {
    setEnabled(!_enabled);
  }

  void unawaitedStop() {
    _safeStop(_ui);
    for (final AudioPlayer? p in _uiPool) {
      _safeStop(p);
    }
    _safeStop(_vo);
    _safeStop(_bed);
    stopRunnerAudio();
  }

  void _safeStop(AudioPlayer? player) {
    if (player == null) {
      return;
    }
    unawaited(() async {
      try {
        await player.stop();
      } catch (e) {
        debugPrint('[AudioManager] stop failed: $e');
      }
    }());
  }

  String _assetSourcePath(String assetPath) =>
      assetPath.replaceFirst('assets/', '');

  /// Starts looping background music once per runner session.
  ///
  /// Repeated calls while already active are no-ops. Does not touch the
  /// adventure bed, intro voice, UI, or footstep players. [volume] is set on
  /// every start (so a quieter mix in one game never leaks into the next).
  Future<void> startRunnerMusic({double volume = 1}) async {
    if (!_enabled) {
      return;
    }
    if (_runnerMusicActive) {
      return;
    }
    _runnerMusicActive = true;
    _runnerMusicPaused = false;
    runnerMusicStartCount++;
    _runnerMusicVolume = volume;
    const String path = RunnerAudio.backgroundMusic;
    debugPrint('[AudioManager] runner music → $path');
    try {
      if (debugRunnerPlayHook != null) {
        await debugRunnerPlayHook!(path, 'music');
        return;
      }
      await _runMusicPlayer.setReleaseMode(ReleaseMode.loop);
      await _runMusicPlayer.play(AssetSource(_assetSourcePath(path)), volume: volume);
    } catch (e) {
      debugPrint('[AudioManager] runner music failed: $e');
    }
  }

  double _runnerMusicVolume = 1;

  /// Last volume applied to the runner bed (tests and mixing).
  double get runnerMusicVolume => _runnerMusicVolume;

  /// Paths handed to [preload] (tests and logs).
  @visibleForTesting
  final List<String> preloaded = <String>[];

  /// When set, [preload] I/O is replaced (tests: slow or failing storage).
  @visibleForTesting
  Future<void> Function(List<String> assetPaths)? debugPreloadHook;

  /// Loads [assetPaths] into the audio cache before an audio-sensitive
  /// activity (PDF p27: preload before the interaction). Never blocks longer
  /// than [timeout] and never throws: a file that fails here still loads on
  /// demand when played, so the session cannot freeze.
  Future<bool> preload(Iterable<String> assetPaths, {Duration timeout = const Duration(milliseconds: 1500)}) async {
    final List<String> paths = assetPaths.toSet().toList();
    preloaded.addAll(paths);
    if (paths.isEmpty || (!_enabled && debugPreloadHook == null)) {
      return true;
    }
    try {
      final Future<void> work = debugPreloadHook != null
          ? debugPreloadHook!(paths)
          : AudioCache.instance.loadAll(<String>[for (final String p in paths) p.replaceFirst('assets/', '')]);
      bool done = false;
      await Future.any(<Future<void>>[work.then((_) => done = true), Future<void>.delayed(timeout)]);
      if (!done) {
        debugPrint('[AudioManager] preload timed out after ${timeout.inMilliseconds} ms; files load on demand');
      }
      return done;
    } catch (e) {
      debugPrint('[AudioManager] preload failed ($e); files load on demand');
      return false;
    }
  }

  /// The shared music bed's level while educational speech (a voice line or
  /// a letter recording) is audible (PDF p27: music ducks under speech).
  static const double musicDuckedUnderSpeech = .45;

  /// Retargets the runner bed's volume (e.g. ducking under a voice line).
  void setRunnerMusicVolume(double volume) {
    final double v = volume.clamp(0.0, 1.0);
    if (!_runnerMusicActive || (v - _runnerMusicVolume).abs() < .01) {
      return;
    }
    _runnerMusicVolume = v;
    if (debugRunnerPlayHook != null) {
      return;
    }
    unawaited(() async {
      try {
        await _runMusicPlayer.setVolume(v);
      } catch (e) {
        debugPrint('[AudioManager] runner music volume failed: $e');
      }
    }());
  }

  Future<void> pauseRunnerMusic() async {
    if (!_runnerMusicActive || _runnerMusicPaused) {
      return;
    }
    _runnerMusicPaused = true;
    if (debugRunnerPlayHook != null) {
      return;
    }
    try {
      await _runMusicPlayer.pause();
    } catch (e) {
      debugPrint('[AudioManager] runner music pause failed: $e');
    }
  }

  Future<void> resumeRunnerMusic() async {
    if (!_enabled || !_runnerMusicActive || !_runnerMusicPaused) {
      return;
    }
    _runnerMusicPaused = false;
    if (debugRunnerPlayHook != null) {
      return;
    }
    try {
      await _runMusicPlayer.resume();
    } catch (e) {
      debugPrint('[AudioManager] runner music resume failed: $e');
    }
  }

  /// One-shot LetterRA on a confirmed glowing-letter collect.
  Future<void> playRunnerLetterRa() async {
    if (!_enabled) {
      return;
    }
    runnerLetterPlayCount++;
    _voiceStartedAt = DateTime.now();
    const String path = RunnerAudio.letterRa;
    debugPrint('[AudioManager] runner letter → $path');
    try {
      if (debugRunnerPlayHook != null) {
        await debugRunnerPlayHook!(path, 'letter');
        return;
      }
      await _runFxPlayer.stop();
      await _runFxPlayer.play(AssetSource(_assetSourcePath(path)));
    } catch (e) {
      debugPrint('[AudioManager] runner letter failed: $e');
    }
  }

  /// Plays one footstep. Skips if a previous plant is still busy so clips
  /// never stack. Callers drive cadence from the run pose phase.
  Future<void> playRunnerFootstep() async {
    if (!_enabled || _runnerFootBusy) {
      return;
    }
    _runnerFootBusy = true;
    runnerFootPlayCount++;
    const String path = RunnerAudio.footSteps;
    try {
      if (debugRunnerPlayHook != null) {
        // Do not await: unit tests fire many plants in one sync loop and must
        // not leave `_runnerFootBusy` stuck across frames.
        unawaited(debugRunnerPlayHook!(path, 'foot'));
        if (!debugHoldFootBusy) {
          _runnerFootBusy = false;
        }
        return;
      }
      await _runFootPlayer.stop();
      unawaited(() async {
        try {
          await _runFootPlayer.play(AssetSource(_assetSourcePath(path)));
        } catch (e) {
          debugPrint('[AudioManager] runner foot failed: $e');
          _runnerFootBusy = false;
        }
      }());
      // Cadence is ~0.28–0.35 s; free the slot so the next plant can restart.
      Future<void>.delayed(const Duration(milliseconds: 220), () {
        _runnerFootBusy = false;
      });
    } catch (e) {
      _runnerFootBusy = false;
      debugPrint('[AudioManager] runner foot failed: $e');
    }
  }

  /// One balloon burst. Rotates through a small pool of players so rapid
  /// pops overlap naturally; independent of the voice and music channels.
  Future<void> playBalloonPop() async {
    if (!_enabled) {
      return;
    }
    balloonPopPlayCount++;
    const String path = BalloonAudio.pop;
    try {
      if (debugRunnerPlayHook != null) {
        unawaited(debugRunnerPlayHook!(path, 'pop'));
        return;
      }
      final int i = _popNext;
      _popNext = (_popNext + 1) % _pops.length;
      final AudioPlayer p = _pops[i] ??= AudioPlayer();
      await p.stop();
      await p.play(AssetSource(_assetSourcePath(path)));
    } catch (e) {
      debugPrint('[AudioManager] balloon pop failed: $e');
    }
  }

  /// Stops any balloon pops still ringing (leaving the game).
  void stopBalloonPops() {
    for (final AudioPlayer? p in _pops) {
      _safeStop(p);
    }
  }

  void stopRunnerFootsteps() {
    _runnerFootBusy = false;
    _safeStop(_runFoot);
  }

  /// Stops every runner channel. Safe to call from dispose / exit.
  void stopRunnerAudio() {
    _runnerMusicActive = false;
    _runnerMusicPaused = false;
    _runnerFootBusy = false;
    _safeStop(_runMusic);
    _safeStop(_runFoot);
    _safeStop(_runFx);
  }

  @visibleForTesting
  bool get runnerMusicActiveForTest => _runnerMusicActive;

  @visibleForTesting
  bool get runnerMusicPausedForTest => _runnerMusicPaused;

  /// Plays a named UI event if unmuted.
  Future<void> play(UiSfx event) async {
    if (!_enabled) {
      return;
    }
    final String path = assetPaths[event]!;
    debugPrint('[AudioManager] play $event → $path');
    try {
      final int i = _uiNext;
      _uiNext = (_uiNext + 1) % _uiPool.length;
      final AudioPlayer p = _uiPool[i] ??= AudioPlayer();
      await p.play(AssetSource(path.replaceFirst('assets/', '')), volume: uiVolume);
    } catch (e) {
      debugPrint('[AudioManager] UI play failed: $e');
    }
  }

  /// Plays a pack asset (path includes `assets/` prefix). UNVERIFIED clips.
  Future<void> playPack(String assetPath, {bool voice = true}) async {
    if (!_enabled) {
      return;
    }
    if (voice) {
      _voiceStartedAt = DateTime.now();
    }
    debugPrint('[AudioManager] pack → $assetPath (UNVERIFIED)');
    if (debugPackPlayHook != null) {
      debugPackPlayHook!(assetPath);
      return;
    }
    try {
      final AudioPlayer player = voice ? _voPlayer : _uiPlayer;
      await player.play(AssetSource(assetPath.replaceFirst('assets/', '')));
    } catch (e) {
      debugPrint('[AudioManager] pack play failed: $e');
    }
  }

  /// Adventure Path opening audio — at most once per app process session.
  ///
  /// Marks the session flag **before** awaiting I/O so rapid rebuilds /
  /// re-entries cannot start a second play.
  Future<void> playAdventureOpenOnce() async {
    if (!_enabled) {
      debugPrint('[AudioManager] adventure open skipped (muted)');
      return;
    }
    if (_adventureOpenPlayedThisSession) {
      debugPrint('[AudioManager] adventure open skipped (already played)');
      return;
    }
    _adventureOpenPlayedThisSession = true;
    adventureOpenPlayCount++;
    const String path = PackAudio.adventureOpen;
    debugPrint('[AudioManager] adventure open → $path');
    try {
      if (debugAdventurePlayHook != null) {
        await debugAdventurePlayHook!(path);
        return;
      }
      await _bedPlayer.play(AssetSource(path.replaceFirst('assets/', '')));
    } catch (e) {
      debugPrint('[AudioManager] adventure open failed: $e');
    }
  }

  /// Plays one intro voice clip and completes when it finishes, fails, or
  /// [fallback] elapses — whichever comes first. A later call supersedes the
  /// previous wait so two voice lines never overlap.
  ///
  /// Returns false when a newer call replaced this one.
  Future<bool> playIntroVoice(
    String assetPath, {
    required Duration fallback,
  }) async {
    final int token = ++_voiceToken;
    _voiceStartedAt = DateTime.now();
    if (debugVoicePlayHook != null) {
      try {
        await debugVoicePlayHook!(assetPath);
      } catch (e) {
        debugPrint('[AudioManager] intro voice hook failed: $e');
      }
      return token == _voiceToken;
    }
    if (!_enabled) {
      await Future<void>.delayed(fallback);
      return token == _voiceToken;
    }
    final Completer<void> done = Completer<void>();
    final Stopwatch sw = Stopwatch()..start();
    // Safety net only, for a missing completion event. It is armed from the
    // moment playback has actually started (a player that starts late, e.g.
    // while other players are being created, must not lose its tail to the
    // next line), with a generous margin; before that a wider guard covers a
    // play() that never returns.
    Timer? timer;
    void arm(Duration d) {
      timer?.cancel();
      timer = Timer(d, () {
        if (!done.isCompleted) {
          if (kDebugMode) {
            debugPrint('[AudioManager] voice $assetPath: no completion event, fallback after ${sw.elapsedMilliseconds} ms');
          }
          done.complete();
        }
      });
    }

    arm(fallback + const Duration(seconds: 4));
    StreamSubscription<void>? sub;
    void listen(AudioPlayer player) {
      sub = player.onPlayerComplete.listen((_) {
        if (token == _voiceToken && !done.isCompleted) {
          if (kDebugMode) {
            debugPrint('[AudioManager] voice $assetPath finished after ${sw.elapsedMilliseconds} ms');
          }
          done.complete();
        }
      });
    }

    try {
      listen(_voPlayer);
      // A stop() / play() that never returns must not hang the caller: the
      // guard timer completes [done], which also ends these waits.
      await Future.any(<Future<void>>[_voPlayer.stop(), done.future]);
      if (token != _voiceToken) {
        return false;
      }
      if (done.isCompleted) {
        return true;
      }
      final AssetSource src = AssetSource(assetPath.replaceFirst('assets/', ''));
      // On a real iPhone a `play` can stall for good: the plugin's "item
      // ready" wait is dropped (log: "setUpPlayerItemStatusObservation leaked
      // its continuation") and nothing is heard until the safety timer — a
      // letter such as سَ was skipped in silence. A local file starts in a
      // few hundred ms at most: if this one has not started by
      // [voiceStartGuard], the stuck player is dropped and the line is
      // played again, from the start, on a fresh player.
      bool started = false;
      final Completer<void> late = Completer<void>();
      final Timer guard = Timer(voiceStartGuard, () {
        if (!late.isCompleted) {
          late.complete();
        }
      });
      await Future.any(<Future<void>>[
        _voPlayer.play(src).then((_) => started = true),
        done.future,
        late.future,
      ]);
      guard.cancel();
      if (!started && !done.isCompleted && token == _voiceToken) {
        voiceRetryCount++;
        debugPrint('[AudioManager] voice $assetPath did not start within ${voiceStartGuard.inMilliseconds} ms; replaying it on a fresh player');
        final AudioPlayer stuck = _voPlayer;
        _vo = null;
        await sub?.cancel();
        unawaited(stuck.dispose().catchError((Object _) {}));
        listen(_voPlayer);
        await Future.any(<Future<void>>[_voPlayer.play(src), done.future]);
      }
      if (done.isCompleted) {
        return token == _voiceToken;
      }
      if (kDebugMode && sw.elapsedMilliseconds > 150) {
        debugPrint('[AudioManager] voice $assetPath started ${sw.elapsedMilliseconds} ms late');
      }
      sw.reset();
      _voicePath = assetPath;
      _voiceClock
        ..reset()
        ..start();
      if (!done.isCompleted) {
        arm(fallback + const Duration(milliseconds: 1200));
      }
      await done.future;
      return token == _voiceToken;
    } catch (e) {
      debugPrint('[AudioManager] intro voice failed: $e');
      return token == _voiceToken;
    } finally {
      timer?.cancel();
      await sub?.cancel();
      if (_voicePath == assetPath && token == _voiceToken) {
        _voiceClock.stop();
        _voicePath = null;
      }
    }
  }

  /// How long a voice line may take to start before it is replayed on a
  /// fresh player (see [playIntroVoice]).
  static const Duration voiceStartGuard = Duration(milliseconds: 900);

  /// Voice lines that had to be replayed on a fresh player (logs, tests).
  int voiceRetryCount = 0;

  /// Stops the intro voice and drops its completion wait.
  ///
  /// A later [playIntroVoice] still works. The adventure bed is left alone.
  void cancelIntroVoice() {
    _voiceToken++;
    _voiceClock.stop();
    _voicePath = null;
    _safeStop(_vo);
  }

  /// Test-only: clear session flags as if the process restarted.
  @visibleForTesting
  void resetSessionForTest() {
    _voiceStartedAt = null;
    _vo = null;
    voiceRetryCount = 0;
    _adventureOpenPlayedThisSession = false;
    adventureOpenPlayCount = 0;
    runnerMusicStartCount = 0;
    runnerLetterPlayCount = 0;
    runnerFootPlayCount = 0;
    balloonPopPlayCount = 0;
    debugAdventurePlayHook = null;
    debugVoicePlayHook = null;
    debugPackPlayHook = null;
    debugPreloadHook = null;
    preloaded.clear();
    debugRunnerPlayHook = null;
    debugHoldFootBusy = false;
    _voiceToken++;
    unawaitedStop();
  }
}
