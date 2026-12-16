/// Teaching-content switches shared by the letter steps.
///
/// The client's correction (Dec 2026): at this stage the child learns the
/// letters and their fatha sounds only — no example vocabulary words in the
/// letter intros (the PDF's letter-intro template, §10.2, has none either).
/// The original scenes are kept in code behind this switch rather than
/// deleted, so they can be restored in one place if the decision changes.
const bool kTeachExampleWords = false;

/// Whether Home's adventure cards show their words (the open «رَسَمَ» card
/// and the locked «مَسَكَ / دَفَعَ / وَقَفَ» cards). Off: FTH-01's child
/// experience shows no word outside رَ، سَ، مَ and the approved «رَسَمَ»
/// where the PDF places it (PDF p7, p14: Home does not reveal the target
/// word; Stage 6 vocabulary clarification). The cards, art and lock stay.
const bool kHomeShowsAdventureWords = false;
