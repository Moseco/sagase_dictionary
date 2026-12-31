import 'package:sagase_dictionary/src/utils/irregular_english_words.dart';

// Possible base forms of an inflected English word, not including the word itself
// Covers plurals and verb forms. Results that are not real words are fine for searching as they will
// not match anything, but wrong results that are real words should be avoided. Those are often very
// common words, such as "hat" for "hating", and would rank above what was searched for.
List<String> englishBaseForms(String word) {
  final irregular = irregularEnglishWords[word];
  // Words that only look inflected have no base forms, such as "herring"
  // Irregular words ending in s can also be regular, such as "lives" from "life" and "live"
  if (irregular != null && (irregular.isEmpty || !word.endsWith('s'))) {
    return irregular;
  }

  final forms = {...?irregular};
  if (word.length <= 3 || _onlyEndingRegExp.hasMatch(word)) {
    return forms.toList();
  }

  void addVerbStem(String stem) {
    if (!stem.contains(_vowelRegExp)) return;
    forms.add('${stem}e');
    // These would have doubled the consonant if there was no "e", as in planing and planning
    if (_shortStemRegExp.hasMatch(stem)) return;
    // Shorter stems are only an "e" away from the base form, as in owed
    if (stem.length >= 3 && !_latinStemRegExp.hasMatch(stem)) forms.add(stem);
    if (stem.length > 3 && _doubledConsonantRegExp.hasMatch(stem)) {
      forms.add(stem.substring(0, stem.length - 1));
    }
  }

  String withoutEnd(int length) => word.substring(0, word.length - length);

  if (word.endsWith("'s")) {
    forms.add(withoutEnd(2));
  } else if (word.endsWith('s')) {
    if (!_notPluralRegExp.hasMatch(word)) {
      forms.add(withoutEnd(1));
      if (word.endsWith('ies') && word.length > 4) {
        forms.add('${withoutEnd(3)}y');
      }
      if (_esPluralRegExp.hasMatch(word)) forms.add(withoutEnd(2));
    }
  } else if (word.endsWith('men')) {
    // For example, policemen
    if (word.length > 4) forms.add('${withoutEnd(2)}an');
  } else if (word.endsWith('ied')) {
    if (word.length > 4) forms.add('${withoutEnd(3)}y');
    forms.add(withoutEnd(1));
  } else if (word.endsWith('eed')) {
    // For example, agreed and sauteed, but not need and seed
    if (word.length > 4) forms.addAll([withoutEnd(1), withoutEnd(2)]);
  } else if (word.endsWith('ed')) {
    addVerbStem(withoutEnd(2));
  } else if (_wholeStemIngRegExp.hasMatch(word)) {
    forms.add(withoutEnd(3));
  } else if (word.endsWith('ing')) {
    addVerbStem(withoutEnd(3));
  }

  return forms.toList();
}

// Not an ending when there is no word before it, as when still typing "free-standing"
final _onlyEndingRegExp = RegExp(r'-(s|ed|ing)$');
final _vowelRegExp = RegExp(r'[aeiouy]');
// Nothing is removed before the ending of words like being, going and seeing
final _wholeStemIngRegExp = RegExp(r'[eo]ing$');
// One syllable ending in a single vowel and a consonant that is doubled before verb endings
final _shortStemRegExp = RegExp(r'^[^aeiouy]*[aeiouy][^aeiouwxy]$');
// Verbs like polarised always have an "e", while "polaris" and "digitalis" are found in names.
// Not after another s, as "emphasis" and "synthesis" are related to the verb.
final _latinStemRegExp = RegExp(r'[^s]is$');
// Not f, s and z as those are normally part of the base form, as in kiss
final _doubledConsonantRegExp = RegExp(r'([^aeioufsz])\1$');
// Four letters ending in us or is are mostly the start of a Japanese word in romaji, such as "yous" of
// "yousu", so plurals like "skis" are listed as irregular instead
final _notPluralRegExp = RegExp(r'(ss|^..[iu]s)$');
// The o and single s endings need more letters to not match words like toes and uses
final _esPluralRegExp = RegExp(r'(ss|x|zz|tz|ch|sh|.[aiu]s|...o)es$');
