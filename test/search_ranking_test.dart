import 'dart:convert';
import 'dart:io';

import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/datamodels/vocabs.dart';
import 'package:test/test.dart';

import 'search_ranking_data.dart';

// Searches a small part of the real dictionary to notice when a change makes the ranking worse overall
// Single queries can get worse, as most changes help some queries and hurt others
// Data is created by tool/generate_search_ranking_data.dart
void main() {
  // More first or top 3 results than this can't be lost in a category
  const maxLost = 2;

  final Map<String, dynamic> data = jsonDecode(
    File('test/data/search_ranking.json').readAsStringSync(),
  );

  group('Search ranking', () {
    late AppDatabase database;

    setUpAll(() async {
      database = AppDatabase();
      await addSearchRankingVocab(database, data['vocab']);
    });

    tearDownAll(() async {
      await database.close();
    });

    for (final MapEntry(key: category, value: queries)
        in (data['queries'] as Map<String, dynamic>).entries) {
      test(category, () async {
        final changes = <String>[];
        int lostFirst = 0;
        int lostTop3 = 0;
        for (final MapEntry(key: text, value: query)
            in (queries as Map<String, dynamic>).entries) {
          final int expected = query['rank'];
          final results = await database.vocabsDao.search(text);
          final index = results
              .indexWhere((vocab) => query['answers'].contains(vocab.id));
          // Lower than any other rank, also if there are no results
          final rank = index == -1 ? 1000 : index + 1;
          if (rank == expected) continue;

          lostFirst += (expected == 1 ? 1 : 0) - (rank == 1 ? 1 : 0);
          lostTop3 += (expected <= 3 ? 1 : 0) - (rank <= 3 ? 1 : 0);
          changes.add('$text: $expected -> $rank '
              '(${results.take(3).map(_label).join(', ')})');
        }

        final reason = 'Changed ranks:\n${changes.join('\n')}';
        expect(lostFirst, lessThanOrEqualTo(maxLost), reason: reason);
        expect(lostTop3, lessThanOrEqualTo(maxLost), reason: reason);
      });
    }
  });
}

String _label(Vocab vocab) =>
    vocab.writings?.first.writing ?? vocab.readings.first.reading;
