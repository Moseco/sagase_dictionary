import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/datamodels/dictionary_item.dart';
import 'package:sagase_dictionary/src/datamodels/spaced_repetition_datas.dart';
import 'package:sagase_dictionary/src/dictionary_builder.dart';
import 'package:sagase_dictionary/src/utils/enums.dart';
import 'package:sagase_dictionary/src/utils/string_utils.dart';
import 'package:test/test.dart';

import '../common.dart';

void main() {
  group('SpacedRepetitionDatasDaoTest', () {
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

      // Radicals
      await DictionaryBuilder.createRadicalDictionary(
        database,
        shortRadicalData,
        shortKanjiStrokeData,
      );

      // Kanji
      await DictionaryBuilder.createKanjiDictionary(
        database,
        shortKanjidic2,
        shortKanjiComponentData,
        shortKradfile,
        shortKanjiStrokeData,
      );

      // Grammar
      await DictionaryBuilder.createGrammarDictionary(
        database,
        shortGrammarInput,
      );
    });

    tearDown(() async {
      await database.close();
    });

    Future<void> setData(
      DictionaryItem item, {
      FrontType frontType = FrontType.japanese,
      int repetitions = 0,
    }) async {
      await database.spacedRepetitionDatasDao.set(
        SpacedRepetitionData.initial(
          dictionaryItem: item,
          frontType: frontType,
        ).copyWith(repetitions: repetitions),
      );
    }

    group('set', () {
      group('Vocab', () {
        Future<SpacedRepetitionData?> getData() async {
          return (await database.vocabsDao
                  .get(1000160, frontType: FrontType.japanese))
              .spacedRepetitionData;
        }

        test('Inserts new data', () async {
          await setData(await database.vocabsDao.get(1000160));

          expect((await getData())!.repetitions, 0);
        });

        test('Overwrites existing data', () async {
          final vocab = await database.vocabsDao.get(1000160);
          await setData(vocab);
          await setData(vocab, repetitions: 1);

          expect((await getData())!.repetitions, 1);
        });
      });

      group('Kanji', () {
        Future<SpacedRepetitionData?> getData() async {
          return (await database.kanjisDao.getAll(
            ['亜'.kanjiCodePoint()],
            frontType: FrontType.japanese,
          ))[0]
              .spacedRepetitionData;
        }

        test('Inserts new data', () async {
          await setData((await database.kanjisDao.get('亜'.kanjiCodePoint()))!);

          final data = (await getData())!;
          expect(data.itemId, '亜'.kanjiCodePoint());
          expect(data.itemType, DictionaryItemType.kanji);
          expect(data.repetitions, 0);
        });

        test('Overwrites existing data', () async {
          final kanji = (await database.kanjisDao.get('亜'.kanjiCodePoint()))!;
          await setData(kanji);
          await setData(kanji, repetitions: 2);

          expect((await getData())!.repetitions, 2);
        });
      });

      group('Grammar', () {
        Future<SpacedRepetitionData?> getData() async {
          return (await database.grammarsDao.getAll(
            [1],
            frontType: FrontType.japanese,
          ))[0]
              .spacedRepetitionData;
        }

        test('Inserts new data', () async {
          await setData(await database.grammarsDao.get(1));

          final data = (await getData())!;
          expect(data.itemId, 1);
          expect(data.itemType, DictionaryItemType.grammar);
          expect(data.repetitions, 0);
        });

        test('Overwrites existing data', () async {
          final grammar = await database.grammarsDao.get(1);
          await setData(grammar);
          await setData(grammar, repetitions: 3);

          expect((await getData())!.repetitions, 3);
        });
      });
    });

    group('deleteSpacedRepetitionData', () {
      test('Vocab', () async {
        final vocab = await database.vocabsDao.get(1000160);
        await setData(vocab);

        await database.spacedRepetitionDatasDao
            .deleteSpacedRepetitionData(vocab, FrontType.japanese);

        expect(
          (await database.vocabsDao.get(1000160, frontType: FrontType.japanese))
              .spacedRepetitionData,
          null,
        );
      });

      test('Kanji', () async {
        final kanji = (await database.kanjisDao.get('亜'.kanjiCodePoint()))!;
        await setData(kanji);

        await database.spacedRepetitionDatasDao
            .deleteSpacedRepetitionData(kanji, FrontType.japanese);

        final kanjiList = await database.kanjisDao.getAll(
          [kanji.id],
          frontType: FrontType.japanese,
        );
        expect(kanjiList[0].spacedRepetitionData, null);
      });

      test('Grammar', () async {
        final grammar = await database.grammarsDao.get(1);
        await setData(grammar);

        await database.spacedRepetitionDatasDao
            .deleteSpacedRepetitionData(grammar, FrontType.japanese);

        final grammarList = await database.grammarsDao.getAll(
          [1],
          frontType: FrontType.japanese,
        );
        expect(grammarList[0].spacedRepetitionData, null);
      });
    });

    group('getAll', () {
      test('Data for each front type', () async {
        final vocab = await database.vocabsDao.get(1000160);
        await setData(vocab, frontType: FrontType.japanese);
        await setData(vocab, frontType: FrontType.english);

        final results = await database.spacedRepetitionDatasDao.getAll();
        expect(results.length, 2);
      });

      test('Data for each item type', () async {
        final kanji = (await database.kanjisDao.get('亜'.kanjiCodePoint()))!;
        await setData(await database.vocabsDao.get(1000160));
        await setData(kanji);
        await setData(await database.grammarsDao.get(1));

        final results = await database.spacedRepetitionDatasDao.getAll();
        expect(results.length, 3);

        final vocabData =
            results.firstWhere((r) => r.itemType == DictionaryItemType.vocab);
        expect(vocabData.itemId, 1000160);

        final kanjiData =
            results.firstWhere((r) => r.itemType == DictionaryItemType.kanji);
        expect(kanjiData.itemId, kanji.id);

        final grammarData =
            results.firstWhere((r) => r.itemType == DictionaryItemType.grammar);
        expect(grammarData.itemId, 1);
      });
    });

    test('deleteAll', () async {
      await setData(await database.vocabsDao.get(1000160));

      await database.spacedRepetitionDatasDao.deleteAll();

      expect(
        (await database.spacedRepetitionDatasDao.getAll()).length,
        0,
      );
    });
  });
}
