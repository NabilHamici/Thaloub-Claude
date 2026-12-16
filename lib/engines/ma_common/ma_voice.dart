import '../common/voice_line_director.dart';

/// Recordings present in `assets/GamePlay4/` (declared in pubspec). Each
/// line's length below is the file's measured duration (ffprobe, rounded
/// up), so the voice channel never gives up on a line before it ends.
/// A line whose file is missing stays a silent, timed slot (same pacing).
///
/// MaFactory06_CatchCube_3.m4a was not delivered (2026-12-09): its slot
/// stays silent until the file is added here.
const Set<String> kMaRecorded = <String>{
  'MaFactory01_Welcome.m4a',
  'MaFactory02_FindCubes.m4a',
  'MaFactory03_HowToPush.m4a',
  'MaFactory04_CatchCube_1.m4a',
  'MaFactory05_CatchCube_2.m4a',
  'MaFactory07_WrongCube.m4a',
  'MaFactory08_HintCube.m4a',
  'MaFactory09_Stage1Done.m4a',
  'MaFactory10_NextRoom.m4a',
  'MaFactory11_FindBananas.m4a',
  'MaFactory12_CatchBanana_1.m4a',
  'MaFactory13_CatchBanana_2.m4a',
  'MaFactory14_CatchBanana_3.m4a',
  'MaFactory15_WrongFruit.m4a',
  'MaFactory16_HintBanana.m4a',
  'MaFactory17_SayIt.m4a',
  'MaFactory18_Goodbye.m4a',
  'MaIntro01_Discover.m4a',
  'MaIntro02_PressButton.m4a',
  'MaIntro03_ThisIsMa.m4a',
  'MaIntro04_Ma_1.m4a',
  'MaIntro05_Ma_2.m4a',
  'MaIntro06_Ma_3.m4a',
  'MaIntro07_Mawza.m4a',
  'MaIntro08_SayIt.m4a',
  'MaIntro09_ToFactory.m4a',
};

/// Letter مَ intro (path step 5) voice slots, in story order.
enum MaIntroVoice implements VoiceLine {
  /// He finds the snoring machine.
  discover('MaIntro01_Discover.m4a', 3222),

  /// The machine has woken; "let's press the button!"
  pressButton('MaIntro02_PressButton.m4a', 3371),

  /// The fatha lands on the letter: "this is مَ!"
  thisIsMa('MaIntro03_ThisIsMa.m4a', 1344),

  /// Lever pulls: one «مَ» per stamp.
  ma1('MaIntro04_Ma_1.m4a', 1046),
  ma2('MaIntro05_Ma_2.m4a', 1046),
  ma3('MaIntro06_Ma_3.m4a', 1408),

  /// The banana lands in his paws: «مَوْزَة… تَبْدَأُ بِـ مَ».
  mawza('MaIntro07_Mawza.m4a', 2283),

  /// Repeat after me (followed by a silent pause).
  sayIt('MaIntro08_SayIt.m4a', 1942),

  /// The factory gate opens: "let's go to the factory!"
  toFactory('MaIntro09_ToFactory.m4a', 1792);

  const MaIntroVoice(this.file, this.ms);

  final String file;
  final int ms;

  @override
  String get path => 'assets/GamePlay4/$file';

  @override
  Duration get duration => Duration(milliseconds: ms);

  @override
  bool get once => true;

  @override
  bool get recorded => kMaRecorded.contains(file);
}

/// Letter مَ factory game (path step 6) voice slots.
enum MaFactoryVoice implements VoiceLine {
  welcome('MaFactory01_Welcome.m4a', 2070),
  findCubes('MaFactory02_FindCubes.m4a', 4310),
  howToPush('MaFactory03_HowToPush.m4a', 2987),
  catchCube1('MaFactory04_CatchCube_1.m4a', 1579),
  catchCube2('MaFactory05_CatchCube_2.m4a', 1579),
  catchCube3('MaFactory06_CatchCube_3.m4a', 1600),
  wrongCube('MaFactory07_WrongCube.m4a', 2048, once: false),
  hintCube('MaFactory08_HintCube.m4a', 3904, once: false),
  stage1Done('MaFactory09_Stage1Done.m4a', 2070),
  toNextRoom('MaFactory10_NextRoom.m4a', 1792),
  findBananas('MaFactory11_FindBananas.m4a', 3563),
  catchBanana1('MaFactory12_CatchBanana_1.m4a', 1046),
  catchBanana2('MaFactory13_CatchBanana_2.m4a', 1344),
  catchBanana3('MaFactory14_CatchBanana_3.m4a', 1920),
  wrongFruit('MaFactory15_WrongFruit.m4a', 1451, once: false),
  hintBanana('MaFactory16_HintBanana.m4a', 2326, once: false),
  /// Old "say it" line of the fruit hall, shown with the «مَوْزَة» card.
  /// Unused since VOCAB-01 (its words could not be confirmed letters-only).
  sayIt('MaFactory17_SayIt.m4a', 1408),

  /// "Say it" after the مَ hall (VOCAB-01): Thaloub says the letter itself,
  /// with the approved مَ recording of the step 5 intro, then listens.
  sayMa('MaIntro04_Ma_1.m4a', 1046),
  goodbye('MaFactory18_Goodbye.m4a', 2987);

  const MaFactoryVoice(this.file, this.ms, {this.once = true});

  final String file;
  final int ms;
  @override
  final bool once;

  @override
  String get path => 'assets/GamePlay4/$file';

  @override
  Duration get duration => Duration(milliseconds: ms);

  @override
  bool get recorded => kMaRecorded.contains(file);
}
