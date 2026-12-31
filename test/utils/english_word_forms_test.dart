import 'package:sagase_dictionary/src/utils/english_word_forms.dart';
import 'package:test/test.dart';

void main() {
  group('englishBaseForms', () {
    const inflected = {
      // Plurals and third person
      'cats': 'cat',
      'houses': 'house',
      'boxes': 'box',
      'goes': 'go',
      'cities': 'city',
      'leaves': 'leaf',
      'knives': 'knife',
      'toes': 'toe',
      'heroes': 'hero',
      'uses': 'use',
      'buses': 'bus',
      'viruses': 'virus',
      'gases': 'gas',
      'policemen': 'policeman',
      'menus': 'menu',
      'taxis': 'taxi',
      "mother's": 'mother',
      // Past tense
      'walked': 'walk',
      'liked': 'like',
      'stopped': 'stop',
      'tried': 'try',
      'died': 'die',
      'agreed': 'agree',
      'freed': 'free',
      'sauteed': 'saute',
      'googled': 'google',
      'mixed': 'mix',
      // Continuous
      'eating': 'eat',
      'making': 'make',
      'running': 'run',
      'falling': 'fall',
      'lying': 'lie',
      'studying': 'study',
      'planning': 'plan',
      'planing': 'plane',
      'using': 'use',
      'missing': 'miss',
      'being': 'be',
      'doing': 'do',
      'seeing': 'see',
      // Irregular
      'children': 'child',
      'went': 'go',
      'wrote': 'write',
      'learnt': 'learn',
      'forbade': 'forbid',
      'women': 'woman',
      'cacti': 'cactus',
      'ad-libbed': 'ad-lib',
      // Missing in WordNet
      'does': 'do',
      'lenses': 'lens',
      'pasted': 'paste',
      'people': 'person',
      'skis': 'ski',
    };
    for (final MapEntry(key: word, value: baseForm) in inflected.entries) {
      test('$word is a form of $baseForm', () {
        expect(englishBaseForms(word), contains(baseForm));
      });
    }

    test('No other real words', () {
      const otherWords = {
        // Would have a doubled consonant
        'noted': 'not',
        'hating': 'hat',
        'caring': 'car',
        'planing': 'plan',
        'used': 'us',
        'pasted': 'past',
        // The "e" is not removed before the ending
        'being': 'bee',
        'doing': 'doe',
        // Endings that are only used by some words
        'toes': 'to',
        'uses': 'us',
        'horses': 'hors',
        'caves': 'cafe',
        'saves': 'safe',
        'gives': 'gif',
        // The doubled consonant is part of the base form
        'added': 'ad',
        'hissing': 'his',
        // Names in Latin
        'polarised': 'polaris',
        'digitalising': 'digitalis',
        // Listed with only the right base form
        'secreted': 'secret',
        'severed': 'severe',
        'clothed': 'cloth',
      };
      for (final MapEntry(key: word, value: other) in otherWords.entries) {
        expect(englishBaseForms(word), isNot(contains(other)), reason: word);
        expect(englishBaseForms(word), isNotEmpty, reason: word);
      }
    });

    test('Irregular words that can also be regular', () {
      expect(englishBaseForms('leaves'), containsAll(['leaf', 'leave']));
      expect(englishBaseForms('lives'), containsAll(['life', 'live']));
    });

    test('Words that only look inflected', () {
      const words = 'class bus this gas red omen born thing king spring bring '
          'need seed feed weed herring earring inning incoming corned dogged '
          'wicked species goods tapas stamina cola mores briefs';
      for (final word in words.split(' ')) {
        expect(englishBaseForms(word), isEmpty, reason: word);
      }
    });

    test('Romaji that is still being typed', () {
      // The start of 様子 and 大切
      for (final word in ['yous', 'tais']) {
        expect(englishBaseForms(word), isEmpty, reason: word);
      }
      // 斜面 and 路面
      for (final word in ['shamen', 'romen']) {
        expect(englishBaseForms(word), isEmpty, reason: word);
      }
    });

    test('Only an ending after a hyphen', () {
      for (final word in ['free-s', 'well-ed', 'free-ing']) {
        expect(englishBaseForms(word), isEmpty, reason: word);
      }
      expect(englishBaseForms('x-rays'), ['x-ray']);
    });

    test('Base forms and short text', () {
      for (final word in ['eat', 'cat', 's', 'ed', 'ing', '']) {
        expect(englishBaseForms(word), isEmpty, reason: word);
      }
    });
  });
}
