import 'package:drift/native.dart';
import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/datamodels/flashcard_sets.dart';
import 'package:sagase_dictionary/src/datamodels/my_dictionary_lists.dart';
import 'package:test/test.dart';

void main() {
  group('FlashcardSetsDaoTest', () {
    late AppDatabase database;

    setUp(() {
      database = AppDatabase();
    });

    tearDown(() async {
      await database.close();
    });

    test('create', () async {
      final flashcardSet = await database.flashcardSetsDao.create('set');
      expect(flashcardSet.name, 'set');
    });

    test('setFlashcardSet', () async {
      final flashcardSet = await database.flashcardSetsDao.create('set');

      flashcardSet.name = 'new name';
      await database.flashcardSetsDao.setFlashcardSet(flashcardSet);

      final flashcardSets = await database.flashcardSetsDao.getAll();
      expect(flashcardSets.length, 1);
      expect(flashcardSets[0].id, flashcardSet.id);
      expect(flashcardSets[0].name, 'new name');
    });

    test('getAll', () async {
      final flashcardSet1 = await database.flashcardSetsDao.create('set1');
      final flashcardSet2 = await database.flashcardSetsDao.create('set2');

      final flashcardSets = await database.flashcardSetsDao.getAll();
      expect(flashcardSets.length, 2);
      expect(flashcardSets[0].id, flashcardSet1.id);
      expect(flashcardSets[0].name, 'set1');
      expect(flashcardSets[1].id, flashcardSet2.id);
      expect(flashcardSets[1].name, 'set2');
    });

    group('deleteFlashcardSet', () {
      setUp(() async {
        final flashcardSet = await database.flashcardSetsDao.create('set');
        await database.flashcardSetsDao
            .createFlashcardSetReport(flashcardSet, 20240929);

        await database.flashcardSetsDao.deleteFlashcardSet(flashcardSet);
      });

      test('Removes the set', () async {
        final flashcardSets = await database.flashcardSetsDao.getAll();
        expect(flashcardSets.length, 0);
      });

      test('Removes the reports of the set', () async {
        final flashcardSetReports =
            await database.flashcardSetsDao.getAllFlashcardSetReports();
        expect(flashcardSetReports.length, 0);
      });
    });

    test('removeMyDictionaryList', () async {
      // Create flashcard sets
      final flashcardSet1 = await database.flashcardSetsDao.create('set1');
      final flashcardSet2 = await database.flashcardSetsDao.create('set2');

      // Create dictionary list and add it to a flashcard set
      final dictionaryList = await database.myDictionaryListsDao.create('name');
      flashcardSet1.myDictionaryLists.add(dictionaryList.id);
      await database.flashcardSetsDao.setFlashcardSet(flashcardSet1);

      // Confirm flashcard set was updated
      var flashcardSets = await database.flashcardSetsDao.getAll();
      expect(flashcardSets[0].myDictionaryLists, [dictionaryList.id]);

      // Delete my dictionary list from all flashcard sets
      await database.flashcardSetsDao.removeMyDictionaryList(dictionaryList);

      // Confirm flashcard set was updated
      flashcardSets = await database.flashcardSetsDao.getAll();
      expect(flashcardSets.length, 2);
      expect(flashcardSets[0].id, flashcardSet1.id);
      expect(flashcardSets[0].name, 'set1');
      expect(flashcardSets[0].myDictionaryLists, []);
      expect(flashcardSets[1].id, flashcardSet2.id);
    });

    group('importBackup', () {
      late MyDictionaryList dictionaryList;

      setUp(() async {
        // Create a my dictionary list
        dictionaryList = await database.myDictionaryListsDao.create('list');

        // Create flashcard set and add the my dictionary list to it
        final flashcardSet = await database.flashcardSetsDao.create('set');
        flashcardSet.myDictionaryLists.add(dictionaryList.id);
        await database.flashcardSetsDao.setFlashcardSet(flashcardSet);

        // Change name and add lists that do not exist
        flashcardSet.name = 'new name';
        flashcardSet.predefinedDictionaryLists.add(0);
        flashcardSet.myDictionaryLists.add(10);

        await database.flashcardSetsDao
            .importBackup(flashcardSet.toBackupJson());
      });

      test('Overwrites the existing set', () async {
        final importedFlashcardSet =
            (await database.flashcardSetsDao.getAll())[0];
        expect(importedFlashcardSet.name, 'new name');
      });

      test('Skips dictionary lists that do not exist', () async {
        final importedFlashcardSet =
            (await database.flashcardSetsDao.getAll())[0];
        expect(importedFlashcardSet.myDictionaryLists.length, 1);
        expect(importedFlashcardSet.myDictionaryLists[0], dictionaryList.id);
        expect(importedFlashcardSet.predefinedDictionaryLists.length, 0);
      });
    });

    test('deleteAll', () async {
      await database.flashcardSetsDao.create('set');

      await database.flashcardSetsDao.deleteAll();

      final flashcardSets = await database.flashcardSetsDao.getAll();
      expect(flashcardSets.length, 0);
    });

    group('Flashcard set reports', () {
      group('createFlashcardSetReport', () {
        test('valid', () async {
          final flashcardSet = await database.flashcardSetsDao.create('set');
          final flashcardSetReport = await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet, 20240910);

          expect(flashcardSetReport.flashcardSetId, flashcardSet.id);
          expect(flashcardSetReport.date, 20240910);
          expect(flashcardSetReport.dueFlashcardsCompleted, 0);
          expect(flashcardSetReport.dueFlashcardsGotWrong, 0);
          expect(flashcardSetReport.newFlashcardsCompleted, 0);
        });

        test('try to create for same date', () async {
          final flashcardSet = await database.flashcardSetsDao.create('set');
          await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet, 20240910);

          expect(
            database.flashcardSetsDao
                .createFlashcardSetReport(flashcardSet, 20240910),
            throwsA(isA<SqliteException>()),
          );
        });
      });

      test('setFlashcardSetReport', () async {
        final flashcardSet = await database.flashcardSetsDao.create('set');
        final flashcardSetReport = await database.flashcardSetsDao
            .createFlashcardSetReport(flashcardSet, 20240910);

        flashcardSetReport.dueFlashcardsCompleted++;
        await database.flashcardSetsDao.setFlashcardSetReport(
          flashcardSetReport,
        );

        final updatedFlashcardSetReport = await database.flashcardSetsDao
            .getFlashcardSetReport(flashcardSet, 20240910);

        expect(updatedFlashcardSetReport!.dueFlashcardsCompleted, 1);
      });

      group('getFlashcardSetReport', () {
        test('Report does not exist', () async {
          final flashcardSet = await database.flashcardSetsDao.create('set');

          final flashcardSetReport = await database.flashcardSetsDao
              .getFlashcardSetReport(flashcardSet, 20240910);
          expect(flashcardSetReport, null);
        });

        test('Report exists', () async {
          final flashcardSet = await database.flashcardSetsDao.create('set');
          await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet, 20240910);

          final flashcardSetReport = await database.flashcardSetsDao
              .getFlashcardSetReport(flashcardSet, 20240910);
          expect(flashcardSetReport!.date, 20240910);
        });
      });

      group('getRecentFlashcardSetReport', () {
        test('Set without reports', () async {
          final flashcardSet1 = await database.flashcardSetsDao.create('set1');
          final flashcardSet2 = await database.flashcardSetsDao.create('set2');
          await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet2, 20240907);

          final flashcardSetReport = await database.flashcardSetsDao
              .getRecentFlashcardSetReport(flashcardSet1);
          expect(flashcardSetReport, null);
        });

        test('Returns the latest report of the set', () async {
          final flashcardSet1 = await database.flashcardSetsDao.create('set1');
          final flashcardSet2 = await database.flashcardSetsDao.create('set2');
          await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet2, 20240907);
          await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet2, 20240911);
          await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet1, 20240910);
          await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet1, 20240909);
          await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet2, 20240908);

          final flashcardSetReport = await database.flashcardSetsDao
              .getRecentFlashcardSetReport(flashcardSet1);
          expect(flashcardSetReport!.date, 20240910);
        });
      });

      test('getAllFlashcardSetReports', () async {
        final flashcardSet1 = await database.flashcardSetsDao.create('set1');
        final flashcardSet2 = await database.flashcardSetsDao.create('set2');
        await database.flashcardSetsDao
            .createFlashcardSetReport(flashcardSet1, 20240910);
        await database.flashcardSetsDao
            .createFlashcardSetReport(flashcardSet2, 20240909);
        await database.flashcardSetsDao
            .createFlashcardSetReport(flashcardSet1, 20240908);
        await database.flashcardSetsDao
            .createFlashcardSetReport(flashcardSet2, 20240907);

        final flashcardSetReports =
            await database.flashcardSetsDao.getAllFlashcardSetReports();
        expect(flashcardSetReports.length, 4);
      });

      test('getFlashcardSetReportRange', () async {
        final flashcardSet = await database.flashcardSetsDao.create('set');
        await database.flashcardSetsDao
            .createFlashcardSetReport(flashcardSet, 20240910);
        await database.flashcardSetsDao
            .createFlashcardSetReport(flashcardSet, 20240909);
        await database.flashcardSetsDao
            .createFlashcardSetReport(flashcardSet, 20240908);
        await database.flashcardSetsDao
            .createFlashcardSetReport(flashcardSet, 20240907);

        final flashcardSetReports = await database.flashcardSetsDao
            .getFlashcardSetReportRange(flashcardSet, 20240908, 20240909);
        expect(flashcardSetReports.length, 2);
        expect(flashcardSetReports[0].date, 20240908);
        expect(flashcardSetReports[1].date, 20240909);
      });

      group('deleteFlashcardSetReports', () {
        late FlashcardSet flashcardSet1;
        late FlashcardSet flashcardSet2;

        setUp(() async {
          flashcardSet1 = await database.flashcardSetsDao.create('set1');
          flashcardSet2 = await database.flashcardSetsDao.create('set2');
          await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet1, 20240910);
          await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet2, 20240909);
          await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet1, 20240908);
          await database.flashcardSetsDao
              .createFlashcardSetReport(flashcardSet2, 20240907);

          await database.flashcardSetsDao
              .deleteFlashcardSetReports(flashcardSet1);
        });

        test('Removes the reports of the set', () async {
          final flashcardSetReports = await database.flashcardSetsDao
              .getFlashcardSetReportRange(flashcardSet1, 20240907, 20240910);
          expect(flashcardSetReports.length, 0);
        });

        test('Keeps the reports of other sets', () async {
          final flashcardSetReports = await database.flashcardSetsDao
              .getFlashcardSetReportRange(flashcardSet2, 20240907, 20240910);
          expect(flashcardSetReports.length, 2);
          expect(flashcardSetReports[0].date, 20240907);
          expect(flashcardSetReports[1].date, 20240909);
        });
      });
    });
  });
}
