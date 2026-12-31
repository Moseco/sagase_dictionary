import 'dart:math';

import 'package:sagase_dictionary/src/datamodels/vocabs.dart';
import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/utils/english_word_forms.dart';
import 'package:sagase_dictionary/src/utils/enum_utils.dart';
import 'package:sagase_dictionary/src/utils/enums.dart';
import 'package:sagase_dictionary/src/utils/string_utils.dart';

// Scores vocab found by searching with English or romaji text, higher is better
// The score is how well the vocab matches plus how frequent it is
class DefinitionSearchRanker {
  // The lowest match when the search text is in a definition, including inside of parentheses
  static const _minMatch = 0.1;
  // Puts vocab that only have the words apart, such as in different glosses, below all others
  static const _separateWordsPenalty = 1.0;
  // Added when the words are apart but the last one is a whole word, which is still below all others
  static const _wholeLastWordBonus = 0.5;
  // Applied when the last word is only the start of a word in the gloss, as when still typing
  static const _partialWordWeight = 0.8;
  // Match when the gloss only adds one of these verbs, such as "to be surprised" for "surprised"
  // Above base forms, as "to surprise" has another meaning
  static const _linkingVerbMatch = 0.85;
  static const _linkingVerbs = {'be', 'get', 'become', 'feel'};
  // Match when all glosses of a popular noun are a kind of the search text, such as "railway station" for
  // "station". Others would hide better matches, such as "royal grandson" or the phrase "you said".
  static const _kindOfMatch = 0.85;
  // Highest match when the gloss has punctuation that is not in the search text, as those are often
  // interjections like "look!"
  static const _punctuatedMatch = 0.9;
  // Applied when only a base form of the search text matches, such as "write" for "wrote"
  // Low enough that popular words rarely rank above a definition that is exactly the search text
  static const _baseFormWeight = 0.82;
  // Also applied when the search text ends like a verb and only a noun matches, such as the vehicle for
  // "trained". Not lower as the noun is often related, such as "interest" for "interested".
  static const _nounOfVerbFormWeight = 0.9;
  // Applied when the search text ends with a symbol that the gloss does not have, such as "part" for
  // "part-" and "cry" for "c++". With more text a hyphen is ignored, as in "ice-cream" for "ice cream"
  static const _missingEndingSymbolWeight = 0.45;
  static const _missingParentheticalWeight = 0.6;
  // Applied when searching for a verb with "to" and the gloss is not a verb
  static const _notVerbWeight = 0.9;
  static const _romajiReadingMatch = 0.9;
  // Higher values push half-typed English words down
  static const _partialReadingMatch = 0.6;
  static const _otherReadingPenalty = 0.05;
  // Low enough that popular vocab rarely rank above a reading that is exactly the search text
  static const _shortenedReadingPenalty = 0.1;
  static const _frequencyWeight = 0.4;
  static const _commonBonus = 0.05;
  static const _uncommonWeight = 0.6;
  // Closer to other definitions as the search text is often also vulgar, and those results should not be
  // below popular words that only start with it
  static const _offensiveWeight = 0.85;
  static const _phraseWeight = 0.85;

  // Vocab with a lower rank are rarely what is searched for if the search text also has a better match,
  // such as the reading ガメ for "game"
  static const _popularRankLimit = 20000;

  static const _uncommonSenseInfo = {
    MiscellaneousInfo.archaism,
    MiscellaneousInfo.obsoleteTerm,
    MiscellaneousInfo.rare,
    MiscellaneousInfo.datedTerm,
  };
  static const _offensiveInfo = {
    MiscellaneousInfo.vulgar,
    MiscellaneousInfo.derogatory,
  };
  static const _phraseInfo = {
    MiscellaneousInfo.proverb,
    MiscellaneousInfo.idiomaticExpression,
    MiscellaneousInfo.yojijukugo,
    MiscellaneousInfo.quotation,
  };
  // Parts of speech that can match a base form in addition to nouns and verbs
  static const _otherInflectedPos = {
    PartOfSpeech.auxiliaryV,
    PartOfSpeech.copula,
    PartOfSpeech.counter,
    PartOfSpeech.numeric,
    PartOfSpeech.suffix,
  };

  // Parts of speech that match a form of "to be" in addition to verbs
  static const _otherVerbPos = {
    PartOfSpeech.auxiliaryV,
    PartOfSpeech.copula,
  };

  static final _whitespaceRegExp = RegExp(r'\s+');
  static final _hyphenRegExp = RegExp(r'\b-\b');
  // Not other punctuation, as abbreviations like "prof." are for longer words
  static final _endingSymbolRegExp = RegExp(r'[-+#]$');
  static final _verbEndingRegExp = RegExp(r'(ing|ed)$');
  // The "to" of verbs is treated like an article
  static final _articleRegExp = RegExp(r'^(to|a|an|the) ');
  // Allows one nested level as in "dog (Canis (lupus) familiaris)"
  static final _parentheticalRegExp = RegExp(r'\((?:[^()]|\([^()]*\))*\)');
  // A parenthetical that is still being typed
  static final _openParentheticalRegExp = RegExp(r'\([^)]*$');

  // The search text without parentheticals, as they are not in the glosses it is compared to
  late final String _query;
  late final List<String> _queryWords;
  // All words of the search text, including the ones in parentheticals
  late final List<String> _searchWords;
  late final bool _isVerbQuery;
  // Words of each base form as they can be hyphenated, such as "x-ray" for "x-rays"
  late final List<List<String>> _baseForms;
  late final bool _hasVerbEnding;
  // The search text as typed if it ends with one of the symbols or has a parenthetical
  late final String? _endingSymbolText;
  late final String? _parentheticalText;
  final int _maxFrequencyScore;
  // Kept as splitting a definition is slow and the glosses are needed again to find exact matches
  final Map<VocabDefinition, List<String>> _glosses = Map.identity();

  // The search text must be lowercase and without diacritics
  DefinitionSearchRanker(String searchText, this._maxFrequencyScore) {
    final fullText = _collapseWhitespace(searchText).trim();
    String text = _collapseWhitespace(fullText
            .replaceAll(_parentheticalRegExp, ' ')
            .replaceFirst(_openParentheticalRegExp, ' '))
        .trim();
    // Everything is in parentheses
    if (text.splitWords().isEmpty) text = fullText;

    _isVerbQuery = text.startsWith('to ');
    _parentheticalText = text != fullText ? _removeArticle(fullText) : null;
    _searchWords = _separateHyphens(_removeArticle(fullText)).splitWords();

    // Hyphens are separated last to not remove the start of words like "a-line"
    text = _removeArticle(text);
    _query = _separateHyphens(text);
    _queryWords = _query.splitWords();
    _endingSymbolText = _endingSymbolRegExp.hasMatch(text) ? text : null;
    _hasVerbEnding = _verbEndingRegExp.hasMatch(text);
    final words = text.splitWords();
    _baseForms = [
      if (words.length == 1)
        for (final baseForm in englishBaseForms(words.single))
          _separateHyphens(baseForm).splitWords(),
    ];
  }

  // Returns null if a single word is not matched, which happens for vocab found by a base form that is
  // not used as a noun or verb
  double? scoreDefinitionMatch(Vocab vocab) {
    final match = definitionMatch(
      vocab.definitions,
      vocabPos: vocab.pos,
      isPopular: isPopular(vocab),
    );
    if (match == 0 &&
        !vocab.definitions.any(
          (definition) => _containsQuery(definition, vocab.pos),
        )) {
      if (_searchWords.length == 1) return null;
      return _popularity(vocab) -
          _separateWordsPenalty +
          (_hasWholeLastWord(vocab) ? _wholeLastWordBonus : 0);
    }
    return max(match, _minMatch) + _popularity(vocab);
  }

  // Score of a vocab with a reading that is exactly the search text in romaji
  // Shortened is for when the search text is missing long vowels of the reading
  double scoreReadingMatch(
    Vocab vocab, {
    required bool mainReading,
    bool shortened = false,
  }) {
    return _romajiReadingMatch -
        (mainReading ? 0 : _otherReadingPenalty) -
        (shortened ? _shortenedReadingPenalty : 0) +
        _popularity(vocab);
  }

  // Score of a vocab with a reading that starts with the search text in romaji
  double scorePartialReadingMatch(Vocab vocab) {
    return _partialReadingMatch + _popularity(vocab);
  }

  bool isPopular(Vocab vocab) =>
      vocab.frequencyScore > 0 && _frequencyRank(vocab) < _popularRankLimit;

  // If a gloss is the search text, no matter how low the definition scores
  bool hasExactGloss(Vocab vocab) {
    return vocab.definitions.any((definition) => _getGlosses(definition)
        .any((gloss) => _separateHyphens(_removeArticle(gloss)) == _query));
  }

  // If the search text is anywhere in the definition, including the parts ignored by definitionMatch
  bool _containsQuery(
    VocabDefinition definition,
    List<PartOfSpeech>? vocabPos,
  ) {
    final isInflected = _isInflected(definition, vocabPos);
    return _separateHyphens(_normalize(definition.definition))
        .split(';')
        .any((gloss) {
      if (!_containsLastWord(gloss, _searchWords, _baseForms)) return false;
      final words = gloss.splitWords();
      return _wordsMatch(words, _searchWords) > 0 ||
          _getBaseForms(gloss, isInflected).any((baseForm) =>
              _wordsMatch(words, baseForm, allowPartial: false) > 0);
    });
  }

  bool _hasWholeLastWord(Vocab vocab) {
    return vocab.definitions.any((definition) =>
        _separateHyphens(_normalize(definition.definition))
            .splitWords()
            .contains(_searchWords.lastOrNull));
  }

  // If words in the definition can be inflected as it is for a noun or verb
  // For example, "lights" is not a form of the adjective "light"
  static bool _isInflected(
    VocabDefinition definition,
    List<PartOfSpeech>? vocabPos,
  ) {
    // Definitions only have the parts of speech that are not shared by all definitions of the vocab
    final pos = [...?vocabPos, ...?definition.pos];
    return pos.isEmpty ||
        pos.any(
            (e) => e.isNoun() || e.isVerb() || _otherInflectedPos.contains(e));
  }

  static bool _isVerb(
    VocabDefinition definition,
    List<PartOfSpeech>? vocabPos,
  ) {
    final pos = [...?vocabPos, ...?definition.pos];
    return pos.isEmpty ||
        pos.any((e) => e.isVerb() || _otherVerbPos.contains(e));
  }

  static bool _isNoun(
    VocabDefinition definition,
    List<PartOfSpeech>? vocabPos,
  ) {
    return [...?vocabPos, ...?definition.pos].any((e) => e.isNoun());
  }

  // Returns no glosses if none of them can match
  List<String> _getGlosses(VocabDefinition definition) {
    return _glosses[definition] ??= _containsLastWord(
            _normalize(definition.definition), _queryWords, _baseForms)
        ? splitGlosses(definition.definition)
        : const [];
  }

  // Most text does not match, so this is used to skip it before the slower steps
  static bool _containsLastWord(
    String text,
    List<String> words,
    List<List<String>> baseForms,
  ) {
    return words.isEmpty ||
        text.contains(words.last) ||
        baseForms.any((baseForm) => text.contains(baseForm.last));
  }

  // The base forms that can match the gloss, verbs can also be expressions
  List<List<String>> _getBaseForms(String gloss, bool isInflected) {
    return isInflected || gloss.trimLeft().startsWith('to ')
        ? _baseForms
        : const [];
  }

  double definitionMatch(
    List<VocabDefinition> definitions, {
    List<PartOfSpeech>? vocabPos,
    bool isPopular = false,
  }) {
    final parentheticalText = _parentheticalText;
    double best = 0;
    for (int i = 0; i < definitions.length; i++) {
      final miscInfo = definitions[i].miscInfo ?? const [];
      double senseWeight = 1 / (1 + 0.15 * i);
      if (miscInfo.any(_uncommonSenseInfo.contains)) {
        senseWeight *= _uncommonWeight;
      } else if (miscInfo.any(_offensiveInfo.contains)) {
        senseWeight *= _offensiveWeight;
      }
      if (miscInfo.any(_phraseInfo.contains)) senseWeight *= _phraseWeight;
      if (parentheticalText != null &&
          !_normalize(definitions[i].definition).contains(parentheticalText)) {
        senseWeight *= _missingParentheticalWeight;
      }

      final isInflected = _isInflected(definitions[i], vocabPos);
      final isVerb = _isVerb(definitions[i], vocabPos);
      final glosses = _getGlosses(definitions[i]);
      if (isPopular &&
          glosses.isNotEmpty &&
          _isNoun(definitions[i], vocabPos) &&
          glosses.every(_isKindOfQuery)) {
        best = max(best, _kindOfMatch * senseWeight);
      }
      for (int j = 0; j < glosses.length; j++) {
        final glossWeight = 1 - 0.05 * min(j, 5);
        final match = glossMatch(
          glosses[j],
          isInflected: isInflected,
          isVerb: isVerb,
        );
        best = max(best, match * senseWeight * glossWeight);
      }
    }

    return best;
  }

  // If a gloss from splitGlosses only adds one word before the search text
  bool _isKindOfQuery(String gloss) {
    if (_isVerbQuery || gloss.startsWith('to ')) return false;
    final text = _separateHyphens(_removeArticle(gloss));
    final firstSpace = text.indexOf(' ');
    return firstSpace != -1 && text.substring(firstSpace + 1) == _query;
  }

  // How well a gloss from splitGlosses matches the search text
  double glossMatch(
    String gloss, {
    bool isInflected = true,
    bool isVerb = true,
  }) {
    final baseForms = _getBaseForms(gloss, isInflected);
    if (!_containsLastWord(gloss, _queryWords, baseForms)) return 0;

    final text = _separateHyphens(_removeArticle(gloss));

    double match;
    if (text == _query) {
      match = 1;
    } else {
      final glossWords = text.splitWords();
      match = min(_wordsMatch(glossWords, _queryWords), _punctuatedMatch);
      final baseFormWeight =
          _hasVerbEnding && !isVerb && !gloss.startsWith('to ')
              ? _baseFormWeight * _nounOfVerbFormWeight
              : _baseFormWeight;
      for (final baseForm in baseForms) {
        final baseFormMatch =
            _wordsMatch(glossWords, baseForm, allowPartial: false);
        match = max(match, baseFormMatch * baseFormWeight);
      }
      final endingSymbolText = _endingSymbolText;
      if (endingSymbolText != null &&
          !_removeArticle(gloss).contains(endingSymbolText)) {
        match *= _missingEndingSymbolWeight;
      }
    }

    if (_isVerbQuery && !gloss.startsWith('to ')) {
      match *= _notVerbWeight;
    }
    return match;
  }

  static double _wordsMatch(
    List<String> glossWords,
    List<String> words, {
    bool allowPartial = true,
  }) {
    if (words.isEmpty) return 0;

    final last = words.length - 1;
    final coverage = words.length / glossWords.length;
    double best = 0;
    outer:
    for (int start = 0; start < glossWords.length - last; start++) {
      for (int i = 0; i < last; i++) {
        if (glossWords[start + i] != words[i]) continue outer;
      }
      final isWholeWord = glossWords[start + last] == words[last];
      if (!isWholeWord &&
          !(allowPartial && glossWords[start + last].startsWith(words[last]))) {
        continue;
      }

      final double match;
      if (isWholeWord &&
          start == 1 &&
          glossWords.length == words.length + 1 &&
          _linkingVerbs.contains(glossWords.first)) {
        match = _linkingVerbMatch;
      } else if (start > 0) {
        match = 0.25 + 0.25 * coverage;
      } else if (coverage < 1) {
        match = 0.6 + 0.15 * coverage;
      } else {
        match = 1;
      }
      best = max(best, isWholeWord ? match : match * _partialWordWeight);
    }
    return best;
  }

  double _popularity(Vocab vocab) {
    double popularity = vocab.common ? _commonBonus : 0;
    if (vocab.frequencyScore > 0) {
      // The scores are linear in rank, so compare ranks on a log scale instead
      popularity += _frequencyWeight *
          (1 - log(_frequencyRank(vocab) + 1) / log(_maxFrequencyScore + 1));
    }
    return popularity;
  }

  int _frequencyRank(Vocab vocab) => _maxFrequencyScore - vocab.frequencyScore;

  static List<String> splitGlosses(String definition) {
    String text = _normalize(definition);
    // Parentheticals are removed before splitting as they can contain the separator
    if (text.contains('(')) {
      text = _collapseWhitespace(text.replaceAll(_parentheticalRegExp, ' '));
    }
    return [for (final gloss in text.split(';')) gloss.trim()];
  }

  static String _normalize(String text) =>
      text.toLowerCase().removeDiacritics();

  // Hyphenated words are treated as separate words as they are often written without the hyphen
  static String _separateHyphens(String text) {
    return text.contains('-') ? text.replaceAll(_hyphenRegExp, ' ') : text;
  }

  static String _collapseWhitespace(String text) {
    return text.replaceAll(_whitespaceRegExp, ' ');
  }

  static String _removeArticle(String text) {
    return text.replaceFirst(_articleRegExp, '');
  }
}
