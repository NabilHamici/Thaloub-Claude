import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../../character/thaloub_actor/thaloub_actor_component.dart';
import '../../core/audio/audio_manager.dart';
import '../common/content_policy.dart';
import '../common/design_camera.dart';
import '../common/exit_guard.dart';
import '../thaloob_run/thaloob_run_game.dart';
import 'clip_constants.dart';
import 'clip_easing.dart';
import 'clip_particles.dart';
import 'clip_scene_paint.dart';

/// Audio-driven Step 1 intro, scenes 1–4.
enum IntroPhase {
  idle,
  scene1Walk,
  scene1Present,
  slideTo2,
  scene2Says,
  scene2Gap,
  scene2Letter,
  slideTo3,
  scene3Enter,
  scene3Voice,
  scene3Hold,
  slideTo4,
  scene4Turn,
  scene4Letter,
  scene4Success,
  slideOut,
}

/// S1 letter intro. Scenes 1–3 are unchanged. Scene 4 is the your-turn beat,
/// one more رَ, the HTML success, then the same colour-band wipe out.
///
/// Progression waits for each voice clip to finish. Wipes never run during
/// speech. [onComplete] runs only after the exit wipe.
class RaClipGame extends FlameGame with TapCallbacks {
  /// The home button needs a second tap (PDF p5: no accidental exit).
  final ExitGuard exitGuard = ExitGuard();

  RaClipGame({
    this.onComplete,
    this.onHome,
    this.reduceMotion = false,
  });

  final RaGameCallback? onComplete;
  final RaGameCallback? onHome;
  final bool reduceMotion;

  /// Thaloub: the studio rig and actor (face rig, bending body, stepped
  /// springs, performances). Stepped from [update], never by Flame.
  final ThaloubActorComponent thaloob = ThaloubActorComponent()
    // Thaloub's own sounds: run-in steps, the trip and fall, landings,
    // dizzy stars, celebration (silent while any voice line plays).
    ..enableFoley(steps: true);
  final ClipCam cam = ClipCam();
  final ClipParticles particles = ClipParticles();
  final math.Random _rng = math.Random();

  bool started = false;
  double clipT = 0;
  final Set<int> fired = <int>{};
  bool finishing = false;
  bool finalOn = false;
  double finalT0 = 0;
  bool finalWent = false;
  double stingerQ = -1;

  /// Live intro (audio-driven). Legacy [seek] leaves this false.
  bool directorLive = false;
  IntroPhase phase = IntroPhase.idle;
  int scene = 1;
  int slideFrom = 1;
  int slideTo = 2;
  double stageShift = 0;
  double decorT = 0;
  double walkT = 0;
  double presentT = 0;
  double slideT = 0;
  double gapT = 0;
  double enterT = 0;
  double holdT = 0;
  double voiceT = 0;

  /// Seconds since the HTML success beat started. Negative before it.
  double successT = -1;

  /// Seconds since the current voice clip started. Negative before any voice.
  /// Drives [htmlLetterPulseScale]. Reset in [_requestVoice], never on a timer
  /// that can fire during the walk.
  double pulseT = -1;
  int letterRep = 0;
  bool voiceBusy = false;
  bool voiceDone = false;
  bool slideSwapped = false;
  final List<String> voiceLog = <String>[];

  static const double walkDur = 2.6;
  static const double presentMin = 1.35;

  /// HTML stinger wipe (`q` from 0 to 1.2 at 1/0.6 per second) = 0.72 s.
  static const double slideDur = HtmlStinger.duration;
  static const double gapDur = 0.32;
  static const double scene3EnterDur = 0.55;

  /// Readable pause on رَسَمَ after its line, then the wipe into scene 4.
  static const double scene3HoldDur = 1.0;

  /// HTML ring is visible while `0 < u < 1`. The bump has decayed by then.
  static const double htmlPulseDur = 1.0;

  /// HTML cheer hop runs from the success beat for 1.2 s (`14.4` to `15.6`).
  static const double successJumpDur = 1.2;

  /// Shot 4 places Thaloub at x=330 and the letter at x=880 on the 1280 stage.
  static const double scene4FoxFrac = 330 / 1280;
  static const double scene4LetterFrac = 880 / 1280;

  /// HTML hero gain `1+.12*bump`. Word letter uses `1+.18*bump`.
  static const double heroPulseGain = 0.12;
  static const double wordPulseGain = 0.18;

  int _voiceSeq = 0;
  bool _cheered = false;
  bool _cheeredPerf = false;
  bool _goodbyeStarted = false;

  /// Shared HTML bump. Scene 3 passes [wordPulseGain]; scenes 1 and 2 use
  /// [heroPulseGain]. Same function either way.
  double pulseScaleForScene(int which) {
    if (pulseT < 0) {
      return 1;
    }
    final double gain = which == 3 ? wordPulseGain : heroPulseGain;
    return htmlLetterPulseScale(pulseT, 0, gain);
  }

  /// HTML ring clock: visible while `0 < u < 1`.
  double get pulseRingU => (pulseT > 0 && pulseT < 1) ? pulseT : -1;

  int shotOf(double t) {
    if (t < ClipConst.cuts[0]) {
      return 1;
    }
    if (t < ClipConst.cuts[1]) {
      return 2;
    }
    if (t < ClipConst.cuts[2]) {
      return 3;
    }
    return 4;
  }

  /// Same expand-width stage as the runner (logicalW / zoom).
  double worldWidth = 1280;
  double worldHeight = 720;
  Vector2 logicalCanvas = Vector2(1280, 720);

  double get midX => worldWidth * 0.5;

  @override
  Color backgroundColor() => const Color(0xFFFFF7E6);

  @override
  Future<void> onLoad() async {
    if (hasLayout) {
      logicalCanvas = canvasSize.clone();
      applyRunnerCamera(this, canvasSize);
    } else {
      applyRunnerCamera(this, logicalCanvas);
    }
    _syncWorld();
    // Under `world` so viewfinder.zoom applies once (same as the runner).
    await world.add(_BackdropLayer(this)..priority = -20);
    final _CamWorld camWorld = _CamWorld(this)..priority = 0;
    await world.add(camWorld);
    await camWorld.add(_CamDecor(this)..priority = -5);
    await camWorld.add(thaloob..priority = 0);
    await camWorld.add(_ParticleLayer(this)..priority = 5);
    await world.add(_UiLayer(this)..priority = 20);
    await world.add(_StingerLayer(this)..priority = 40);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    logicalCanvas = size.clone();
    applyRunnerCamera(this, size);
    _syncWorld();
  }

  void _syncWorld() {
    final double z = camera.viewfinder.zoom;
    if (z > 0 && logicalCanvas.x > 1) {
      worldWidth = logicalCanvas.x / z;
      worldHeight = logicalCanvas.y / z;
    }
  }

  void start() {
    if (started) {
      return;
    }
    started = true;
    directorLive = true;
    phase = IntroPhase.scene1Walk;
    scene = 1;
    walkT = 0;
    presentT = 0;
    letterRep = 0;
    holdT = 0;
    successT = -1;
    _cheered = false;
    _cheeredPerf = false;
    _goodbyeStarted = false;
    voiceDone = false;
    voiceBusy = false;
    pulseT = -1;
    slideSwapped = false;
    voiceLog.clear();
    stingerQ = 0;
    particles.clear();
    // Thaloub runs in from off-stage right (side view, facing left) and
    // performs the entrance. The letter and the first voice line wait for
    // the entrance's `wave` cue (stopped, facing the child, waving).
    thaloob.actor.reset();
    thaloob.fx.clear();
    thaloob.place(_foxStartX, view: 'side', facingDir: -1);
    thaloob.homeWorldX = _restX(1);
    _markLetter(1);
    thaloob.actor.loco.v = -kScene1RunSpeed;
    thaloob.play('scene1Entrance');
  }

  /// Just off-stage right, so he is already running when he appears.
  double get _foxStartX => worldWidth + 150;

  /// Stage px/s (studio space) he enters at: the full run.
  static const double kScene1RunSpeed = 440;

  /// Safety net: the letter and voice never wait longer than this for the
  /// entrance `wave` cue.
  static const double entranceMax = 12;

  /// World position of the thing each scene is about (where he looks and
  /// points).
  Offset _letterWorld(int which) => switch (which) {
        2 => Offset(worldWidth * 0.42, 330),
        3 => Offset(worldWidth * 0.40, 330),
        4 => Offset(_scene4LetterX, 330),
        _ => Offset(worldWidth * 0.38, 340),
      };

  void _markLetter(int which) => thaloob.mark('letter', _letterWorld(which));

  double _restX(int which) {
    switch (which) {
      case 2:
        return worldWidth * 0.72;
      case 3:
        return worldWidth * 0.74;
      case 4:
        return worldWidth * scene4FoxFrac;
      default:
        return worldWidth * 0.70;
    }
  }

  double get _scene4LetterX => worldWidth * scene4LetterFrac;

  void _requestVoice(String path, Duration fallback, {bool armPulse = true}) {
    if (voiceBusy) {
      return;
    }
    voiceBusy = true;
    voiceDone = false;
    voiceT = 0;
    pulseT = armPulse ? 0 : -1;
    final int token = ++_voiceSeq;
    voiceLog.add(path);
    unawaited(() async {
      try {
        await AudioManager.instance.playIntroVoice(path, fallback: fallback);
      } catch (e) {
        debugPrint('[RaClip] voice error: $e');
      }
      if (token != _voiceSeq) {
        return;
      }
      voiceBusy = false;
      voiceDone = true;
    }());
  }

  void _beginSlide(int next) {
    slideFrom = scene;
    slideTo = next;
    slideT = 0;
    stageShift = 0;
    slideSwapped = false;
    stingerQ = 0;
    phase = switch (next) {
      2 => IntroPhase.slideTo2,
      3 => IntroPhase.slideTo3,
      4 => IntroPhase.slideTo4,
      _ => IntroPhase.slideOut,
    };
  }

  void _swapUnderStinger() {
    if (slideSwapped) {
      return;
    }
    slideSwapped = true;
    if (slideTo <= 0) {
      return;
    }
    scene = slideTo;
    // Cut under the band: he is already on his new mark, facing the child.
    thaloob.place(_restX(scene));
    _markLetter(scene);
    if (scene == 2) {
      thaloob.play('attentive');
    } else if (scene == 3) {
      thaloob.play('anticipate');
    } else if (scene == 4) {
      thaloob.play('listening');
    }
  }

  void _finishSlide() {
    _swapUnderStinger();
    stageShift = 0;
    stingerQ = -1;
    if (phase == IntroPhase.slideOut) {
      finishing = true;
      onComplete?.call();
      return;
    }
    if (scene == 2) {
      phase = IntroPhase.scene2Says;
      letterRep = 0;
      _requestVoice(IntroAudio.saysRa, IntroAudio.saysRaDur);
      thaloob.play('explain');
      return;
    }
    if (scene == 3) {
      phase = IntroPhase.scene3Enter;
      enterT = 0;
      voiceDone = false;
      return;
    }
    phase = IntroPhase.scene4Turn;
    successT = -1;
    _cheeredPerf = false;
    _goodbyeStarted = false;
    thaloob.play('yourTurn');
    _requestVoice(
      IntroAudio.itsYourTurn,
      IntroAudio.itsYourTurnDur,
      armPulse: false,
    );
  }

  /// Scene 4 keeps Thaloub on his mark (he jumps for real when cheering).
  void _poseScene4({required bool cheer}) {
    _markLetter(4);
  }

  void _beginSuccess() {
    phase = IntroPhase.scene4Success;
    successT = 0;
    _cheeredPerf = false;
    _goodbyeStarted = false;
    _poseScene4(cheer: true);
    if (!_cheered) {
      _cheered = true;
      _successConfetti();
    }
    _requestVoice(
      IntroAudio.seeYouNextTime,
      IntroAudio.seeYouNextTimeDur,
      armPulse: false,
    );
  }

  void _successConfetti() {
    const List<Color> warm = <Color>[
      Color(0xFFFFC93C),
      Color(0xFF7B3FE4),
      Color(0xFF13A777),
      Color(0xFFFF7A18),
      Color(0xFFFF6FA8),
    ];
    const List<Color> cool = <Color>[
      Color(0xFFFFC93C),
      Color(0xFFFF6FA8),
      Color(0xFF52C8FF),
    ];
    particles.burst(_scene4LetterX, 330, warm, 36, 420, kind: 'conf');
    particles.burst(_restX(4), 380, cool, 24, 380, kind: 'conf');
  }

  /// Drops a voice wait so leaving the screen cannot complete a later phase.
  void cancelForExit() {
    _voiceSeq++;
    voiceBusy = false;
    voiceDone = false;
    AudioManager.instance.cancelIntroVoice();
  }

  @override
  void onRemove() {
    cancelForExit();
    super.onRemove();
  }

  /// Test/debug: jump timeline without waiting real time.
  void seek(double t) {
    started = true;
    clipT = t;
    fired
      ..clear()
      ..addAll(
        Iterable<int>.generate(kClipEvents.length)
            .where((int i) => kClipEvents[i].t < t),
      );
    finishing = false;
    finalOn = t >= 15.6;
    finalT0 = finalOn ? 0.4 : 0;
    finalWent = false;
    particles.clear();
    _updateCamera(t);
    _rigCue(t);
    _updateCutStinger(t);
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (!started) {
      return;
    }
    final Vector2 p = camera.globalToLocal(event.canvasPosition);
    final double z = camera.viewfinder.zoom <= 0 ? 1 : camera.viewfinder.zoom;
    final double hit = math.max(48, 56 / z);
    if (p.y < hit + 40 && p.x < hit + 40) {
      // Two taps within 2 s (the first only arms the button).
      if (!exitGuard.tap()) {
        return;
      }
      onHome?.call();
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!started || finishing) {
      return;
    }
    dt = math.min(0.05, dt);
    if (!directorLive) {
      _updateLegacy(dt);
      return;
    }
    if (reduceMotion) {
      dt *= 0.85;
    }
    decorT += dt;
    if (voiceBusy) {
      voiceT += dt;
    }
    if (pulseT >= 0) {
      pulseT += dt;
    }
    particles.update(dt);
    // Thaloub talks while a voice line plays, whatever he is acting.
    thaloob.speaking = voiceBusy;
    thaloob.advance(dt);
    switch (phase) {
      case IntroPhase.idle:
        return;
      case IntroPhase.scene1Walk:
        // The entrance performance moves him; the director only waits for
        // its `wave` cue (he has stopped, faces the child and is waving).
        walkT += dt;
        // Opening wipe, same `stg` as the later cuts. It finishes while he
        // is still off-stage / running in, before any voice.
        stingerQ = walkT * HtmlStinger.qPerSec;
        if (stingerQ >= HtmlStinger.qEnd) {
          stingerQ = -1;
        }
        if (thaloob.actor.cues.contains('wave') || walkT >= entranceMax) {
          phase = IntroPhase.scene1Present;
          presentT = 0;
          stingerQ = -1;
          // Letter appears now (see _paintScene) and the line starts.
          _requestVoice(
            IntroAudio.thisIsLetterRa,
            IntroAudio.thisIsLetterRaDur,
          );
        }
        break;
      case IntroPhase.scene1Present:
        presentT += dt;
        // The entrance script carries on: wave, then presents the letter,
        // then turns back to the child.
        if (voiceDone && presentT >= presentMin) {
          _beginSlide(2);
        }
        break;
      case IntroPhase.slideTo2:
      case IntroPhase.slideTo3:
      case IntroPhase.slideTo4:
      case IntroPhase.slideOut:
        if (phase == IntroPhase.slideOut) {
          successT += dt;
          _poseScene4(cheer: true);
        }
        slideT += dt;
        stageShift = 0;
        stingerQ = slideT * HtmlStinger.qPerSec;
        if (stingerQ >= HtmlStinger.swapQ) {
          _swapUnderStinger();
        }
        if (stingerQ >= HtmlStinger.qEnd) {
          _finishSlide();
        }
        break;
      case IntroPhase.scene2Says:
        if (voiceDone) {
          voiceDone = false;
          gapT = 0;
          thaloob.play('attentive');
          phase = IntroPhase.scene2Gap;
        }
        break;
      case IntroPhase.scene2Gap:
        gapT += dt;
        if (gapT >= gapDur && !voiceBusy) {
          if (letterRep < 3) {
            phase = IntroPhase.scene2Letter;
            _requestVoice(IntroAudio.letterRa, IntroAudio.letterRaDur);
            // Each "رَ" is acted differently: present, invite, cheer.
            thaloob.play('sayRa', letterRep);
          } else {
            // Scene 3 («… مِثْلَ رَسَمَ» over the word board) is an example
            // word: letters only at this stage (VOCAB-01; PDF p14: رَسَمَ is
            // not pronounced before it is measured). After the three «رَ»
            // the child's turn follows, as in the سَ and مَ intros.
            _beginSlide(kTeachExampleWords ? 3 : 4);
          }
        }
        break;
      case IntroPhase.scene2Letter:
        if (voiceDone) {
          voiceDone = false;
          letterRep++;
          gapT = 0;
          phase = IntroPhase.scene2Gap;
        }
        break;
      case IntroPhase.scene3Enter:
        enterT += dt;
        if (enterT >= scene3EnterDur && !voiceBusy && !voiceDone) {
          _requestVoice(
            IntroAudio.justLikeRacama,
            IntroAudio.justLikeRacamaDur,
          );
          // Surprise, the idea, points at the word, pleased.
          thaloob.play('discover');
          phase = IntroPhase.scene3Voice;
        }
        break;
      case IntroPhase.scene3Voice:
        if (voiceDone) {
          voiceDone = false;
          holdT = 0;
          phase = IntroPhase.scene3Hold;
        }
        break;
      case IntroPhase.scene3Hold:
        holdT += dt;
        if (holdT >= scene3HoldDur && !voiceBusy) {
          _beginSlide(4);
        }
        break;
      case IntroPhase.scene4Turn:
        _poseScene4(cheer: false);
        if (voiceDone && !voiceBusy) {
          voiceDone = false;
          phase = IntroPhase.scene4Letter;
          _requestVoice(IntroAudio.letterRa, IntroAudio.letterRaDur);
          // The child's turn: paw to his ear, listening hard.
          thaloob.play('earListen');
        }
        break;
      case IntroPhase.scene4Letter:
        _poseScene4(cheer: false);
        if (voiceDone && !voiceBusy && pulseT >= htmlPulseDur) {
          voiceDone = false;
          _beginSuccess();
        }
        break;
      case IntroPhase.scene4Success:
        successT += dt;
        _poseScene4(cheer: true);
        if (!_cheeredPerf) {
          _cheeredPerf = true;
          thaloob.actor.mood = 'attentive';
          thaloob.play('celebrate');
          particles.burst(
            _restX(4),
            480,
            const <Color>[
              Color(0xFFFFC93C),
              Color(0xFFFF6FA8),
              Color(0xFF52C8FF),
            ],
            12,
            200,
          );
        }
        // After the jumps, the goodbye wave.
        if (!thaloob.actor.busy && successT > 1.8 && !_goodbyeStarted) {
          _goodbyeStarted = true;
          thaloob.play('goodbye');
        }
        if (voiceDone && !voiceBusy) {
          voiceDone = false;
          _beginSlide(0);
        }
        break;
    }
  }

  void _updateLegacy(double dt) {
    if (reduceMotion) {
      dt *= 0.85;
    }
    if (finalOn) {
      finalT0 += dt;
      final double q = finalT0 / 0.75;
      stingerQ = q;
      if (q >= 0.5 && !finalWent) {
        finalWent = true;
      }
      if (q >= 1.0 && !finishing) {
        finishing = true;
        onComplete?.call();
      }
      particles.update(dt);
      return;
    }
    clipT += dt;
    thaloob.advance(dt);
    _updateCamera(clipT);
    _rigCue(clipT);
    _updateCutStinger(clipT);
    _dust(clipT, dt);
    particles.update(dt);
    for (int i = 0; i < kClipEvents.length; i++) {
      if (!fired.contains(i) && clipT >= kClipEvents[i].t) {
        fired.add(i);
        _fire(kClipEvents[i].kind);
      }
    }
  }

  /// Pose the director for frame grabs. Does not start audio.
  void debugPose(IntroPhase which, {double local = 1, double slideK = 0}) {
    started = true;
    directorLive = true;
    phase = which;
    voiceBusy = false;
    voiceDone = false;
    // Shape pop uses its own clock. A pulse still at t=0 must not hide
    // the studio shapes (they spring in just after 0.15s).
    final bool voiced = which == IntroPhase.scene1Present ||
        which == IntroPhase.scene2Says ||
        which == IntroPhase.scene2Letter ||
        which == IntroPhase.scene2Gap ||
        which == IntroPhase.scene3Voice ||
        which == IntroPhase.scene3Hold;
    decorT = voiced && local < 1.2 ? 2.4 : local;
    stageShift = 0;
    stingerQ = -1;
    pulseT = -1;
    switch (which) {
      case IntroPhase.scene1Walk:
        scene = 1;
        walkT = local;
        final double q = local * HtmlStinger.qPerSec;
        stingerQ = q >= HtmlStinger.qEnd ? -1 : q;
        _debugActor(1, null, local: local);
        break;
      case IntroPhase.scene1Present:
        scene = 1;
        presentT = local;
        pulseT = local;
        _debugActor(1, 'presentLetter', local: local);
        break;
      case IntroPhase.slideTo2:
        slideFrom = 1;
        slideTo = 2;
        stingerQ = slideK.clamp(0.0, 1.0) * HtmlStinger.qEnd;
        scene = stingerQ >= HtmlStinger.swapQ ? 2 : 1;
        _debugActor(scene, scene == 2 ? 'attentive' : 'presentLetter');
        break;
      case IntroPhase.scene2Says:
      case IntroPhase.scene2Letter:
      case IntroPhase.scene2Gap:
        scene = 2;
        pulseT = local;
        _debugActor(
          2,
          which == IntroPhase.scene2Says ? 'explain' : 'sayRa',
          local: local,
        );
        break;
      case IntroPhase.slideTo3:
        slideFrom = 2;
        slideTo = 3;
        stingerQ = slideK.clamp(0.0, 1.0) * HtmlStinger.qEnd;
        scene = stingerQ >= HtmlStinger.swapQ ? 3 : 2;
        _debugActor(scene, scene == 3 ? 'anticipate' : 'attentive');
        break;
      case IntroPhase.scene3Enter:
      case IntroPhase.scene3Voice:
      case IntroPhase.scene3Hold:
        scene = 3;
        enterT = which == IntroPhase.scene3Enter ? local : scene3EnterDur;
        if (which != IntroPhase.scene3Enter) {
          pulseT = local;
        }
        _debugActor(
          3,
          which == IntroPhase.scene3Enter ? 'anticipate' : 'discover',
          local: local,
        );
        break;
      case IntroPhase.slideTo4:
        slideFrom = 3;
        slideTo = 4;
        stingerQ = slideK.clamp(0.0, 1.0) * HtmlStinger.qEnd;
        scene = stingerQ >= HtmlStinger.swapQ ? 4 : 3;
        successT = -1;
        _debugActor(scene, scene == 4 ? 'listening' : 'proud');
        break;
      case IntroPhase.scene4Turn:
        scene = 4;
        successT = -1;
        pulseT = -1;
        decorT = 2.4;
        _debugActor(4, 'yourTurn', local: local);
        break;
      case IntroPhase.scene4Letter:
        scene = 4;
        successT = -1;
        pulseT = local;
        decorT = local < 1.2 ? 2.4 : local;
        _debugActor(4, 'earListen', local: local);
        break;
      case IntroPhase.scene4Success:
        scene = 4;
        successT = local;
        pulseT = -1;
        decorT = 2.4;
        _debugActor(4, 'celebrate', local: local);
        _seedSuccessParticles(local);
        break;
      case IntroPhase.slideOut:
        slideFrom = 4;
        slideTo = 0;
        scene = 4;
        successT = local;
        pulseT = -1;
        decorT = 2.4;
        stingerQ = slideK.clamp(0.0, 1.0) * HtmlStinger.qEnd;
        _debugActor(4, 'goodbye', local: local);
        break;
      case IntroPhase.idle:
        scene = 1;
    }
  }

  /// Frame grabs: put Thaloub on the scene mark, start [perf] and step it
  /// [local] seconds in. A null [perf] replays the scene 1 entrance.
  void _debugActor(int which, String? perf, {double local = 1}) {
    thaloob.actor.reset();
    thaloob.fx.clear();
    _markLetter(which);
    if (perf == null) {
      thaloob.place(_foxStartX, view: 'side', facingDir: -1);
      thaloob.homeWorldX = _restX(1);
      thaloob.actor.loco.v = -kScene1RunSpeed;
      thaloob.play('scene1Entrance');
    } else {
      thaloob.place(_restX(which));
      thaloob.play(perf, perf == 'sayRa' ? 0 : null);
    }
    thaloob.settle(local);
  }

  void _seedSuccessParticles(double age) {
    particles.clear();
    if (age < 0) {
      return;
    }
    _successConfetti();
    double left = age;
    while (left > 1e-6) {
      final double step = math.min(0.05, left);
      particles.update(step);
      left -= step;
    }
  }

  void renderDirector(Canvas canvas) {
    final ClipScenePaint paint = ClipScenePaint(canvas, stageW: worldWidth);
    _paintScene(paint, scene, 0);
  }

  void _paintScene(ClipScenePaint paint, int which, double ox) {
    if (which == 1) {
      if (phase == IntroPhase.scene1Walk) {
        return;
      }
      // Fully drawn before the voice, then the HTML bump while it plays.
      paint.introLetterAt(
        ox + worldWidth * 0.38,
        340,
        0.72,
        2.4,
        pulseScale: pulseScaleForScene(1),
        ringU: pulseRingU,
      );
      return;
    }
    if (which == 2) {
      paint.soundLetterAt(
        ox + worldWidth * 0.42,
        330,
        pulseScale: pulseScaleForScene(2),
        ringU: pulseRingU,
        blobBreath: 1 + 0.02 * math.sin(decorT * 2),
      );
      return;
    }
    if (which == 4) {
      final bool success = successT >= 0 &&
          phase != IntroPhase.scene4Turn &&
          phase != IntroPhase.scene4Letter;
      final double pulse = phase == IntroPhase.scene4Letter
          ? pulseScaleForScene(4)
          : (success
              ? htmlLetterPulseScale(successT, 0, heroPulseGain)
              : 1);
      final double ring = phase == IntroPhase.scene4Letter
          ? pulseRingU
          : (success && successT > 0 && successT < 1 ? successT : -1);
      paint.scene4Card(
        letterX: ox + _scene4LetterX,
        pulseScale: pulse,
        ringU: ring,
        rotationDeg: success ? htmlSuccessLetterRotation(successT) : 0,
        decorT: decorT,
        success: success,
        successU: success ? successT : 0,
      );
      return;
    }
    final double intro = phase == IntroPhase.scene3Enter
        ? (enterT / scene3EnterDur).clamp(0.0, 1.0)
        : 1.0;
    paint.exampleBoardAt(
      ox + worldWidth * 0.40,
      330,
      intro,
      leadScale: pulseScaleForScene(3),
      ringU: pulseRingU,
    );
  }

  void _updateCamera(double t) {
    final int sh = shotOf(t);
    double cx = 640;
    double cy = 360;
    double z = 1 + 0.04 * seg(t, 0, 5);
    if (sh == 2) {
      cx = 700 + 20 * seg(t, 5, 8.2);
      cy = 400 - 6 * seg(t, 5, 8.2);
      z = 1.3 + 0.06 * seg(t, 5, 8.2);
    }
    if (sh >= 3) {
      final double a = sh == 3 ? 8.2 : 11.6;
      final double b = sh == 3 ? 11.6 : 15.9;
      z = 1 + 0.025 * seg(t, a, b);
    }
    cam
      ..cx = cx
      ..cy = cy
      ..z = z;
  }

  void _updateCutStinger(double t) {
    double q = -1;
    for (final double c in ClipConst.cuts) {
      final double p = (t - (c - 0.3)) / 0.6;
      if (p > 0 && p < 1.2) {
        q = p;
      }
    }
    stingerQ = q;
  }

  void _dust(double t, double _) {
    if (shotOf(t) == 1 && t > 1.9 && t < 3.4 && _rng.nextDouble() < 0.5) {
      particles.burst(
        thaloob.worldX + 80,
        thaloob.worldGround - 6,
        const <Color>[Color(0xFFFFE2B8), Color(0xFFFFFFFF)],
        1,
        70,
        kind: 'puff',
      );
    }
  }

  void _fire(ClipEvKind kind) {
    switch (kind) {
      case ClipEvKind.whoosh:
        unawaited(AudioManager.instance.play(UiSfx.uiGo));
      case ClipEvKind.letter:
      case ClipEvKind.letterBurst:
        unawaited(AudioManager.instance.playPack(PackAudio.ltrRa));
        if (kind == ClipEvKind.letterBurst) {
          particles.burst(
            520,
            365,
            const <Color>[
              Color(0xFF7B3FE4),
              Color(0xFFB38AFF),
              Color(0xFFFFC93C),
            ],
            18,
            300,
          );
        }
      case ClipEvKind.letterOnly:
        unawaited(AudioManager.instance.playPack(PackAudio.ltrRa));
      case ClipEvKind.boing:
        unawaited(AudioManager.instance.play(UiSfx.uiPop));
      case ClipEvKind.chimeHigh:
        // HTML chime([700,880]) — no dedicated chime asset (gap).
        unawaited(AudioManager.instance.play(UiSfx.uiPop));
      case ClipEvKind.pop:
        unawaited(AudioManager.instance.play(UiSfx.uiPop));
      case ClipEvKind.chimeWord:
        // HTML chime([523,784]) — no dedicated chime asset (gap).
        unawaited(AudioManager.instance.play(UiSfx.uiPop));
      case ClipEvKind.word:
      case ClipEvKind.wordBurst:
        // Legacy HTML timeline only (unreachable from start()). Letters
        // only: the word is never said here (VOCAB-01; PDF p14).
        if (!kTeachExampleWords) {
          break;
        }
        unawaited(AudioManager.instance.playPack(PackAudio.wordRasama));
        if (kind == ClipEvKind.wordBurst) {
          particles.burst(
            640,
            540,
            const <Color>[Color(0xFF7B3FE4), Color(0xFFFFC93C)],
            12,
            240,
          );
        }
      case ClipEvKind.chimeChord:
        // HTML chime triad — no dedicated chime asset (gap).
        unawaited(AudioManager.instance.play(UiSfx.uiGiggle));
      case ClipEvKind.micTones:
        // HTML dual WebAudio tones unavailable; pack turn VO at mic beat.
        unawaited(AudioManager.instance.playPack(PackAudio.turn));
      case ClipEvKind.cheer:
        // HTML cheer is chime+confetti; pack has no isolated cheer sting.
        unawaited(AudioManager.instance.play(UiSfx.uiGiggle));
        particles.burst(
          880,
          330,
          const <Color>[
            Color(0xFFFFC93C),
            Color(0xFF7B3FE4),
            Color(0xFF13A777),
            Color(0xFFFF7A18),
            Color(0xFFFF6FA8),
          ],
          36,
          420,
          kind: 'conf',
        );
        particles.burst(
          330,
          380,
          const <Color>[
            Color(0xFFFFC93C),
            Color(0xFFFF6FA8),
            Color(0xFF52C8FF),
          ],
          24,
          380,
          kind: 'conf',
        );
      case ClipEvKind.finalSting:
        finalOn = true;
        finalT0 = 0;
        finalWent = false;
        unawaited(AudioManager.instance.play(UiSfx.uiGo));
    }
  }

  String? _legacyPerf;

  /// Legacy timeline seek (frame tests): coarse placement per shot.
  void _rigCue(double t) {
    final int sh = shotOf(t);
    final (double x, String perf) cue = switch (sh) {
      1 => t < 3.4 ? (1650.0, 'curious') : (900.0, 'hello'),
      2 => (900.0, 'talking'),
      3 => (270.0, t < 10.5 ? 'curious' : 'proud'),
      _ => (330.0, t < 14.4 ? 'listening' : 'celebrate'),
    };
    if (_legacyPerf != cue.$2) {
      _legacyPerf = cue.$2;
      thaloob.place(cue.$1);
      thaloob.play(cue.$2);
    }
  }
}

class _BackdropLayer extends Component with HasGameReference<RaClipGame> {
  _BackdropLayer(this.g);
  final RaClipGame g;

  @override
  void render(Canvas canvas) {
    final ClipScenePaint p = ClipScenePaint(canvas, stageW: g.worldWidth);
    p.background();
    if (g.started && !g.directorLive) {
      canvas.save();
      canvas.translate(g.midX - 640, 0);
      p.shapes(g.clipT, g.cam);
      canvas.restore();
    } else if (g.directorLive) {
      canvas.save();
      canvas.translate(g.midX - 640, 0);
      p.shapes(g.decorT, ClipCam());
      canvas.restore();
    }
  }
}

class _CamWorld extends Component with HasGameReference<RaClipGame> {
  _CamWorld(this.g);
  final RaClipGame g;

  @override
  void renderTree(Canvas canvas) {
    canvas.save();
    if (g.directorLive) {
      // Horizontal scene slide. Zoom comes from the camera, once.
      canvas.translate(g.stageShift, 0);
    } else {
      final ClipCam cam = g.cam;
      canvas.translate(g.midX, 360);
      canvas.scale(cam.z);
      canvas.translate(-cam.cx, -cam.cy);
    }
    super.renderTree(canvas);
    canvas.restore();
  }
}

class _CamDecor extends Component with HasGameReference<RaClipGame> {
  _CamDecor(this.g);
  final RaClipGame g;

  @override
  void render(Canvas canvas) {
    if (!g.started) {
      return;
    }
    if (g.directorLive) {
      g.renderDirector(canvas);
      return;
    }
    final ClipScenePaint p = ClipScenePaint(canvas);
    final int sh = g.shotOf(g.clipT);
    p.blob(g.clipT, sh);
    p.letter(g.clipT, sh);
    // The legacy example card («رُمّانة») is example vocabulary: not drawn
    // while the letters-only policy holds (VOCAB-01).
    if (kTeachExampleWords) {
      p.fruitAndWord(g.clipT, sh);
    }
    p.wavesAndToken(g.clipT, sh);
  }
}

class _ParticleLayer extends Component with HasGameReference<RaClipGame> {
  _ParticleLayer(this.g);
  final RaClipGame g;

  @override
  void render(Canvas canvas) {
    if (g.started) {
      g.particles.render(canvas);
    }
  }
}

class _UiLayer extends Component with HasGameReference<RaClipGame> {
  _UiLayer(this.g);
  final RaClipGame g;

  @override
  void render(Canvas canvas) {
    if (!g.started) {
      return;
    }
    if (g.directorLive) {
      final double z = g.camera.viewfinder.zoom;
      final double radius = z > 0 ? math.max(36.0, 28 / z) : 36;
      ClipScenePaint(canvas, stageW: g.worldWidth).introHome(radius: radius);
      return;
    }
    ClipScenePaint(canvas, stageW: g.worldWidth).uiChrome(g.clipT);
  }
}

class _StingerLayer extends Component with HasGameReference<RaClipGame> {
  _StingerLayer(this.g);
  final RaClipGame g;

  @override
  void render(Canvas canvas) {
    if (!g.started) {
      return;
    }
    ClipScenePaint(canvas, stageW: g.worldWidth).stingers(g.stingerQ);
  }
}
