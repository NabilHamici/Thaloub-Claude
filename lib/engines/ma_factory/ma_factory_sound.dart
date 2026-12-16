import 'dart:math' as math;

import '../../core/audio/audio_manager.dart';
import '../../core/audio/sfx_bank.dart';
import '../ma_common/ma_sfx.dart';
import 'ma_factory_game.dart';
import 'ma_factory_world.dart';

/// The Letter Factory's soundscape and effects.
///
/// - Ambience: four quiet looping beds (room tone, gears, conveyor, hum)
///   plus the cart's wheels, whose level follows the cart's speed.
/// - Machinery: a distant press thump whenever an on-screen press reaches
///   the bottom (every few strokes, never while Thaloub speaks), and an
///   occasional steam release.
/// - Gameplay: one effect per [MaFactoryCue].
/// - Mix: the music sits at [musicLevel]; loops and music duck while a
///   recorded voice line is audible and during the repeat-after-me pause.
class MaFactorySound {
  MaFactorySound({SfxBank? bank}) : bank = bank ?? SfxBank(tag: 'MaFactorySfx');

  final SfxBank bank;
  final math.Random _rnd = math.Random(7);

  static const double musicLevel = .45;
  static const double musicDucked = .22;

  double _steamT = 5;
  bool _steamFlip = false;
  final List<double> _pressPrev = <double>[];
  int _strokes = 0;
  double _quietT = 0;

  void _shot(MaSfx s, {double gain = 1, double gap = 0}) => bank.shot(s.path, volume: s.volume * gain, gap: gap);

  void _bed(MaSfx s, {double gain = 1, double fade = 1.5}) => bank.loop(s.name, s.path, volume: s.volume * gain, fade: fade);

  /// Beds fade in as the game opens. The cart loop waits at 0 until it moves.
  void start() {
    _bed(MaSfx.ambRoom);
    _bed(MaSfx.ambGears);
    _bed(MaSfx.ambConveyor);
    _bed(MaSfx.ambHum);
    bank.loop(MaSfx.cartRoll.name, MaSfx.cartRoll.path, volume: 0);
  }

  void cue(MaFactoryCue c, MaFactoryGame g) {
    switch (c) {
      case MaFactoryCue.itemDrop:
        _shot(MaSfx.itemDrop, gain: .9 + _rnd.nextDouble() * .2);
      case MaFactoryCue.targetAppear:
        bank.later(.12, MaSfx.targetAppear.path, volume: MaSfx.targetAppear.volume);
      case MaFactoryCue.catchRight:
        _shot(g.stage == 0 ? MaSfx.catchCube : MaSfx.catchBanana);
      case MaFactoryCue.counterFill:
        bank.later(.28, MaSfx.counterFill.path, volume: MaSfx.counterFill.volume);
      case MaFactoryCue.catchWrong:
        _shot(g.stage == 0 ? MaSfx.wrongCube : MaSfx.wrongFruit, gap: .2);
      case MaFactoryCue.missed:
        _shot(MaSfx.missLand, gain: .85 + _rnd.nextDouble() * .3, gap: .15);
      case MaFactoryCue.stageDone:
        bank.later(.45, MaSfx.fanfare.path, volume: MaSfx.fanfare.volume * .8);
      case MaFactoryCue.gate:
        // The gear iris starts turning shut.
        _shot(MaSfx.gearGate);
        _shot(MaSfx.steamBurst, gain: 1.6);
      case MaFactoryCue.roomChange:
        _shot(MaSfx.roomWhoosh);
      case MaFactoryCue.celebrate:
        _shot(MaSfx.fanfare);
      case MaFactoryCue.confetti:
        _shot(MaSfx.corkPop);
        bank.later(.18, MaSfx.confettiHorn.path, volume: MaSfx.confettiHorn.volume);
      case MaFactoryCue.complete:
        bank.stopAllLoops(fade: .5);
    }
  }

  /// Per frame: cart level, machinery, ducking.
  void frame(double dt, MaFactoryGame g) {
    final bool talking = g.voice.speaking;
    final bool listening = g.phase == MaFactoryPhase.sayIt && g.pauseT >= 0;
    bank.duck = talking ? .45 : (listening ? .4 : 1);
    bank.shotDuck = talking ? .6 : 1;
    AudioManager.instance.setRunnerMusicVolume(talking || listening ? musicDucked : musicLevel);

    // Wheels: louder with speed, silent at rest.
    final double v = (g.speed / 300).clamp(0.0, 1.0);
    bank.level(MaSfx.cartRoll.name, MaSfx.cartRoll.volume * v, fade: .15);

    // Machinery only while nobody is speaking (and not in the finale).
    final bool calm = g.voice.idle && !listening && g.phase.index < MaFactoryPhase.sayIt.index;
    _quietT = calm ? _quietT + dt : 0;

    // A press on screen hits bottom: a soft distant thump now and then (one
    // stroke in four, at least 7 s apart, so it never becomes a beat).
    final List<double> bobs = MaFactoryWorld.pressBobs(g.worldWidth, g.dist, g.t);
    for (int i = 0; i < bobs.length; i++) {
      final double prev = i < _pressPrev.length ? _pressPrev[i] : bobs[i];
      if (prev < .985 && bobs[i] >= .985) {
        _strokes++;
        if (_quietT > .8 && _strokes % 4 == 0) {
          _shot(MaSfx.pressStamp, gain: .3, gap: 7);
        }
      }
    }
    _pressPrev
      ..clear()
      ..addAll(bobs);

    // Now and then a pipe lets off steam.
    _steamT -= dt;
    if (_steamT <= 0) {
      _steamT = 7 + _rnd.nextDouble() * 6;
      if (_quietT > 1.5) {
        _steamFlip = !_steamFlip;
        _shot(_steamFlip ? MaSfx.steamHiss : MaSfx.steamBurst, gain: .8 + _rnd.nextDouble() * .4);
      }
    }
    bank.update(dt);
  }

  void pause() => bank.pause();

  void resume() => bank.resume();

  void dispose() => bank.dispose();
}
