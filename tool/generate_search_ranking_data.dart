// Creates the data used by test/search_ranking_test.dart from a real dictionary
// Run again after a new dictionary build or a ranking change that is meant to change the results, and check
// the changed ranks in the diff
// Usage: dart run tool/generate_search_ranking_data.dart <dictionary.sqlite>
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as path;
import 'package:sagase_dictionary/sagase_dictionary.dart';

import '../test/search_ranking_data.dart';
import 'eval_definition_search.dart' show matchesAnswer;

// Vocab further down are not included, so they can't rank higher in the test after a change
const _resultLimit = 5;

typedef _Query = ({
  String category,
  String text,
  bool Function(Vocab) isAnswer
});

void main(List<String> arguments) async {
  if (arguments.length != 1 || !File(arguments.single).existsSync()) {
    stderr.writeln(
      'Usage: dart run tool/generate_search_ranking_data.dart '
      '<dictionary.sqlite>',
    );
    exitCode = 64;
    return;
  }

  final toolPath = path.dirname(Platform.script.toFilePath());
  Map<String, dynamic> readJson(String fileName) => jsonDecode(
      File(path.join(toolPath, 'eval', fileName)).readAsStringSync());

  final database = AppDatabase(NativeDatabase(
    File(arguments.single),
    setup: (rawDatabase) => rawDatabase.execute('PRAGMA query_only = ON'),
  ));

  try {
    final queries = await _createQueries(
      database,
      readJson('gold_queries.json'),
      // The test split is left out to not make changes for specific queries in it
      readJson('weak_spot_queries.json')['tune'],
    );

    final vocabById = <int, Vocab>{};
    final answersByQuery = <_Query, List<int>>{};
    for (final query in queries) {
      final results = (await database.vocabsDao.search(query.text))
          .take(_resultLimit)
          .toList();
      final answers = [
        for (final vocab in results)
          if (query.isAnswer(vocab)) vocab.id,
      ];
      if (answers.isEmpty) continue;

      answersByQuery[query] = answers;
      for (final vocab in results) {
        vocabById[vocab.id] = vocab;
      }
    }

    // Scores are relative to the highest frequency score in the dictionary
    final mostFrequentId = await (database.selectOnly(database.vocabs)
          ..addColumns([database.vocabs.id])
          ..orderBy([OrderingTerm.desc(database.vocabs.frequencyScore)])
          ..limit(1))
        .map((row) => row.read(database.vocabs.id)!)
        .getSingle();
    vocabById[mostFrequentId] = await database.vocabsDao.get(mostFrequentId);

    final ids = vocabById.keys.toList()..sort();
    final vocabJson = [for (final id in ids) _toJson(vocabById[id]!)];
    final ranks = await _getRanks(answersByQuery, vocabJson);

    // One vocab or query per line for readable diffs
    final output = File(
      path.join(toolPath, '..', 'test', 'data', 'search_ranking.json'),
    );
    output.writeAsStringSync([
      '{"queries": {',
      [
        for (final MapEntry(key: category, value: queries) in ranks.entries)
          '${jsonEncode(category)}: {\n${[
            for (final MapEntry(key: text, value: data) in queries.entries)
              '${jsonEncode(text)}: ${jsonEncode(data)}',
          ].join(',\n')}\n}',
      ].join(',\n'),
      '}, "vocab": [',
      vocabJson.map(jsonEncode).join(',\n'),
      ']}\n',
    ].join('\n'));
    for (final MapEntry(key: category, value: queries) in ranks.entries) {
      print('$category: ${queries.length} queries');
    }
    print('${ids.length} vocab, ${output.lengthSync() ~/ 1024} KB');
  } finally {
    await database.close();
  }
}

// Gets the ranks when only searching the given vocab. They can differ from the real dictionary, where popular
// vocab can be left out by the search limits.
Future<Map<String, Map<String, dynamic>>> _getRanks(
  Map<_Query, List<int>> answersByQuery,
  List<Map<String, dynamic>> vocabJson,
) async {
  final database = AppDatabase();
  try {
    await addSearchRankingVocab(database, vocabJson);
    final ranks = <String, Map<String, dynamic>>{};
    for (final MapEntry(key: query, value: answers) in answersByQuery.entries) {
      final results = await database.vocabsDao.search(query.text);
      ranks.putIfAbsent(query.category, () => {})[query.text] = {
        'answers': answers,
        'rank': results.indexWhere((vocab) => answers.contains(vocab.id)) + 1,
      };
    }
    return ranks;
  } finally {
    await database.close();
  }
}

Future<List<_Query>> _createQueries(
  AppDatabase database,
  Map<String, dynamic> gold,
  Map<String, dynamic> weakSpots,
) async {
  bool Function(Vocab) isAnswer(dynamic answers) => (vocab) =>
      (answers as List).any((answer) => matchesAnswer(vocab, answer));
  String firstPart(String text) =>
      text.substring(0, min(text.length, max(3, (text.length * 0.6).ceil())));

  final queries = <_Query>[];
  // Each gold query is only used in one way to keep the number of vocab low
  for (final (index, MapEntry(key: text, value: answers))
      in gold.entries.indexed) {
    switch (index % 3) {
      case 0:
        queries.add((
          category: 'English',
          text: text,
          isAnswer: isAnswer(answers),
        ));
      case 1:
        queries.add((
          category: 'Half-typed English',
          text: firstPart(text),
          isAnswer: isAnswer(answers),
        ));
      case 2:
        final vocab = (await database.vocabsDao.search(text))
            .where(isAnswer(answers))
            .firstOrNull;
        if (vocab == null) continue;
        final romaji = vocab.readings.first.readingRomaji;
        final shortened = romaji
            .replaceAll(RegExp('o[ou]'), 'o')
            .replaceAll('uu', 'u')
            .replaceAll('aa', 'a');
        for (final (category, text) in [
          ('Romaji', romaji),
          ('Half-typed romaji', firstPart(romaji)),
          if (shortened != romaji) ('Romaji without long vowels', shortened),
        ]) {
          queries.add((
            category: category,
            text: text,
            isAnswer: (result) => result.id == vocab.id,
          ));
        }
    }
  }
  final hardQueries = {
    for (final category in weakSpots.values)
      ...category as Map<String, dynamic>,
  };
  for (final (index, MapEntry(key: text, value: answers))
      in hardQueries.entries.indexed) {
    if (index.isOdd) continue;
    queries.add((
      category: 'Hard English',
      text: text,
      isAnswer: isAnswer(answers),
    ));
  }
  return queries;
}

Map<String, dynamic> _toJson(Vocab vocab) {
  List<String>? names(List<Enum>? values) =>
      values == null ? null : [for (final value in values) value.name];
  return {
    'id': vocab.id,
    if (vocab.primaryWriting case final writing?) 'writing': writing.writing,
    if (vocab.common) 'common': true,
    if (vocab.frequencyScore > 0) 'frequencyScore': vocab.frequencyScore,
    if (names(vocab.pos) case final pos?) 'pos': pos,
    'readings': [
      for (final reading in vocab.readings)
        {
          'reading': reading.reading,
          'romaji': reading.readingRomaji,
          if (reading.readingRomajiSimplified case final simplified?)
            'romajiSimplified': simplified,
          if (reading.primaryPair) 'primaryPair': true,
        },
    ],
    'definitions': [
      for (final definition in vocab.definitions)
        {
          'definition': definition.definition,
          if (names(definition.pos) case final pos?) 'pos': pos,
          if (names(definition.miscInfo) case final miscInfo?)
            'miscInfo': miscInfo,
        },
    ],
  };
}
