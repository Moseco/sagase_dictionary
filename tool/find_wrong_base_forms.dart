// Finds words that VocabsDao.search treats as inflected but are probably not a form of the base form,
// such as "herring" from "her". Only lists those that have a result in the top 5 because of it.
//
// The list is for reading through as many are fine. Fix the ones that are wrong with _exclusions and
// _additions in generate_irregular_english_words.dart.
//
// Words that look like any other inflected word are only listed with --all, which is a lot to read but
// some of them are also wrong. With --previous only new words are listed, including those, for after
// updating the dictionary.
//
// Usage: dart run tool/find_wrong_base_forms.dart <WordNet dict folder> <dictionary.sqlite>
//   [--all] [--previous <old dictionary.sqlite>]
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:path/path.dart' as path;
import 'package:sagase_dictionary/sagase_dictionary.dart';
import 'package:sagase_dictionary/src/utils/english_word_forms.dart';

const _resultLimit = 5;

enum _Reason {
  romaji('Also Japanese in romaji'),
  otherBaseForm('A form of another word'),
  notInflected('Not a form of the word in WordNet'),
  unrelated('Has its own meaning in WordNet that is not related'),
  name('Mostly used as a name'),
  ownPlural('Plural with its own meaning in WordNet'),
  other('Others');

  final String title;

  const _Reason(this.title);
}

void main(List<String> arguments) async {
  final args = [...arguments];
  bool showAll = args.remove('--all');
  String? previousPath;
  final previousIndex = args.indexOf('--previous');
  if (previousIndex != -1 && previousIndex + 1 < args.length) {
    previousPath = args[previousIndex + 1];
    args.removeRange(previousIndex, previousIndex + 2);
    showAll = true;
  }
  if (args.length != 2 || args.any((arg) => arg.startsWith('--'))) {
    stderr.writeln(
      'Usage: dart run tool/find_wrong_base_forms.dart '
      '<WordNet dict folder> <dictionary.sqlite> '
      '[--all] [--previous <old dictionary.sqlite>]',
    );
    exitCode = 64;
    return;
  }
  final [wordNetPath, databasePath] = args;
  for (final filePath in [
    databasePath,
    if (previousPath != null) previousPath,
  ]) {
    if (!File(filePath).existsSync()) {
      stderr.writeln('No database at $filePath');
      exitCode = 66;
      return;
    }
  }

  final wordNet = _WordNet(wordNetPath);
  final previousWords = <String>{};
  final previousRomaji = <String>{};
  if (previousPath != null) {
    final previousDatabase = _openDatabase(previousPath);
    previousWords.addAll(await _getDefinitionWords(previousDatabase));
    previousRomaji.addAll(await _getRomaji(previousDatabase));
    await previousDatabase.close();
  }

  final database = _openDatabase(databasePath);
  try {
    final definitionWords = await _getDefinitionWords(database);
    final romaji = await _getRomaji(database);
    final names = await _getNames(database);
    final found = {for (final reason in _Reason.values) reason: <String>[]};

    final words = {
      ...definitionWords,
      ...romaji,
      ...wordNet.inflectedWords.keys,
    }.toList()
      ..sort();
    for (final word in words) {
      // Always a form of the word before it
      if (word.endsWith("'s")) continue;

      // Others do not find anything
      final baseForms =
          englishBaseForms(word).where(definitionWords.contains).toList();
      final isNewWord =
          definitionWords.contains(word) && !previousWords.contains(word) ||
              romaji.contains(word) && !previousRomaji.contains(word);
      final reasons = <String, _Reason>{};
      for (final baseForm in baseForms) {
        if (!isNewWord && previousWords.contains(baseForm)) continue;

        final _Reason reason;
        if (romaji.contains(word)) {
          reason = _Reason.romaji;
        } else if (wordNet.findReason(word, baseForm) case final found?) {
          reason = found;
        } else if (names.contains(word)) {
          reason = _Reason.name;
        } else if (wordNet.isPluralNoun(word)) {
          reason = _Reason.ownPlural;
        } else if (showAll && definitionWords.contains(word)) {
          reason = _Reason.other;
        } else {
          continue;
        }
        reasons[baseForm] = reason;
      }
      if (reasons.isEmpty) continue;

      final results =
          (await database.vocabsDao.search(word)).take(_resultLimit).toList();
      for (final MapEntry(key: baseForm, value: reason) in reasons.entries) {
        final index = results.indexWhere(
          (vocab) => _isOnlyFoundBy(vocab, word, baseForm, baseForms),
        );
        if (index == -1) continue;
        final vocab = results[index];
        found[reason]!.add('  $word -> $baseForm: #${index + 1} '
            '${vocab.primaryWriting?.writing ?? vocab.readings.first.reading} '
            '(${vocab.definitions.first.definition.split(';').first})');
      }
    }

    for (final MapEntry(key: reason, value: lines) in found.entries) {
      if (!showAll && reason == _Reason.other) continue;
      print('${reason.title}: ${lines.length}');
      lines.forEach(print);
      print('');
    }
  } finally {
    await database.close();
  }
}

// If the vocab is a result for the word because of the base form and nothing else
bool _isOnlyFoundBy(
  Vocab vocab,
  String word,
  String baseForm,
  List<String> baseForms,
) {
  if (vocab.readings.any((reading) => reading.readingRomaji == word)) {
    return false;
  }
  final vocabWords = {
    for (final definition in vocab.definitions)
      ...definition.definition.toLowerCase().removeDiacritics().splitWords(),
  };
  return vocabWords.contains(baseForm) &&
      !vocabWords.any((vocabWord) => vocabWord.startsWith(word)) &&
      !baseForms.any((e) => e != baseForm && vocabWords.contains(e));
}

class _WordNet {
  final _nouns = <String>{};
  final _verbs = <String>{};
  // Words used to explain each word, and the other words that it is linked to
  final _relatedWords = <String, Set<String>>{};
  // Regular inflected forms of nouns and verbs with the words they are a form of
  final inflectedWords = <String, Set<String>>{};

  _WordNet(String wordNetPath) {
    final synsetWords = <String, List<String>>{};
    final synsetLinks = <String, List<String>>{};
    for (final pos in ['noun', 'verb', 'adj', 'adv']) {
      for (final line in File(path.join(wordNetPath, 'data.$pos'))
          .readAsLinesSync(encoding: latin1)) {
        // The license
        if (line.startsWith('  ')) continue;

        // offset, file number, type, hexadecimal word count, then each word with an id, the link
        // count, and for each link a symbol, offset, type and the words it is between
        final [data, gloss] = line.split(' | ');
        final fields = data.trim().split(' ');
        final wordCount = int.parse(fields[3], radix: 16);
        final words = [
          for (int i = 0; i < wordCount; i++)
            fields[4 + i * 2]
                .replaceFirst(RegExp(r'\(.*\)$'), '')
                .toLowerCase(),
        ];
        final linkCount = int.parse(fields[4 + wordCount * 2]);
        final type = _synsetType(fields[2]);
        final synset = '$type${fields[0]}';
        synsetWords[synset] = words;
        synsetLinks[synset] = [
          for (int i = 0; i < linkCount; i++)
            '${_synsetType(fields[7 + wordCount * 2 + i * 4])}'
                '${fields[6 + wordCount * 2 + i * 4]}',
        ];
        if (type == 'n') _nouns.addAll(words);
        if (type == 'v') _verbs.addAll(words);
        for (final word in words) {
          (_relatedWords[word] ??= {})
              .addAll([...words, ...gloss.toLowerCase().splitWords()]);
        }
      }
    }
    for (final MapEntry(key: synset, value: links) in synsetLinks.entries) {
      final linkedWords = [for (final link in links) ...?synsetWords[link]];
      for (final word in synsetWords[synset]!) {
        _relatedWords[word]!.addAll(linkedWords);
      }
    }

    void addInflectedWords(Set<String> words, List<String> Function(String) f) {
      for (final word in words) {
        if (!_simpleWordRegExp.hasMatch(word)) continue;
        for (final inflected in f(word)) {
          (inflectedWords[inflected] ??= {}).add(word);
        }
      }
    }

    addInflectedWords({..._nouns, ..._verbs}, _getPlurals);
    addInflectedWords(_verbs, _getVerbForms);
  }

  // Why the word is probably not a form of the base form, or null if it probably is
  _Reason? findReason(String word, String baseForm) {
    final regularBaseForms = inflectedWords[word] ?? const {};
    if (!regularBaseForms.contains(baseForm)) {
      if (englishBaseForms(word).any(regularBaseForms.contains)) {
        return _Reason.otherBaseForm;
      }
      final isVerbForm = word.endsWith('ing') || word.endsWith('ed');
      if (!_verbs.contains(baseForm) &&
          (isVerbForm || !_nouns.contains(baseForm))) {
        return _Reason.notInflected;
      }
    }

    final relatedWords = _relatedWords[word];
    if (relatedWords == null ||
        relatedWords.any((related) => related.startsWith(baseForm)) ||
        (_relatedWords[baseForm]?.contains(word) ?? false)) {
      return null;
    }
    return _Reason.unrelated;
  }

  bool isPluralNoun(String word) => word.endsWith('s') && _nouns.contains(word);

  // Adjectives have two types that are the same for links
  static String _synsetType(String type) => type == 's' ? 'a' : type;
}

final _simpleWordRegExp = RegExp(r'^[a-z]{2,}$');
final _consonantYRegExp = RegExp(r'[^aeiou]y$');
final _esPluralRegExp = RegExp(r'(s|x|z|ch|sh)$');
final _doubledRegExp = RegExp(r'([^aeiou]|qu|^)[aeiou][^aeiouwxy]$');
final _vowelsRegExp = RegExp(r'[aeiouy]+');

List<String> _getPlurals(String word) {
  if (word.contains(_consonantYRegExp)) return ['${_withoutLast(word)}ies'];
  return [word.contains(_esPluralRegExp) ? '${word}es' : '${word}s'];
}

List<String> _getVerbForms(String word) {
  if (word.contains(_consonantYRegExp)) {
    return ['${_withoutLast(word)}ied', '${word}ing'];
  }
  if (word.endsWith('ie')) {
    return ['${word}d', '${_withoutLast(_withoutLast(word))}ying'];
  }
  if (word.contains(RegExp(r'[eoy]e$'))) return ['${word}d', '${word}ing'];
  if (word.endsWith('e')) return ['${word}d', '${_withoutLast(word)}ing'];

  final isDoubled = word.contains(_doubledRegExp);
  final doubled = '$word${word[word.length - 1]}';
  return [
    // Longer words can be either depending on the stress
    if (!isDoubled || _vowelsRegExp.allMatches(word).length > 1) ...[
      '${word}ed',
      '${word}ing',
    ],
    if (isDoubled) ...['${doubled}ed', '${doubled}ing'],
  ];
}

String _withoutLast(String word) => word.substring(0, word.length - 1);

// query_only makes any write, including a schema migration, fail
AppDatabase _openDatabase(String databasePath) => AppDatabase(NativeDatabase(
      File(databasePath),
      setup: (rawDatabase) => rawDatabase.execute('PRAGMA query_only = ON'),
    ));

Future<Set<String>> _getDefinitionWords(AppDatabase database) async {
  final word = database.vocabDefinitionWords.word;
  final query = database.selectOnly(
    database.vocabDefinitionWords,
    distinct: true,
  )..addColumns([word]);
  return (await query.map((row) => row.read(word)!.toLowerCase()).get())
      .toSet();
}

Future<Set<String>> _getRomaji(AppDatabase database) async {
  final romaji = database.vocabReadings.readingRomaji;
  final query = database.selectOnly(database.vocabReadings, distinct: true)
    ..addColumns([romaji]);
  return (await query.map((row) => row.read(romaji)!).get()).toSet();
}

final _wordRegExp = RegExp(r"[A-Za-z']+");

// Words in definitions that mostly start with an uppercase letter
Future<Set<String>> _getNames(AppDatabase database) async {
  final definition = database.vocabDefinitions.definition;
  final query = database.selectOnly(database.vocabDefinitions)
    ..addColumns([definition]);
  // Positive when more are uppercase
  final counts = <String, int>{};
  for (final text in await query.map((row) => row.read(definition)!).get()) {
    for (final match in _wordRegExp.allMatches(text.removeDiacritics())) {
      final word = match[0]!;
      final lowercase = word.toLowerCase();
      final isName = word[0] != lowercase[0];
      counts[lowercase] = (counts[lowercase] ?? 0) + (isName ? 1 : -1);
    }
  }
  return {
    for (final MapEntry(key: word, value: count) in counts.entries)
      if (count > 0) word,
  };
}
