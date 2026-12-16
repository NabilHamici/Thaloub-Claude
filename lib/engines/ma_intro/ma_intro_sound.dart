import 'dart:math' as math;

import '../../core/audio/sfx_bank.dart';
import '../ma_common/ma_sfx.dart';
import 'ma_intro_game.dart';

/// "The Sleeping Letter Machine" sound: each story beat calls one method at
/// the exact frame its animation happens; [frame] runs the beds.
///
/// - While asleep: a soft snore loop, the room tone and a low hum.
/// - Button: the gears bed fades in with the machine's lights; the conveyor
///   runs while the crate travels.
/// - The whole bed ducks while a recorded line is audible and during the
///   repeat-after-me pause, and fades out with the picture at the gate.
class MaIntroSound {
  MaIntroSound({SfxBank? bank}) : bank = bank ?? SfxBank(tag: 'MaIntroSfx');

  final SfxBank bank;
  final math.Random _rnd = math.Random(5);
  double _steamT = 6;
  bool _steamFlip = false;
  bool _asleep = true;
  bool _gears = false;

  void _shot(MaSfx s, {double gain = 1, double gap = 0}) => bank.shot(s.path, volume: s.volume * gain, gap: gap);

  void _bed(MaSfx s, {double gain = 1, double fade = 1.2}) => bank.loop(s.name, s.path, volume: s.volume * gain, fade: fade);

  void start() {
    _asleep = true;
    _gears = false;
    _bed(MaSfx.ambRoom, gain: .8);
    _bed(MaSfx.ambHum, gain: .7);
    _bed(MaSfx.snore, fade: 1.5);
  }

  /// A foot plant while Thaloub tiptoes or skips (soft, alternating).
  void step(String foot) => _shot(MaSfx.tiptoe, gain: foot == 'L' ? 1 : .8);

  void knock() => _shot(MaSfx.knock, gain: .9 + _rnd.nextDouble() * .2);

  /// The machine jolts awake: the snore stops, the motor whirs up.
  void wake() {
    _asleep = false;
    bank.stopLoop(MaSfx.snore.name, fade: .25);
    _shot(MaSfx.metalClang);
    _shot(MaSfx.machineWake);
  }

  void button() => _shot(MaSfx.buttonClick);

  /// The crate starts along the belt (≈1.4 s).
  void crateGo() {
    _shot(MaSfx.crateSlide);
    _bed(MaSfx.ambConveyor, gain: 2, fade: .3);
  }

  void crateOpen() {
    _shot(MaSfx.crateOpen);
    bank.level(MaSfx.ambConveyor.name, MaSfx.ambConveyor.volume * .8, fade: 1);
  }

  void letterRise() => _shot(MaSfx.letterRise);

  /// The chimney fires the fatha.
  void fathaLaunch() {
    _shot(MaSfx.steamBurst, gain: 2);
    _shot(MaSfx.fathaWhoosh);
  }

  void fathaLand() => _shot(MaSfx.fathaLand);

  void lever() => _shot(MaSfx.leverPull);

  /// One press impact on the letter.
  void stamp(int rep) => _shot(MaSfx.pressStamp, gain: .7 + rep * .05);

  void bananaLaunch() {
    _shot(MaSfx.corkPop);
    _shot(MaSfx.steamHiss, gain: 2);
  }

  void bananaCaught() => _shot(MaSfx.catchBanana, gain: .7);

  /// The back gate opens.
  void gate() => _shot(MaSfx.gearGate);

  void frame(double dt, MaIntroGame g) {
    final bool listening = g.phase == MaIntroPhase.sayIt && g.pauseT >= 0;
    bank.duck = g.voice.speaking ? .45 : (listening ? .4 : 1);
    bank.shotDuck = g.voice.speaking ? .6 : 1;
    // Gears spin up with the machine's lights.
    if (g.machine.lights > 0 && !_gears) {
      _gears = true;
      _bed(MaSfx.ambGears, fade: 1.5);
    }
    // The picture fades to the factory: so does the sound.
    if (g.fade > 0) {
      bank.stopAllLoops(fade: .8);
    }
    // A pipe now and then, once the machine is awake and nobody is talking.
    _steamT -= dt;
    if (_steamT <= 0) {
      _steamT = 6 + _rnd.nextDouble() * 5;
      if (!_asleep && g.voice.idle && !listening && g.fade <= 0) {
        _steamFlip = !_steamFlip;
        _shot(_steamFlip ? MaSfx.steamHiss : MaSfx.steamBurst);
      }
    }
    bank.update(dt);
  }

  void pause() => bank.pause();

  void resume() => bank.resume();

  void dispose() => bank.dispose();
}
