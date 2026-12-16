/// Letter مَ sound effects (intro + factory): every file in
/// `assets/audio/ma_sfx/`, with its mix level.
///
/// All are Freesound CC0 recordings, trimmed and normalised offline; the
/// source, author and licence of each are listed in
/// `assets/audio/ma_sfx/CREDITS.md`.
///
/// Levels sit well under the voice (voice lines play at 1.0); loops are
/// further ducked while a recorded line is audible.
enum MaSfx {
  // —— looping ambience ——
  ambRoom('ma_amb_factory_room', .10, loop: true),
  ambGears('ma_amb_gears', .07, loop: true),
  ambConveyor('ma_amb_conveyor', .07, loop: true),
  ambHum('ma_amb_hum', .06, loop: true),
  cartRoll('ma_loop_cart_roll', .26, loop: true),
  snore('ma_loop_snore', .30, loop: true),

  // —— machinery one-shots ——
  steamHiss('ma_steam_hiss', .14),
  steamBurst('ma_steam_burst', .14),
  pressStamp('ma_press_stamp', .55),
  metalClang('ma_metal_clang', .32),
  leverPull('ma_lever_pull', .5),
  buttonClick('ma_button_click', .55),
  machineWake('ma_machine_wake', .42),
  crateSlide('ma_crate_slide', .28),
  crateOpen('ma_crate_open', .45),

  // —— story one-shots ——
  tiptoe('ma_tiptoe_tap', .22),
  knock('ma_knock_metal', .6),
  letterRise('ma_letter_rise', .42),
  fathaWhoosh('ma_fatha_whoosh', .45),
  fathaLand('ma_fatha_land', .5),
  corkPop('ma_cork_pop', .45),

  // —— gameplay one-shots ——
  itemDrop('ma_item_drop', .3),
  targetAppear('ma_target_appear', .32),
  catchCube('ma_catch_cube', .55),
  catchBanana('ma_catch_banana', .55),
  counterFill('ma_counter_fill', .4),
  wrongCube('ma_wrong_cube', .45),
  wrongFruit('ma_wrong_fruit', .45),
  missLand('ma_miss_land', .3),
  gearGate('ma_gear_gate', .5),
  roomWhoosh('ma_room_whoosh', .45),
  fanfare('ma_celebrate_fanfare', .5),
  confettiHorn('ma_confetti_horn', .35);

  const MaSfx(this.file, this.volume, {this.loop = false});

  final String file;

  /// Mix level (0–1) relative to the voice at 1.0.
  final double volume;

  /// Looping ambience bed (otherwise a one-shot).
  final bool loop;

  String get path => 'assets/audio/ma_sfx/$file.m4a';
}
