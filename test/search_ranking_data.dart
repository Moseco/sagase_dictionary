import 'package:drift/drift.dart' show Value;
import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/utils/enums.dart';
import 'package:sagase_dictionary/src/utils/string_utils.dart';

// Adds vocab from search_ranking.json, with only what is needed to search and rank them
Future<void> addSearchRankingVocab(
  AppDatabase database,
  List<dynamic> vocabList,
) async {
  List<PartOfSpeech>? parsePos(List<dynamic>? names) =>
      names?.map((name) => PartOfSpeech.values.byName(name)).toList();

  await database.batch((batch) {
    for (final vocab in vocabList) {
      final int id = vocab['id'];
      batch.insert(
        database.vocabs,
        VocabsCompanion(
          id: Value(id),
          common: Value(vocab['common'] ?? false),
          frequencyScore: Value(vocab['frequencyScore'] ?? 0),
          pos: Value(parsePos(vocab['pos'])),
        ),
      );
      if (vocab['writing'] case final String writing) {
        batch.insert(
          database.vocabWritings,
          VocabWritingsCompanion.insert(vocabId: id, writing: writing),
        );
      }
      for (final reading in vocab['readings']) {
        batch.insert(
          database.vocabReadings,
          VocabReadingsCompanion.insert(
            vocabId: id,
            reading: reading['reading'],
            readingRomaji: reading['romaji'],
            readingRomajiSimplified: Value(reading['romajiSimplified']),
            primaryPair: Value(reading['primaryPair'] ?? false),
          ),
        );
      }
      final words = <String>{};
      for (final definition in vocab['definitions']) {
        final String text = definition['definition'];
        words.addAll(text.toLowerCase().removeDiacritics().splitWords());
        batch.insert(
          database.vocabDefinitions,
          VocabDefinitionsCompanion.insert(
            vocabId: id,
            definition: text,
            pos: Value(parsePos(definition['pos'])),
            miscInfo: Value((definition['miscInfo'] as List?)
                ?.map((name) => MiscellaneousInfo.values.byName(name))
                .toList()),
            waseieigo: false,
          ),
        );
      }
      batch.insertAll(database.vocabDefinitionWords, [
        for (final word in words)
          VocabDefinitionWordsCompanion.insert(word: word, vocabId: id),
      ]);
    }
  });
}
