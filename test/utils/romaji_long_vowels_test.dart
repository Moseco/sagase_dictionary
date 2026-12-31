import 'package:sagase_dictionary/src/utils/romaji_long_vowels.dart';
import 'package:test/test.dart';

void main() {
  group('longVowelSpellings', () {
    test('Adds long vowels', () {
      expect(
        longVowelSpellings('koko'),
        {
          for (final first in ['ko', 'koo', 'kou'])
            for (final second in ['ko', 'koo', 'kou']) '$first$second',
        }..remove('koko'),
      );
      for (final (text, spelling) in [
        ('kyo', 'kyou'),
        ('okii', 'ookii'),
        ('senshu', 'senshuu'),
        ('okasan', 'okaasan'),
        ('onesan', 'oneesan'),
        ('biru', 'biiru'),
        ('shogakko', 'shougakkou'),
      ]) {
        expect(longVowelSpellings(text), contains(spelling), reason: text);
      }
    });

    test('Keeps vowels that are already long', () {
      expect(longVowelSpellings('koukou'), isEmpty);
      expect(longVowelSpellings('kouko'), {'koukoo', 'koukou'});
      expect(longVowelSpellings('ookii'), isEmpty);
    });

    test('No vowels', () {
      expect(longVowelSpellings('n'), isEmpty);
      expect(longVowelSpellings('-'), isEmpty);
      expect(longVowelSpellings(''), isEmpty);
    });

    test('Too many spellings', () {
      expect(longVowelSpellings('internationalization'), isEmpty);
      expect(longVowelSpellings('ko' * 1000), isEmpty);
    });
  });

  group('hasLongVowels', () {
    bool check(
      String text,
      String reading,
      String readingRomaji, {
      bool isGodanUVerb = false,
    }) =>
        hasLongVowels(
          text,
          reading: reading,
          readingRomaji: readingRomaji,
          isGodanUVerb: isGodanUVerb,
        );

    test('Long vowels', () {
      expect(check('koko', 'こうこう', 'koukou'), isTrue);
      expect(check('okii', 'おおきい', 'ookii'), isTrue);
      expect(check('su', 'すう', 'suu'), isTrue);
    });

    test('Only shortens i with the long vowel mark', () {
      expect(check('biru', 'ビール', 'biiru'), isTrue);
      expect(check('ie', 'いいえ', 'iie'), isFalse);
    });

    test('Last vowel of a verb is not long', () {
      expect(check('omo', 'おもう', 'omou', isGodanUVerb: true), isFalse);
      expect(check('su', 'すう', 'suu', isGodanUVerb: true), isFalse);
      // Only the last one
      expect(check('yosou', 'ようそう', 'yousou', isGodanUVerb: true), isTrue);
    });
  });
}
