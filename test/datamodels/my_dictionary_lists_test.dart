import 'package:sagase_dictionary/src/datamodels/my_dictionary_lists.dart';
import 'package:sagase_dictionary/src/utils/string_utils.dart';
import 'package:test/test.dart';

void main() {
  group('MyDictionaryListTest', () {
    group('Backup JSON', () {
      test('toBackupJson and fromBackupJson', () {
        final now = DateTime.now();
        final myList = MyDictionaryList(
          id: 1,
          name: 'list1',
          timestamp: now,
          vocab: [0, 1],
          kanji: ['a'.kanjiCodePoint(), 'b'.kanjiCodePoint()],
          grammar: [10, 20],
        );

        // Backup and import
        final newMyList =
            MyDictionaryList.fromBackupJson(myList.toBackupJson());

        expect(newMyList.id, 1);
        expect(newMyList.name, 'list1');
        expect(newMyList.timestamp.millisecondsSinceEpoch,
            now.millisecondsSinceEpoch);
        expect(newMyList.vocab.length, 2);
        expect(newMyList.vocab.contains(0), true);
        expect(newMyList.vocab.contains(1), true);
        expect(newMyList.kanji.length, 2);
        expect(newMyList.kanji.contains('a'.kanjiCodePoint()), true);
        expect(newMyList.kanji.contains('b'.kanjiCodePoint()), true);
        expect(newMyList.grammar, [10, 20]);
      });

      test('fromBackupJson without grammar field', () {
        final json =
            '{"id":1,"name":"list1","timestamp":0,"vocab":[0,1],"kanji":[97,98]}';

        final myList = MyDictionaryList.fromBackupJson(json);

        expect(myList.vocab, [0, 1]);
        expect(myList.kanji, [97, 98]);
        expect(myList.grammar, []);
      });
    });

    group('Share JSON', () {
      test('toShareJson and fromShareJson', () {
        final myList = MyDictionaryList(
          id: 1,
          name: 'list1',
          timestamp: DateTime.now(),
          vocab: [0, 1],
          kanji: ['a'.kanjiCodePoint(), 'b'.kanjiCodePoint()],
          grammar: [10, 20],
        );

        // Export and import
        final newMyList = MyDictionaryList.fromShareJson(myList.toShareJson());

        expect(newMyList!.name, 'list1');
        expect(newMyList.vocab, [0, 1]);
        expect(newMyList.kanji, ['a'.kanjiCodePoint(), 'b'.kanjiCodePoint()]);
        expect(newMyList.grammar, [10, 20]);
      });

      test('fromShareJson without grammar field', () {
        String json =
            '{"type":"my_dictionary_list","name":"list1","vocab":[0,1],"kanji":[97,98]}';

        final myList = MyDictionaryList.fromShareJson(json);

        expect(myList!.vocab, [0, 1]);
        expect(myList.kanji, [97, 98]);
        expect(myList.grammar, []);
      });

      test('fromShareJson with invalid input', () {
        String json = '{"name":"list1","vocab":[0,1],"kanji":[97,98]}';

        final myList = MyDictionaryList.fromShareJson(json);

        expect(myList, null);
      });
    });
  });
}
