const _longVowels = {
  'a': ['a', 'aa'],
  'i': ['i', 'ii'],
  'u': ['u', 'uu'],
  'e': ['e', 'ee'],
  'o': ['o', 'oo', 'ou'],
};

// Text with more spellings is mostly long English words
const _maxSpellings = 500;

// Romaji that the text can be short for when typed without long vowels, not including the text itself
// For example, "koko" can be short for "koukou" and "okii" for "ookii"
Set<String> longVowelSpellings(String text) {
  List<String> spellings = [''];
  for (int i = 0; i < text.length; i++) {
    final letter = text[i];
    final previous = i > 0 ? text[i - 1] : '';
    final next = i < text.length - 1 ? text[i + 1] : '';
    final isAlreadyLong = letter == previous ||
        letter == next ||
        (letter == 'o' && next == 'u') ||
        (letter == 'u' && previous == 'o');
    final options = isAlreadyLong ? null : _longVowels[letter];
    spellings = [
      for (final spelling in spellings)
        for (final option in options ?? [letter]) '$spelling$option',
    ];
    if (spellings.length > _maxSpellings) return {};
  }
  return spellings.toSet()..remove(text);
}

// If the vowels that a spelling from longVowelSpellings adds to the text are long in the reading
bool hasLongVowels(
  String text, {
  required String reading,
  required String readingRomaji,
  required bool isGodanUVerb,
}) {
  // The い in 小さい and いいえ is not shortened, only ones with the mark like ビール
  int countLongI(String romaji) => 'ii'.allMatches(romaji).length;
  if (countLongI(readingRomaji) > countLongI(text) && !reading.contains('ー')) {
    return false;
  }
  // The last う of verbs like 思う and 吸う is separate from the vowel before it
  return !isGodanUVerb ||
      !reading.endsWith('う') ||
      text.endsWith(readingRomaji.substring(readingRomaji.length - 2));
}
