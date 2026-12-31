import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/datamodels/spaced_repetition_datas.dart';
import 'package:sagase_dictionary/src/dictionary_builder.dart';
import 'package:sagase_dictionary/src/utils/enums.dart';
import 'package:sagase_dictionary/src/utils/string_utils.dart';
import 'package:test/test.dart';

import '../common.dart';

void main() {
  group('KanjisDaoTest', () {
    late AppDatabase database;

    setUp(() async {
      // Create basic database with data
      database = AppDatabase();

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
    });

    tearDown(() async {
      await database.close();
    });

    Future<void> addSpacedRepetitionData(
      String kanji,
      FrontType frontType,
    ) async {
      await database.spacedRepetitionDatasDao.set(
        SpacedRepetitionData.initial(
          dictionaryItem:
              (await database.kanjisDao.get(kanji.kanjiCodePoint()))!,
          frontType: frontType,
        ),
      );
    }

    group('get', () {
      group('Without front type', () {
        test('Kanji does not exist', () async {
          final kanji = await database.kanjisDao.get('s'.kanjiCodePoint());
          expect(kanji, null);
        });

        test('Kanji exists', () async {
          await database.kanjisDao.setNote('亜'.kanjiCodePoint(), 'Hello');
          final kanji = await database.kanjisDao.get('亜'.kanjiCodePoint());
          expect(kanji!.kanji, '亜');
          expect(kanji.note, 'Hello');
        });
      });

      group('With front type', () {
        test('Kanji does not exist', () async {
          final kanji = await database.kanjisDao.get(
            's'.kanjiCodePoint(),
            frontType: FrontType.japanese,
          );
          expect(kanji, null);
        });

        test('Spaced repetition does not exist', () async {
          final kanji = await database.kanjisDao.get(
            '亜'.kanjiCodePoint(),
            frontType: FrontType.japanese,
          );
          expect(kanji!.kanji, '亜');
          expect(kanji.spacedRepetitionData, null);
        });

        test('Spaced repetition does exist', () async {
          await addSpacedRepetitionData('亜', FrontType.japanese);

          final kanji = await database.kanjisDao.get(
            '亜'.kanjiCodePoint(),
            frontType: FrontType.japanese,
          );
          expect(kanji!.kanji, '亜');
          expect(kanji.spacedRepetitionData!.frontType, FrontType.japanese);
        });

        test('Spaced repetition both exist', () async {
          await addSpacedRepetitionData('亜', FrontType.japanese);
          await addSpacedRepetitionData('亜', FrontType.english);

          final kanji = await database.kanjisDao.get(
            '亜'.kanjiCodePoint(),
            frontType: FrontType.english,
          );
          expect(kanji!.kanji, '亜');
          expect(kanji.spacedRepetitionData!.frontType, FrontType.english);
        });
      });
    });

    group('getKanji', () {
      test('Kanji does not exist', () async {
        final kanji = await database.kanjisDao.getKanji('s');
        expect(kanji, null);
      });

      test('Kanji exists', () async {
        final kanji = await database.kanjisDao.getKanji('悪');
        expect(kanji!.kanji, '悪');
      });
    });

    group('getAll', () {
      test('One kanji does not exist', () async {
        // Note referencing a kanji that does not exist
        await database.kanjisDao.setNote('s'.kanjiCodePoint(), 'Orphan note');

        final kanjiList = await database.kanjisDao.getAll(
          ['亜'.kanjiCodePoint(), 's'.kanjiCodePoint()],
        );
        expect(kanjiList.length, 1);
        expect(kanjiList[0].kanji, '亜');
      });

      group('No front type', () {
        test('Includes readings', () async {
          final kanjiList = await database.kanjisDao.getAll(
            ['亜'.kanjiCodePoint(), '悪'.kanjiCodePoint()],
          );
          expect(kanjiList.length, 2);
          expect(kanjiList[0].kanji, '亜');
          expect(kanjiList[0].onReadings!.length, 1);
          expect(kanjiList[0].onReadings![0].reading, 'ア');
          expect(kanjiList[0].kunReadings!.length, 1);
          expect(kanjiList[0].kunReadings![0].reading, 'つ.ぐ');
          expect(kanjiList[0].nanori!.length, 3);
          expect(kanjiList[0].nanori![0].reading, 'や');
          expect(kanjiList[1].kanji, '悪');
          expect(kanjiList[1].onReadings!.length, 2);
          expect(kanjiList[1].onReadings![0].reading, 'アク');
          expect(kanjiList[1].kunReadings!.length, 9);
          expect(kanjiList[1].kunReadings![0].reading, 'わる.い');
          expect(kanjiList[1].nanori, null);
        });

        test('Includes notes', () async {
          await database.kanjisDao.setNote('亜'.kanjiCodePoint(), 'Hello');
          final kanjiList = await database.kanjisDao.getAll(
            ['亜'.kanjiCodePoint(), '悪'.kanjiCodePoint()],
          );
          expect(kanjiList[0].note, 'Hello');
          expect(kanjiList[1].note, null);
        });
      });

      group('With front type', () {
        test('Spaced repetition does not exist', () async {
          final kanjiList = await database.kanjisDao.getAll(
            ['亜'.kanjiCodePoint(), '悪'.kanjiCodePoint()],
            frontType: FrontType.japanese,
          );
          expect(kanjiList[0].kanji, '亜');
          expect(kanjiList[0].spacedRepetitionData, null);
          expect(kanjiList[1].kanji, '悪');
          expect(kanjiList[1].spacedRepetitionData, null);
        });

        test('Spaced repetition some exist', () async {
          await addSpacedRepetitionData('亜', FrontType.japanese);

          final kanjiList = await database.kanjisDao.getAll(
            ['亜'.kanjiCodePoint(), '悪'.kanjiCodePoint()],
            frontType: FrontType.japanese,
          );
          expect(kanjiList[0].kanji, '亜');
          expect(
            kanjiList[0].spacedRepetitionData!.itemId,
            '亜'.kanjiCodePoint(),
          );
          expect(
            kanjiList[0].spacedRepetitionData!.itemType,
            DictionaryItemType.kanji,
          );
          expect(
            kanjiList[0].spacedRepetitionData!.frontType,
            FrontType.japanese,
          );
          expect(kanjiList[1].kanji, '悪');
          expect(kanjiList[1].spacedRepetitionData, null);
        });

        test('Spaced repetition all exist', () async {
          await addSpacedRepetitionData('亜', FrontType.japanese);
          await addSpacedRepetitionData('悪', FrontType.japanese);

          final kanjiList = await database.kanjisDao.getAll(
            ['亜'.kanjiCodePoint(), '悪'.kanjiCodePoint()],
            frontType: FrontType.japanese,
          );
          expect(kanjiList[0].kanji, '亜');
          expect(
            kanjiList[0].spacedRepetitionData!.itemId,
            '亜'.kanjiCodePoint(),
          );
          expect(
            kanjiList[0].spacedRepetitionData!.itemType,
            DictionaryItemType.kanji,
          );
          expect(
            kanjiList[0].spacedRepetitionData!.frontType,
            FrontType.japanese,
          );
          expect(kanjiList[1].kanji, '悪');
          expect(
            kanjiList[1].spacedRepetitionData!.itemId,
            '悪'.kanjiCodePoint(),
          );
          expect(
            kanjiList[1].spacedRepetitionData!.itemType,
            DictionaryItemType.kanji,
          );
          expect(
            kanjiList[1].spacedRepetitionData!.frontType,
            FrontType.japanese,
          );
        });

        test('Spaced repetition both exist for all', () async {
          await addSpacedRepetitionData('亜', FrontType.japanese);
          await addSpacedRepetitionData('亜', FrontType.english);
          await addSpacedRepetitionData('悪', FrontType.japanese);
          await addSpacedRepetitionData('悪', FrontType.english);

          final kanji = await database.kanjisDao.getAll(
            ['亜'.kanjiCodePoint(), '悪'.kanjiCodePoint()],
            frontType: FrontType.english,
          );
          expect(kanji[0].kanji, '亜');
          expect(kanji[0].spacedRepetitionData!.itemId, '亜'.kanjiCodePoint());
          expect(kanji[0].spacedRepetitionData!.itemType,
              DictionaryItemType.kanji);
          expect(kanji[0].spacedRepetitionData!.frontType, FrontType.english);
          expect(kanji[1].kanji, '悪');
          expect(kanji[1].spacedRepetitionData!.itemId, '悪'.kanjiCodePoint());
          expect(kanji[1].spacedRepetitionData!.itemType,
              DictionaryItemType.kanji);
          expect(kanji[1].spacedRepetitionData!.frontType, FrontType.english);
        });
      });
    });

    test('validateAll', () async {
      final kanjiList = await database.kanjisDao.validateAll(
        ['亜'.kanjiCodePoint(), 'a'.kanjiCodePoint()],
      );
      expect(kanjiList.length, 1);
      expect(kanjiList[0].kanji, '亜');
    });

    test('getAllWithRadical', () async {
      final kanjiList = await database.kanjisDao.getAllWithRadical('二');
      expect(kanjiList.length, 4);
      expect(kanjiList[0].kanji, '二');
      expect(kanjiList[1].kanji, '亜');
      // This kanji's source frequency was changed to create this result
      expect(kanjiList[2].kanji, '亟');
      expect(kanjiList[3].kanji, '亞');
    });

    group('getAllWithComponents', () {
      test('Empty list returns empty', () async {
        final results = await database.kanjisDao.getAllWithComponents([]);
        expect(results.kanji, isEmpty);
        expect(results.validComponents, isEmpty);
      });

      test('Component not present in any kanji returns empty', () async {
        final results = await database.kanjisDao.getAllWithComponents(['行']);
        expect(results.kanji, isEmpty);
        expect(results.validComponents, isEmpty);
      });

      test('Single component matching one kanji', () async {
        final results = await database.kanjisDao.getAllWithComponents(['心']);
        expect(results.kanji, ['悪']);
        expect(results.validComponents, ['一', '口', '心', '｜']);
      });

      test('Single component matching multiple kanji ordered by stroke count',
          () async {
        final results = await database.kanjisDao.getAllWithComponents(['一']);
        expect(results.kanji, ['亜', '亞', '悪']);
        expect(results.validComponents, ['一', '二', '口', '心', '｜']);
      });

      test('Multiple components returns multiple kanji containing all of them',
          () async {
        final results =
            await database.kanjisDao.getAllWithComponents(['一', '口']);
        expect(results.kanji, ['亜', '悪']);
        expect(results.validComponents, ['一', '口', '心', '｜']);
      });

      test('Multiple components returns single kanji containing all of them',
          () async {
        final results =
            await database.kanjisDao.getAllWithComponents(['一', '口', '心']);
        expect(results.kanji, ['悪']);
        expect(results.validComponents, ['一', '口', '心', '｜']);
      });

      test('Components with no common kanji returns empty', () async {
        final results =
            await database.kanjisDao.getAllWithComponents(['心', '二']);
        expect(results.kanji, isEmpty);
        expect(results.validComponents, isEmpty);
      });

      test('Duplicate components in input treated as single', () async {
        final results =
            await database.kanjisDao.getAllWithComponents(['一', '一']);
        expect(results.kanji, ['亜', '亞', '悪']);
        expect(results.validComponents, ['一', '二', '口', '心', '｜']);
      });

      test('Valid components include the selected components', () async {
        final results =
            await database.kanjisDao.getAllWithComponents(['一', '口']);
        expect(results.validComponents, contains('一'));
        expect(results.validComponents, contains('口'));
      });
    });

    group('search', () {
      group('Kanji', () {
        test('Single kanji', () async {
          final results = await database.kanjisDao.search('悪');
          expect(results.length, 1);
          expect(results[0].kanji, '悪');
        });

        test('Single kanji outside the basic CJK block', () async {
          final results = await database.kanjisDao.search('𠮟');
          expect(results.length, 1);
          expect(results[0].kanji, '𠮟');
        });
      });

      group('Meaning', () {
        test('Single word', () async {
          final results = await database.kanjisDao.search('asia');
          expect(results.length, 1);
          expect(results[0].kanji, '亜');
        });

        test('Partial word', () async {
          final results = await database.kanjisDao.search('asi');
          expect(results.length, 1);
          expect(results[0].kanji, '亜');
        });

        test('Multiple words', () async {
          final results = await database.kanjisDao.search('two radical');
          expect(results.length, 1);
          expect(results[0].kanji, '二');
        });

        test('Single and partial word', () async {
          final results = await database.kanjisDao.search('two radi');
          expect(results.length, 1);
          expect(results[0].kanji, '二');
        });

        test('Full-width text and spaces', () async {
          for (final text in ['two　radical', 'ｔｗｏ　ｒａｄｉ']) {
            final results = await database.kanjisDao.search(text);
            expect(results.map((e) => e.kanji), ['二'], reason: text);
          }
        });

        test('Word inside parentheses', () async {
          // Following is saved as '(kokuji)'
          final results = await database.kanjisDao.search('kokuji');
          expect(results.length, 1);
          expect(results[0].kanji, '働');
        });

        test('Word with a leading hyphen', () async {
          // Following is saved as '-ous'
          final results = await database.kanjisDao.search('ous');
          expect(results.length, 1);
          expect(results[0].kanji, '亜');
        });

        test('Capitalization', () async {
          // Following is saved as 'Asia'
          final results = await database.kanjisDao.search('asia');
          expect(results.length, 1);
          expect(results[0].kanji, '亜');
        });
      });

      group('Reading complete', () {
        test('On reading', () async {
          final results = await database.kanjisDao.search('しん');
          expect(results.length, 1);
          expect(results[0].kanji, '心');
        });

        test('On reading in katakana', () async {
          final results = await database.kanjisDao.search('シン');
          expect(results.length, 1);
          expect(results[0].kanji, '心');
        });

        test('Kun reading', () async {
          final results = await database.kanjisDao.search('こころ');
          expect(results.length, 1);
          expect(results[0].kanji, '心');
        });

        test('Kun reading with "." separator', () async {
          // Following originally 'もっ.て'
          final results = await database.kanjisDao.search('もって');
          expect(results.length, 1);
          expect(results[0].kanji, '以');
        });

        test('Nanori', () async {
          final results = await database.kanjisDao.search('おと');
          expect(results.length, 1);
          expect(results[0].kanji, '二');
        });
      });

      group('Reading partial', () {
        test('On reading', () async {
          final results = await database.kanjisDao.search('し');
          expect(results.length, 3);
          expect(results[0].kanji, '心');
          expect(results[1].kanji, '𠮟');
          expect(results[2].kanji, '亟');
        });

        test('On reading in katakana', () async {
          final results = await database.kanjisDao.search('シ');
          expect(results.length, 3);
          expect(results[0].kanji, '心');
          expect(results[1].kanji, '𠮟');
          expect(results[2].kanji, '亟');
        });

        test('Kun reading', () async {
          final results = await database.kanjisDao.search('ここ');
          expect(results.length, 1);
          expect(results[0].kanji, '心');
        });

        test('Kun reading with "." separator', () async {
          // Following originally 'もっ.て'
          final results = await database.kanjisDao.search('もっ');
          expect(results.length, 1);
          expect(results[0].kanji, '以');
        });

        test('Nanori', () async {
          final results = await database.kanjisDao.search('お');
          expect(results.length, 3);
          expect(results[0].kanji, '悪');
          expect(results[1].kanji, '二');
          expect(results[2].kanji, '行');
        });

        test('Results include readings', () async {
          final results = await database.kanjisDao.search('お');
          expect(results[0].onReadings!.length, 2);
          expect(results[0].onReadings![0].reading, 'アク');
          expect(results[0].kunReadings!.length, 9);
          expect(results[0].kunReadings![0].reading, 'わる.い');
          expect(results[0].nanori, null);
          expect(results[1].onReadings!.length, 2);
          expect(results[1].onReadings![0].reading, 'ニ');
          expect(results[1].kunReadings!.length, 3);
          expect(results[1].kunReadings![0].reading, 'ふた');
          expect(results[1].nanori!.length, 9);
          expect(results[1].nanori![0].reading, 'おと');
          expect(results[2].onReadings!.length, 3);
          expect(results[2].onReadings![0].reading, 'コウ');
          expect(results[2].kunReadings!.length, 8);
          expect(results[2].kunReadings![0].reading, 'い.く');
          expect(results[2].nanori!.length, 6);
          expect(results[2].nanori![0].reading, 'いく');
        });
      });

      group('Reading romaji complete', () {
        test('With and without an apostrophe after ん', () async {
          final kanji = await database.kanjisDao.getKanji('二');
          await database.into(database.kanjiReadings).insert(
                KanjiReadingsCompanion.insert(
                  kanjiId: kanji!.id,
                  reading: 'いわんや',
                  readingRomaji: 'iwanya',
                  type: KanjiReadingType.kun,
                ),
              );
          for (final text in ['iwanya', "iwan'ya"]) {
            final results = await database.kanjisDao.search(text);
            expect(results.map((e) => e.kanji), ['二'], reason: text);
          }
        });

        test('With and without a hyphen for a long vowel', () async {
          final kanji = await database.kanjisDao.getKanji('二');
          await database.into(database.kanjiReadings).insert(
                KanjiReadingsCompanion.insert(
                  kanjiId: kanji!.id,
                  reading: 'やーど',
                  readingRomaji: 'yaado',
                  type: KanjiReadingType.kun,
                ),
              );
          for (final text in ['yaado', 'ya-do']) {
            final results = await database.kanjisDao.search(text);
            expect(results.map((e) => e.kanji), ['二'], reason: text);
          }
        });

        test('Other spellings', () async {
          final kanji = await database.kanjisDao.getKanji('二');
          await database.into(database.kanjiReadings).insert(
                KanjiReadingsCompanion.insert(
                  kanjiId: kanji!.id,
                  reading: 'とんぼ',
                  readingRomaji: 'tonbo',
                  type: KanjiReadingType.kun,
                ),
              );
          for (final text in ['tonbo', 'tombo']) {
            final results = await database.kanjisDao.search(text);
            expect(results.map((e) => e.kanji), ['二'], reason: text);
          }
        });

        test('On reading', () async {
          final results = await database.kanjisDao.search('shin');
          expect(results.length, 1);
          expect(results[0].kanji, '心');
        });

        test('Kun reading', () async {
          final results = await database.kanjisDao.search('kokoro');
          expect(results.length, 1);
          expect(results[0].kanji, '心');
        });

        test('Nanori', () async {
          final results = await database.kanjisDao.search('oto');
          expect(results.length, 1);
          expect(results[0].kanji, '二');
        });

        test('Simplified', () async {
          final results = await database.kanjisDao.search('mote');
          expect(results.length, 1);
          expect(results[0].kanji, '以');
        });
      });

      group('Reading romaji partial', () {
        test('On reading', () async {
          final results = await database.kanjisDao.search('sh');
          expect(results.length, 3);
          expect(results[0].kanji, '心');
          expect(results[1].kanji, '𠮟');
          expect(results[2].kanji, '亟');
        });

        test('Kun reading', () async {
          final results = await database.kanjisDao.search('koko');
          expect(results.length, 1);
          expect(results[0].kanji, '心');
        });

        test('Nanori', () async {
          final results = await database.kanjisDao.search('ot');
          expect(results.length, 1);
          expect(results[0].kanji, '二');
        });
      });

      test('Searching only symbols', () async {
        final results = await database.kanjisDao.search('.');
        expect(results.length, 0);
      });
    });

    group('Notes', () {
      test('getNote returns null when there is no note', () async {
        final note = await database.kanjisDao.getNote('亜'.kanjiCodePoint());
        expect(note, null);
      });

      test('setNote creates a note', () async {
        final createdNote = await database.kanjisDao.setNote(
          '亜'.kanjiCodePoint(),
          'Important',
        );
        expect(createdNote.note, 'Important');
      });

      test('setNote overwrites an existing note', () async {
        await database.kanjisDao.setNote('亜'.kanjiCodePoint(), 'Important');
        await database.kanjisDao
            .setNote('亜'.kanjiCodePoint(), 'Important again');
        final note = await database.kanjisDao.getNote('亜'.kanjiCodePoint());
        expect(note!.note, 'Important again');
      });

      test('getAllNotes', () async {
        await database.kanjisDao.setNote('亜'.kanjiCodePoint(), 'Important');
        await database.kanjisDao.setNote('悪'.kanjiCodePoint(), 'Other');
        final kanjiNotes = await database.kanjisDao.getAllNotes();
        expect(kanjiNotes.length, 2);
      });

      test('deleteNote', () async {
        await database.kanjisDao.setNote('亜'.kanjiCodePoint(), 'Important');
        await database.kanjisDao.deleteNote('亜'.kanjiCodePoint());
        final deletedNote =
            await database.kanjisDao.getNote('亜'.kanjiCodePoint());
        expect(deletedNote, null);
      });

      test('deleteAllNotes', () async {
        await database.kanjisDao.setNote('亜'.kanjiCodePoint(), 'Important');
        await database.kanjisDao.setNote('悪'.kanjiCodePoint(), 'Other');
        await database.kanjisDao.deleteAllNotes();
        final remainingNotes = await database.kanjisDao.getAllNotes();
        expect(remainingNotes.length, 0);
      });
    });
  });
}
