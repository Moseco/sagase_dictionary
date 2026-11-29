import 'package:sagase_dictionary/src/database.dart';
import 'package:test/test.dart';

void main() {
  group('SearchHistoryItemsDaoTest', () {
    late AppDatabase database;

    setUp(() {
      database = AppDatabase();
    });

    tearDown(() async {
      await database.close();
    });

    final item1 = SearchHistoryItem(id: 0, searchText: 'text');
    final item2 = SearchHistoryItem(id: 1, searchText: 'other');

    Future<void> addItems() async {
      await database.searchHistoryItemsDao.set(item1);
      await database.searchHistoryItemsDao.set(item2);
    }

    group('set', () {
      test('Inserts a new item', () async {
        await database.searchHistoryItemsDao
            .set(SearchHistoryItem(id: 0, searchText: 'text'));

        final items = await database.searchHistoryItemsDao.getAll();
        expect(items.length, 1);
        expect(items[0].searchText, 'text');
      });

      test('Updates an existing item', () async {
        await addItems();

        await database.searchHistoryItemsDao
            .set(item2.copyWith(searchText: 'other text'));

        final items = await database.searchHistoryItemsDao.getAll();
        expect(items.length, 2);
        expect(items[0].searchText, 'other text');
        expect(items[1].searchText, 'text');
      });
    });

    test('getAll', () async {
      await addItems();

      final items = await database.searchHistoryItemsDao.getAll();
      expect(items.length, 2);
      expect(items[0].searchText, 'other');
      expect(items[1].searchText, 'text');
    });

    test('deleteItem', () async {
      await addItems();

      await database.searchHistoryItemsDao.deleteItem(item2);

      final items = await database.searchHistoryItemsDao.getAll();
      expect(items.length, 1);
      expect(items[0].searchText, 'text');
    });

    test('deleteAll', () async {
      await addItems();

      await database.searchHistoryItemsDao.deleteAll();

      final items = await database.searchHistoryItemsDao.getAll();
      expect(items.length, 0);
    });
  });
}
