import 'package:sagase_dictionary/src/database.dart';
import 'package:test/test.dart';

void main() {
  group('TextAnalysisHistoryItemsDaoTest', () {
    late AppDatabase database;

    setUp(() {
      database = AppDatabase();
    });

    tearDown(() async {
      await database.close();
    });

    final item1 = TextAnalysisHistoryItem(id: 0, analysisText: 'text');
    final item2 = TextAnalysisHistoryItem(id: 1, analysisText: 'other');

    Future<void> addItems() async {
      await database.textAnalysisHistoryItemsDao.set(item1);
      await database.textAnalysisHistoryItemsDao.set(item2);
    }

    test('create', () async {
      final item = await database.textAnalysisHistoryItemsDao.create(
        'Original text',
      );
      expect(item.analysisText, 'Original text');
    });

    group('set', () {
      test('Inserts a new item', () async {
        await database.textAnalysisHistoryItemsDao
            .set(TextAnalysisHistoryItem(id: 0, analysisText: 'text'));

        final items = await database.textAnalysisHistoryItemsDao.getAll();
        expect(items.length, 1);
        expect(items[0].analysisText, 'text');
      });

      test('Updates an existing item', () async {
        await addItems();

        await database.textAnalysisHistoryItemsDao
            .set(item2.copyWith(analysisText: 'other text'));

        final items = await database.textAnalysisHistoryItemsDao.getAll();
        expect(items.length, 2);
        expect(items[0].analysisText, 'other text');
        expect(items[1].analysisText, 'text');
      });
    });

    test('getAll', () async {
      await addItems();

      final items = await database.textAnalysisHistoryItemsDao.getAll();
      expect(items.length, 2);
      expect(items[0].analysisText, 'other');
      expect(items[1].analysisText, 'text');
    });

    test('deleteItem', () async {
      await addItems();

      await database.textAnalysisHistoryItemsDao.deleteItem(item2);

      final items = await database.textAnalysisHistoryItemsDao.getAll();
      expect(items.length, 1);
      expect(items[0].analysisText, 'text');
    });

    test('deleteAll', () async {
      await addItems();

      await database.textAnalysisHistoryItemsDao.deleteAll();

      final items = await database.textAnalysisHistoryItemsDao.getAll();
      expect(items.length, 0);
    });
  });
}
