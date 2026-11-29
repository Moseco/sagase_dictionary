import 'package:drift/drift.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/utils/enums.dart';
import 'package:test/test.dart';

import 'generated/schema.dart';
import 'generated/schema_v3.dart' as v3;
import 'generated/schema_v4.dart' as v4;
import 'generated/schema_v5.dart' as v5;

// Migrations that change existing columns, checked with data in the tables
void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  Future<void> migrate(
    DatabaseConnection Function() newConnection,
    int version,
  ) async {
    final db = AppDatabase(newConnection());
    await verifier.migrateAndValidate(db, version);
    await db.close();
  }

  group('my_dictionary_list_items', () {
    late DatabaseConnection Function() newConnection;

    setUp(() async {
      newConnection = (await verifier.schemaAt(3)).newConnection;

      // Add some data to the table being migrated
      final oldDb = v3.DatabaseAtV3(newConnection());
      await oldDb
          .into(oldDb.myDictionaryListItems)
          .insert(v3.MyDictionaryListItemsCompanion(
            listId: Value(1),
            vocabId: Value(1),
            kanjiId: Value(0),
          ));
      await oldDb
          .into(oldDb.myDictionaryListItems)
          .insert(v3.MyDictionaryListItemsCompanion(
            listId: Value(1),
            vocabId: Value(0),
            kanjiId: Value(2),
          ));
      await oldDb.close();

      await migrate(newConnection, 4);
    });

    test('v3 to v4 moves vocab and kanji ids to item id and type', () async {
      final v4Db = v4.DatabaseAtV4(newConnection());
      final vocabDataV4 = await (v4Db.select(v4Db.myDictionaryListItems)
            ..where((myDictionaryListItems) =>
                myDictionaryListItems.vocabId.equals(1)))
          .getSingle();

      expect(vocabDataV4.listId, 1);
      expect(vocabDataV4.itemId, 1);
      expect(vocabDataV4.itemType, DictionaryItemType.vocab.index);

      final kanjiDataV4 = await (v4Db.select(v4Db.myDictionaryListItems)
            ..where((myDictionaryListItems) =>
                myDictionaryListItems.kanjiId.equals(2)))
          .getSingle();

      expect(kanjiDataV4.listId, 1);
      expect(kanjiDataV4.itemId, 2);
      expect(kanjiDataV4.itemType, DictionaryItemType.kanji.index);

      await v4Db.close();
    });

    test('v4 to v5 keeps the items', () async {
      await migrate(newConnection, 5);

      final v5Db = v5.DatabaseAtV5(newConnection());
      final allDataV5 = await v5Db.select(v5Db.myDictionaryListItems).get();

      expect(allDataV5.length, 2);

      // Verify vocab data
      final vocabDataV5 = allDataV5.firstWhere(
        (data) =>
            data.itemId == 1 && data.itemType == DictionaryItemType.vocab.index,
      );
      expect(vocabDataV5.listId, 1);

      // Verify kanji data
      final kanjiDataV5 = allDataV5.firstWhere(
        (data) =>
            data.itemId == 2 && data.itemType == DictionaryItemType.kanji.index,
      );
      expect(kanjiDataV5.listId, 1);

      await v5Db.close();
    });
  });

  group('spaced_repetition_datas', () {
    late DatabaseConnection Function() newConnection;

    setUp(() async {
      newConnection = (await verifier.schemaAt(3)).newConnection;

      // Add some data to the table being migrated
      final oldDb = v3.DatabaseAtV3(newConnection());
      await oldDb
          .into(oldDb.spacedRepetitionDatas)
          .insert(v3.SpacedRepetitionDatasCompanion(
            vocabId: Value(1),
            kanjiId: Value(0),
            frontType: Value(FrontType.japanese.index),
            interval: Value(5),
            repetitions: Value(10),
            easeFactor: Value(2.5),
            dueDate: Value(1234567890),
            totalAnswers: Value(15),
            totalWrongAnswers: Value(3),
          ));
      await oldDb
          .into(oldDb.spacedRepetitionDatas)
          .insert(v3.SpacedRepetitionDatasCompanion(
            vocabId: Value(0),
            kanjiId: Value(2),
            frontType: Value(FrontType.english.index),
            interval: Value(3),
            repetitions: Value(7),
            easeFactor: Value(2.8),
            dueDate: Value(0),
            totalAnswers: Value(20),
            totalWrongAnswers: Value(5),
          ));
      await oldDb.close();

      await migrate(newConnection, 4);
    });

    test('v3 to v4 moves vocab and kanji ids to item id and type', () async {
      final v4Db = v4.DatabaseAtV4(newConnection());
      final vocabDataV4 = await (v4Db.select(v4Db.spacedRepetitionDatas)
            ..where((spacedRepetitionDatas) =>
                spacedRepetitionDatas.vocabId.equals(1)))
          .getSingle();

      expect(vocabDataV4.itemId, 1);
      expect(vocabDataV4.itemType, DictionaryItemType.vocab.index);
      expect(vocabDataV4.interval, 5);
      expect(vocabDataV4.repetitions, 10);

      final kanjiDataV4 = await (v4Db.select(v4Db.spacedRepetitionDatas)
            ..where((spacedRepetitionDatas) =>
                spacedRepetitionDatas.kanjiId.equals(2)))
          .getSingle();

      expect(kanjiDataV4.itemId, 2);
      expect(kanjiDataV4.itemType, DictionaryItemType.kanji.index);
      expect(kanjiDataV4.interval, 3);
      expect(kanjiDataV4.repetitions, 7);

      await v4Db.close();
    });

    test('v4 to v5 keeps the data', () async {
      await migrate(newConnection, 5);

      final v5Db = v5.DatabaseAtV5(newConnection());
      final allDataV5 = await v5Db.select(v5Db.spacedRepetitionDatas).get();

      expect(allDataV5.length, 2);

      // Verify vocab data
      final vocabDataV5 = allDataV5.firstWhere(
        (data) =>
            data.itemId == 1 &&
            data.itemType == DictionaryItemType.vocab.index &&
            data.frontType == FrontType.japanese.index,
      );
      expect(vocabDataV5.interval, 5);
      expect(vocabDataV5.repetitions, 10);
      expect(vocabDataV5.easeFactor, 2.5);
      expect(vocabDataV5.dueDate, 1234567890);
      expect(vocabDataV5.totalAnswers, 15);
      expect(vocabDataV5.totalWrongAnswers, 3);

      // Verify kanji data
      final kanjiDataV5 = allDataV5.firstWhere(
        (data) =>
            data.itemId == 2 &&
            data.itemType == DictionaryItemType.kanji.index &&
            data.frontType == FrontType.english.index,
      );
      expect(kanjiDataV5.interval, 3);
      expect(kanjiDataV5.repetitions, 7);
      expect(kanjiDataV5.easeFactor, 2.8);
      expect(kanjiDataV5.dueDate, 0);
      expect(kanjiDataV5.totalAnswers, 20);
      expect(kanjiDataV5.totalWrongAnswers, 5);

      await v5Db.close();
    });
  });

  group('predefined_dictionary_lists', () {
    test('v4 to v5 adds an empty grammar list', () async {
      final newConnection = (await verifier.schemaAt(4)).newConnection;

      // Add some data to the table being migrated
      final oldDb = v4.DatabaseAtV4(newConnection());
      await oldDb
          .into(oldDb.predefinedDictionaryLists)
          .insert(v4.PredefinedDictionaryListsCompanion(
            id: Value(0),
            name: Value('Vocab list'),
            vocab: Value('[1000160,1000220]'),
            kanji: Value('[]'),
          ));
      await oldDb
          .into(oldDb.predefinedDictionaryLists)
          .insert(v4.PredefinedDictionaryListsCompanion(
            id: Value(1),
            name: Value('Kanji list'),
            vocab: Value('[]'),
            kanji: Value('[100,200]'),
          ));
      await oldDb.close();

      await migrate(newConnection, 5);

      // Verify the data at v5
      final v5Db = v5.DatabaseAtV5(newConnection());
      final allData = await v5Db.select(v5Db.predefinedDictionaryLists).get();

      expect(allData.length, 2);

      final vocabList = allData.firstWhere((data) => data.id == 0);
      expect(vocabList.name, 'Vocab list');
      expect(vocabList.vocab, '[1000160,1000220]');
      expect(vocabList.kanji, '[]');
      expect(vocabList.grammar, '[]');

      final kanjiList = allData.firstWhere((data) => data.id == 1);
      expect(kanjiList.name, 'Kanji list');
      expect(kanjiList.vocab, '[]');
      expect(kanjiList.kanji, '[100,200]');
      expect(kanjiList.grammar, '[]');

      await v5Db.close();
    });
  });
}
