import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:path/path.dart' as path;
import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/dictionary_builder.dart';
import 'package:sagase_dictionary/src/utils/enums.dart';
import 'package:test/test.dart';

import '../common.dart';

void main() {
  group('ProperNounsDaoTest', () {
    late AppDatabase database;

    setUp(() async {
      // Create basic database with data
      database = AppDatabase();

      // Add proper nouns
      await DictionaryBuilder.createProperNounDictionary(
        database,
        shortEnamdict,
      );
    });

    tearDown(() async {
      await database.close();
    });

    test('importProperNouns', () async {
      // Create temp directory and database file
      final tempDirectory =
          Directory.systemTemp.createTempSync('proper_nouns_test.');
      final properNounDatabaseFile =
          File(path.join(tempDirectory.path, 'proper_noun_database.sqlite'));

      // Export the database
      await database
          .customStatement('VACUUM INTO ?', [properNounDatabaseFile.path]);
      await database.close();

      // Open a new database
      final db = AppDatabase();

      expect(await db.properNouns.count().getSingle(), 0);

      // Import proper noun database
      await db.properNounsDao.importProperNouns(properNounDatabaseFile.path);

      expect(await db.properNouns.count().getSingle(), isNot(0));

      // Cleanup
      await db.close();
      tempDirectory.deleteSync(recursive: true);
    });

    group('getByWriting', () {
      test('Matching writing', () async {
        final results = await database.properNounsDao.getByWriting('東京');
        expect(results.length, 1);
        expect(results[0].writing, '東京');
      });

      test('Missing writing', () async {
        final results = await database.properNounsDao.getByWriting('大阪');
        expect(results.length, 0);
      });
    });

    group('getByReading', () {
      test('Matching reading', () async {
        final results = await database.properNounsDao.getByReading('とうきょう');
        expect(results.length, 1);
        expect(results[0].writing, '東京');
      });

      test('Missing reading', () async {
        final results = await database.properNounsDao.getByReading('おおさか');
        expect(results.length, 0);
      });
    });

    group('getByWritingAndReading', () {
      test('Matching writing and reading', () async {
        final results = await database.properNounsDao.getByWritingAndReading(
          '東京',
          'とうきょう',
        );
        expect(results.length, 1);
        expect(results[0].writing, '東京');
      });

      test('Missing writing with matching reading', () async {
        final results = await database.properNounsDao.getByWritingAndReading(
          '東',
          'とうきょう',
        );
        expect(results.length, 0);
      });

      test('Matching writing with missing reading', () async {
        final results = await database.properNounsDao.getByWritingAndReading(
          '東京',
          'ときょ',
        );
        expect(results.length, 0);
      });

      test('Missing writing and reading', () async {
        final results = await database.properNounsDao.getByWritingAndReading(
          '大阪',
          'おおさか',
        );
        expect(results.length, 0);
      });
    });

    group('search', () {
      Future<void> expectSearch(
        String text,
        List<String> readings,
      ) async {
        final results = await database.properNounsDao.search(text);
        expect(results.map((e) => e.reading), readings, reason: text);
      }

      group('Writing', () {
        test('Complete', () async {
          final results = await database.properNounsDao.search('東京');
          expect(results.length, 1);
          expect(results[0].writing, '東京');
        });

        test('Partial', () async {
          final results = await database.properNounsDao.search('東');
          expect(results.length, 1);
          expect(results[0].writing, '東京');
        });
      });

      group('Reading', () {
        test('Complete hiragana', () async {
          await expectSearch('さくら', ['さくら']);
        });

        test('Complete katakana', () async {
          await expectSearch('ヴィナス', ['ヴィナス']);
        });

        test('Partial', () async {
          await expectSearch('さく', ['さくら']);
        });

        test('Katakana search text matches a hiragana reading', () async {
          await expectSearch('サクラ', ['さくら']);
        });

        test('Hiragana search text matches a katakana reading', () async {
          await expectSearch('ゔぃなす', ['ヴィナス']);
        });
      });

      group('Iteration marks', () {
        test('Search text without the mark', () async {
          await expectSearch('いすず', ['いすず', 'いすゞ']);
        });

        test('Search text with the mark', () async {
          await expectSearch('いすゞ', ['いすゞ', 'いすず']);
        });

        test('Search text without a voiced mark in a katakana reading',
            () async {
          await expectSearch('すずき', ['スヾキ']);
        });

        test('Writing with a mark after a kanji', () async {
          final results = await database.properNounsDao.search('寿ゞ');
          expect(results.length, 1);
          expect(results[0].writing, '寿ゞ');
        });

        test('Writing with a mark at the start', () async {
          final results = await database.properNounsDao.search('ゝ泉');
          expect(results.length, 1);
          expect(results[0].writing, 'ゝ泉');
        });

        test('Reading of a writing with a mark', () async {
          final results = await database.properNounsDao.search('すず');
          expect(results.length, 2);
          expect(results[0].writing, '寿ゞ');
          expect(results[1].reading, 'スヾキ');
        });
      });

      group('Reading romaji', () {
        test('Complete', () async {
          final results = await database.properNounsDao.search('toukyou');
          expect(results.length, 1);
          expect(results[0].writing, '東京');
        });

        test('Partial', () async {
          final results = await database.properNounsDao.search('touky');
          expect(results.length, 1);
          expect(results[0].writing, '東京');
        });

        test('With and without an apostrophe after ん', () async {
          for (final text in ['nihoneigokenteikyou', "nihon'eigokenteikyou"]) {
            await expectSearch(text, ['にほんえいごけんていきょうかい']);
          }
        });

        test('Other spellings', () async {
          for (final (reading, readingRomaji, romaji) in [
            ('しんばし', 'shinbashi', 'Shinbashi'),
            ('コロンビア', 'koronbia', 'Columbia'),
          ]) {
            await database.into(database.properNouns).insert(
                  ProperNounsCompanion.insert(
                    reading: reading,
                    readingRomaji: readingRomaji,
                    romaji: romaji,
                    types: [ProperNounType.placeName],
                  ),
                );
          }
          await database.into(database.properNounRomajiWords).insert(
                ProperNounRomajiWordsCompanion.insert(
                  word: 'columbia',
                  properNounId:
                      (await database.properNounsDao.getByReading('コロンビア'))
                          .single
                          .id,
                ),
              );
          for (final text in ['shinbashi', 'shimbashi', 'shimb']) {
            await expectSearch(text, ['しんばし']);
          }
          for (final text in ['korombia', 'columbia', 'columb']) {
            await expectSearch(text, ['コロンビア']);
          }
        });
      });

      test('With and without a hyphen for a long vowel', () async {
        for (final text in [
          'ayashiiwaarudo',
          'ayashiiwa-rudo',
          'ayashiiwarudo',
          'ayashiiwa-',
        ]) {
          await expectSearch(text, ['あやしいわーるど']);
        }
        for (final text in ['nihonkokako-ra', 'coca-cola', 'japan coca-']) {
          await expectSearch(text, ['にほんコカコーラ']);
        }
      });

      group('Romaji complete', () {
        test('Capitalized', () async {
          await expectSearch('Sakura', ['さくら', 'たなかさくら']);
          await expectSearch('Venus', ['ヴィナス']);
        });

        test('Lowercase', () async {
          await expectSearch('sakura', ['さくら', 'たなかさくら']);
          await expectSearch('venus', ['ヴィナス']);
        });

        test('Word inside parentheses', () async {
          await expectSearch('jaxa', ['うちゅうきかん']);
        });

        test('Word with a symbol', () async {
          await expectSearch('@nifty', ['アットニフティ']);
        });
      });

      test('Romaji word with and without an apostrophe after ん', () async {
        for (final text in ['shinichi', "shin'ichi", 'shini']) {
          await expectSearch(text, ['いせしんいち']);
        }
        for (final text in ['junichiro', "jun'ichiro"]) {
          await expectSearch(text, ['こいずみじゅんいちろう']);
        }
      });

      group('Romaji partial', () {
        test('Capitalized', () async {
          await expectSearch('Saku', ['さくら', 'たなかさくら']);
          await expectSearch('Ven', ['ヴィナス']);
        });

        test('Lowercase', () async {
          await expectSearch('saku', ['さくら', 'たなかさくら']);
          await expectSearch('ven', ['ヴィナス']);
        });

        test('Word inside parentheses', () async {
          await expectSearch('jax', ['うちゅうきかん']);
        });

        test('Word followed by a symbol', () async {
          await expectSearch('intrastat (', ['イントラスタット']);
          await expectSearch('intrastat )', []);
        });
      });

      group('Romaji multiple words complete', () {
        test('Words in order', () async {
          await expectSearch('Tanaka Sakura', ['たなかさくら']);
          await expectSearch('Japanese Aerospace', ['うちゅうきかん']);
        });

        test('Words in reverse order', () async {
          await expectSearch('Sakura Tanaka', ['たなかさくら']);
        });

        test('Full-width text and spaces', () async {
          await expectSearch('Tanaka　Sakura', ['たなかさくら']);
          await expectSearch('Ｔａｎａｋａ　Ｓａｋｕｒａ', ['たなかさくら']);
        });

        test('With and without an apostrophe after ん', () async {
          for (final text in [
            'ise shinichi',
            "Ise Shin'ichi",
            'shinichi ise',
            'ise shini',
            "ise shin'",
          ]) {
            await expectSearch(text, ['いせしんいち']);
          }
          for (final text in ['koizumi junichiro', "Koizumi Jun'ichiro"]) {
            await expectSearch(text, ['こいずみじゅんいちろう']);
          }
        });

        test('Search text without macron', () async {
          await expectSearch('Shinzo Abe', ['あべしんぞう']);
        });

        test('Search text with macron', () async {
          await expectSearch('Shinzō Abe', ['あべしんぞう']);
        });
      });

      group('Romaji multiple words partial', () {
        test('Words in order', () async {
          await expectSearch('Tanaka Saku', ['たなかさくら']);
          await expectSearch('Japanese Aerosp', ['うちゅうきかん']);
        });

        test('Words in reverse order', () async {
          await expectSearch('Sakura Tana', ['たなかさくら']);
        });

        test('Second word is the start of a name with only one word', () async {
          await expectSearch('tokyo t', []);
        });
      });

      test('Searching only symbols', () async {
        final results = await database.properNounsDao.search('.');
        expect(results.length, 0);
      });
    });
  });
}
