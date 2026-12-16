import 'dart:async';
import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState, BuildContext, EdgeInsets, MediaQuery;

import '../../character/thaloub_actor/thaloub_actor_component.dart';
import '../common/content_policy.dart';
import '../common/design_camera.dart';
import '../common/exit_guard.dart';
import '../common/voice_line_director.dart';
import '../ma_common/ma_art.dart';
import '../ma_common/ma_voice.dart';
import '../sa_balloons/sa_balloons.dart' show BalloonFx;
import 'ma_intro_paint.dart';
import 'ma_intro_sound.dart';

enum MaIntroPhase {
  idle,

  /// Tiptoes in; the machine snores.
  enter,

  /// "What is this?" — he finds the sleeping machine.
  discover,

  /// Knocks; it wakes with a jolt; he jumps back, laughs.
  knock,

  /// "Let's press the button!" — the press, the machine starts, the crate
  /// rolls out and the م rises.
  press,

  /// The fatha flies out of the chimney and lands: «مَ».
  fatha,

  /// Three lever pulls: three stamps, three «مَ».
  stamp,

  /// A banana flies into his paws: «مَوْزَة».
  banana,

  /// Repeat after me (mic ring, a real pause).
  sayIt,

  /// The gate opens: off to the factory.
  finale,
  done,
}

/// Path step 5 — the Letter مَ intro: "The Sleeping Letter Machine".
class MaIntroGame extends FlameGame with TapCallbacks {
  /// The home button needs a second tap (PDF p5: no accidental exit).
  final ExitGuard exitGuard = ExitGuard();

  MaIntroGame({this.onComplete, this.onHome, this.reduceMotion = false});

  final void Function()? onComplete;
  final void Function()? onHome;
  final bool reduceMotion;

  static const double kWorldU = 1.85;
  static const double sayPause = 3.2;

  final ThaloubActorComponent thaloob = ThaloubActorComponent(worldU: kWorldU, groundY: MaIntroLayout.floor)
    // Hops, landings, cheers (machinery / tiptoe keep ma_sfx).
    ..enableFoley();
  final VoiceLineDirector<MaIntroVoice> voice = VoiceLineDirector<MaIntroVoice>(tag: 'MaIntro');
  final MaMachine machine = MaMachine();
  final BalloonFx fx = BalloonFx();

  /// Machinery, ambience and story effects (bundled CC0 sounds).
  final MaIntroSound sound = MaIntroSound();

  MaIntroPhase phase = MaIntroPhase.idle;
  double t = 0, phaseT = 0;
  bool started = false, finishing = false;

  double worldWidth = 1280, worldHeight = 720;
  Vector2 logicalCanvas = Vector2(1280, 720);
  EdgeInsets safeInsets = EdgeInsets.zero;
  MaIntroLayout layout = MaIntroLayout(1280, 720);

  // Story state.
  int knocks = 0;
  double _wakeAt = -1;
  double crate = -1; // 0..1 slide, then opening
  double crateOpen = 0;
  double letterUp = 0; // 0 hidden … 1 standing
  double letterAt = -1;
  double fathaT = -1; // flight clock
  double fathaIn = 0; // 0 … 1 landed
  double letterSquash = 0, _letterSquashV = 0;
  double letterGlow = 0;
  int rep = 0;
  double _pullAt = -1;
  bool _stamped = false;
  double bananaT = -1;
  bool bananaHeld = false;
  double wordAt = -1;
  double pauseT = -1;
  double doorOpen = 0;
  double fade = 0;
  double beltRun = 0;
  double _puffT = 0;
  final List<_Puff> _puffs = <_Puff>[];

  @visibleForTesting
  final List<String> beats = <String>[];

  @override
  Color backgroundColor() => const Color(0xFF3B3F86);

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
    await world.add(_Back(this)..priority = -20);
    await world.add(thaloob..priority = 0);
    await world.add(_Front(this)..priority = 10);
    await world.add(_Hud(this)..priority = 20);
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
    layout = MaIntroLayout(worldWidth, worldHeight);
  }

  EdgeInsets get safeWorld {
    final double z = camera.viewfinder.zoom;
    if (z <= 0) {
      return EdgeInsets.zero;
    }
    return EdgeInsets.only(left: safeInsets.left / z, right: safeInsets.right / z, top: safeInsets.top / z, bottom: safeInsets.bottom / z);
  }

  double get hudBtnRadius {
    final double z = camera.viewfinder.zoom;
    return z <= 0 ? 31 : (24 / z).clamp(31.0, 48.0);
  }

  double get _k => thaloob.k;

  void _beat(String b) => beats.add(b);

  void _setPhase(MaIntroPhase p) {
    phase = p;
    phaseT = 0;
    _beat(p.name);
  }

  // ------------------------------------------------------------ lifecycle

  void start() {
    if (started) {
      return;
    }
    started = true;
    t = 0;
    beats.clear();
    voice.reset();
    final FoxActor a = thaloob.actor;
    a.reset();
    thaloob.fx.clear();
    thaloob.place(-120, view: 'side', facingDir: 1);
    thaloob.homeWorldX = layout.cx0 + 290;
    a.loco.v = 100;
    a.onCue = _onCue;
    a.loco.onPlant = sound.step;
    sound.start();
    _setPhase(MaIntroPhase.enter);
    thaloob.play('maArrive');
  }

  void cancelForExit() {
    voice.stop();
    sound.dispose();
  }

  @override
  void onRemove() {
    cancelForExit();
    super.onRemove();
  }

  @override
  void lifecycleStateChange(AppLifecycleState state) {
    super.lifecycleStateChange(state);
    if (state == AppLifecycleState.detached) {
      cancelForExit();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      voice.stop();
      sound.pause();
    } else if (state == AppLifecycleState.resumed) {
      sound.resume();
    }
  }

  // ------------------------------------------------------------ cues

  void _onCue(String c) {
    final MaIntroLayout L = layout;
    switch (c) {
      case 'arrived':
        _setPhase(MaIntroPhase.discover);
        voice.say(MaIntroVoice.discover);
      case 'knock':
        knocks++;
        machine.shake = .6;
        sound.knock();
        fx.ring(Offset(L.body.left + 6, 420), 10, 60, const Color(0xFFFFFFFF));
      case 'ready':
        voice.say(MaIntroVoice.pressButton);
      case 'press':
        machine.buttonV += 9;
        machine.shake = 1;
        crate = 0;
        sound.button();
        sound.crateGo();
        fx.sparkle(L.button, 8);
      case 'pull':
        machine.leverV += 9;
        sound.lever();
        _pullAt = t;
        _stamped = false;
      default:
        break;
    }
  }

  // ------------------------------------------------------------ input

  @override
  void onTapDown(TapDownEvent event) {
    if (!started) {
      return;
    }
    final Vector2 p = camera.globalToLocal(event.canvasPosition);
    final Offset w = Offset(p.x, p.y);
    final EdgeInsets inset = safeWorld;
    final double r = hudBtnRadius;
    if ((w - Offset(inset.left + r + 13, inset.top + r + 13)).distance <= r + 8) {
      // Two taps within 2 s (the first only arms the button).
      if (!exitGuard.tap()) {
        return;
      }
      finishing = true;
      cancelForExit();
      onHome?.call();
      return;
    }
    tapAt(w);
  }

  /// Repeat-after-me: after a moment, tapping the word or mic moves on.
  void tapAt(Offset w) {
    if (phase == MaIntroPhase.sayIt && pauseT >= 1.2) {
      pauseT = sayPause;
    }
  }

  // ------------------------------------------------------------ update

  Offset get handPoint {
    final FoxActor a = thaloob.actor;
    final Map<String, Offset> tips = a.views[a.view]!.handTips;
    return tips.containsKey('L') ? a.toStage(tips['L']!.dx, tips['L']!.dy) * _k : a.headPoint(150, 40) * _k;
  }

  Offset get fathaWorld {
    final double s = MaIntroLayout.letterSize;
    return layout.letterCentre + MaArt.fathaHome(s);
  }

  ({Offset p, double rot}) get fathaFlight {
    final double u = (fathaT / 1.1).clamp(0.0, 1.0);
    final Offset a = layout.chimneyTop, b = fathaWorld;
    final Offset p = Offset.lerp(a, b, u)! + Offset(0, -260 * 4 * u * (1 - u));
    return (p: p, rot: (1 - u) * 9);
  }

  Offset get bananaPos {
    final double u = (bananaT / 1.25).clamp(0.0, 1.0);
    final Offset a = layout.chimneyTop, b = handPoint;
    return Offset.lerp(a, b, u)! + Offset(0, -300 * 4 * u * (1 - u));
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!started) {
      return;
    }
    dt = dt.clamp(0.0, .05);
    t += dt;
    phaseT += dt;
    if (!finishing) {
      _direct(dt);
    }
    _animate(dt);
    sound.frame(dt, this);
    _marks();
    thaloob.speaking = voice.speaking;
    thaloob.advance(dt);
    fx.update(dt);
  }

  void _marks() {
    final MaIntroLayout L = layout;
    thaloob.mark('machine', (L.eyeL + L.eyeR) / 2);
    thaloob.mark('knock', Offset(L.body.left - 4, 430));
    thaloob.mark('button', L.button);
    thaloob.mark('lever', MaIntroPaint.leverKnob(L, machine));
    thaloob.mark('letter', L.letterCentre);
    thaloob.mark('chimney', L.chimneyTop);
    thaloob.mark('banana', bananaT >= 0 && !bananaHeld ? bananaPos : L.chimneyTop);
    thaloob.mark('door', L.door.center);
  }

  void _animate(double dt) {
    final MaIntroLayout L = layout;
    machine.step(dt);
    machine.shake = math.max(0, machine.shake - dt * 1.6);
    if (machine.lights > 0) {
      machine.gears += dt * (1.2 + machine.lights * 3);
    }
    // Snoring: steam puffs and Zs while asleep.
    _puffT -= dt;
    if (_puffT <= 0) {
      _puffT = machine.awake < .5 ? 1.5 : .45;
      _puffs.add(_Puff(L.chimneyTop + const Offset(0, -10), machine.awake < .5));
    }
    for (final _Puff p in _puffs) {
      p.t += dt;
    }
    _puffs.removeWhere((_Puff p) => p.t > 2.2);
    // Pupils follow Thaloub, or the letter.
    final Offset focus = letterUp > .5 ? L.letterCentre : Offset(thaloob.worldX, 420);
    final Offset d = focus - (L.eyeL + L.eyeR) / 2;
    machine.look = Offset.lerp(machine.look, d / math.max(1, d.distance) * .8, 1 - math.exp(-dt * 5))!;
    if (machine.awake >= 1 && math.Random().nextDouble() < dt * .25) {
      machine.blink = 1;
    }
    // Crate on the belt, then the letter rises out of it.
    if (crate >= 0 && crate < 1) {
      crate = math.min(1, crate + dt / 1.4);
      beltRun += dt;
      if (crate >= 1) {
        fx.sparkle(L.letterCentre + const Offset(0, 100), 10);
        sound.crateOpen();
      }
    } else if (crate >= 1 && crateOpen < 1) {
      crateOpen = math.min(1, crateOpen + dt / .45);
      if (crateOpen >= 1) {
        letterAt = t;
        _beat('letterRises');
        sound.letterRise();
      }
    }
    if (letterAt >= 0) {
      final double u = t - letterAt;
      letterUp = u <= 0 ? 0 : 1 - math.exp(-6 * u) * math.cos(10 * u);
    }
    // Letter squash spring and glow.
    _letterSquashV += (-220 * letterSquash - 11 * _letterSquashV) * dt;
    letterSquash += _letterSquashV * dt;
    letterGlow = math.max(0, letterGlow - dt * .6);
    // Fatha flight.
    if (fathaT >= 0 && fathaIn < 1) {
      fathaT += dt;
      if (fathaT >= 1.1) {
        fathaIn = 1;
        letterGlow = 1;
        _letterSquashV += 3;
        fx.ring(fathaWorld, 20, 110, MaArt.ma);
        fx.sparkle(fathaWorld, 12, color: const Color(0xFFFFE3B0));
        _beat('fathaLands');
        sound.fathaLand();
        voice.say(MaIntroVoice.thisIsMa);
      }
    }
    // Lever → stamp.
    if (_pullAt >= 0) {
      final double u = t - _pullAt;
      machine.press = u < .25 ? 0 : (u < .43 ? (u - .25) / .18 : math.max(0, 1 - (u - .55) / .35));
      if (!_stamped && u >= .43) {
        _stamped = true;
        _letterSquashV += 9;
        letterGlow = 1;
        fx.ring(L.letterCentre, 80, 300, MaArt.ma);
        fx.sparkle(L.letterCentre + const Offset(0, -150), 8);
        _beat('stamp$rep');
        sound.stamp(rep);
        voice.say(<MaIntroVoice>[MaIntroVoice.ma1, MaIntroVoice.ma2, MaIntroVoice.ma3][rep.clamp(0, 2)]);
      }
      if (u > 1) {
        _pullAt = -1;
        machine.press = 0;
      }
    }
    // Banana flight into his paws.
    if (bananaT >= 0 && !bananaHeld) {
      bananaT += dt;
      if (bananaT >= .85 && !thaloob.actor.cues.contains('catchNow')) {
        thaloob.actor.cue('catchNow');
      }
      if (bananaT >= 1.25) {
        bananaHeld = true;
        thaloob.actor.cue('caught');
        fx.sparkle(handPoint, 10);
        wordAt = t;
        _beat('bananaCaught');
        sound.bananaCaught();
        voice.say(MaIntroVoice.mawza);
      }
    }
    if (phase == MaIntroPhase.finale) {
      doorOpen = math.min(1, doorOpen + dt / 1.2);
    }
  }

  void _direct(double dt) {
    final FoxActor a = thaloob.actor;
    final MaIntroLayout L = layout;
    switch (phase) {
      case MaIntroPhase.idle:
      case MaIntroPhase.done:
      case MaIntroPhase.enter:
        return;
      case MaIntroPhase.discover:
        if (voice.spoke(MaIntroVoice.discover) && !a.busy) {
          _setPhase(MaIntroPhase.knock);
          thaloob.homeWorldX = L.workX;
          thaloob.play('maKnock');
        }
      case MaIntroPhase.knock:
        if (knocks >= 3 && _wakeAt < 0) {
          _wakeAt = t + .5;
        }
        if (_wakeAt >= 0 && t >= _wakeAt && machine.awake < 1) {
          machine.awake = math.min(1, machine.awake + dt / .35);
          if (machine.awake >= 1) {
            machine.shake = 1.2;
            fx.sparkle(L.chimneyTop, 6, color: const Color(0xFFFFFFFF));
            sound.wake();
            a.cue('awake');
            _beat('awake');
          }
        }
        if (voice.spoke(MaIntroVoice.pressButton) && !a.busy) {
          _setPhase(MaIntroPhase.press);
          thaloob.play('maPress');
        }
      case MaIntroPhase.press:
        machine.lights = math.min(1, machine.lights + (crate >= 0 ? dt : 0));
        if (letterUp > .95 && t - letterAt > .9) {
          _setPhase(MaIntroPhase.fatha);
          fathaT = 0;
          machine.shake = .8;
          sound.fathaLaunch();
          _puffs.add(_Puff(L.chimneyTop, false));
        }
      case MaIntroPhase.fatha:
        if (voice.spoke(MaIntroVoice.thisIsMa) && !a.busy) {
          _setPhase(MaIntroPhase.stamp);
          rep = 0;
          thaloob.play('maLever', 0);
        }
      case MaIntroPhase.stamp:
        final MaIntroVoice line = <MaIntroVoice>[MaIntroVoice.ma1, MaIntroVoice.ma2, MaIntroVoice.ma3][rep];
        if (voice.spoke(line) && !a.busy && _pullAt < 0) {
          rep++;
          if (rep < 3) {
            thaloob.play('maLever', rep);
          } else if (!kTeachExampleWords) {
            // Letters only: straight on to "repeat after me" (no banana, no
            // «مَوْزَة»).
            _setPhase(MaIntroPhase.sayIt);
            pauseT = -1;
            voice.say(MaIntroVoice.sayIt);
          } else {
            _setPhase(MaIntroPhase.banana);
            machine.shake = 1;
            bananaT = 0;
            sound.bananaLaunch();
            _puffs.add(_Puff(L.chimneyTop, false));
            thaloob.play('maBanana');
          }
        }
      case MaIntroPhase.banana:
        if (voice.spoke(MaIntroVoice.mawza) && !a.busy) {
          _setPhase(MaIntroPhase.sayIt);
          pauseT = -1;
          voice.say(MaIntroVoice.sayIt);
        }
      case MaIntroPhase.sayIt:
        if (pauseT < 0 && voice.spoke(MaIntroVoice.sayIt) && voice.idle) {
          pauseT = 0;
          thaloob.mark('letter', L.letterCentre);
          thaloob.play('earListen');
        } else if (pauseT >= 0) {
          pauseT += dt;
        }
        if (pauseT >= sayPause) {
          _setPhase(MaIntroPhase.finale);
          thaloob.homeWorldX = L.door.center.dx;
          voice.say(MaIntroVoice.toFactory);
          thaloob.play('maToDoor');
          sound.gate();
        }
      case MaIntroPhase.finale:
        final bool there = (thaloob.worldX - L.door.center.dx).abs() < 30 && !a.loco.on;
        if (voice.spoke(MaIntroVoice.toFactory) && there) {
          fade = math.min(1, fade + dt / .8);
          if (fade >= 1 && !finishing) {
            finishing = true;
            _setPhase(MaIntroPhase.done);
            Future<void>.delayed(const Duration(milliseconds: 300), () => onComplete?.call());
          }
        }
    }
  }

  void syncSafeInsets(BuildContext context) => safeInsets = MediaQuery.paddingOf(context);

  @visibleForTesting
  void paintStage(Canvas canvas) {
    _Back(this).render(canvas);
    thaloob.render(canvas);
    _Front(this).render(canvas);
    _Hud(this).render(canvas);
  }
}

class _Puff {
  _Puff(this.from, this.snore);
  final Offset from;
  final bool snore;
  double t = 0;
}

class _Back extends Component {
  _Back(this.g);
  final MaIntroGame g;

  @override
  void render(Canvas canvas) {
    final MaIntroLayout L = g.layout;
    MaIntroPaint.room(canvas, L, g.t, glow: g.machine.lights, doorOpen: g.doorOpen);
    // Steam / snore puffs from the chimney.
    for (final _Puff p in g._puffs) {
      final double k = p.t / 2.2;
      final Offset c = p.from + Offset(math.sin(p.t * 2) * 14 + p.t * 18, -p.t * 70);
      canvas.drawCircle(c, 14 + p.t * 16, Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: .55 * (1 - k)));
      if (p.snore) {
        final TextPainter z = MaArt.text(TextSpan(text: 'z', style: MaArt.cairo(30 + p.t * 10, const Color(0xFF2E2A4F).withValues(alpha: (1 - k)))));
        z.paint(canvas, c + const Offset(26, -30));
      }
    }
    MaIntroPaint.conveyor(canvas, L, g.t, g.beltRun);
    MaIntroPaint.machine(canvas, L, g.machine, g.t);
    if (g.crate >= 0) {
      final double u = MaArt.ease(g.crate);
      final Offset c = Offset(L.slot.dx - 70 + (L.lx - (L.slot.dx - 70)) * u, MaIntroLayout.beltTop - 48);
      if (g.crateOpen < 1 || g.letterUp < .3) {
        MaIntroPaint.crate(canvas, c, g.crateOpen);
      }
    }
    if (g.letterUp > .01) {
      final double up = g.letterUp;
      final Offset lc = L.letterCentre + Offset(0, (1 - up) * 180);
      canvas.save();
      canvas.clipRect(Rect.fromLTRB(-1e5, -1e5, 1e5, MaIntroLayout.beltTop + 2));
      final ({Offset p, double rot}) f = g.fathaFlight;
      MaArt.letter(
        canvas,
        lc,
        size: MaIntroLayout.letterSize,
        fatha: g.fathaIn >= 1 ? 1 : 0,
        squash: g.letterSquash.clamp(-.3, .3),
        glow: g.letterGlow,
      );
      canvas.restore();
      if (g.fathaT >= 0 && g.fathaIn < 1) {
        MaArt.fathaMark(canvas, f.p, size: MaIntroLayout.letterSize, rot: f.rot);
      }
    }
    MaIntroPaint.press(canvas, L, g.machine.press);
  }
}

class _Front extends Component {
  _Front(this.g);
  final MaIntroGame g;

  @override
  void render(Canvas canvas) {
    if (g.bananaT >= 0) {
      if (g.bananaHeld) {
        MaArt.banana(canvas, g.handPoint + const Offset(0, -6), s: .8, rot: -.4);
      } else {
        MaArt.banana(canvas, g.bananaPos, s: .8, rot: g.bananaT * 9);
      }
    }
    g.fx.render(canvas);
  }
}

class _Hud extends Component {
  _Hud(this.g);
  final MaIntroGame g;

  @override
  void render(Canvas canvas) {
    final double w = g.worldWidth;
    if (g.wordAt >= 0) {
      final double u = g.t - g.wordAt;
      final double k = u <= 0 ? 0 : 1 - math.exp(-7 * u) * math.cos(14 * u);
      final double out = g.phase == MaIntroPhase.finale ? (1 - (g.phaseT / .4).clamp(0.0, 1.0)) : 1;
      MaArt.wordCard(canvas, Offset(w / 2, 96), k: k * out, glow: math.max(0, 1 - u / 1.5));
    }
    if (g.phase == MaIntroPhase.sayIt && g.pauseT >= 0) {
      _mic(canvas, Offset(g.layout.lx, 120 + 120), (g.pauseT / MaIntroGame.sayPause).clamp(0.0, 1.0));
    }
    // Fade to the factory.
    if (g.fade > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, w, g.worldHeight), Paint()..color = const Color(0xFFFFF4D6).withValues(alpha: g.fade));
    }
    // Home.
    final EdgeInsets inset = g.safeWorld;
    final double r = g.hudBtnRadius;
    final Offset hc = Offset(inset.left + r + 13, inset.top + r + 13);
    g.exitGuard.paint(canvas, hc, r);
    canvas.drawCircle(hc, r, Paint()..color = MaArt.maDeep);
    final Path home = Path()
      ..moveTo(hc.dx, hc.dy - r * .35)
      ..lineTo(hc.dx - r * .38, hc.dy - r * .05)
      ..lineTo(hc.dx - r * .38, hc.dy + r * .35)
      ..lineTo(hc.dx + r * .38, hc.dy + r * .35)
      ..lineTo(hc.dx + r * .38, hc.dy - r * .05)
      ..close();
    canvas.drawPath(
      home,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _mic(Canvas canvas, Offset c, double fill) {
    canvas.drawCircle(c + const Offset(0, 5), 56, Paint()..color = const Color(0x33000000));
    canvas.drawCircle(c, 56, Paint()..color = const Color(0xFFFFFFFF));
    final Paint ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(c, 42, ring..color = const Color(0xFFFFE3B0));
    canvas.drawArc(Rect.fromCircle(center: c, radius: 42), -math.pi / 2, 2 * math.pi * fill, false, ring..color = MaArt.ma);
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-9, -26, 18, 32).shift(c), const Radius.circular(9)), Paint()..color = MaArt.maDeep);
    canvas.drawArc(Rect.fromCenter(center: c + const Offset(0, -2), width: 36, height: 36), .15, math.pi - .3, false, Paint()
      ..color = MaArt.maDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round);
    canvas.drawLine(c + const Offset(0, 16), c + const Offset(0, 25), Paint()
      ..color = MaArt.maDeep
      ..strokeWidth = 4);
  }
}
