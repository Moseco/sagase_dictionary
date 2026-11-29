import 'package:async/async.dart';
import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/datamodels/dictionary_item_ids_result.dart';
import 'package:sagase_dictionary/src/datamodels/my_dictionary_lists.dart';
import 'package:sagase_dictionary/src/datamodels/vocabs.dart';
import 'package:sagase_dictionary/src/dictionary_builder.dart';
import 'package:sagase_dictionary/src/utils/string_utils.dart';
import 'package:test/test.dart';

import '../common.dart';

void main() {
  group('MyDictionaryListsDaoTest', () {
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

    Future<void> addVocab(MyDictionaryList list, int id) async {
      await database.myDictionaryListsDao.addDictionaryItem(
        list,
        await database.vocabsDao.get(id),
      );
    }

    Future<void> addKanji(MyDictionaryList list, String kanji) async {
      await database.myDictionaryListsDao.addDictionaryItem(
        list,
        (await database.kanjisDao.get(kanji.kanjiCodePoint()))!,
      );
    }

    Future<void> addGrammar(MyDictionaryList list, int id) async {
      await database.myDictionaryListsDao.addDictionaryItem(
        list,
        await database.grammarsDao.get(id),
      );
    }

    test('create', () async {
      final dictionaryList =
          await database.myDictionaryListsDao.create('list1');

      expect(dictionaryList.name, 'list1');
    });

    test('rename', () async {
      final dictionaryList =
          await database.myDictionaryListsDao.create('list1');

      await database.myDictionaryListsDao.rename(dictionaryList, 'new name');
      final renamedDictionaryList =
          await database.myDictionaryListsDao.get(dictionaryList.id);

      expect(renamedDictionaryList.name, 'new name');
      expect(
        renamedDictionaryList.timestamp != dictionaryList.timestamp,
        false,
      );
    });

    test('get', () async {
      final dictionaryList =
          await database.myDictionaryListsDao.create('list1');
      final sameDictionaryList =
          await database.myDictionaryListsDao.get(dictionaryList.id);

      expect(sameDictionaryList.id, dictionaryList.id);
      expect(sameDictionaryList.name, dictionaryList.name);
      expect(sameDictionaryList.timestamp, dictionaryList.timestamp);
    });

    test('getAll', () async {
      final dictionaryList1 =
          await database.myDictionaryListsDao.create('list1');
      final dictionaryList2 =
          await database.myDictionaryListsDao.create('list2');
      final dictionaryList3 =
          await database.myDictionaryListsDao.create('list3');

      final allDictionaryLists = await database.myDictionaryListsDao.getAll();
      expect(allDictionaryLists.length, 3);
      expect(allDictionaryLists[0].id, dictionaryList1.id);
      expect(allDictionaryLists[1].id, dictionaryList2.id);
      expect(allDictionaryLists[2].id, dictionaryList3.id);
    });

    test('getAllFromList', () async {
      final dictionaryList1 =
          await database.myDictionaryListsDao.create('list1');
      final dictionaryList2 =
          await database.myDictionaryListsDao.create('list2');
      await database.myDictionaryListsDao.create('list3');

      final dictionaryLists =
          await database.myDictionaryListsDao.getAllFromList([
        dictionaryList1.id,
        dictionaryList2.id,
      ]);

      expect(dictionaryLists.length, 2);
      expect(dictionaryLists[0].id, dictionaryList1.id);
      expect(dictionaryLists[1].id, dictionaryList2.id);
    });

    group('exists', () {
      test('List does not exist', () async {
        expect(await database.myDictionaryListsDao.exists(0), false);
      });

      test('List exists', () async {
        final dictionaryList =
            await database.myDictionaryListsDao.create('list1');
        expect(
          await database.myDictionaryListsDao.exists(dictionaryList.id),
          true,
        );
      });
    });

    group('deleteMyDictionaryList', () {
      late MyDictionaryList dictionaryList1;
      late MyDictionaryList dictionaryList2;
      late MyDictionaryList dictionaryList3;

      setUp(() async {
        dictionaryList1 = await database.myDictionaryListsDao.create('list1');
        dictionaryList2 = await database.myDictionaryListsDao.create('list2');
        dictionaryList3 = await database.myDictionaryListsDao.create('list3');

        // Create flashcard set using the dictionary list to be deleted
        final flashcardSet = await database.flashcardSetsDao.create('set1');
        flashcardSet.myDictionaryLists.add(dictionaryList2.id);
        await database.flashcardSetsDao.setFlashcardSet(flashcardSet);

        // Add dictionary item to dictionary list
        await addVocab(dictionaryList2, 1000220);

        await database.myDictionaryListsDao
            .deleteMyDictionaryList(dictionaryList2);
      });

      test('Removes the list', () async {
        final allDictionaryLists = await database.myDictionaryListsDao.getAll();
        expect(allDictionaryLists.length, 2);
        expect(allDictionaryLists[0].id, dictionaryList1.id);
        expect(allDictionaryLists[1].id, dictionaryList3.id);
      });

      test('Removes the items of the list', () async {
        final myDictionaryListItems = await database.myDictionaryListsDao
            .getDictionaryListItems(dictionaryList2);
        expect(myDictionaryListItems.vocabIds.length, 0);
        expect(myDictionaryListItems.kanjiIds.length, 0);
        expect(myDictionaryListItems.grammarIds.length, 0);
      });

      test('Removes the list from flashcard sets', () async {
        final flashcardSets = await database.flashcardSetsDao.getAll();
        expect(flashcardSets.length, 1);
        expect(flashcardSets[0].myDictionaryLists.length, 0);
      });
    });

    group('getDictionaryListItems', () {
      test('Empty list', () async {
        final dictionaryList =
            await database.myDictionaryListsDao.create('list1');

        final items = await database.myDictionaryListsDao
            .getDictionaryListItems(dictionaryList);
        expect(items.vocabIds.length, 0);
        expect(items.kanjiIds.length, 0);
        expect(items.grammarIds.length, 0);
      });

      test('Items of each type with the most recently added first', () async {
        final dictionaryList =
            await database.myDictionaryListsDao.create('list1');
        await addVocab(dictionaryList, 1000220);
        await addVocab(dictionaryList, 1003430);
        await addKanji(dictionaryList, '亞');
        await addGrammar(dictionaryList, 1);
        await addGrammar(dictionaryList, 2);

        final items = await database.myDictionaryListsDao
            .getDictionaryListItems(dictionaryList);
        expect(items.vocabIds.length, 2);
        expect(items.vocabIds[0], 1003430);
        expect(items.vocabIds[1], 1000220);
        expect(items.kanjiIds.length, 1);
        expect(items.kanjiIds[0], '亞'.kanjiCodePoint());
        expect(items.grammarIds.length, 2);
        expect(items.grammarIds[0], 2);
        expect(items.grammarIds[1], 1);
      });

      test('Only includes items of the given list', () async {
        final dictionaryList1 =
            await database.myDictionaryListsDao.create('list1');
        final dictionaryList2 =
            await database.myDictionaryListsDao.create('list2');
        final dictionaryList3 =
            await database.myDictionaryListsDao.create('list3');
        await addVocab(dictionaryList1, 1000220);
        await addVocab(dictionaryList1, 1003430);
        await addKanji(dictionaryList1, '亞');
        await addGrammar(dictionaryList1, 1);
        await addGrammar(dictionaryList1, 2);
        // Add some of the same items to dictionary list 2
        await addVocab(dictionaryList2, 1000220);
        await addGrammar(dictionaryList2, 1);

        final list2Items = await database.myDictionaryListsDao
            .getDictionaryListItems(dictionaryList2);
        expect(list2Items.vocabIds.length, 1);
        expect(list2Items.vocabIds[0], 1000220);
        expect(list2Items.kanjiIds.length, 0);
        expect(list2Items.grammarIds, [1]);

        final list3Items = await database.myDictionaryListsDao
            .getDictionaryListItems(dictionaryList3);
        expect(list3Items.vocabIds.length, 0);
        expect(list3Items.kanjiIds.length, 0);
        expect(list3Items.grammarIds.length, 0);
      });
    });

    group('addDictionaryItems', () {
      late MyDictionaryList dictionaryList;

      setUp(() async {
        dictionaryList = await database.myDictionaryListsDao.create('list');
        await addVocab(dictionaryList, 1000220);
        await addVocab(dictionaryList, 1003430);

        // Add several items at once with one already in the list
        await database.myDictionaryListsDao.addDictionaryItems(
          dictionaryList,
          [
            await database.vocabsDao.get(1000160),
            await database.vocabsDao.get(1003430),
            await database.vocabsDao.get(1001390),
          ],
        );
      });

      test('Adds the items with the last one first', () async {
        final listItems = await database.myDictionaryListsDao
            .getDictionaryListItems(dictionaryList);
        expect(listItems.vocabIds.length, 4);
        expect(listItems.vocabIds[0], 1001390);
        expect(listItems.vocabIds[1], 1000160);
      });

      test('Keeps items already in the list in place', () async {
        final listItems = await database.myDictionaryListsDao
            .getDictionaryListItems(dictionaryList);
        expect(listItems.vocabIds.length, 4);
        expect(listItems.vocabIds[2], 1003430);
        expect(listItems.vocabIds[3], 1000220);
      });
    });

    group('removeDictionaryItem', () {
      late MyDictionaryList dictionaryList1;
      late MyDictionaryList dictionaryList2;

      setUp(() async {
        dictionaryList1 = await database.myDictionaryListsDao.create('list1');
        dictionaryList2 = await database.myDictionaryListsDao.create('list2');
        await addVocab(dictionaryList1, 1000220);
        await addVocab(dictionaryList1, 1003430);
        await addKanji(dictionaryList1, '亞');
        await addGrammar(dictionaryList1, 1);
        await addGrammar(dictionaryList1, 2);
        await addVocab(dictionaryList2, 1000220);
        await addGrammar(dictionaryList2, 1);

        // Remove vocab and grammar from dictionary list 1
        await database.myDictionaryListsDao.removeDictionaryItem(
          dictionaryList1,
          await database.vocabsDao.get(1003430),
        );
        await database.myDictionaryListsDao.removeDictionaryItem(
          dictionaryList1,
          await database.grammarsDao.get(2),
        );
      });

      test('Removes the items from the list', () async {
        final list1Items = await database.myDictionaryListsDao
            .getDictionaryListItems(dictionaryList1);
        expect(list1Items.vocabIds.length, 1);
        expect(list1Items.vocabIds[0], 1000220);
        expect(list1Items.kanjiIds.length, 1);
        expect(list1Items.kanjiIds[0], '亞'.kanjiCodePoint());
        expect(list1Items.grammarIds, [1]);
      });

      test('Leaves other lists unchanged', () async {
        final list2Items = await database.myDictionaryListsDao
            .getDictionaryListItems(dictionaryList2);
        expect(list2Items.vocabIds.length, 1);
        expect(list2Items.vocabIds[0], 1000220);
        expect(list2Items.kanjiIds.length, 0);
        expect(list2Items.grammarIds, [1]);
      });
    });

    group('getContainingDictionaryItem', () {
      late MyDictionaryList dictionaryList1;

      setUp(() async {
        dictionaryList1 = await database.myDictionaryListsDao.create('list1');
        await database.myDictionaryListsDao.create('list2');
        await addVocab(dictionaryList1, 1000220);
        await addGrammar(dictionaryList1, 1);
      });

      test('Vocab in a list', () async {
        expect(
          await database.myDictionaryListsDao.getContainingDictionaryItem(
              await database.vocabsDao.get(1000220)),
          [dictionaryList1.id],
        );
      });

      test('Vocab not in any list', () async {
        expect(
          await database.myDictionaryListsDao.getContainingDictionaryItem(
              await database.vocabsDao.get(1003430)),
          [],
        );
      });

      test('Grammar in a list', () async {
        expect(
          await database.myDictionaryListsDao
              .getContainingDictionaryItem(await database.grammarsDao.get(1)),
          [dictionaryList1.id],
        );
      });

      test('Grammar not in any list', () async {
        expect(
          await database.myDictionaryListsDao
              .getContainingDictionaryItem(await database.grammarsDao.get(2)),
          [],
        );
      });
    });

    group('watchAll', () {
      late MyDictionaryList dictionaryList1;
      late StreamQueue<List<MyDictionaryList>> events;

      setUp(() async {
        dictionaryList1 = await database.myDictionaryListsDao.create('list1');
        await database.myDictionaryListsDao.create('list2');

        events = StreamQueue(database.myDictionaryListsDao.watchAll());
      });

      tearDown(() async {
        await events.cancel();
      });

      test('Emits the current lists', () async {
        final currentEvent = await events.next;
        expect(currentEvent.length, 2);
        expect(currentEvent[0].name, 'list1');
        expect(currentEvent[1].name, 'list2');
      });

      test('Emits again when a list is renamed', () async {
        await events.next;

        await database.myDictionaryListsDao.rename(dictionaryList1, 'new name');

        final currentEvent = await events.next;
        expect(currentEvent.length, 2);
        expect(currentEvent[0].name, 'new name');
        expect(currentEvent[1].name, 'list2');
      });
    });

    group('watchMyDictionaryListItems', () {
      late MyDictionaryList dictionaryList1;
      late StreamQueue<DictionaryItemIdsResult> events;

      setUp(() async {
        dictionaryList1 = await database.myDictionaryListsDao.create('list1');

        events = StreamQueue(
          database.myDictionaryListsDao
              .watchMyDictionaryListItems(dictionaryList1),
        );
      });

      tearDown(() async {
        await events.cancel();
      });

      test('Emits the current items', () async {
        final currentEvent = await events.next;
        expect(currentEvent.vocabIds.length, 0);
        expect(currentEvent.kanjiIds.length, 0);
        expect(currentEvent.grammarIds.length, 0);
      });

      test('Emits again when vocab is added', () async {
        await events.next;

        await addVocab(dictionaryList1, 1000220);

        var currentEvent = await events.next;
        expect(currentEvent.vocabIds.length, 1);
        expect(currentEvent.vocabIds[0], 1000220);
        expect(currentEvent.kanjiIds.length, 0);
        expect(currentEvent.grammarIds.length, 0);

        await addVocab(dictionaryList1, 1003430);

        currentEvent = await events.next;
        expect(currentEvent.vocabIds.length, 2);
        expect(currentEvent.vocabIds[0], 1003430);
        expect(currentEvent.vocabIds[1], 1000220);
        expect(currentEvent.kanjiIds.length, 0);
        expect(currentEvent.grammarIds.length, 0);
      });

      test('Emits again when grammar is added', () async {
        await addVocab(dictionaryList1, 1000220);
        await addVocab(dictionaryList1, 1003430);
        await events.next;

        await addGrammar(dictionaryList1, 1);

        final currentEvent = await events.next;
        expect(currentEvent.vocabIds.length, 2);
        expect(currentEvent.kanjiIds.length, 0);
        expect(currentEvent.grammarIds, [1]);
      });
    });

    group('watchContainingDictionaryItem', () {
      late MyDictionaryList dictionaryList;
      late Vocab vocab;
      late StreamQueue<List<int>> events;

      setUp(() async {
        dictionaryList = await database.myDictionaryListsDao.create('list1');
        vocab = await database.vocabsDao.get(1003430);

        events = StreamQueue(
          database.myDictionaryListsDao.watchContainingDictionaryItem(vocab),
        );
      });

      tearDown(() async {
        await events.cancel();
      });

      test('Emits empty when no list contains the item', () async {
        final currentEvent = await events.next;
        expect(currentEvent.length, 0);
      });

      test('Emits the list when the item is added', () async {
        await events.next;

        await database.myDictionaryListsDao
            .addDictionaryItem(dictionaryList, vocab);

        final currentEvent = await events.next;
        expect(currentEvent, [dictionaryList.id]);
      });

      test('Emits empty when the item is removed', () async {
        await database.myDictionaryListsDao
            .addDictionaryItem(dictionaryList, vocab);
        await events.next;

        await database.myDictionaryListsDao
            .removeDictionaryItem(dictionaryList, vocab);

        final currentEvent = await events.next;
        expect(currentEvent.length, 0);
      });
    });

    group('importBackup', () {
      String createBackup({
        int id = 0,
        List<int> vocab = const [1003430, 1],
        List<int>? kanji,
        List<int> grammar = const [2, 99],
      }) {
        return MyDictionaryList(
          id: id,
          name: 'list1',
          timestamp: DateTime.now(),
          vocab: vocab,
          kanji: kanji ?? [1, '亞'.kanjiCodePoint()],
          grammar: grammar,
        ).toBackupJson();
      }

      test('Creates the list', () async {
        await database.myDictionaryListsDao.importBackup(createBackup());
        final myList = await database.myDictionaryListsDao.get(0);

        expect(myList.name, 'list1');
      });

      test('Skips items missing from the dictionary', () async {
        await database.myDictionaryListsDao.importBackup(createBackup());
        final myList = await database.myDictionaryListsDao.get(0);

        final result =
            await database.myDictionaryListsDao.getDictionaryListItems(myList);
        expect(result.vocabIds.length, 1);
        expect(result.vocabIds[0], 1003430);
        expect(result.kanjiIds.length, 1);
        expect(result.kanjiIds[0], '亞'.kanjiCodePoint());
        expect(result.grammarIds.length, 1);
        expect(result.grammarIds[0], 2);
      });

      test('Replaces an existing list with the same id', () async {
        final original = await database.myDictionaryListsDao.create('original');
        await addVocab(original, 1000220);

        await database.myDictionaryListsDao
            .importBackup(createBackup(id: original.id));
        final myList = await database.myDictionaryListsDao.get(original.id);

        expect(myList.name, 'list1');

        final result =
            await database.myDictionaryListsDao.getDictionaryListItems(myList);
        expect(result.vocabIds.length, 1);
        expect(result.vocabIds[0], 1003430);
        expect(result.kanjiIds.length, 1);
        expect(result.kanjiIds[0], '亞'.kanjiCodePoint());
        expect(result.grammarIds.length, 1);
        expect(result.grammarIds[0], 2);
      });

      test('Removes duplicate items', () async {
        await database.myDictionaryListsDao.importBackup(createBackup(
          vocab: [1003430, 1003430],
          kanji: ['亞'.kanjiCodePoint(), '亞'.kanjiCodePoint()],
          grammar: [],
        ));
        final myList = await database.myDictionaryListsDao.get(0);

        final result =
            await database.myDictionaryListsDao.getDictionaryListItems(myList);
        expect(result.vocabIds, [1003430]);
        expect(result.kanjiIds, ['亞'.kanjiCodePoint()]);
      });
    });

    group('importShare', () {
      late MyDictionaryList myList;

      setUp(() async {
        String export = MyDictionaryList(
          id: 0,
          name: 'list1',
          timestamp: DateTime.now(),
          vocab: [1003430, 1],
          kanji: [1, '亞'.kanjiCodePoint()],
          grammar: [2, 99],
        ).toShareJson();

        myList = (await database.myDictionaryListsDao.importShare(export))!;
      });

      test('Creates the list', () async {
        expect(myList.name, 'list1');
      });

      test('Skips items missing from the dictionary', () async {
        final result =
            await database.myDictionaryListsDao.getDictionaryListItems(myList);
        expect(result.vocabIds.length, 1);
        expect(result.vocabIds[0], 1003430);
        expect(result.kanjiIds.length, 1);
        expect(result.kanjiIds[0], '亞'.kanjiCodePoint());
        expect(result.grammarIds.length, 1);
        expect(result.grammarIds[0], 2);
      });
    });

    group('deleteAll', () {
      setUp(() async {
        final dictionaryList1 =
            await database.myDictionaryListsDao.create('list1');
        await addVocab(dictionaryList1, 1000220);
        await addKanji(dictionaryList1, '亞');

        await database.myDictionaryListsDao.deleteAll();
      });

      test('Removes all lists', () async {
        final myDictionaryLists = await database.myDictionaryListsDao.getAll();
        expect(myDictionaryLists.length, 0);
      });

      test('Removes all list items', () async {
        final myDictionaryListItems =
            await database.select(database.myDictionaryListItems).get();
        expect(myDictionaryListItems.length, 0);
      });
    });
  });
}
