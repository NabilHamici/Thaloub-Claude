/// Arabic cursive joining, from the Unicode joining types (ArabicShaping.txt)
/// of the base letters used in teaching. PDF p13 and p22: «ا، د، ذ، ر، ز، و»
/// do not join the letter after them; this is engine behaviour, not a
/// content exception. Diacritics (fatha etc.) are transparent.
abstract final class ArabicJoining {
  /// Right-joining letters (type R): they join the letter before them but
  /// never the letter after them.
  static const Set<int> _rightJoining = <int>{
    0x0622, 0x0623, 0x0624, 0x0625, 0x0627, // آ أ ؤ إ ا
    0x0629, // ة
    0x062F, 0x0630, 0x0631, 0x0632, // د ذ ر ز
    0x0648, // و
  };

  /// Non-joining letters (type U).
  static const Set<int> _nonJoining = <int>{0x0621}; // ء

  /// The first non-transparent code point of [glyph] (its base letter).
  static int? baseOf(String glyph) {
    for (final int c in glyph.runes) {
      if (!isTransparent(c)) {
        return c;
      }
    }
    return null;
  }

  /// Harakat and other combining marks (type T).
  static bool isTransparent(int c) => (c >= 0x064B && c <= 0x065F) || c == 0x0670 || (c >= 0x06D6 && c <= 0x06ED);

  static bool _isArabicLetter(int c) => c >= 0x0621 && c <= 0x064A;

  /// Whether [glyph]'s letter connects to the letter that follows it.
  static bool joinsNext(String glyph) {
    final int? c = baseOf(glyph);
    return c != null && _isArabicLetter(c) && !_rightJoining.contains(c) && !_nonJoining.contains(c);
  }

  /// Whether [glyph]'s letter accepts a connection from the letter before it.
  static bool joinsPrevious(String glyph) {
    final int? c = baseOf(glyph);
    return c != null && _isArabicLetter(c) && !_nonJoining.contains(c);
  }

  /// Whether [a] followed by [b] (reading order) is a connected pair.
  static bool connects(String a, String b) => joinsNext(a) && joinsPrevious(b);
}
