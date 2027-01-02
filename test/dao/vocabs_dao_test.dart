import 'package:drift/drift.dart' show Value;
import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/datamodels/spaced_repetition_datas.dart';
import 'package:sagase_dictionary/src/dictionary_builder.dart';
import 'package:sagase_dictionary/src/utils/enums.dart';
import 'package:sagase_dictionary/src/utils/string_utils.dart';
import 'package:test/test.dart';

import '../common.dart';

void main() {
  group('VocabsDaoTest', () {
    late AppDatabase database;

    setUp(() async {
      // Create basic database with data
      database = AppDatabase();

      // Vocab
      await DictionaryBuilder.createVocabDictionary(
        database,
        shortJMdict,
        shortPitchAccentData,
        shortFrequencyListData,
      );
    });

    tearDown(() async {
      await database.close();
    });

    // Adds common vocab that only have what is needed to find them by definition
    Future<void> addVocabWithWords(
      List<int> ids,
      List<String> words, {
      List<PartOfSpeech>? pos,
      int frequencyScore = 0,
    }) async {
      await database.batch((batch) {
        for (final id in ids) {
          batch.insert(
            database.vocabs,
            VocabsCompanion(
              id: Value(id),
              common: const Value(true),
              frequencyScore: Value(frequencyScore),
              pos: Value(pos),
            ),
          );
          batch.insert(
            database.vocabDefinitions,
            VocabDefinitionsCompanion.insert(
              vocabId: id,
              definition: words.join(' '),
              waseieigo: false,
            ),
          );
          batch.insertAll(database.vocabDefinitionWords, [
            for (final word in words.join(' ').splitWords().toSet())
              VocabDefinitionWordsCompanion.insert(word: word, vocabId: id),
          ]);
        }
      });
    }

    Future<void> addVocabWithReading(
      int id,
      String reading,
      String readingRomaji, {
      List<PartOfSpeech>? pos,
      int frequencyScore = 0,
    }) async {
      await database.into(database.vocabs).insert(VocabsCompanion(
            id: Value(id),
            pos: Value(pos),
            frequencyScore: Value(frequencyScore),
          ));
      await database
          .into(database.vocabReadings)
          .insert(VocabReadingsCompanion.insert(
            vocabId: id,
            reading: reading,
            readingRomaji: readingRomaji,
            primaryPair: const Value(true),
          ));
      await database
          .into(database.vocabDefinitions)
          .insert(VocabDefinitionsCompanion.insert(
            vocabId: id,
            definition: 'definition',
            waseieigo: false,
          ));
    }

    Future<void> addSpacedRepetitionData(int id, FrontType frontType) async {
      await database.spacedRepetitionDatasDao.set(
        SpacedRepetitionData.initial(
          dictionaryItem: await database.vocabsDao.get(id),
          frontType: frontType,
        ),
      );
    }

    group('get', () {
      group('No front type', () {
        test('Includes writings, readings and definitions', () async {
          final vocab = await database.vocabsDao.get(1000220);
          expect(vocab.id, 1000220);
          expect(vocab.writings!.length, 1);
          expect(vocab.writings![0].writing, '明白');
          expect(vocab.readings.length, 1);
          expect(vocab.readings[0].reading, 'めいはく');
          expect(vocab.definitions.length, 1);
          expect(
            vocab.definitions[0].definition,
            'obvious; clear; plain; evident; apparent; explicit; overt',
          );
        });

        test('Includes the note', () async {
          await database.vocabsDao.setNote(1000220, 'Hello');
          final vocab = await database.vocabsDao.get(1000220);
          expect(vocab.note, 'Hello');
        });
      });

      group('With front type', () {
        test('Spaced repetition does not exist', () async {
          final vocab = await database.vocabsDao.get(
            1000220,
            frontType: FrontType.japanese,
          );
          expect(vocab.id, 1000220);
          expect(vocab.spacedRepetitionData, null);
        });

        test('Spaced repetition does exist', () async {
          await addSpacedRepetitionData(1000220, FrontType.japanese);

          final vocab = await database.vocabsDao.get(
            1000220,
            frontType: FrontType.japanese,
          );
          expect(vocab.id, 1000220);
          expect(vocab.spacedRepetitionData!.frontType, FrontType.japanese);
        });

        test('Spaced repetition both exist', () async {
          await addSpacedRepetitionData(1000220, FrontType.japanese);
          await addSpacedRepetitionData(1000220, FrontType.english);

          final vocab = await database.vocabsDao.get(
            1000220,
            frontType: FrontType.english,
          );
          expect(vocab.id, 1000220);
          expect(vocab.spacedRepetitionData!.frontType, FrontType.english);
        });
      });
    });

    group('getAll', () {
      group('No front type', () {
        test('Includes writings, readings and definitions', () async {
          final vocabList = await database.vocabsDao.getAll([1000220, 1000160]);
          expect(vocabList.length, 2);
          expect(vocabList[0].id, 1000220);
          expect(vocabList[0].writings!.length, 1);
          expect(vocabList[0].writings![0].writing, '明白');
          expect(vocabList[0].readings.length, 1);
          expect(vocabList[0].readings[0].reading, 'めいはく');
          expect(vocabList[0].definitions.length, 1);
          expect(
            vocabList[0].definitions[0].definition,
            'obvious; clear; plain; evident; apparent; explicit; overt',
          );
          expect(vocabList[1].id, 1000160);
          expect(vocabList[1].writings!.length, 1);
          expect(vocabList[1].writings![0].writing, 'Ｔシャツ');
          expect(vocabList[1].readings.length, 1);
          expect(vocabList[1].readings[0].reading, 'ティーシャツ');
          expect(vocabList[1].definitions.length, 1);
          expect(vocabList[1].definitions[0].definition, 'T-shirt; tee shirt');
        });

        test('Includes notes', () async {
          await database.vocabsDao.setNote(1000220, 'Hello');
          final vocabList = await database.vocabsDao.getAll([1000220, 1000160]);
          expect(vocabList[0].note, 'Hello');
          expect(vocabList[1].note, null);
        });
      });

      test('Skips ids missing from the database', () async {
        // Note referencing a vocab that does not exist
        await database.vocabsDao.setNote(999999, 'Orphan note');

        final vocabList =
            await database.vocabsDao.getAll([1000220, 999999, 1000160]);
        expect(vocabList.length, 2);
        expect(vocabList[0].id, 1000220);
        expect(vocabList[1].id, 1000160);
      });

      group('With front type', () {
        test('Spaced repetition does not exist', () async {
          final vocabList = await database.vocabsDao.getAll(
            [1000220, 1000160],
            frontType: FrontType.japanese,
          );
          expect(vocabList[0].id, 1000220);
          expect(vocabList[0].spacedRepetitionData, null);
          expect(vocabList[1].id, 1000160);
          expect(vocabList[1].spacedRepetitionData, null);
        });

        test('Spaced repetition some exist', () async {
          await addSpacedRepetitionData(1000220, FrontType.japanese);

          final vocabList = await database.vocabsDao.getAll(
            [1000220, 1000160],
            frontType: FrontType.japanese,
          );
          expect(vocabList[0].id, 1000220);
          expect(vocabList[0].spacedRepetitionData!.itemId, 1000220);
          expect(vocabList[0].spacedRepetitionData!.itemType,
              DictionaryItemType.vocab);
          expect(
            vocabList[0].spacedRepetitionData!.frontType,
            FrontType.japanese,
          );
          expect(vocabList[1].id, 1000160);
          expect(vocabList[1].spacedRepetitionData, null);
        });

        test('Spaced repetition all exist', () async {
          await addSpacedRepetitionData(1000220, FrontType.japanese);
          await addSpacedRepetitionData(1000160, FrontType.japanese);

          final vocabList = await database.vocabsDao.getAll(
            [1000220, 1000160],
            frontType: FrontType.japanese,
          );
          expect(vocabList[0].id, 1000220);
          expect(vocabList[0].spacedRepetitionData!.itemId, 1000220);
          expect(vocabList[0].spacedRepetitionData!.itemType,
              DictionaryItemType.vocab);
          expect(
            vocabList[0].spacedRepetitionData!.frontType,
            FrontType.japanese,
          );
          expect(vocabList[1].id, 1000160);
          expect(vocabList[1].spacedRepetitionData!.itemId, 1000160);
          expect(vocabList[1].spacedRepetitionData!.itemType,
              DictionaryItemType.vocab);
          expect(
            vocabList[1].spacedRepetitionData!.frontType,
            FrontType.japanese,
          );
        });

        test('Spaced repetition both exist for all', () async {
          await addSpacedRepetitionData(1000220, FrontType.japanese);
          await addSpacedRepetitionData(1000220, FrontType.english);
          await addSpacedRepetitionData(1000160, FrontType.japanese);
          await addSpacedRepetitionData(1000160, FrontType.english);

          final vocabList = await database.vocabsDao.getAll(
            [1000220, 1000160],
            frontType: FrontType.english,
          );
          expect(vocabList[0].id, 1000220);
          expect(vocabList[0].spacedRepetitionData!.itemId, 1000220);
          expect(vocabList[0].spacedRepetitionData!.itemType,
              DictionaryItemType.vocab);
          expect(
            vocabList[0].spacedRepetitionData!.frontType,
            FrontType.english,
          );
          expect(vocabList[1].id, 1000160);
          expect(vocabList[1].spacedRepetitionData!.itemId, 1000160);
          expect(vocabList[1].spacedRepetitionData!.itemType,
              DictionaryItemType.vocab);
          expect(
            vocabList[1].spacedRepetitionData!.frontType,
            FrontType.english,
          );
        });
      });
    });

    test('validateAll', () async {
      final vocabList = await database.vocabsDao.validateAll([1000220, 7]);
      expect(vocabList.length, 1);
      expect(vocabList[0].id, 1000220);
    });

    group('getByWriting', () {
      test('Matching writing', () async {
        final vocabList = await database.vocabsDao.getByWriting('明白');
        expect(vocabList.length, 1);
        expect(vocabList[0].id, 1000220);
        expect(vocabList[0].writings!.length, 1);
        expect(vocabList[0].writings![0].writing, '明白');
        expect(vocabList[0].readings.length, 1);
        expect(vocabList[0].readings[0].reading, 'めいはく');
        expect(vocabList[0].definitions.length, 1);
        expect(
          vocabList[0].definitions[0].definition,
          'obvious; clear; plain; evident; apparent; explicit; overt',
        );
      });

      test('Does not treat a search-only writing as a main form', () async {
        // 2258670 (-ness) has 味 only as a search-only writing and a higher frequency from its kana
        // than 2258680 (sense of taste), which has 味 as a regular writing
        final vocabList = await database.vocabsDao.getByWriting('味');
        expect(vocabList.map((e) => e.id), [1526960, 2258680, 2258670]);
      });
    });

    group('getByReading', () {
      test('Matching reading', () async {
        final vocabList = await database.vocabsDao.getByReading('めいはく');
        expect(vocabList.length, 1);
        expect(vocabList[0].id, 1000220);
        expect(vocabList[0].writings!.length, 1);
        expect(vocabList[0].writings![0].writing, '明白');
        expect(vocabList[0].readings.length, 1);
        expect(vocabList[0].readings[0].reading, 'めいはく');
        expect(vocabList[0].definitions.length, 1);
        expect(
          vocabList[0].definitions[0].definition,
          'obvious; clear; plain; evident; apparent; explicit; overt',
        );
      });

      test('Prefers a primary reading matching the text as given', () async {
        // バレエ (ballet) has the search form ばれえ like バレー (volleyball) and a higher frequency
        final vocabList = await database.vocabsDao.getByReading('バレー');
        expect(vocabList.map((e) => e.id), [1099950, 1099970]);
      });

      test('Treats the first reading as a main form', () async {
        // 鯵 (horse mackerel, common) has the primary pair 鯵/あじ but its first reading is
        // the kana-only アジ, which is also the only reading of アジ (agitation, not common)
        final vocabList = await database.vocabsDao.getByReading('アジ');
        expect(vocabList.map((e) => e.id), [1586400, 1015830]);
      });

      test('Ranks main forms matching the text as given by frequency',
          () async {
        // 味 (flavor) also has the primary reading あじ and a higher frequency than 鯵
        final vocabList = await database.vocabsDao.getByReading('あじ');
        expect(vocabList.map((e) => e.id), [1526960, 1586400, 1015830]);
      });
    });

    group('getByWritingAndReading', () {
      test('Valid', () async {
        final vocabList = await database.vocabsDao.getByWritingAndReading(
          '明白',
          'めいはく',
        );
        expect(vocabList.length, 1);
        expect(vocabList[0].id, 1000220);
        expect(vocabList[0].writings!.length, 1);
        expect(vocabList[0].writings![0].writing, '明白');
        expect(vocabList[0].readings.length, 1);
        expect(vocabList[0].readings[0].reading, 'めいはく');
        expect(vocabList[0].definitions.length, 1);
        expect(
          vocabList[0].definitions[0].definition,
          'obvious; clear; plain; evident; apparent; explicit; overt',
        );
      });

      test('Empty result', () async {
        final vocabList = await database.vocabsDao.getByWritingAndReading(
          '明白',
          'ら',
        );
        expect(vocabList.length, 0);
      });
    });

    group('getUsingKanji', () {
      test('Returns vocab with the kanji in a writing', () async {
        final vocabList = await database.vocabsDao.getUsingKanji('行');
        // 行ける is the most frequent but not common, and the others are almost as frequent
        expect(
          vocabList.map((e) => e.id),
          [1310500, 1578850, 1631370, 2752010],
        );
      });

      test('Common vocab go before others up to three times as frequent',
          () async {
        // The first vocab has the highest score so the ranks are 1, 100, 299 and 301
        const vocabs = [
          (id: 1, common: false, frequencyScore: 1000000),
          (id: 2, common: false, frequencyScore: 999901),
          (id: 3, common: true, frequencyScore: 999702),
          (id: 4, common: true, frequencyScore: 999700),
        ];
        for (final vocab in vocabs) {
          await database.into(database.vocabs).insert(
                VocabsCompanion.insert(
                  id: Value(vocab.id),
                  common: Value(vocab.common),
                  frequencyScore: Value(vocab.frequencyScore),
                ),
              );
          await database.into(database.vocabWritings).insert(
                VocabWritingsCompanion.insert(
                  vocabId: vocab.id,
                  writing: '竹${vocab.id}',
                ),
              );
        }

        final vocabList = await database.vocabsDao.getUsingKanji('竹');
        expect(vocabList.map((e) => e.id), [1, 3, 2, 4]);
      });

      group('Order', () {
        // Vocab go from most to least frequent, so ordering by frequency alone would keep the ids in order
        setUp(() async {
          const searchOnly = [WritingInfo.searchOnlyForm];
          const vocabs = <(int, List<(String, List<WritingInfo>?)>)>[
            // Only writing is a search-only form
            (1, [('ぐら付く', searchOnly)]),
            // Kanji is only in a search-only writing
            (
              2,
              [
                ('気づく', null),
                ('気付く', [WritingInfo.ateji, WritingInfo.searchOnlyForm]),
              ]
            ),
            // Kanji is in a writing that is not the first one
            (
              3,
              [
                ('着ける', null),
                ('付ける', [WritingInfo.rareKanjiForm]),
              ]
            ),
            // Kanji is in the first writing
            (4, [('付く', null)]),
            // First writing is the kanji
            (5, [('付', null)]),
            // First writing is the kanji after skipping a search-only writing
            (6, [('附', searchOnly), ('付', null)]),
          ];
          for (final (id, writings) in vocabs) {
            await database.into(database.vocabs).insert(
                  VocabsCompanion.insert(
                    id: Value(id),
                    // Rare vocab that are only the kanji are not put first
                    common: Value(id == 5 || id == 6),
                    frequencyScore: Value(1000000 - id),
                  ),
                );
            for (final (writing, info) in writings) {
              await database.into(database.vocabWritings).insert(
                    VocabWritingsCompanion.insert(
                      vocabId: id,
                      writing: writing,
                      info: Value(info),
                    ),
                  );
            }
          }
        });

        test('Sorted by where the kanji is used, then by frequency', () async {
          final vocabList = await database.vocabsDao.getUsingKanji('付');
          expect(vocabList.map((e) => e.id), [5, 6, 4, 3, 1, 2]);
        });

        test('Rare vocab that are only the kanji are not put first', () async {
          // Ranks after counting the ones that are not common as three times lower are 15000, 1500, 2000,
          // 9000 and 1000
          const vocabs = [
            (id: 11, writing: '竹', common: false, frequencyScore: 995001),
            (id: 12, writing: '竹', common: false, frequencyScore: 999501),
            (id: 13, writing: '竹', common: true, frequencyScore: 998001),
            (id: 14, writing: '竹林', common: true, frequencyScore: 991001),
            (id: 15, writing: '竹刀', common: true, frequencyScore: 999001),
          ];
          await database.into(database.vocabs).insert(VocabsCompanion.insert(
              id: Value(10), frequencyScore: Value(1000000)));
          for (final vocab in vocabs) {
            await database.into(database.vocabs).insert(VocabsCompanion.insert(
                  id: Value(vocab.id),
                  common: Value(vocab.common),
                  frequencyScore: Value(vocab.frequencyScore),
                ));
            await database.into(database.vocabWritings).insert(
                  VocabWritingsCompanion.insert(
                    vocabId: vocab.id,
                    writing: vocab.writing,
                  ),
                );
          }

          final vocabList = await database.vocabsDao.getUsingKanji('竹');
          expect(vocabList.map((e) => e.id), [12, 13, 15, 14, 11]);
        });

        test('Limit keeps the first vocab', () async {
          final vocabList =
              await database.vocabsDao.getUsingKanji('付', limit: 3);
          expect(vocabList.map((e) => e.id), [5, 6, 4]);
          expect(vocabList[1].writings!.map((e) => e.writing), ['附', '付']);
        });

        test('Limit above the number of vocab', () async {
          final vocabList =
              await database.vocabsDao.getUsingKanji('付', limit: 7);
          expect(vocabList.map((e) => e.id), [5, 6, 4, 3, 1, 2]);
        });
      });

      test('Includes writings, readings and definitions', () async {
        final vocabList = await database.vocabsDao.getUsingKanji('行');
        expect(vocabList[0].id, 1310500);
        expect(vocabList[0].writings!.length, 7);
        expect(vocabList[0].writings![0].writing, '上手く行く');
        expect(vocabList[0].readings.length, 1);
        expect(vocabList[0].readings[0].reading, 'うまくいく');
        expect(vocabList[0].definitions.length, 1);
        expect(
          vocabList[0].definitions[0].definition,
          'to go smoothly; to turn out well; to do the trick; to have peaceful relations',
        );
        expect(vocabList[1].id, 1578850);
        expect(vocabList[1].writings!.length, 3);
        expect(vocabList[1].writings![0].writing, '行く');
        expect(vocabList[1].readings.length, 2);
        expect(vocabList[1].readings[0].reading, 'いく');
        expect(vocabList[1].definitions.length, 10);
        expect(
          vocabList[1].definitions[0].definition,
          'to go; to move (in a direction or towards a specific location); to head (towards); to be transported (towards); to reach',
        );
      });

      test('Matches search-only writings', () async {
        // 行ける and 行ける口
        final vocabList = await database.vocabsDao.getUsingKanji('行');
        expect(vocabList[2].id, 1631370);
        expect(vocabList[2].writings![0].writing, '行ける');
        expect(vocabList[2].writings![0].info, [WritingInfo.searchOnlyForm]);
        expect(vocabList[3].id, 2752010);
        expect(vocabList[3].writings![0].writing, 'いける口');
        expect(vocabList[3].writings![1].writing, '行ける口');
        expect(vocabList[3].writings![1].info, [WritingInfo.searchOnlyForm]);
      });
    });

    group('search', () {
      group('Definition', () {
        test('Single word', () async {
          final results = await database.vocabsDao.search('shirt');
          expect(results.length, 1);
          expect(results[0].id, 1000160);
        });

        test('Partial word', () async {
          final results = await database.vocabsDao.search('shir');
          expect(results.length, 1);
          expect(results[0].id, 1000160);
        });

        test('Multiple words', () async {
          final results = await database.vocabsDao.search('in a flash');
          expect(results.length, 1);
          expect(results[0].id, 1000390);
        });

        test('Single and partial word', () async {
          final results = await database.vocabsDao.search('no ti');
          expect(results.length, 2);
          expect(results[0].id, 1000390);
          expect(results[1].id, 1003430);
        });

        test('Verb ranks above a phrase starting with the search text',
            () async {
          // 食べる (to eat) and クソ食らえ (eat shit!)
          final results = await database.vocabsDao.search('eat');
          expect(results.map((e) => e.id), [1358280, 2055860]);
        });

        test('Verb with and without "to" ranks the same', () async {
          final results = await database.vocabsDao.search('to eat');
          expect(results.map((e) => e.id), [1358280]);
        });

        test('Archaic definition ranks below the same regular definition',
            () async {
          // レインボー and the archaic 虹霓 only have the definition rainbow
          final results = await database.vocabsDao.search('rainbow');
          expect(results.map((e) => e.id), [2059970, 1874980]);
        });

        test('Definition ranks above a matching romaji reading', () async {
          // 行く (to go) and 五 (five) with the reading ご
          final results = await database.vocabsDao.search('go');
          expect(results[0].id, 1578850);
          expect(results.map((e) => e.id), contains(1268060));
        });

        test('Inflected word', () async {
          // 食べる (to eat)
          final results = await database.vocabsDao.search('ate');
          expect(results.map((e) => e.id), contains(1358280));
          expect((await database.vocabsDao.search('eating'))[0].id, 1358280);
        });

        test('Inflected word only finds nouns and verbs', () async {
          await addVocabWithWords([1], ['light'],
              pos: [PartOfSpeech.adjectiveI]);
          await addVocabWithWords([2], ['light'], pos: [PartOfSpeech.noun]);
          final results = await database.vocabsDao.search('lights');
          expect(results.map((e) => e.id), contains(2));
          expect(results.map((e) => e.id), isNot(contains(1)));
          final results2 = await database.vocabsDao.search('light');
          expect(results2.map((e) => e.id), containsAll([1, 2]));
        });

        test('Word that only looks inflected', () async {
          await addVocabWithWords([1], ['your husband;', 'her husband']);
          await addVocabWithWords([2], ['Pacific herring']);
          final results = await database.vocabsDao.search('herring');
          expect(results.map((e) => e.id), contains(2));
          expect(results.map((e) => e.id), isNot(contains(1)));
        });

        test('Exact match is not hidden by popular vocab', () async {
          // Partial word and base form
          for (final (text, other, startId) in [
            ('sneak', 'sneaker', 1),
            ('figures', 'figure', 11),
          ]) {
            final popularIds = List.generate(6, (i) => startId + i);
            final exactId = startId + 6;
            await addVocabWithWords(
              popularIds,
              [other],
              frequencyScore: 1000000,
            );
            await addVocabWithWords([exactId], ['something;', text]);
            await (database.update(database.vocabDefinitions)
                  ..where((definition) => definition.vocabId.equals(exactId)))
                .write(const VocabDefinitionsCompanion(
              miscInfo: Value([MiscellaneousInfo.archaism]),
            ));

            final results = await database.vocabsDao.search(text);
            expect(
              results.map((e) => e.id),
              [...popularIds.take(4), exactId, ...popularIds.skip(4)],
              reason: text,
            );
          }
        });

        test('Exact match that ranks high is not moved', () async {
          await addVocabWithWords([1], ['sneak']);
          await addVocabWithWords([2, 3, 4, 5, 6], ['sneaker']);
          final results = await database.vocabsDao.search('sneak');
          expect(results.map((e) => e.id), [1, 2, 3, 4, 5, 6]);
        });

        test('Spaces instead of hyphens', () async {
          // T-shirt and phonetic-equivalent character
          for (final (text, id) in [
            ('t shirt', 1000160),
            ('t shir', 1000160),
            ('phonetic equivalent character', 1448890),
            ('phonetic equivalent char', 1448890),
          ]) {
            final results = await database.vocabsDao.search(text);
            expect(results.map((e) => e.id), [id], reason: text);
          }
        });

        test('Multiple hyphenated words', () async {
          await addVocabWithWords([1], ['well-fed', 'and', 'well-dressed']);
          for (final text in [
            'well-fed and well-dressed',
            'well-fed and well dressed',
            'well fed and well-dressed',
            'well fed and well dressed',
            'well fed and well dres',
          ]) {
            final results = await database.vocabsDao.search(text);
            expect(results.map((e) => e.id), [1], reason: text);
          }
          expect(await database.vocabsDao.search('well fed or dressed'), []);
        });

        test('Limit does not remove base forms', () async {
          await addVocabWithWords(List.generate(1000, (i) => i + 1), ['ate']);
          // 食べる (to eat)
          final results = await database.vocabsDao.search('ate');
          expect(results.map((e) => e.id), contains(1358280));
        });

        test('Limit does not remove hyphenated words', () async {
          await addVocabWithWords(
            List.generate(500, (i) => i + 1),
            ['part', 'time'],
          );
          await addVocabWithWords([501], ['part-time']);
          final results = await database.vocabsDao.search('part time');
          expect(results.map((e) => e.id), contains(501));
        });

        test('Limit does not remove popular vocab with a partial last word',
            () async {
          await addVocabWithWords(
            List.generate(500, (i) => i + 1),
            ['to', 'bet'],
          );
          await addVocabWithWords(
            [501],
            ['to', 'believe'],
            frequencyScore: 1000000,
          );
          final results = await database.vocabsDao.search('to be');
          expect(results.first.id, 501);
        });

        test('Limit does not remove a whole last word', () async {
          await addVocabWithWords(
            List.generate(500, (i) => i + 1),
            ['to', 'better'],
            frequencyScore: 1000000,
          );
          await addVocabWithWords([501], ['to', 'bet']);
          final results = await database.vocabsDao.search('to bet');
          expect(results.map((e) => e.id), contains(501));
        });

        test('Popular kind of the search text ranks above a partial word',
            () async {
          await addVocabWithWords(
            [1],
            ['railway', 'station'],
            pos: [PartOfSpeech.noun],
            frequencyScore: 980001,
          );
          await addVocabWithWords([2], ['station', 'master']);
          await addVocabWithWords(
            [3],
            ['old', 'station'],
            pos: [PartOfSpeech.noun],
          );
          // Scores are relative to the highest one
          await addVocabWithWords([4], ['other'], frequencyScore: 1000000);
          final results = await database.vocabsDao.search('station');
          expect(results.map((e) => e.id), [1, 2, 3]);
        });

        test('Hyphens instead of spaces', () async {
          // dead language
          final results = await database.vocabsDao.search('dead-language');
          expect(results.map((e) => e.id), [1310840]);
        });

        test('Ending with a hyphen ranks the hyphen first', () async {
          await addVocabWithWords([1], ['part']);
          await addVocabWithWords([2], ['part-timer']);
          final results = await database.vocabsDao.search('part-');
          expect(results.map((e) => e.id).take(2), [2, 1]);
          final results2 = await database.vocabsDao.search('part');
          expect(results2.map((e) => e.id).take(2), [1, 2]);
        });

        test('Ending with + or # ranks the symbol first', () async {
          await addVocabWithWords([1], ['cry'], frequencyScore: 1000000);
          await addVocabWithWords([2], ['C++']);
          await addVocabWithWords([3], ['C#']);
          expect((await database.vocabsDao.search('c++'))[0].id, 2);
          expect((await database.vocabsDao.search('c#'))[0].id, 3);
        });

        test('Full-width text and spaces', () async {
          // dead language
          for (final text in ['dead　language', 'ｄｅａｄ　ｌａｎｇ']) {
            final results = await database.vocabsDao.search(text);
            expect(results.map((e) => e.id), [1310840], reason: text);
          }
        });

        test('Parentheses', () async {
          await addVocabWithWords([1], ['cricket']);
          await addVocabWithWords([2], ['cricket', '(insect,', 'not', 'game)']);
          await addVocabWithWords([3], ['cricket', '(game)']);
          for (final text in ['cricket (game)', 'cricket (gam']) {
            final results = await database.vocabsDao.search(text);
            expect(results.map((e) => e.id), [3, 2], reason: text);
          }
          final results = await database.vocabsDao.search('cricket (');
          expect(results.map((e) => e.id).take(3), [2, 3, 1]);
        });

        test('Words in another order prefer a whole last word', () async {
          await addVocabWithWords([1], ['workplace', 'number']);
          await addVocabWithWords([2], ['work', 'number']);
          final results = await database.vocabsDao.search('number work');
          expect(results.map((e) => e.id), [2, 1]);
        });

        test('Long text', () async {
          final results = await database.vocabsDao.search('eat ' * 250);
          expect(results.map((e) => e.id), contains(1358280));

          final words = List.generate(12000, (i) => 'word${i % 1500}');
          expect(await database.vocabsDao.search(words.join(' ')), isEmpty);
        });
      });

      group('Writing', () {
        test('Complete', () async {
          final results = await database.vocabsDao.search('行く');
          expect(results.length, 1);
          expect(results[0].id, 1578850);
        });

        test('Partial', () async {
          final results = await database.vocabsDao.search('行');
          expect(results.length, 3);
          expect(results[0].id, 1578850);
          expect(results[1].id, 1631370);
          expect(results[2].id, 2752010);
        });

        test('Search-only writing is not a main form', () async {
          // 2258670 (-ness) has 味 only as a search-only writing and a higher frequency from its kana
          // than 2258680 (sense of taste), which has 味 as a regular writing
          final results = await database.vocabsDao.search('味');
          expect(results.map((e) => e.id), [1526960, 2258680, 2258670]);
        });
      });

      group('Reading', () {
        test('Complete', () async {
          final results = await database.vocabsDao.search('きっと');
          expect(results.length, 1);
          expect(results[0].id, 1003430);
        });

        test('Partial', () async {
          final results = await database.vocabsDao.search('きっ');
          expect(results.length, 1);
          expect(results[0].id, 1003430);
        });

        test('Sorts by primary pair', () async {
          final results = await database.vocabsDao.search('うん');
          expect(results.length, 2);
          expect(results[0].id, 1001090);
          expect(results[1].id, 2759530);
        });

        test('Katakana search text', () async {
          final results = await database.vocabsDao.search('メイハク');
          expect(results.length, 1);
          expect(results[0].id, 1000220);
        });

        test('Search text without an iteration mark', () async {
          final results = await database.vocabsDao.search('いすず');
          expect(results.length, 2);
          expect(results[0].id, 5000899);
          expect(results[1].id, 5000900);
        });

        test('Search text with an iteration mark', () async {
          final results = await database.vocabsDao.search('いすゞ');
          expect(results.length, 2);
          expect(results[0].id, 5000899);
          expect(results[1].id, 5000900);
        });

        test('Iteration mark by itself', () async {
          final results = await database.vocabsDao.search('ゝ');
          expect(results.length, 1);
          expect(results[0].id, 1000020);
        });
      });

      test('Long vowel mark after a small tsu', () async {
        for (final text in ['アッー', 'あっー', 'ッー']) {
          expect(await database.vocabsDao.search(text), isEmpty);
        }
      });

      group('Writing with an iteration mark', () {
        test('Search text with the mark', () async {
          final results = await database.vocabsDao.search('いすゞ自動車');
          expect(results.length, 1);
          expect(results[0].id, 5000900);
        });

        test('Search text without the mark', () async {
          final results = await database.vocabsDao.search('いすず自動車');
          expect(results.length, 1);
          expect(results[0].id, 5000900);
        });
      });

      group('Reading romaji', () {
        test('Complete', () async {
          final results = await database.vocabsDao.search('kitto');
          expect(results.length, 1);
          expect(results[0].id, 1003430);
        });

        test('Partial', () async {
          final results = await database.vocabsDao.search('kitt');
          expect(results.length, 1);
          expect(results[0].id, 1003430);
        });

        test('Reading with iteration mark', () async {
          final results = await database.vocabsDao.search('isuzu');
          expect(results.length, 2);
          expect(results[0].id, 5000899);
          expect(results[1].id, 5000900);
        });

        test('Simplified', () async {
          final results = await database.vocabsDao.search('kito');
          expect(results.length, 1);
          expect(results[0].id, 1003430);
        });

        test('Without long vowels', () async {
          await addVocabWithReading(1, 'こうこう', 'koukou');
          await addVocabWithReading(2, 'ここ', 'koko');
          await addVocabWithReading(3, 'ここう', 'kokou');
          await addVocabWithReading(4, 'ココア', 'kokoa', frequencyScore: 1000);
          await addVocabWithReading(5, 'おおきい', 'ookii');
          await addVocabWithReading(6, 'おかあさん', 'okaasan');
          await addVocabWithReading(7, 'ビール', 'biiru');
          for (final (text, ids) in [
            ('koko', [2, 1, 3, 4]),
            ('kōkō', [2, 1, 3, 4]),
            ('koukou', [1]),
            ('okii', [5]),
            ('okasan', [6]),
            ('biru', [7]),
          ]) {
            final results = await database.vocabsDao.search(text);
            expect(results.map((e) => e.id), ids, reason: text);
          }
        });

        test('Without long vowels ranks popular vocab above a definition',
            () async {
          await addVocabWithReading(
            1,
            'きょう',
            'kyou',
            frequencyScore: 1000000,
          );
          await addVocabWithWords([2], ['kyoto']);
          final results = await database.vocabsDao.search('kyo');
          expect(results.map((e) => e.id), [1, 2]);
        });

        test('Last vowel of a verb is not a long vowel', () async {
          await addVocabWithReading(
            1,
            'すう',
            'suu',
            pos: [PartOfSpeech.verbGodanU],
            frequencyScore: 1000000,
          );
          await addVocabWithReading(2, 'すう', 'suu', frequencyScore: 1000000);
          await addVocabWithWords([3], ['su']);
          final results = await database.vocabsDao.search('su');
          final ids = results.map((e) => e.id).toList();
          expect(ids.indexOf(2), lessThan(ids.indexOf(3)));
          expect(ids.indexOf(3), lessThan(ids.indexOf(1)));
        });

        test('With and without an apostrophe after ん', () async {
          await addVocabWithReading(1, 'きんようび', 'kinyoubi');
          await addVocabWithWords([2], ["don't"]);
          for (final text in [
            'kinyoubi',
            "kin'youbi",
            'kinyou',
            "kin'you",
            'kinyobi',
          ]) {
            final results = await database.vocabsDao.search(text);
            expect(results.map((e) => e.id), [1], reason: text);
          }
          final results = await database.vocabsDao.search("don't");
          expect(results.map((e) => e.id), [2]);
        });

        test('With and without a hyphen for a long vowel', () async {
          await addVocabWithReading(1, 'らーめん', 'raamen');
          for (final text in ['raamen', 'ra-men', 'ramen', 'raam', 'ra-m']) {
            final results = await database.vocabsDao.search(text);
            expect(results.map((e) => e.id), [1], reason: text);
          }
        });

        test('Other spellings', () async {
          await addVocabWithReading(1, 'こっち', 'kotchi');
          await addVocabWithReading(2, 'かんぱい', 'kanpai');
          for (final (text, id) in [
            ('kotchi', 1),
            ('kocchi', 1),
            ('kanpai', 2),
            ('kampai', 2),
            ('kamp', 2),
          ]) {
            final results = await database.vocabsDao.search(text);
            expect(results.map((e) => e.id), [id], reason: text);
          }
        });

        test('Vowels that are rarely left out rank as a partial reading',
            () async {
          await addVocabWithReading(1, 'ちいさい', 'chiisai');
          await addVocabWithReading(2, 'ちさいど', 'chisaido');
          await addVocabWithReading(3, 'ちさい', 'chisai');
          await addVocabWithWords([4], ['chisain']);
          final results = await database.vocabsDao.search('chisai');
          expect(results.map((e) => e.id), [3, 4, 1, 2]);
        });

        test('Exact reading of popular vocab is not hidden by definitions',
            () async {
          await addVocabWithWords(
            [1, 2, 3, 4, 5, 6],
            ['make'],
            frequencyScore: 1000000,
          );
          await addVocabWithReading(7, 'まけ', 'make', frequencyScore: 985000);
          await addVocabWithReading(8, 'まけ', 'make', frequencyScore: 990000);
          await addVocabWithReading(9, 'まけ', 'make', frequencyScore: 982000);
          final results = await database.vocabsDao.search('make');
          expect(results.map((e) => e.id), [1, 2, 3, 8, 7, 4, 5, 6, 9]);
        });

        test('Moving up a reading does not skip a common one', () async {
          await addVocabWithReading(1, 'こと', 'koto', frequencyScore: 1000000);
          for (final id in [2, 3]) {
            await addVocabWithReading(id, 'こと', 'koto', frequencyScore: 970000);
            await (database.update(database.vocabs)
                  ..where((vocab) => vocab.id.equals(id)))
                .write(const VocabsCompanion(common: Value(true)));
          }
          await addVocabWithWords([4, 5, 6], ['koto'], frequencyScore: 999000);
          // More frequent but not common
          await addVocabWithReading(7, 'こと', 'koto', frequencyScore: 981000);
          final results = await database.vocabsDao.search('koto');
          expect(results.map((e) => e.id).last, 7);
        });

        test('Exact reading of other vocab is not moved up', () async {
          await addVocabWithWords(
            [1, 2, 3, 4, 5, 6],
            ['game'],
            frequencyScore: 1000000,
          );
          await addVocabWithReading(7, 'ガメ', 'game', frequencyScore: 900000);
          // Popular but not the main reading
          await addVocabWithReading(8, 'ほか', 'hoka', frequencyScore: 990000);
          await database.into(database.vocabReadings).insert(
                VocabReadingsCompanion.insert(
                  vocabId: 8,
                  reading: 'ガメ',
                  readingRomaji: 'game',
                ),
              );
          final results = await database.vocabsDao.search('game');
          expect(results.map((e) => e.id).take(6), [1, 2, 3, 4, 5, 6]);
        });

        test('Moving up a reading keeps the position of an exact match',
            () async {
          await addVocabWithWords(
            [1, 2, 3, 4, 5],
            ['maker'],
            frequencyScore: 1000000,
          );
          await addVocabWithReading(6, 'まけ', 'make', frequencyScore: 980001);
          await addVocabWithWords([7], ['something;', 'make']);
          await (database.update(database.vocabDefinitions)
                ..where((definition) => definition.vocabId.equals(7)))
              .write(const VocabDefinitionsCompanion(
            miscInfo: Value([MiscellaneousInfo.archaism]),
          ));
          final results = await database.vocabsDao.search('make');
          expect(results.map((e) => e.id).take(5), [1, 2, 3, 6, 7]);
        });

        test('Main reading ranks above another reading', () async {
          await addVocabWithReading(1, 'ほか', 'hoka', frequencyScore: 1);
          await database.into(database.vocabReadings).insert(
                VocabReadingsCompanion.insert(
                  vocabId: 1,
                  reading: 'こうこう',
                  readingRomaji: 'koukou',
                ),
              );
          await addVocabWithReading(2, 'こうこう', 'koukou');
          for (final text in ['koukou', 'koko']) {
            final results = await database.vocabsDao.search(text);
            expect(results.map((e) => e.id), [2, 1], reason: text);
          }
        });

        test('Partial reading of popular vocab ranks above a definition',
            () async {
          await addVocabWithReading(
            1,
            'さがす',
            'sagasu',
            frequencyScore: 1000000,
          );
          await addVocabWithReading(2, 'さがく', 'sagaku');
          await addVocabWithWords([3], ['sagas']);
          await addVocabWithWords([4], ['sagacity']);
          final results = await database.vocabsDao.search('saga');
          expect(results.map((e) => e.id), [1, 3, 4, 2]);
        });

        test('Uses the best score if the reading and definition match',
            () async {
          await addVocabWithReading(1, 'たいふう', 'taifuu');
          await database.into(database.vocabDefinitions).insert(
                VocabDefinitionsCompanion.insert(
                  vocabId: 1,
                  definition: 'taif',
                  waseieigo: false,
                ),
              );
          await database.into(database.vocabDefinitionWords).insert(
                VocabDefinitionWordsCompanion.insert(word: 'taif', vocabId: 1),
              );
          await addVocabWithReading(2, 'たいふ', 'taifu', frequencyScore: 9000);
          final results = await database.vocabsDao.search('taif');
          expect(results.map((e) => e.id), [1, 2]);
        });

        test('Sorts by primary pair', () async {
          final results = await database.vocabsDao.search('un');
          expect(results.length, 6);
          expect(results[0].id, 1001090);
          expect(results[1].id, 2759530);
          // Has the reading ううん
          expect(results[2].id, 2002400);
          expect(results[3].id, 1003430);
          // Definition matches for "unsun karuta"
          expect(results[4].id, 1383800);
          expect(results[5].id, 2679380);
        });
      });

      group('Ranking', () {
        // Both vocab have からす and カラス but only 1171450 is common
        for (final text in ['からす', 'カラス', 'karasu']) {
          test('Primary pair ranks the same for $text', () async {
            final results = await database.vocabsDao.search(text);
            expect(results.map((e) => e.id), [1171450, 2831000]);
          });
        }

        test('Katakana prefers a main form matching the text as given',
            () async {
          // 鯵 (horse mackerel) has the first reading アジ like アジ (agitation), which
          // is not common, while 味 (flavor) only matches through the search form
          final results = await database.vocabsDao.search('アジ');
          expect(results.map((e) => e.id), [1586400, 1015830, 1526960]);
        });

        test('Hiragana prefers a main form matching the text as given',
            () async {
          // 味 (flavor) has the primary reading あじ and a higher frequency than 鯵 (horse mackerel)
          final results = await database.vocabsDao.search('あじ');
          expect(results.map((e) => e.id), [1526960, 1586400, 1015830]);
        });

        test('Prefers a primary reading matching the text as given', () async {
          // バレエ (ballet) has the search form ばれえ like バレー (volleyball) and a higher frequency
          final results = await database.vocabsDao.search('バレー');
          expect(results.map((e) => e.id), [1099950, 1099970]);
        });
      });

      group('Wildcards', () {
        test('Wildcard in a writing', () async {
          final results = await database.vocabsDao.search('明*');
          expect(results.length, 1);
          expect(results[0].id, 1000220);
        });

        test('Wildcard in kana', () async {
          final results = await database.vocabsDao.search('めい*く');
          expect(results.length, 1);
          expect(results[0].id, 1000220);
        });

        test('Only a LIKE wildcard character', () async {
          expect(await database.vocabsDao.search('%'), isEmpty);
        });

        test('LIKE wildcard characters are removed from the search text',
            () async {
          final results = await database.vocabsDao.search('明%白');
          expect(results.length, 1);
          expect(results[0].id, 1000220);
        });
      });

      test('Searching with query in reading and definition of vocab', () async {
        final results = await database.vocabsDao.search('ateji');
        expect(results.length, 1);
        expect(results[0].id, 1448890);
      });

      test('Searching only symbols', () async {
        for (final text in ['.', '-', '--', '- -']) {
          expect(await database.vocabsDao.search(text), isEmpty);
        }
      });
    });

    group('Notes', () {
      test('getNote returns null when there is no note', () async {
        final note = await database.vocabsDao.getNote(1000220);
        expect(note, null);
      });

      test('setNote creates a note', () async {
        final createdNote = await database.vocabsDao.setNote(
          1000220,
          'Important',
        );
        expect(createdNote.note, 'Important');
      });

      test('setNote overwrites an existing note', () async {
        await database.vocabsDao.setNote(1000220, 'Important');
        await database.vocabsDao.setNote(1000220, 'Important again');
        final note = await database.vocabsDao.getNote(1000220);
        expect(note!.note, 'Important again');
      });

      test('getAllNotes', () async {
        await database.vocabsDao.setNote(1000220, 'Important');
        await database.vocabsDao.setNote(1000160, 'Other');
        final vocabNotes = await database.vocabsDao.getAllNotes();
        expect(vocabNotes.length, 2);
      });

      test('deleteNote', () async {
        await database.vocabsDao.setNote(1000220, 'Important');
        await database.vocabsDao.deleteNote(1000220);
        final deletedNote = await database.vocabsDao.getNote(1000220);
        expect(deletedNote, null);
      });

      test('deleteAllNotes', () async {
        await database.vocabsDao.setNote(1000220, 'Important');
        await database.vocabsDao.setNote(1000160, 'Other');
        await database.vocabsDao.deleteAllNotes();
        final remainingNotes = await database.vocabsDao.getAllNotes();
        expect(remainingNotes.length, 0);
      });
    });
  });
}
