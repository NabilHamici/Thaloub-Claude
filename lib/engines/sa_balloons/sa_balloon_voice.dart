/// The 18 Thaloub voice recordings of the Letter س balloon game
/// (`assets/GamePlay3/`), mapped to the game events that trigger them.
///
/// Durations are the measured file lengths (ffprobe); they are only the
/// safety fallback if a completion event never arrives.
enum SaVoice {
  /// Flying entrance: «وِيييي! مَرْحَبًا يا صَديقي! أَنا أَطيرُ بِالبالونات!»
  entrance('SaBalloon01_Entrance.m4a', 3243),

  /// The green سَ rises; he points at it: «… هٰذا حَرْفُ السّين… سَ! ساعِدْني أَجِدُهُ!»
  findSeen('SaBalloon02_Instruction_FindSeen.m4a', 3413),

  /// The swarm hides it: «أوه! البالوناتُ خَبَّأَتْهُ! اُنْقُرِ البالوناتِ لِتَجِدَ سَ!»
  popForSeen('SaBalloon03_Swarm_PopForSeen.m4a', 4459),

  /// First سَ caught.
  catchSeen1('SaBalloon04_Catch_Seen_1.m4a', 1899),

  /// Second سَ caught.
  catchSeen2('SaBalloon05_Catch_Seen_2.m4a', 1557),

  /// Third سَ caught.
  catchSeen3('SaBalloon06_Catch_Seen_3.m4a', 2987),

  /// Round 1 idle hint (odd hints).
  hintSeen1('SaBalloon07_Hint_Seen_1.m4a', 2005, once: false),

  /// Round 1 idle hint (even hints).
  hintSeen2('SaBalloon08_Hint_Seen_2.m4a', 2197, once: false),

  /// All three سَ found.
  round1Complete('SaBalloon09_Round1_Complete.m4a', 2795),

  /// Repeat after me: سَ.
  sayItSeen('SaBalloon10_SayIt_Seen.m4a', 3243),

  /// Flight to the next rooftop.
  transition('SaBalloon11_Transition_Fly.m4a', 2219),

  /// The سمكة card rises: «سَمَكَة تَبْدَأُ بِـ سَ!»
  wordIntro('SaBalloon12_WordIntro_Samaka.m4a', 2901),

  /// The swarm hides the fish.
  popForSamaka('SaBalloon13_Swarm_PopForSamaka.m4a', 3819),

  /// Round 2 idle hint (every time).
  hintSamaka('SaBalloon14_Hint_Samaka.m4a', 2560, once: false),

  /// The fish is caught.
  catchSamaka('SaBalloon15_Catch_Samaka.m4a', 1579),

  /// Round 2 complete: سَـ… سَمَكَة.
  round2Complete('SaBalloon16_Round2_Complete.m4a', 2432),

  /// Repeat after me: سَمَكَة.
  sayItSamaka('SaBalloon17_SayIt_Samaka.m4a', 1899),

  /// Final celebration and goodbye.
  goodbye('SaBalloon18_Celebration_Goodbye.m4a', 5227);

  const SaVoice(this.file, this.ms, {this.once = true});

  final String file;
  final int ms;

  /// Played at most once per game (all but the hints).
  final bool once;

  String get path => 'assets/GamePlay3/$file';

  Duration get duration => Duration(milliseconds: ms);
}
