import 'package:sagase_dictionary/sagase_dictionary.dart';
import 'package:test/test.dart';

void main() {
  group('VocabTest', () {
    VocabWriting createWriting(
      String writing, {
      bool primaryPair = false,
      List<WritingInfo>? info,
    }) {
      return VocabWriting(
        id: 0,
        vocabId: 0,
        writing: writing,
        info: info,
        primaryPair: primaryPair,
      );
    }

    VocabReading createReading(
      String reading, {
      bool primaryPair = false,
      List<String>? associatedWritings,
      List<ReadingInfo>? info,
    }) {
      return VocabReading(
        id: 0,
        vocabId: 0,
        reading: reading,
        readingRomaji: '',
        associatedWritings: associatedWritings,
        info: info,
        primaryPair: primaryPair,
      );
    }

    Vocab createVocab({
      List<VocabWriting>? writings,
      required List<VocabReading> readings,
    }) {
      return Vocab(id: 0, pos: null, common: false, frequencyScore: 0)
        ..writings = writings
        ..readings = readings;
    }

    test('isSearchOnlyForm', () {
      expect(createWriting('人').isSearchOnlyForm, false);
      expect(
        createWriting('人', info: [WritingInfo.rareKanjiForm]).isSearchOnlyForm,
        false,
      );
      expect(
        createWriting(
          '人',
          info: [WritingInfo.ateji, WritingInfo.searchOnlyForm],
        ).isSearchOnlyForm,
        true,
      );

      expect(createReading('ひと').isSearchOnlyForm, false);
      expect(
        createReading('ひと', info: [ReadingInfo.gikun]).isSearchOnlyForm,
        false,
      );
      expect(
        createReading('ひと', info: [ReadingInfo.searchOnlyForm])
            .isSearchOnlyForm,
        true,
      );
    });

    test('Vocab with a single writing and reading', () {
      final vocab = createVocab(
        writings: [createWriting('人', primaryPair: true)],
        readings: [createReading('ひと', primaryPair: true)],
      );

      expect(vocab.regularWritings.map((e) => e.writing), ['人']);
      expect(vocab.primaryWriting!.writing, '人');
      expect(vocab.primaryPairReading.reading, 'ひと');
    });

    test('Vocab without writings', () {
      final vocab = createVocab(
        readings: [createReading('はい', primaryPair: true)],
      );

      expect(vocab.regularWritings, isEmpty);
      expect(vocab.primaryWriting, null);
      expect(vocab.primaryPairReading.reading, 'はい');
    });

    test('Search-only writings are not regular writings', () {
      final vocab = createVocab(
        writings: [
          createWriting('泣き面', primaryPair: true),
          createWriting('泣きつら', info: [WritingInfo.searchOnlyForm]),
          createWriting('泣きっ面'),
        ],
        readings: [createReading('なきつら', primaryPair: true)],
      );

      expect(vocab.regularWritings.map((e) => e.writing), ['泣き面', '泣きっ面']);
      expect(vocab.primaryWriting!.writing, '泣き面');
    });

    test('Vocab with only search-only writings', () {
      final vocab = createVocab(
        writings: [
          createWriting(
            '居らっしゃる',
            primaryPair: true,
            info: [WritingInfo.searchOnlyForm],
          ),
        ],
        readings: [createReading('いらっしゃる', primaryPair: true)],
      );

      // Effectively kana only
      expect(vocab.regularWritings, isEmpty);
      expect(vocab.primaryWriting, null);
      expect(vocab.primaryPairReading.reading, 'いらっしゃる');
    });

    test('First reading belongs to another writing', () {
      final vocab = createVocab(
        writings: [
          createWriting('泣き面', primaryPair: true),
          createWriting('泣きっ面'),
        ],
        readings: [
          createReading('なきっつら', associatedWritings: ['泣きっ面']),
          createReading(
            'なきつら',
            primaryPair: true,
            associatedWritings: ['泣き面'],
          ),
        ],
      );

      expect(vocab.primaryPairReading.reading, 'なきつら');
    });

    test('First reading without kanji', () {
      final vocab = createVocab(
        writings: [createWriting('菖蒲', primaryPair: true)],
        readings: [
          createReading('アヤメ', associatedWritings: []),
          createReading('あやめ', primaryPair: true),
        ],
      );

      expect(vocab.primaryPairReading.reading, 'あやめ');
    });

    test('No reading marked as primary uses the first reading', () {
      final vocab = createVocab(
        writings: [createWriting('人', primaryPair: true)],
        readings: [createReading('ひと'), createReading('じん')],
      );

      expect(vocab.primaryPairReading.reading, 'ひと');
    });
  });
}
