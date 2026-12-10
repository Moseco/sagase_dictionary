import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/datamodels/spaced_repetition_datas.dart';
import 'package:sagase_dictionary/src/dictionary_builder.dart';
import 'package:sagase_dictionary/src/utils/enums.dart';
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
        expect(
          vocabList.map((e) => e.id),
          [1631370, 1310500, 1578850, 2752010],
        );
      });

      test('Includes writings, readings and definitions', () async {
        final vocabList = await database.vocabsDao.getUsingKanji('行');
        expect(vocabList[1].id, 1310500);
        expect(vocabList[1].writings!.length, 7);
        expect(vocabList[1].writings![0].writing, '上手く行く');
        expect(vocabList[1].readings.length, 1);
        expect(vocabList[1].readings[0].reading, 'うまくいく');
        expect(vocabList[1].definitions.length, 1);
        expect(
          vocabList[1].definitions[0].definition,
          'to go smoothly; to turn out well; to do the trick; to have peaceful relations',
        );
        expect(vocabList[2].id, 1578850);
        expect(vocabList[2].writings!.length, 3);
        expect(vocabList[2].writings![0].writing, '行く');
        expect(vocabList[2].readings.length, 2);
        expect(vocabList[2].readings[0].reading, 'いく');
        expect(vocabList[2].definitions.length, 10);
        expect(
          vocabList[2].definitions[0].definition,
          'to go; to move (in a direction or towards a specific location); to head (towards); to be transported (towards); to reach',
        );
      });

      test('Matches search-only writings', () async {
        // 行ける and 行ける口
        final vocabList = await database.vocabsDao.getUsingKanji('行');
        expect(vocabList[0].id, 1631370);
        expect(vocabList[0].writings![0].writing, '行ける');
        expect(vocabList[0].writings![0].info, [WritingInfo.searchOnlyForm]);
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

        test('Sorts by primary pair', () async {
          final results = await database.vocabsDao.search('un');
          expect(results.length, 6);
          expect(results[0].id, 1001090);
          expect(results[1].id, 2759530);
          expect(results[2].id, 1003430);
          // Definition matches for "unsun karuta"
          expect(results[3].id, 1383800);
          expect(results[4].id, 2679380);
          expect(results[5].id, 2002400);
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
        final results = await database.vocabsDao.search('.');
        expect(results.length, 0);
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
