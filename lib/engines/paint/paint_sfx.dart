import '../../core/audio/sfx_bank.dart';

/// Step 7 sound effects (`assets/audio/paint_sfx/`, credits in CREDITS.md
/// there) plus a few already bundled with step 6 (`assets/audio/ma_sfx/`).
/// Levels sit well below the voice (1.0); loops duck under speech.
enum PaintSfx {
  ambMeadow('paint_sfx/paint_amb_meadow', .10, loop: true),
  ambMagic('paint_sfx/paint_amb_magic', .08, loop: true),
  potBubbles('paint_sfx/paint_loop_pot_bubbles', .10, loop: true),
  step('paint_sfx/paint_step_grass', .28),
  activate('paint_sfx/paint_activate', .5),
  bubblesRise('paint_sfx/paint_bubbles_rise', .32),
  select('paint_sfx/paint_select_pop', .5),
  correct('paint_sfx/paint_correct', .45),
  wrong('paint_sfx/paint_wrong_wobble', .32),
  splat('paint_sfx/paint_splat', .45),
  brush('paint_sfx/paint_brush', .42),
  stage('paint_sfx/paint_stage_whoosh', .38),
  hint('paint_sfx/paint_hint_twinkle', .3),
  reveal('paint_sfx/paint_reveal_harp', .45),
  complete('paint_sfx/paint_complete_harp', .4),
  // Reused from step 6 (same CC0 files, not duplicated).
  fanfare('ma_sfx/ma_celebrate_fanfare', .45),
  confetti('ma_sfx/ma_confetti_horn', .32),
  pop('ma_sfx/ma_cork_pop', .4),
  fly('ma_sfx/ma_fatha_whoosh', .35);

  const PaintSfx(this.file, this.volume, {this.loop = false});

  final String file;
  final double volume;
  final bool loop;

  String get path => 'assets/audio/$file.m4a';
}

/// Thin wrapper over a [SfxBank] with the step's mix levels.
class PaintMixer {
  PaintMixer({SfxBank? bank}) : bank = bank ?? SfxBank(tag: 'PaintSfx');

  final SfxBank bank;

  void play(PaintSfx s, {double gain = 1, double gap = 0}) => bank.shot(s.path, volume: s.volume * gain, gap: gap);

  void later(double secs, PaintSfx s, {double gain = 1}) => bank.later(secs, s.path, volume: s.volume * gain);

  void bed(PaintSfx s, {double gain = 1, double fade = 1.5}) => bank.loop(s.name, s.path, volume: s.volume * gain, fade: fade);

  void stopBed(PaintSfx s, {double fade = .8}) => bank.stopLoop(s.name, fade: fade);

  /// Per frame: [speaking] = a recorded line is audible; [listening] = the
  /// child's turn to listen (quieter).
  void frame(double dt, {required bool speaking, bool hush = false}) {
    bank.duck = speaking ? .45 : (hush ? .6 : 1);
    bank.shotDuck = speaking ? .6 : 1;
    bank.update(dt);
  }

  void stopAll() => bank.stopAllLoops(fade: .8);

  void pause() => bank.pause();

  void resume() => bank.resume();

  void dispose() => bank.dispose();
}
