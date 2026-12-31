// Measures how well VocabsDao.search ranks the expected vocab for English queries
// Usage: dart run tool/eval_definition_search.dart <dictionary.sqlite> [--json out.json]
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:path/path.dart' as path;
import 'package:sagase_dictionary/sagase_dictionary.dart';

const _resultLimit = 10;
const _timingQueries = ['eat', 'water', 'to', 'to be', 'the'];
const _timingRuns = 20;

// Romaji queries that should lead with the Japanese word
const _romajiQueries = {
  'neko': ['猫'],
  'taberu': ['食べる'],
  'sushi': ['寿司'],
  'kanji': ['漢字'],
  'sake': ['酒'],
  'tokyo': ['東京'],
};

void main(List<String> arguments) async {
  final args = [...arguments];
  String? jsonPath;
  final jsonIndex = args.indexOf('--json');
  if (jsonIndex != -1 && jsonIndex + 1 < args.length) {
    jsonPath = args[jsonIndex + 1];
    args.removeRange(jsonIndex, jsonIndex + 2);
  }
  if (args.length != 1 || args.single.startsWith('--')) {
    stderr.writeln(
      'Usage: dart run tool/eval_definition_search.dart '
      '<dictionary.sqlite> [--json out.json]',
    );
    exitCode = 64;
    return;
  }

  final databaseFile = File(args.single);
  if (!databaseFile.existsSync()) {
    stderr.writeln('No database at ${databaseFile.path}');
    exitCode = 66;
    return;
  }

  final evalPath =
      path.join(path.dirname(Platform.script.toFilePath()), 'eval');
  final goldQueries = _parseQueries(_readJson(evalPath, 'gold_queries.json'));
  // Queries that are harder than the gold ones, by split and category
  final weakSpotQueries = _readJson(evalPath, 'weak_spot_queries.json');

  // query_only makes any write, including a schema migration, fail
  final database = AppDatabase(NativeDatabase(
    databaseFile,
    setup: (rawDatabase) => rawDatabase.execute('PRAGMA query_only = ON'),
  ));

  try {
    final gold = await _evaluate(database, goldQueries);
    final weakSpots = {
      for (final MapEntry(key: split, value: categories)
          in weakSpotQueries.entries)
        split: {
          for (final MapEntry(key: category, value: queries)
              in (categories as Map<String, dynamic>).entries)
            category: await _evaluate(database, _parseQueries(queries)),
        },
    };
    final romaji = await _evaluate(database, _romajiQueries);
    final timings = await _measureTimings(database);

    final metrics = _metrics(gold);
    _printMetrics('English queries', gold);

    final misses = gold.where((result) => result.rank != 1).toList();
    print('\nMisses (not first): ${misses.length}');
    misses.forEach(_printResult);

    for (final MapEntry(key: split, value: categories) in weakSpots.entries) {
      final results = categories.values.expand((results) => results).toList();
      print('');
      _printMetrics('Weak spot queries ($split)', results);
      for (final MapEntry(key: category, value: results)
          in categories.entries) {
        final metrics = _metrics(results);
        print('    ${category.padRight(20)} '
            'top-1 ${_percent(metrics.top1).padLeft(6)}, '
            'top-3 ${_percent(metrics.top3).padLeft(6)} '
            '(${results.length})');
      }
      // The test split is for checking changes made using the tune split, so its misses are not
      // shown to avoid making changes for specific queries in it
      if (split != 'test') {
        print('  Misses');
        results.where((result) => result.rank != 1).forEach(_printResult);
      }
    }

    print('\nRomaji queries');
    romaji.forEach(_printResult);

    print('\nsearch() time over $_timingRuns runs');
    for (final timing in timings) {
      print('  ${timing.query.padRight(6)} '
          'mean ${timing.mean.toStringAsFixed(1).padLeft(6)} ms, '
          'worst ${timing.worst.toStringAsFixed(1).padLeft(6)} ms');
    }

    if (jsonPath != null) {
      File(jsonPath).writeAsStringSync(
        const JsonEncoder.withIndent(' ').convert({
          'top1': metrics.top1,
          'top3': metrics.top3,
          'mrr10': metrics.mrr,
          'queries': {for (final result in gold) result.query: result.toJson()},
          'weakSpots': {
            for (final MapEntry(key: split, value: categories)
                in weakSpots.entries)
              split: {
                for (final results in categories.values)
                  for (final result in results) result.query: result.toJson(),
              },
          },
          'romaji': {
            for (final result in romaji) result.query: result.toJson(),
          },
          'timings': {
            for (final timing in timings)
              timing.query: {'meanMs': timing.mean, 'worstMs': timing.worst},
          },
        }),
      );
    }
  } finally {
    await database.close();
  }
}

Map<String, dynamic> _readJson(String directory, String fileName) =>
    jsonDecode(File(path.join(directory, fileName)).readAsStringSync());

Map<String, List<String>> _parseQueries(Map<String, dynamic> json) =>
    json.map((query, answers) => MapEntry(query, (answers as List).cast()));

class _QueryResult {
  final String query;
  final List<String> answers;
  // 1-based rank of the first correct result, null if not in the top results
  final int? rank;
  final List<Vocab> topVocab;

  _QueryResult(this.query, this.answers, this.rank, this.topVocab);

  Map<String, dynamic> toJson() => {
        'answers': answers,
        'rank': rank,
        'top': [
          for (final vocab in topVocab) {'id': vocab.id, 'text': _label(vocab)},
        ],
      };
}

Future<List<_QueryResult>> _evaluate(
  AppDatabase database,
  Map<String, List<String>> queries,
) async {
  final results = <_QueryResult>[];
  for (final MapEntry(key: query, value: answers) in queries.entries) {
    final topVocab =
        (await database.vocabsDao.search(query)).take(_resultLimit).toList();
    final index = topVocab
        .indexWhere((vocab) => answers.any((a) => matchesAnswer(vocab, a)));
    results.add(
      _QueryResult(query, answers, index == -1 ? null : index + 1, topVocab),
    );
  }
  return results;
}

final _kanaRegExp = RegExp(r'^[\u3040-\u30ff]+$');

bool matchesAnswer(Vocab vocab, String answer) {
  final writings = vocab.writings ?? [];
  // Kana answers are for vocab that are normally not written another way
  if (!_kanaRegExp.hasMatch(answer)) {
    return writings.any((writing) => writing.writing == answer);
  }
  return vocab.readings.first.reading == answer &&
      (writings.isEmpty || vocab.isUsuallyKanaAlone());
}

({double top1, double top3, double mrr}) _metrics(List<_QueryResult> results) {
  double share(int maxRank) =>
      results
          .where((result) => (result.rank ?? maxRank + 1) <= maxRank)
          .length /
      results.length;

  final reciprocalRanks = results
      .map((result) => result.rank == null ? 0.0 : 1 / result.rank!)
      .reduce((a, b) => a + b);

  return (
    top1: share(1),
    top3: share(3),
    mrr: reciprocalRanks / results.length,
  );
}

Future<List<({String query, double mean, double worst})>> _measureTimings(
  AppDatabase database,
) async {
  final timings = <({String query, double mean, double worst})>[];
  for (final query in _timingQueries) {
    // Warm up
    await database.vocabsDao.search(query);

    final times = <double>[];
    for (int i = 0; i < _timingRuns; i++) {
      final stopwatch = Stopwatch()..start();
      await database.vocabsDao.search(query);
      times.add(stopwatch.elapsedMicroseconds / 1000);
    }
    timings.add((
      query: query,
      mean: times.reduce((a, b) => a + b) / times.length,
      worst: times.reduce((a, b) => a > b ? a : b),
    ));
  }
  return timings;
}

void _printMetrics(String title, List<_QueryResult> results) {
  final metrics = _metrics(results);
  print('$title: ${results.length}');
  print('  Top-1:  ${_percent(metrics.top1)}');
  print('  Top-3:  ${_percent(metrics.top3)}');
  print('  MRR@10: ${metrics.mrr.toStringAsFixed(3)}');
}

void _printResult(_QueryResult result) {
  print('  ${result.query} [${result.answers.join('/')}] '
      'rank ${result.rank ?? '-'}: '
      '${result.topVocab.take(5).map(_label).join(', ')}');
}

String _label(Vocab vocab) =>
    vocab.primaryWriting?.writing ?? vocab.readings.first.reading;

String _percent(double value) => '${(value * 100).toStringAsFixed(1)}%';
