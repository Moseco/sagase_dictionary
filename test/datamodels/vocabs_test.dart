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

    // A writing and reading in the primary pair
    Vocab singlePairVocab() => createVocab(
          writings: [createWriting('人', primaryPair: true)],
          readings: [createReading('ひと', primaryPair: true)],
        );

    Vocab kanaOnlyVocab() => createVocab(
          readings: [createReading('はい', primaryPair: true)],
        );

    Vocab searchOnlyWritingVocab() => createVocab(
          writings: [
            createWriting('泣き面', primaryPair: true),
            createWriting('泣きつら', info: [WritingInfo.searchOnlyForm]),
            createWriting('泣きっ面'),
          ],
          readings: [createReading('なきつら', primaryPair: true)],
        );

    // Effectively kana only
    Vocab onlySearchOnlyWritingsVocab() => createVocab(
          writings: [
            createWriting(
              '居らっしゃる',
              primaryPair: true,
              info: [WritingInfo.searchOnlyForm],
            ),
          ],
          readings: [createReading('いらっしゃる', primaryPair: true)],
        );

    group('VocabWriting.isSearchOnlyForm', () {
      test('Without info', () {
        expect(createWriting('人').isSearchOnlyForm, false);
      });

      test('With other info', () {
        expect(
          createWriting('人', info: [WritingInfo.rareKanjiForm])
              .isSearchOnlyForm,
          false,
        );
      });

      test('With search-only info', () {
        expect(
          createWriting(
            '人',
            info: [WritingInfo.ateji, WritingInfo.searchOnlyForm],
          ).isSearchOnlyForm,
          true,
        );
      });
    });

    group('VocabReading.isSearchOnlyForm', () {
      test('Without info', () {
        expect(createReading('ひと').isSearchOnlyForm, false);
      });

      test('With other info', () {
        expect(
          createReading('ひと', info: [ReadingInfo.gikun]).isSearchOnlyForm,
          false,
        );
      });

      test('With search-only info', () {
        expect(
          createReading('ひと', info: [ReadingInfo.searchOnlyForm])
              .isSearchOnlyForm,
          true,
        );
      });
    });

    group('regularWritings', () {
      test('Single writing', () {
        expect(singlePairVocab().regularWritings.map((e) => e.writing), ['人']);
      });

      test('Vocab without writings', () {
        expect(kanaOnlyVocab().regularWritings, isEmpty);
      });

      test('Excludes search-only writings', () {
        expect(
          searchOnlyWritingVocab().regularWritings.map((e) => e.writing),
          ['泣き面', '泣きっ面'],
        );
      });

      test('Vocab with only search-only writings', () {
        expect(onlySearchOnlyWritingsVocab().regularWritings, isEmpty);
      });
    });

    group('primaryWriting', () {
      test('Single writing', () {
        expect(singlePairVocab().primaryWriting!.writing, '人');
      });

      test('Vocab without writings', () {
        expect(kanaOnlyVocab().primaryWriting, null);
      });

      test('Vocab with a search-only writing', () {
        expect(searchOnlyWritingVocab().primaryWriting!.writing, '泣き面');
      });

      test('Vocab with only search-only writings', () {
        expect(onlySearchOnlyWritingsVocab().primaryWriting, null);
      });
    });

    group('primaryPairReading', () {
      test('Single reading', () {
        expect(singlePairVocab().primaryPairReading.reading, 'ひと');
      });

      test('Vocab without writings', () {
        expect(kanaOnlyVocab().primaryPairReading.reading, 'はい');
      });

      test('Vocab with only search-only writings', () {
        expect(
          onlySearchOnlyWritingsVocab().primaryPairReading.reading,
          'いらっしゃる',
        );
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
  });
}
