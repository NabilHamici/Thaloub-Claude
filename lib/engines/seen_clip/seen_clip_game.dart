import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart'
    show AppLifecycleState, BuildContext, EdgeInsets, MediaQuery;

import '../../character/thaloub_actor/fox_acts.dart' show FoxRide;
import '../../character/thaloub_actor/thaloub_actor_component.dart';
import '../../core/audio/audio_manager.dart';
import '../../core/audio/sfx_bank.dart';
import '../common/content_policy.dart';
import '../common/design_camera.dart';
import '../common/exit_guard.dart';
import 'seen_letter.dart';
import 'seen_stage_paint.dart';

typedef SeenClipCallback = void Function();

/// Beats of the Letter س intro. Each one ends on something real — a voice
/// clip finishing, or Thaloub reaching a moment in his performance — never
/// on a fixed clock, so the acting and the audio cannot drift apart.
enum SeenPhase {
  idle,

  /// Thaloub strolls to the pond; the letter swims, bursts out, lands; he
  /// is soaked, shakes, laughs and waves (cue `wave`).
  opening,

  /// `ThisIsLetterSA` — he presents the letter.
  thisIs,

  /// `LetterSaSaysSA` — he explains; letter pulse on the final «سَ».
  says,

  /// Hopping onto tooth [SeenClipGame.rep] (no audio).
  hop,

  /// `LetterSA` — rings out the moment his feet hit the tooth.
  sound,

  /// The bowl halfpipe: drop in, ride, backflip, ta-da.
  ride,

  /// The fish leaps; `JustLikeSamaka` on the word reveal.
  fish,

  /// Short breath after Samaka before the child's turn.
  turnPause,

  /// `ItsYourTurn`.
  yourTurn,

  /// 2 s listening window (teeth light up like a meter).
  yourTurnWait,

  /// `SeeYouNextTime` with the celebration and goodbye.
  success,

  done,
}

/// Path 3 — Letter س intro, "The letter that lives in the pond".
///
/// Native Flame. The redesigned Thaloub actor (same rig, gait, jump physics
/// and performance library as the Letter ر intro and Thaloub Run) acts with
/// a vector س whose three teeth are platforms and whose bowl is a halfpipe.
///
/// Audio order (unchanged): ThisIsLetterSA → LetterSaSaysSA (pulse on the
/// final «سَ» at 2.02 s) → LetterSA × 3 (each with a pulse) → JustLikeSamaka
/// → ItsYourTurn → 2.0 s → SeeYouNextTime → complete. One clip at a time.
class SeenClipGame extends FlameGame with TapCallbacks {
  /// The home button needs a second tap (PDF p5: no accidental exit).
  final ExitGuard exitGuard = ExitGuard();

  SeenClipGame({
    this.onComplete,
    this.onHome,
    this.reduceMotion = false,
  });

  final SeenClipCallback? onComplete;
  final SeenClipCallback? onHome;
  final bool reduceMotion;

  /// Same on-screen size as in the Letter ر intro.
  static const double kWorldU = 1.85;

  final ThaloubActorComponent thaloob =
      ThaloubActorComponent(worldU: kWorldU, groundY: SeenLayout.floor)
        // Thaloub's steps, hops and landings (the water has its own sounds).
        ..enableFoley(steps: true);
  final SeenLetter letter = SeenLetter();
  final SeenFx fx = SeenFx();

  bool started = false;
  bool finishing = false;

  SeenPhase phase = SeenPhase.idle;

  /// Seconds since [start] and since the current phase began.
  double t = 0;
  double phaseT = 0;

  /// Tooth / repetition index (0, 1, 2; 3 when all three have sounded).
  @visibleForTesting
  int rep = 0;

  /// Tooth he is standing on (−1: the floor).
  @visibleForTesting
  int standTooth = -1;

  /// Local clock of the audio-armed letter pulse (≥ 0), or −1.
  double pulseT = -1;

  @visibleForTesting
  final List<String> voiceLog = <String>[];

  @visibleForTesting
  bool voiceBusy = false;

  @visibleForTesting
  bool voiceDone = false;

  /// Seconds into [SeenPhase.yourTurnWait].
  @visibleForTesting
  double yourTurnWaitT = 0;

  static const double pulseDur = 1.0;
  static const double yourTurnToSuccessDelay = 2.0;
  static const double completeSettle = 0.6;

  /// Safety nets: the story never waits longer than this for a cue.
  static const double openingMax = 16;
  static const double hopMax = 3.5;
  static const double rideMax = 7;

  // Opening choreography (seconds since start).
  static const double swimStart = 1.3, swimEnd = 4.3;
  static const double leapDur = 1.05;
  static const double peekToLeap = 0.7;

  double worldWidth = 1280;
  double worldHeight = 720;
  Vector2 logicalCanvas = Vector2(1280, 720);
  EdgeInsets safeInsets = EdgeInsets.zero;
  SeenLayout layout = SeenLayout(1280, 720);

  // ---- scene state
  double _peekAt = -1, _leapAt = -1;
  bool _landed = false;
  double _landAt = -1;
  double _shakeT = -1;
  double _bubbleT = 0;
  double _swimRipple = 0;
  bool _says2Armed = false;
  double _saysElapsed = 0;
  bool _riding = false;
  double _tadaAt = -1;
  double _fishT = -1;
  int _fishLeap = 0;
  double titleAt = -1, titleOutAt = -1;
  double wordAt = -1, wordOutAt = -1;
  double turnAt = -1, okAt = -1;
  double micFill = 0;
  bool _goodbye = false;
  int _voiceSeq = 0;

  @override
  Color backgroundColor() => const Color(0xFFE6F6FF);

  @override
  Future<void> onLoad() async {
    if (hasLayout) {
      logicalCanvas = canvasSize.clone();
      applyRunnerCamera(this, canvasSize);
    } else {
      applyRunnerCamera(this, logicalCanvas);
    }
    _syncWorld();
    fx.reduce = reduceMotion;
    await world.add(_BackLayer(this)..priority = -20);
    await world.add(_LetterLayer(this)..priority = -10);
    await world.add(thaloob..priority = 0);
    await world.add(_FxLayer(this)..priority = 5);
    await world.add(_HudLayer(this)..priority = 20);
    thaloob.visible = false;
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
    if (z > 0 && logicalCanvas.x > 1 && logicalCanvas.y > 1) {
      worldWidth = logicalCanvas.x / z;
      worldHeight = logicalCanvas.y / z;
    }
    layout = SeenLayout(worldWidth, worldHeight);
    letter
      ..rest = Offset(layout.letterX,
          SeenLayout.floor - SeenLetter.bottomLocal * SeenLayout.letterS)
      ..s = SeenLayout.letterS;
    if (started && phase.index > SeenPhase.opening.index) {
      letter.pos = letter.rest;
    }
  }

  EdgeInsets get safeWorld {
    final double z = camera.viewfinder.zoom;
    if (z <= 0) {
      return EdgeInsets.zero;
    }
    return EdgeInsets.only(
      left: safeInsets.left / z,
      right: safeInsets.right / z,
      top: safeInsets.top / z,
      bottom: safeInsets.bottom / z,
    );
  }

  double get hudBtnRadius {
    final double z = camera.viewfinder.zoom;
    if (z <= 0) {
      return 31;
    }
    return (24 / z).clamp(31.0, 48.0);
  }

  double get _k => thaloob.k;

  // ------------------------------------------------------------ start

  void start() {
    if (started) {
      return;
    }
    started = true;
    finishing = false;
    t = 0;
    phaseT = 0;
    phase = SeenPhase.opening;
    rep = 0;
    standTooth = -1;
    pulseT = -1;
    voiceBusy = false;
    voiceDone = false;
    voiceLog.clear();
    yourTurnWaitT = 0;
    _peekAt = -1;
    _leapAt = -1;
    _landed = false;
    _landAt = -1;
    _shakeT = -1;
    _riding = false;
    _tadaAt = -1;
    _fishT = -1;
    _fishLeap = 0;
    titleAt = titleOutAt = wordAt = wordOutAt = turnAt = okAt = -1;
    micFill = 0;
    _goodbye = false;
    fx.clear();
    letter.visible = false;

    final FoxActor a = thaloob.actor;
    a.reset();
    thaloob.fx.clear();
    thaloob.visible = true;
    thaloob.place(-110, view: 'side', facingDir: 1);
    thaloob.homeWorldX = layout.pondEdgeX;
    a.loco.v = 440;
    a.onCue = _onCue;
    _updateMarks();
    thaloob.play('seenArrive');
  }

  // ------------------------------------------------------------ voices

  void _requestVoice(
    String path,
    Duration fallback, {
    required bool armPulse,
  }) {
    if (voiceBusy) {
      return;
    }
    voiceBusy = true;
    voiceDone = false;
    if (armPulse) {
      pulseT = 0;
    }
    final int token = ++_voiceSeq;
    voiceLog.add(path);
    unawaited(() async {
      try {
        await AudioManager.instance.playIntroVoice(path, fallback: fallback);
      } catch (_) {
        // Completion still advances via the token check below.
      }
      if (token != _voiceSeq) {
        return;
      }
      voiceBusy = false;
      voiceDone = true;
    }());
  }

  bool _takeVoiceDone() {
    if (voiceDone && !voiceBusy) {
      voiceDone = false;
      return true;
    }
    return false;
  }

  /// Drops a voice wait so leaving the screen cannot complete a later phase.
  void cancelForExit() {
    _voiceSeq++;
    voiceBusy = false;
    voiceDone = false;
    AudioManager.instance.cancelIntroVoice();
    water.stopAllLoops(fade: .2);
  }

  /// The pond's water sounds (ducked under Thaloub's voice).
  final SfxBank water = SfxBank(tag: 'SeenWater', pool: 3);

  @override
  void onRemove() {
    cancelForExit();
    water.dispose();
    super.onRemove();
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      cancelForExit();
    }
  }

  // ------------------------------------------------------------ cues

  void _onCue(String c) {
    switch (c) {
      case 'peek':
        _peekAt = t;
        // Under the water: a soft bubbling bed and bubbles rising as سَ
        // comes up (existing CC0 project SFX; no voice recording changes).
        water.loop('underwater', SeenWaterSfx.bed, volume: .28, fade: .5);
        water.shot(SeenWaterSfx.bubblesRise, volume: .55);
      case 'shake':
        _shakeT = 0;
      case 'ride':
        _riding = true;
        letter.trailAlpha = 1;
      case 'tada':
        _tadaAt = t;
        _riding = false;
        letter.jiggle(1);
        fx.sparkle(thaloob.worldX, SeenLayout.floor - 380, 10);
        unawaited(AudioManager.instance.play(UiSfx.uiGo));
      default:
        if (c.startsWith('land') && phase == SeenPhase.hop) {
          final int i = int.tryParse(c.substring(4)) ?? rep;
          _onToothLanding(i);
        }
    }
  }

  void _onToothLanding(int i) {
    standTooth = i;
    letter.strike(i, force: i == 0 ? 330 : 240);
    final Offset top = letter.toothTop(i);
    fx.ring(top.dx, top.dy + 30, r0: 50, r1: 230);
    fx.sparkle(top.dx, top.dy + 10, 8, color: const Color(0xFFFFF3A6));
    _setPhase(SeenPhase.sound);
    _requestVoice(IntroAudio.letterSa, IntroAudio.letterSaDur, armPulse: true);
  }

  void _setPhase(SeenPhase p) {
    phase = p;
    phaseT = 0;
  }

  // ------------------------------------------------------------ marks

  void _updateMarks() {
    thaloob.mark('pond', Offset(layout.pondEdgeX + 150, SeenLayout.waterline));
    thaloob.mark('letter', letter.visible ? letter.centre : Offset(layout.letterX, 420));
    for (int i = 0; i < 3; i++) {
      thaloob.mark('tooth$i', letter.toothTopRest(i));
    }
    // Letters only: where he once pointed at the «سمكة» card he now points
    // back at the letter س itself.
    thaloob.mark('word', kTeachExampleWords ? Offset(layout.wordX, SeenLayout.wordY) : (letter.visible ? letter.centre : Offset(layout.letterX, 420)));
    final Offset? f = fishPos;
    if (f != null) {
      thaloob.mark('fish', f);
    }
  }

  // ------------------------------------------------------------ fish

  /// Two leaps: the reveal (high, toward the word) and a happy encore.
  ({Offset from, Offset to, double h, double dur}) get _fishArc => _fishLeap == 0
      ? (
          from: Offset(layout.pondX + layout.pondRX * .45, SeenLayout.waterline + 6),
          to: Offset(layout.pondX - layout.pondRX * .35, SeenLayout.waterline + 6),
          h: 420,
          dur: 1.5,
        )
      : (
          from: Offset(layout.pondX - layout.pondRX * .4, SeenLayout.waterline + 6),
          to: Offset(layout.pondX + layout.pondRX * .45, SeenLayout.waterline + 6),
          h: 300,
          dur: 1.25,
        );

  Offset? get fishPos {
    if (_fishT < 0) {
      return null;
    }
    final ({Offset from, Offset to, double h, double dur}) A = _fishArc;
    final double u = (_fishT / A.dur).clamp(0.0, 1.0);
    return Offset.lerp(A.from, A.to, u)! + Offset(0, -A.h * 4 * u * (1 - u));
  }

  double get fishHeading {
    final ({Offset from, Offset to, double h, double dur}) A = _fishArc;
    final double u = (_fishT / A.dur).clamp(0.0, 1.0);
    final double dx = A.to.dx - A.from.dx;
    final double dy = (A.to.dy - A.from.dy) - A.h * 4 * (1 - 2 * u);
    return math.atan2(dy, dx);
  }

  bool get fishFacesLeft => _fishArc.to.dx < _fishArc.from.dx;

  void _launchFish(int which) {
    _fishLeap = which;
    _fishT = 0;
    final Offset f = _fishArc.from;
    fx.splash(f.dx, f.dy, 18, power: .9);
    fx.ripple(f.dx, f.dy);
  }

  void _stepFish(double dt) {
    if (_fishT < 0) {
      return;
    }
    _fishT += dt;
    if (_fishT >= _fishArc.dur) {
      final Offset e = _fishArc.to;
      fx.splash(e.dx, e.dy, 16, power: .8);
      fx.ripple(e.dx, e.dy);
      _fishT = -1;
    }
  }

  // ------------------------------------------------------------ letter

  void _stepOpeningLetter(double dt) {
    final SeenLayout L = layout;
    // The swim: three green humps glide through the pond, right to left.
    if (t >= swimStart && t < swimEnd && _leapAt < 0) {
      final double u = (t - swimStart) / (swimEnd - swimStart);
      final double sink = smoothK(.82, 1, u);
      final double rise = smoothK(0, .12, u);
      letter
        ..visible = true
        ..waterline = SeenLayout.waterline
        ..clipLeft = L.pondX - L.pondRX + 18
        ..clipRight = L.pondX + L.pondRX - 18
        ..rot = 0
        ..stretch = 0
        ..pos = Offset(
          L.pondX + L.pondRX * .5 - L.pondRX * .95 * u - 140 * SeenLayout.letterS,
          SeenLayout.waterline - 34 - SeenLetter.platformY * SeenLayout.letterS + 130 * (1 - rise) + 140 * sink,
        );
      for (int i = 0; i < 3; i++) {
        letter.teethBob[i] = math.sin(t * 7 - i * 1.3) * 12;
      }
      _swimRipple -= dt;
      if (_swimRipple <= 0 && sink < .5) {
        _swimRipple = .28;
        final Offset top = letter.toothTop(0);
        fx.ripple(top.dx + 20, SeenLayout.waterline + 2, size: .7);
      }
    } else if (_leapAt < 0) {
      letter.visible = false;
    }
    // Under his nose: bubbles boil, then it bursts out.
    if (_peekAt >= 0 && _leapAt < 0) {
      _bubbleT -= dt;
      if (_bubbleT <= 0) {
        _bubbleT = .07;
        fx.bubble(L.pondEdgeX + 80 + math.Random().nextDouble() * 120, SeenLayout.waterline + 18);
      }
      if (t - _peekAt >= peekToLeap) {
        _leapAt = t;
        thaloob.actor.cue('leap');
        fx.splash(L.pondEdgeX + 140, SeenLayout.waterline, 40, power: 1.35, spread: 1.3);
        fx.ripple(L.pondEdgeX + 140, SeenLayout.waterline, size: 1.4);
        // It bursts out: a real splash (was the placeholder UI pop); the
        // underwater bed fades away.
        water.shot(SeenWaterSfx.splash, volume: .6);
        water.stopLoop('underwater', fade: 1.2);
      }
    }
    // The leap: out of the water, over his head, onto centre stage.
    if (_leapAt >= 0 && !_landed) {
      final double u = ((t - _leapAt) / leapDur).clamp(0.0, 1.0);
      final Offset from = Offset(L.pondEdgeX + 180, 770);
      final Offset to = letter.rest;
      const double h = 560;
      final double y = from.dy + (to.dy - from.dy) * u - h * 4 * u * (1 - u);
      final double vy = (to.dy - from.dy) - h * 4 * (1 - 2 * u);
      letter
        ..visible = true
        ..pos = Offset(from.dx + (to.dx - from.dx) * u, y)
        ..rot = (reduceMotion ? -.15 : -.55) * (1 - smoothK(0, 1, u))
        ..stretch = (vy.abs() / 2400).clamp(0.0, .16) * (1 - smoothK(.8, 1, u));
      final double bottom = letter.toWorld(Offset(0, SeenLetter.bottomLocal)).dy;
      letter.waterline = bottom > SeenLayout.waterline + 4 ? SeenLayout.waterline : null;
      letter.clipLeft = letter.clipRight = null;
      for (int i = 0; i < 3; i++) {
        letter.teethBob[i] *= math.exp(-dt * 6);
      }
      // Drips off the letter as it flies.
      if (math.Random().nextDouble() < .5) {
        final Offset c = letter.centre;
        fx.splash(c.dx + (math.Random().nextDouble() - .5) * 360, c.dy + 60, 1, power: .25);
      }
      if (u >= 1) {
        _landed = true;
        _landAt = t;
        letter
          ..placeAtRest()
          ..land(1.25);
        for (int i = 0; i < 3; i++) {
          letter.teethBob[i] = 0;
        }
        final Offset c = letter.centre;
        fx.splash(c.dx - 80, SeenLayout.floor - 20, 16, power: .7, spread: 1.6);
        fx.splash(c.dx + 120, SeenLayout.floor - 20, 16, power: .7, spread: 1.6);
        // A shower lands on Thaloub.
        fx.splash(thaloob.worldX, SeenLayout.floor - 330, 22, power: .45, spread: 1.4);
        thaloob.fx.dust(letter.rest.dx / _k, SeenLayout.floor / _k, 1.2);
        thaloob.actor.cue('landed');
        unawaited(AudioManager.instance.play(UiSfx.uiPop));
      }
    }
  }

  // ------------------------------------------------------------ director

  @override
  void update(double dt) {
    super.update(dt);
    if (!started) {
      return;
    }
    dt = dt.clamp(0.0, 0.05);
    t += dt;
    phaseT += dt;
    water.duck = voiceBusy ? .45 : 1;
    water.shotDuck = voiceBusy ? .6 : 1;
    water.update(dt);
    if (pulseT >= 0) {
      pulseT += dt;
    }
    if (!finishing) {
      _direct(dt);
    }

    // Letter.
    if (phase == SeenPhase.opening) {
      _stepOpeningLetter(dt);
      // The fatha pops onto the letter just after it lands.
      letter.fathaK = _landAt >= 0 ? seenSpringIn(t, _landAt + .35) : 0;
    } else {
      letter.fathaK = _landAt >= 0 ? seenSpringIn(t, _landAt + .35) : 1;
    }
    letter.pulse = pulseT >= 0 ? _bump(pulseT) : 0;
    letter.halo += ((phase.index >= SeenPhase.thisIs.index ? .7 : 0) + .5 * letter.pulse.abs() - letter.halo) * (1 - math.exp(-dt * 4));
    if (_riding) {
      letter.trail = _rideProgress();
    } else if (letter.trailAlpha > 0 && _tadaAt >= 0) {
      letter.trailAlpha = math.max(0, letter.trailAlpha - dt * .8);
    }
    letter.update(dt);
    _stepFish(dt);

    // Shake spray.
    if (_shakeT >= 0) {
      _shakeT += dt;
      if (_shakeT < .75 && (_shakeT * 20).floor() != ((_shakeT - dt) * 20).floor()) {
        fx.spray(thaloob.worldX, SeenLayout.floor - 160, 3);
      }
      if (_shakeT > .8) {
        _shakeT = -1;
      }
    }

    _updateMarks();
    final FoxActor a = thaloob.actor;
    if (standTooth >= 0 && !a.airborne && a.name == 'seenHop') {
      a.ground = letter.toothTop(standTooth).dy / _k;
    }
    thaloob.shadow = (a.ground * _k - SeenLayout.floor).abs() < 2;
    thaloob.speaking = voiceBusy;
    thaloob.advance(dt);
    fx.update(dt);
  }

  double _bump(double u) => u < 0 ? 0 : math.exp(-6 * u) * math.cos(16 * u);

  double _rideProgress() {
    final List<Offset> p = letter.rideSurface(n: 40);
    final Offset me = Offset(thaloob.worldX, thaloob.actor.ground * _k);
    int best = 0;
    double bd = double.infinity;
    for (int i = 0; i < p.length; i++) {
      final double d = (p[i] - me).distanceSquared;
      if (d < bd) {
        bd = d;
        best = i;
      }
    }
    return math.max(letter.trail, best / (p.length - 1));
  }

  void _direct(double dt) {
    final FoxActor a = thaloob.actor;
    switch (phase) {
      case SeenPhase.idle:
      case SeenPhase.done:
        return;
      case SeenPhase.opening:
        if (a.cues.contains('wave') || t >= openingMax) {
          if (!letter.visible || !_landed) {
            _landed = true;
            letter.placeAtRest();
          }
          titleAt = t;
          _setPhase(SeenPhase.thisIs);
          _requestVoice(IntroAudio.thisIsLetterSa, IntroAudio.thisIsLetterSaDur, armPulse: false);
        }
      case SeenPhase.thisIs:
        if (_takeVoiceDone()) {
          _setPhase(SeenPhase.says);
          _saysElapsed = 0;
          _says2Armed = false;
          pulseT = -1;
          thaloob.play('explain');
          _requestVoice(IntroAudio.letterSaSaysSa, IntroAudio.letterSaSaysSaDur, armPulse: false);
        }
      case SeenPhase.says:
        _saysElapsed += dt;
        if (!_says2Armed &&
            _saysElapsed >= IntroAudio.letterSaSaysFinalSaAt.inMilliseconds / 1000.0) {
          _says2Armed = true;
          pulseT = 0;
          final Offset c = letter.centre;
          fx.ring(c.dx, c.dy, r0: 120, r1: 380);
        }
        if (voiceDone && !voiceBusy && (!_says2Armed || pulseT >= pulseDur)) {
          voiceDone = false;
          pulseT = -1;
          rep = 0;
          _startHop();
        }
      case SeenPhase.hop:
        if (phaseT >= hopMax) {
          // Safety: never stall the lesson on a missed landing cue.
          _onToothLanding(rep);
        }
      case SeenPhase.sound:
        if (voiceDone && !voiceBusy && pulseT >= pulseDur) {
          voiceDone = false;
          pulseT = -1;
          rep++;
          if (rep < 3) {
            _startHop();
          } else {
            _startRide();
          }
        }
      case SeenPhase.ride:
        if (_tadaAt >= 0 && t - _tadaAt >= .55 || phaseT >= rideMax) {
          _riding = false;
          _setPhase(SeenPhase.fish);
          titleOutAt = t;
          _launchFish(0);
          thaloob.play('seenFish');
        }
      case SeenPhase.fish:
        if (!kTeachExampleWords) {
          // Letters only: the fish still leaps out of the pond (the story),
          // but no «سمكة» card and no "just like samaka" line.
          if (phaseT >= 1.6 && !voiceBusy) {
            _setPhase(SeenPhase.turnPause);
          }
        } else {
          if (wordAt < 0 && phaseT >= .55) {
            wordAt = t;
            _requestVoice(IntroAudio.justLikeSamaka, IntroAudio.justLikeSamakaDur, armPulse: false);
          }
          if (wordAt >= 0 && _takeVoiceDone()) {
            _setPhase(SeenPhase.turnPause);
          }
        }
      case SeenPhase.turnPause:
        if (phaseT >= .5 && !voiceBusy) {
          _setPhase(SeenPhase.yourTurn);
          turnAt = t;
          wordOutAt = t;
          for (int i = 0; i < 3; i++) {
            letter.litTarget[i] = 0;
          }
          thaloob.play('yourTurn');
          _requestVoice(IntroAudio.itsYourTurn, IntroAudio.itsYourTurnDur, armPulse: false);
        }
      case SeenPhase.yourTurn:
        if (_takeVoiceDone()) {
          _setPhase(SeenPhase.yourTurnWait);
          yourTurnWaitT = 0;
          thaloob.play('earListen');
        }
      case SeenPhase.yourTurnWait:
        yourTurnWaitT += dt;
        micFill = (yourTurnWaitT / yourTurnToSuccessDelay).clamp(0.0, 1.0);
        for (int i = 0; i < 3; i++) {
          if (letter.litTarget[i] < 1 && micFill >= .22 + i * .3) {
            letter.strike(i, force: 160);
            final Offset top = letter.toothTop(i);
            fx.sparkle(top.dx, top.dy + 10, 5, color: const Color(0xFFFFF3A6));
          }
        }
        if (yourTurnWaitT >= yourTurnToSuccessDelay && !voiceBusy) {
          _setPhase(SeenPhase.success);
          okAt = t;
          micFill = 1;
          a.mood = 'attentive';
          thaloob.play('celebrate');
          letter.jiggle(1.4);
          fx.confetti(worldWidth / 2, -20, 60);
          _launchFish(1);
          _requestVoice(IntroAudio.seeYouNextTime, IntroAudio.seeYouNextTimeDur, armPulse: false);
        }
      case SeenPhase.success:
        if (!_goodbye && !a.busy && phaseT > 1.6) {
          _goodbye = true;
          thaloob.play('goodbye');
        }
        if (_takeVoiceDone()) {
          _setPhase(SeenPhase.done);
          finishing = true;
          Future<void>.delayed(
            Duration(milliseconds: (completeSettle * 1000).round()),
            () => onComplete?.call(),
          );
        }
    }
  }

  void _startHop() {
    _setPhase(SeenPhase.hop);
    thaloob.play('seenHop', rep);
  }

  void _startRide() {
    _setPhase(SeenPhase.ride);
    standTooth = -1;
    _tadaAt = -1;
    letter.trail = 0;
    final List<Offset> path = <Offset>[
      for (final Offset p in letter.rideSurface()) p / _k,
    ];
    final Offset tip = letter.rest + SeenLetter.b3 * letter.s;
    final double landX = math.max(tip.dx - 120, 150 + safeWorld.left);
    thaloob.play('seenRide', FoxRide(path, SeenLayout.floor / _k, landX / _k));
  }

  // ------------------------------------------------------------ input

  @override
  void onTapDown(TapDownEvent event) {
    if (!started) {
      return;
    }
    final Vector2 p = camera.globalToLocal(event.canvasPosition);
    final EdgeInsets inset = safeWorld;
    final double r = hudBtnRadius;
    final double homeX = inset.left + r + 13;
    final double homeY = inset.top + r + 13;
    if ((p - Vector2(homeX, homeY)).length <= r + 8) {
      // Two taps within 2 s (the first only arms the button).
      if (!exitGuard.tap()) {
        return;
      }
      finishing = true;
      cancelForExit();
      onHome?.call();
    }
  }

  /// Paints the whole stage in layer order (frame grabs without mounting).
  @visibleForTesting
  void paintStage(Canvas canvas) {
    _BackLayer(this).render(canvas);
    _LetterLayer(this).render(canvas);
    thaloob.render(canvas);
    _FxLayer(this).render(canvas);
    _HudLayer(this).render(canvas);
  }

  void syncSafeInsets(BuildContext context) {
    safeInsets = MediaQuery.paddingOf(context);
  }
}

class _BackLayer extends Component {
  _BackLayer(this.g);
  final SeenClipGame g;

  @override
  void render(Canvas canvas) {
    final Size size = Size(g.worldWidth, g.worldHeight);
    SeenStagePaint.sky(canvas, size, g.t);
    SeenStagePaint.land(canvas, size, g.layout);
    final double churn = g._peekAt >= 0 && g._leapAt < 0 ? 1 : 0;
    SeenStagePaint.pond(canvas, g.layout, g.t, churn: churn);
    g.letter.paintShadow(canvas, floorY: SeenLayout.floor, k: g.letter.waterline == null ? 1 : 0);
  }
}

class _LetterLayer extends Component {
  _LetterLayer(this.g);
  final SeenClipGame g;

  @override
  void render(Canvas canvas) {
    g.letter.paint(canvas);
    final Offset? f = g.fishPos;
    if (f != null) {
      canvas.save();
      if (f.dy > SeenLayout.waterline - 20) {
        canvas.clipRect(Rect.fromLTRB(-1e5, -1e5, 1e5, SeenLayout.waterline + 8));
      }
      final bool left = g.fishFacesLeft;
      double a = g.fishHeading;
      if (left) {
        a = a - math.pi;
      }
      canvas.translate(f.dx, f.dy);
      canvas.scale(left ? -1 : 1, 1);
      SeenStagePaint.fish(canvas, Offset.zero, left ? -a : a, g.t * 14, s: 1.05);
      canvas.restore();
    }
  }
}

class _FxLayer extends Component {
  _FxLayer(this.g);
  final SeenClipGame g;

  @override
  void render(Canvas canvas) => g.fx.render(canvas);
}

class _HudLayer extends Component {
  _HudLayer(this.g);
  final SeenClipGame g;

  double _in(double at, double outAt) {
    if (at < 0) {
      return 0;
    }
    double k = seenSpringIn(g.t, at);
    if (outAt >= 0 && g.t >= outAt) {
      k *= 1 - smoothK(0, .3, g.t - outAt);
    }
    return k;
  }

  @override
  void render(Canvas canvas) {
    final EdgeInsets inset = g.safeWorld;
    final double w = g.worldWidth;
    // Title «حَرْفُ السِّين».
    final double tk = _in(g.titleAt, g.titleOutAt);
    SeenStagePaint.pill(canvas, Offset(w - inset.right - 230, 78), 'حَرْفُ السِّين', tk);
    // Word «سمكة».
    final double wk = _in(g.wordAt, g.wordOutAt);
    final double glow = g.wordAt >= 0 ? math.max(0, 1 - (g.t - g.wordAt) / 1.6) : 0;
    SeenStagePaint.word(canvas, Offset(g.layout.wordX, SeenLayout.wordY), wk, glow: glow);
    // «دَوْرُكَ الآن!» → «ممتاز!»
    if (g.okAt >= 0) {
      final double ok = seenSpringIn(g.t, g.okAt);
      SeenStagePaint.pill(canvas, Offset(w / 2, 78), 'ممتاز!', ok, fill: const Color(0xFFFFA92E), size: 54);
    } else {
      SeenStagePaint.pill(canvas, Offset(w / 2, 78), 'دَوْرُكَ الآن!', _in(g.turnAt, -1), size: 54);
    }
    if (g.turnAt >= 0) {
      SeenStagePaint.mic(canvas, Offset(w - inset.right - 140, 420), seenSpringIn(g.t, g.turnAt), g.micFill, g.okAt >= 0);
    }
    // Home.
    final double r = g.hudBtnRadius;
    SeenStagePaint.homeButton(canvas, Offset(inset.left + r + 13, inset.top + r + 13), r);
  }
}

/// Water effects of the س pond (CC0, credited in `assets/audio/*/CREDITS.md`).
abstract final class SeenWaterSfx {
  static const String bed = 'assets/audio/paint_sfx/paint_loop_pot_bubbles.m4a';
  static const String bubblesRise = 'assets/audio/paint_sfx/paint_bubbles_rise.m4a';
  static const String splash = 'assets/audio/join_sfx/join_splash.m4a';
}
