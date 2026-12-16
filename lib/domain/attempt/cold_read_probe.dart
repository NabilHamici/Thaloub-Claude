/// The only cold-read item Stage 4 may show.
///
/// It is the PDF's FTH-01 word (p14, p25), shown before step 1 as a
/// baseline. It is not a transfer word. No other word is approved.
abstract final class ColdReadProbe {
  static const String id = 'FTH-01-baseline';

  /// Before any path step. The PDF's post-training `cold_read` is a
  /// different probe and is not this one.
  static const String kind = 'baseline_cold_read';

  /// Logical Unicode with fatha on each letter. Not a picture, not audio.
  static const String itemId = 'رَسَمَ';

  static const int round = 1;
}

/// The PDF's post-training cold read (p14: after Game 4 — here the end of
/// step 9 round 4 — and before the meaning picture; p28 §11.2 scoring).
/// The child reads «رَسَمَ» alone (no audio model, no hint, no picture); an
/// adult scores it behind the adult gate. It was seen in training, so it is
/// a cold read of the trained word, not an unseen transfer word.
abstract final class PostTrainingReadProbe {
  static const String id = 'FTH-01-post-game4';
  static const String kind = 'cold_read';
  static const String itemId = 'رَسَمَ';
  static const int round = 1;
}
