import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/datamodels/grammars.dart';
import 'package:sagase_dictionary/src/datamodels/kanjis.dart';
import 'package:sagase_dictionary/src/datamodels/proper_nouns.dart';
import 'package:sagase_dictionary/src/datamodels/vocabs.dart';
import 'package:sagase_dictionary/src/dictionary_builder.dart';
import 'package:sagase_dictionary/src/utils/constants.dart';
import 'package:sagase_dictionary/src/utils/enums.dart';
import 'package:sagase_dictionary/src/utils/string_utils.dart';
import 'package:test/test.dart';

import 'common.dart';

void main() {
  group('DictionaryBuilderTest', () {
    late AppDatabase database;

    setUpAll(() async {
      database = AppDatabase();

      await DictionaryBuilder.createDictionary(
        database,
        shortJMdict,
        shortKanjidic2,
        shortRadicalData,
        shortKanjiStrokeData,
        shortKanjiComponentData,
        shortKradfile,
        shortVocabListData,
        shortKanjiListData,
        shortPitchAccentData,
        shortFrequencyListData,
        shortGrammarInput,
      );

      await DictionaryBuilder.createProperNounDictionary(
        database,
        shortEnamdict,
      );
    });

    tearDownAll(() async {
      await database.close();
    });

    test('Dictionary info', () async {
      final dictionaryInfo = await database.dictionaryInfosDao.get();
      expect(dictionaryInfo!.id, 0);
      expect(
        dictionaryInfo.version,
        SagaseDictionaryConstants.dictionaryVersion,
      );
    });

    group('Vocab', () {
      group('明白 (1000220)', () {
        late Vocab vocab;

        setUpAll(() async {
          vocab = await database.vocabsDao.get(1000220);
        });

        test('Properties', () {
          expect(vocab.pos, [PartOfSpeech.adjectiveNa]);
          expect(vocab.common, true);
          expect(vocab.frequencyScore, 408944);
        });

        test('Writings', () {
          expect(vocab.writings!.length, 1);
          expect(vocab.writings![0].writing, '明白');
          expect(vocab.writings![0].writingSearchForm, null);
          expect(vocab.writings![0].info, null);
        });

        test('Readings', () {
          expect(vocab.readings.length, 1);
          expect(vocab.readings[0].reading, 'めいはく');
          expect(vocab.readings[0].readingSearchForm, null);
          expect(vocab.readings[0].readingRomaji, 'meihaku');
          expect(vocab.readings[0].readingRomajiSimplified, null);
          expect(vocab.readings[0].associatedWritings, null);
          expect(vocab.readings[0].info, null);
          expect(vocab.readings[0].pitchAccents, [0]);
        });

        test('Definitions', () {
          expect(vocab.definitions.length, 1);
          expect(vocab.definitions[0].definition,
              'obvious; clear; plain; evident; apparent; explicit; overt');
          expect(vocab.definitions[0].additionalInfo, null);
          expect(vocab.definitions[0].pos, null);
          expect(vocab.definitions[0].appliesTo, null);
          expect(vocab.definitions[0].miscInfo, null);
          expect(vocab.definitions[0].dialects, null);
          expect(vocab.definitions[0].examples!.length, 1);
          expect(
              vocab.definitions[0].examples![0].japanese, '何をしなければならないかは明白です。');
          expect(vocab.definitions[0].examples![0].english,
              'It is clear what must be done.');
          expect(vocab.definitions[0].crossReferences, null);
          expect(vocab.definitions[0].antonyms, null);
        });
      });

      group('あっという間に (1000390)', () {
        late Vocab vocab;

        setUpAll(() async {
          vocab = await database.vocabsDao.get(1000390);
        });

        test('Properties', () {
          expect(vocab.pos, [PartOfSpeech.expressions, PartOfSpeech.adverb]);
          expect(vocab.common, true);
          expect(vocab.frequencyScore, 0);
        });

        test('Writings', () {
          expect(vocab.writings!.length, 6);
          expect(vocab.writings![0].writing, 'あっという間に');
          expect(vocab.writings![0].writingSearchForm, null);
          expect(vocab.writings![0].info, null);
          expect(vocab.writings![1].writing, 'あっと言う間に');
          expect(vocab.writings![1].writingSearchForm, null);
          expect(vocab.writings![1].info, null);
          expect(vocab.writings![2].writing, 'アッという間に');
          expect(vocab.writings![2].writingSearchForm, 'あっという間に');
          expect(vocab.writings![2].info, null);
          expect(vocab.writings![3].writing, 'アッと言う間に');
          expect(vocab.writings![3].writingSearchForm, 'あっと言う間に');
          expect(vocab.writings![3].info, null);
          expect(vocab.writings![4].writing, 'あっとゆう間に');
          expect(vocab.writings![4].writingSearchForm, null);
          expect(vocab.writings![4].info, [WritingInfo.searchOnlyForm]);
          expect(vocab.writings![5].writing, 'アッとゆう間に');
          expect(vocab.writings![5].writingSearchForm, 'あっとゆう間に');
          expect(vocab.writings![5].info, [WritingInfo.searchOnlyForm]);
        });

        test('Readings', () {
          expect(vocab.readings.length, 1);
          expect(vocab.readings[0].reading, 'あっというまに');
          expect(vocab.readings[0].readingSearchForm, null);
          expect(vocab.readings[0].readingRomaji, 'attoiumani');
          expect(vocab.readings[0].readingRomajiSimplified, 'atoimani');
          expect(vocab.readings[0].associatedWritings, null);
          expect(vocab.readings[0].info, null);
          expect(vocab.readings[0].pitchAccents, null);
        });

        test('Definitions', () {
          expect(vocab.definitions.length, 1);
          expect(vocab.definitions[0].definition,
              'in an instant; in a flash; in the blink of an eye; in no time at all; just like that');
          expect(vocab.definitions[0].pos, null);
          expect(vocab.definitions[0].examples!.length, 1);
          expect(vocab.definitions[0].examples![0].japanese, '休暇はあっという間に終わった。');
          expect(vocab.definitions[0].examples![0].english,
              'The holiday ended all too soon.');
        });
      });

      group('屹度 (1003430)', () {
        late Vocab vocab;

        setUpAll(() async {
          vocab = await database.vocabsDao.get(1003430);
        });

        test('Properties', () {
          expect(vocab.pos, [PartOfSpeech.adverb]);
          expect(vocab.common, true);
          expect(vocab.frequencyScore, 0);
        });

        test('Writings', () {
          expect(vocab.writings!.length, 2);
          expect(vocab.writings![0].writing, '屹度');
          expect(vocab.writings![0].writingSearchForm, null);
          expect(vocab.writings![0].info,
              [WritingInfo.ateji, WritingInfo.rareKanjiForm]);
          expect(vocab.writings![0].primaryPair, true);
          expect(vocab.writings![1].writing, '急度');
          expect(vocab.writings![1].writingSearchForm, null);
          expect(vocab.writings![1].info,
              [WritingInfo.ateji, WritingInfo.rareKanjiForm]);
          expect(vocab.writings![1].primaryPair, false);
        });

        test('Readings', () {
          expect(vocab.readings.length, 2);
          expect(vocab.readings[0].reading, 'きっと');
          expect(vocab.readings[0].readingSearchForm, null);
          expect(vocab.readings[0].readingRomaji, 'kitto');
          expect(vocab.readings[0].readingRomajiSimplified, 'kito');
          expect(vocab.readings[0].associatedWritings, null);
          expect(vocab.readings[0].info, null);
          expect(vocab.readings[0].pitchAccents, [0, 1]);
          expect(vocab.readings[0].primaryPair, true);
          expect(vocab.readings[1].reading, 'キッと');
          expect(vocab.readings[1].readingSearchForm, 'きっと');
          expect(vocab.readings[1].readingRomaji, 'kitto');
          expect(vocab.readings[1].readingRomajiSimplified, 'kito');
          // Reading has no kanji so is not associated with any writing
          expect(vocab.readings[1].associatedWritings, isEmpty);
          expect(vocab.readings[1].info, null);
          expect(vocab.readings[1].pitchAccents, null);
          expect(vocab.readings[1].primaryPair, false);
        });

        test('Definitions', () {
          expect(vocab.definitions.length, 4);
          // Definition 1
          expect(vocab.definitions[0].definition,
              'surely; undoubtedly; almost certainly; most likely (e.g. 90 percent)');
          expect(vocab.definitions[0].pos, null);
          expect(vocab.definitions[0].miscInfo, [
            MiscellaneousInfo.usuallyKanaAlone,
            MiscellaneousInfo.onomatopoeicOrMimeticWord
          ]);
          expect(vocab.definitions[0].examples!.length, 1);
          expect(vocab.definitions[0].examples![0].japanese,
              'でもよー、オラのおとうさんは良い気しねーよ、きっと。');
          expect(vocab.definitions[0].examples![0].english,
              'But I don\'t think Dad would like me to.');
          // Definition 2
          expect(vocab.definitions[1].definition, 'sternly; severely');
          expect(vocab.definitions[1].additionalInfo, 'esp. キッと');
          expect(vocab.definitions[1].pos, null);
          expect(vocab.definitions[1].miscInfo, [
            MiscellaneousInfo.usuallyKanaAlone,
            MiscellaneousInfo.onomatopoeicOrMimeticWord
          ]);
          // Definition 3
          expect(vocab.definitions[2].definition,
              'having no slack; rigid; stiff; tight');
          expect(vocab.definitions[2].pos, null);
          expect(vocab.definitions[2].miscInfo, [
            MiscellaneousInfo.usuallyKanaAlone,
            MiscellaneousInfo.onomatopoeicOrMimeticWord
          ]);
          // Definition 4
          expect(
              vocab.definitions[3].definition, 'suddenly; abruptly; instantly');
          expect(vocab.definitions[3].pos, null);
          expect(vocab.definitions[3].miscInfo, [
            MiscellaneousInfo.usuallyKanaAlone,
            MiscellaneousInfo.onomatopoeicOrMimeticWord,
            MiscellaneousInfo.archaism
          ]);
        });
      });

      group('行く (1578850)', () {
        late Vocab vocab;

        setUpAll(() async {
          vocab = await database.vocabsDao.get(1578850);
        });

        test('Properties', () {
          expect(vocab.pos, [PartOfSpeech.verbGodanKS]);
          expect(vocab.common, true);
          expect(vocab.frequencyScore, 413201);
        });

        test('Writings', () {
          expect(vocab.writings!.length, 3);
          expect(vocab.writings![0].writing, '行く');
          expect(vocab.writings![0].writingSearchForm, null);
          expect(vocab.writings![0].info, null);
          expect(vocab.writings![1].writing, '逝く');
          expect(vocab.writings![1].writingSearchForm, null);
          expect(vocab.writings![1].info, null);
          expect(vocab.writings![2].writing, '往く');
          expect(vocab.writings![2].writingSearchForm, null);
          expect(vocab.writings![2].info, [WritingInfo.outdatedKanji]);
        });

        test('Readings', () {
          expect(vocab.readings.length, 2);
          expect(vocab.readings[0].reading, 'いく');
          expect(vocab.readings[0].readingSearchForm, null);
          expect(vocab.readings[0].readingRomaji, 'iku');
          expect(vocab.readings[0].readingRomajiSimplified, null);
          expect(vocab.readings[0].associatedWritings, null);
          expect(vocab.readings[0].info, null);
          expect(vocab.readings[0].pitchAccents, null);
          expect(vocab.readings[1].reading, 'ゆく');
          expect(vocab.readings[1].readingSearchForm, null);
          expect(vocab.readings[1].readingRomaji, 'yuku');
          expect(vocab.readings[1].readingRomajiSimplified, null);
          expect(vocab.readings[1].associatedWritings, null);
          expect(vocab.readings[1].info, null);
          expect(vocab.readings[1].pitchAccents, null);
        });

        test('Definitions', () {
          expect(vocab.definitions.length, 10);
          // Definition 1
          expect(vocab.definitions[0].definition,
              'to go; to move (in a direction or towards a specific location); to head (towards); to be transported (towards); to reach');
          expect(vocab.definitions[0].pos, [PartOfSpeech.verbIntransitive]);
          expect(vocab.definitions[0].examples!.length, 1);
          expect(vocab.definitions[0].examples![0].japanese, 'お母さん、泳ぎに行ってもいい。');
          expect(vocab.definitions[0].examples![0].english,
              'Can I go swimming, Mother?');
          expect(vocab.definitions[0].crossReferences!.length, 1);
          expect(vocab.definitions[0].crossReferences![0].ids, null);
          expect(vocab.definitions[0].crossReferences![0].text, '来る');
          expect(vocab.definitions[0].antonyms, null);
          // Definition 2
          expect(vocab.definitions[1].definition, 'to proceed; to take place');
          expect(vocab.definitions[1].additionalInfo,
              'い sometimes omitted in auxiliary use');
          expect(vocab.definitions[1].pos, [PartOfSpeech.verbIntransitive]);
          expect(vocab.definitions[1].examples!.length, 1);
          expect(vocab.definitions[1].examples![0].japanese,
              '私達はそれを禍とせず最善を尽くして頑張っていかなくてはならない。');
          expect(vocab.definitions[1].examples![0].english,
              'We\'ll have to try and make the best of it.');
          expect(vocab.definitions[1].crossReferences!.length, 1);
          expect(vocab.definitions[1].crossReferences![0].ids, [1310500]);
          expect(vocab.definitions[1].crossReferences![0].text, '旨く行く');
          expect(vocab.definitions[1].antonyms, null);
          // Definition 3
          expect(vocab.definitions[2].definition,
              'to pass through; to come and go');
          expect(vocab.definitions[2].pos, [PartOfSpeech.verbIntransitive]);
          expect(vocab.definitions[2].examples!.length, 1);
          expect(vocab.definitions[2].examples![0].japanese,
              'これらの規則はずっと守られてきたし、これからもいつも守られていくだろう。');
          expect(vocab.definitions[2].examples![0].english,
              'These rules have been and always will be observed.');
          // Definition 4
          expect(vocab.definitions[3].definition, 'to walk');
          expect(vocab.definitions[3].pos, [PartOfSpeech.verbIntransitive]);
          // Definition 5
          expect(vocab.definitions[4].definition, 'to die; to pass away');
          expect(vocab.definitions[4].pos, [PartOfSpeech.verbIntransitive]);
          expect(vocab.definitions[4].appliesTo!.length, 1);
          expect(vocab.definitions[4].appliesTo![0], '逝く');
          // Definition 6
          expect(vocab.definitions[5].definition, 'to do (in a specific way)');
          expect(vocab.definitions[5].pos, [PartOfSpeech.verbIntransitive]);
          // Definition 7
          expect(vocab.definitions[6].definition, 'to stream; to flow');
          expect(vocab.definitions[6].pos, [PartOfSpeech.verbIntransitive]);
          // Definition 8
          expect(vocab.definitions[7].definition, 'to continue');
          expect(vocab.definitions[7].additionalInfo,
              'after the -te form of a verb');
          expect(vocab.definitions[7].pos, [PartOfSpeech.auxiliaryV]);
          expect(vocab.definitions[7].miscInfo,
              [MiscellaneousInfo.usuallyKanaAlone]);
          // Definition 9
          expect(vocab.definitions[8].definition,
              'to have an orgasm; to come; to cum');
          expect(vocab.definitions[8].pos, [PartOfSpeech.verbIntransitive]);
          expect(vocab.definitions[8].miscInfo,
              [MiscellaneousInfo.usuallyKanaAlone]);
          // Definition 10
          expect(vocab.definitions[9].definition,
              'to trip; to get high; to have a drug-induced hallucination');
          expect(vocab.definitions[9].pos, [PartOfSpeech.verbIntransitive]);
          expect(vocab.definitions[9].miscInfo,
              [MiscellaneousInfo.usuallyKanaAlone, MiscellaneousInfo.slang]);
        });
      });

      group('ううん (2002400)', () {
        late Vocab vocab;

        setUpAll(() async {
          vocab = await database.vocabsDao.get(2002400);
        });

        test('Properties', () {
          expect(vocab.pos, [PartOfSpeech.interjection]);
          expect(vocab.common, true);
          expect(vocab.frequencyScore, 0);
        });

        test('Writings', () {
          expect(vocab.writings, null);
        });

        test('Readings', () {
          expect(vocab.readings.length, 3);
          expect(vocab.readings[0].reading, 'ううん');
          expect(vocab.readings[0].readingSearchForm, null);
          expect(vocab.readings[0].readingRomaji, 'uun');
          expect(vocab.readings[0].readingRomajiSimplified, 'un');
          expect(vocab.readings[0].associatedWritings, null);
          expect(vocab.readings[0].info, null);
          expect(vocab.readings[0].pitchAccents, null);
          expect(vocab.readings[1].reading, 'うーん');
          expect(vocab.readings[1].readingSearchForm, null);
          expect(vocab.readings[1].readingRomaji, 'uun');
          expect(vocab.readings[1].readingRomajiSimplified, 'un');
          expect(vocab.readings[1].associatedWritings, null);
          expect(vocab.readings[1].info, null);
          expect(vocab.readings[1].pitchAccents, null);
          expect(vocab.readings[2].reading, 'ウーン');
          expect(vocab.readings[2].readingSearchForm, 'ううん');
          expect(vocab.readings[2].readingRomaji, 'uun');
          expect(vocab.readings[2].readingRomajiSimplified, 'un');
          expect(vocab.readings[2].associatedWritings, null);
          expect(vocab.readings[2].info, null);
          expect(vocab.readings[2].pitchAccents, null);
        });

        test('Definitions', () {
          expect(vocab.definitions.length, 3);
          // Definition 1
          expect(vocab.definitions[0].definition, 'um; er; well');
          expect(vocab.definitions[0].pos, null);
          expect(vocab.definitions[0].examples!.length, 1);
          expect(vocab.definitions[0].examples![0].japanese,
              'ウーン、どっちの道に行っても迷いそうな気がする。');
          expect(vocab.definitions[0].examples![0].english,
              'Hmm. I have a feeling I\'m going to get lost whichever road I take.');
          expect(vocab.definitions[0].crossReferences!.length, 1);
          // Reference is うん・2 and 2759530 only has one sense
          expect(vocab.definitions[0].crossReferences![0].ids, [1001090]);
          expect(vocab.definitions[0].crossReferences![0].text, 'うん');
          expect(vocab.definitions[0].antonyms, null);
          // Definition 2
          expect(vocab.definitions[1].definition, 'nuh-uh; no');
          expect(vocab.definitions[1].pos, null);
          expect(vocab.definitions[1].appliesTo!.length, 1);
          expect(vocab.definitions[1].appliesTo![0], 'ううん');
          expect(vocab.definitions[1].examples!.length, 2);
          expect(vocab.definitions[1].examples![0].japanese, 'うーんいいなあ。そこへ行こう。');
          expect(vocab.definitions[1].examples![0].english,
              'Hm, that\'s a good idea. Let\'s go there.');
          expect(vocab.definitions[1].examples![1].japanese,
              'ううん、由美ちゃんが魔法瓶に入れて、部室に持って来てくれたの。');
          expect(vocab.definitions[1].examples![1].english,
              'No, Yumi put it in a thermos flask and brought it into the club room.');
          // Definition 3
          expect(vocab.definitions[2].definition, 'oof');
          expect(vocab.definitions[2].pos, null);
          expect(vocab.definitions[2].crossReferences!.length, 1);
          // Reference is うん・3 and 2759530 only has one sense
          expect(vocab.definitions[2].crossReferences![0].ids, [1001090]);
          expect(vocab.definitions[2].crossReferences![0].text, 'うん');
          expect(vocab.definitions[2].antonyms, null);
        });
      });

      group('お待ちどおさま (1002360)', () {
        late Vocab vocab;

        setUpAll(() async {
          vocab = await database.vocabsDao.get(1002360);
        });

        test('Properties', () {
          expect(vocab.pos, [PartOfSpeech.expressions]);
          expect(vocab.common, false);
          expect(vocab.frequencyScore, 0);
        });

        test('Writings', () {
          expect(vocab.writings!.length, 7);
          expect(vocab.writings![0].writing, 'お待ちどおさま');
          expect(vocab.writings![0].writingSearchForm, null);
          expect(vocab.writings![0].info, null);
          expect(vocab.writings![1].writing, 'お待ち遠様');
          expect(vocab.writings![1].writingSearchForm, null);
          expect(vocab.writings![1].info, null);
          expect(vocab.writings![2].writing, '御待ち遠様');
          expect(vocab.writings![2].writingSearchForm, null);
          expect(vocab.writings![2].info, null);
          expect(vocab.writings![3].writing, 'お待ち遠さま');
          expect(vocab.writings![3].writingSearchForm, null);
          expect(vocab.writings![3].info, null);
          expect(vocab.writings![4].writing, 'お待ちどお様');
          expect(vocab.writings![4].writingSearchForm, null);
          expect(vocab.writings![4].info, null);
          expect(vocab.writings![5].writing, 'お待ちどうさま');
          expect(vocab.writings![5].writingSearchForm, null);
          expect(vocab.writings![5].info, [WritingInfo.irregularKana]);
          expect(vocab.writings![6].writing, 'お待ちどう様');
          expect(vocab.writings![6].writingSearchForm, null);
          expect(vocab.writings![6].info, [WritingInfo.irregularKana]);
        });

        test('Readings', () {
          expect(vocab.readings.length, 2);
          expect(vocab.readings[0].reading, 'おまちどおさま');
          expect(vocab.readings[0].readingSearchForm, null);
          expect(vocab.readings[0].readingRomaji, 'omachidoosama');
          expect(vocab.readings[0].readingRomajiSimplified, null);
          expect(vocab.readings[0].associatedWritings!.length, 5);
          expect(vocab.readings[0].associatedWritings![0], 'お待ちどおさま');
          expect(vocab.readings[0].associatedWritings![1], 'お待ち遠様');
          expect(vocab.readings[0].associatedWritings![2], '御待ち遠様');
          expect(vocab.readings[0].associatedWritings![3], 'お待ち遠さま');
          expect(vocab.readings[0].associatedWritings![4], 'お待ちどお様');
          expect(vocab.readings[0].info, null);
          expect(vocab.readings[0].pitchAccents, null);
          expect(vocab.readings[1].reading, 'おまちどうさま');
          expect(vocab.readings[1].readingSearchForm, null);
          expect(vocab.readings[1].readingRomaji, 'omachidousama');
          expect(vocab.readings[1].readingRomajiSimplified, 'omachidosama');
          expect(vocab.readings[1].associatedWritings!.length, 5);
          expect(vocab.readings[1].associatedWritings![0], 'お待ち遠様');
          expect(vocab.readings[1].associatedWritings![1], '御待ち遠様');
          expect(vocab.readings[1].associatedWritings![2], 'お待ち遠さま');
          expect(vocab.readings[1].associatedWritings![3], 'お待ちどうさま');
          expect(vocab.readings[1].associatedWritings![4], 'お待ちどう様');
          expect(vocab.readings[1].info, [ReadingInfo.irregularKana]);
          expect(vocab.readings[1].pitchAccents, null);
        });

        test('Definitions', () {
          expect(vocab.definitions.length, 1);
          expect(vocab.definitions[0].definition,
              'I\'m sorry to have kept you waiting');
          expect(vocab.definitions[0].pos, null);
        });
      });

      group('御田 (1001390)', () {
        late Vocab vocab;

        setUpAll(() async {
          vocab = await database.vocabsDao.get(1001390);
        });

        test('Properties', () {
          expect(vocab.pos, [PartOfSpeech.noun]);
          expect(vocab.common, true);
          expect(vocab.frequencyScore, 0);
        });

        test('Writings', () {
          expect(vocab.writings!.length, 2);
          expect(vocab.writings![0].writing, '御田');
          expect(vocab.writings![0].writingSearchForm, null);
          expect(vocab.writings![0].info, [WritingInfo.rareKanjiForm]);
          expect(vocab.writings![1].writing, 'お田');
          expect(vocab.writings![1].writingSearchForm, null);
          expect(vocab.writings![1].info, [WritingInfo.rareKanjiForm]);
        });

        test('Readings', () {
          expect(vocab.readings.length, 1);
          expect(vocab.readings[0].reading, 'おでん');
          expect(vocab.readings[0].readingSearchForm, null);
          expect(vocab.readings[0].readingRomaji, 'oden');
          expect(vocab.readings[0].readingRomajiSimplified, null);
          expect(vocab.readings[0].associatedWritings, null);
          expect(vocab.readings[0].info, null);
          expect(vocab.readings[0].pitchAccents, [2]);
        });

        test('Definitions', () {
          expect(vocab.definitions.length, 1);
          expect(vocab.definitions[0].definition,
              'oden; dish of various ingredients, e.g. egg, daikon, potato, chikuwa, konnyaku stewed in soy-flavored dashi');
          expect(vocab.definitions[0].pos, null);
          expect(vocab.definitions[0].fields!.length, 1);
          expect(vocab.definitions[0].fields![0], Field.foodCooking);
          expect(vocab.definitions[0].miscInfo,
              [MiscellaneousInfo.usuallyKanaAlone]);
        });
      });

      group('めんこい (2067590)', () {
        late Vocab vocab;

        setUpAll(() async {
          vocab = await database.vocabsDao.get(2067590);
        });

        test('Properties', () {
          expect(vocab.pos![0], PartOfSpeech.adjectiveI);
          expect(vocab.common, false);
          expect(vocab.frequencyScore, 368017);
        });

        test('Writings', () {
          expect(vocab.writings, null);
        });

        test('Readings', () {
          expect(vocab.readings.length, 3);
          expect(vocab.readings[0].reading, 'めんこい');
          expect(vocab.readings[0].readingSearchForm, null);
          expect(vocab.readings[0].readingRomaji, 'menkoi');
          expect(vocab.readings[0].readingRomajiSimplified, null);
          expect(vocab.readings[0].associatedWritings, null);
          expect(vocab.readings[0].info, null);
          expect(vocab.readings[0].pitchAccents, null);
          expect(vocab.readings[1].reading, 'めごい');
          expect(vocab.readings[1].readingSearchForm, null);
          expect(vocab.readings[1].readingRomaji, 'megoi');
          expect(vocab.readings[1].readingRomajiSimplified, null);
          expect(vocab.readings[1].associatedWritings, null);
          expect(vocab.readings[1].info, null);
          expect(vocab.readings[1].pitchAccents, null);
          expect(vocab.readings[2].reading, 'めんごい');
          expect(vocab.readings[2].readingSearchForm, null);
          expect(vocab.readings[2].readingRomaji, 'mengoi');
          expect(vocab.readings[2].readingRomajiSimplified, null);
          expect(vocab.readings[2].associatedWritings, null);
          expect(vocab.readings[2].info, null);
          expect(vocab.readings[2].pitchAccents, null);
        });

        test('Definitions', () {
          expect(vocab.definitions.length, 1);
          expect(vocab.definitions[0].definition,
              'dear; darling; adorable; precious; cute; lovely; sweet; beloved; charming');
          expect(vocab.definitions[0].pos, null);
          expect(vocab.definitions[0].dialects!.length, 2);
          expect(vocab.definitions[0].dialects![0], Dialect.touhokuBen);
          expect(vocab.definitions[0].dialects![1], Dialect.hokkaidoBen);
        });
      });

      group('Ｔシャツ (1000160)', () {
        late Vocab vocab;

        setUpAll(() async {
          vocab = await database.vocabsDao.get(1000160);
        });

        test('Properties', () {
          expect(vocab.pos, [PartOfSpeech.noun]);
          expect(vocab.common, true);
          expect(vocab.frequencyScore, 0);
        });

        test('Writings', () {
          expect(vocab.writings!.length, 1);
          expect(vocab.writings![0].writing, 'Ｔシャツ');
          expect(vocab.writings![0].writingSearchForm, 'tしゃつ');
          expect(vocab.writings![0].info, null);
        });

        test('Readings', () {
          expect(vocab.readings.length, 1);
          expect(vocab.readings[0].reading, 'ティーシャツ');
          expect(vocab.readings[0].readingSearchForm, 'てぃいしゃつ');
          expect(vocab.readings[0].readingRomaji, 'teiishatsu');
          expect(vocab.readings[0].readingRomajiSimplified, 'teishatsu');
          expect(vocab.readings[0].associatedWritings, null);
          expect(vocab.readings[0].info, null);
          expect(vocab.readings[0].pitchAccents, null);
        });

        test('Definitions', () {
          expect(vocab.definitions.length, 1);
          expect(vocab.definitions[0].definition, 'T-shirt; tee shirt');
          expect(vocab.definitions[0].pos, null);
        });
      });

      test('Common from the priority of a reading', () async {
        // ずれ has no writings and its reading has a priority
        final vocab = await database.vocabsDao.get(1006450);
        expect(vocab.common, true);
      });

      group('References', () {
        test('Antonym', () async {
          final vocab = await database.vocabsDao.get(1310840);
          expect(vocab.definitions[0].crossReferences, null);
          expect(vocab.definitions[0].antonyms!.length, 1);
          expect(vocab.definitions[0].antonyms![0].ids, null);
          expect(vocab.definitions[0].antonyms![0].text, '活語');
        });

        test('Skips vocab where it only matches a search-only form', () async {
          final vocab = await database.vocabsDao.get(2039580);
          expect(vocab.definitions[0].crossReferences!.length, 1);
          expect(vocab.definitions[0].crossReferences![0].ids, [2078440]);
          expect(vocab.definitions[0].crossReferences![0].text, 'メー');
        });

        test('Uses search-only forms when only they match', () async {
          final vocab = await database.vocabsDao.get(1015970);
          expect(vocab.definitions[0].crossReferences!.length, 1);
          expect(vocab.definitions[0].crossReferences![0].ids, [1015950]);
          expect(vocab.definitions[0].crossReferences![0].text, 'アステリスク');
        });

        test(
            'Sense number excludes vocab without that many senses even if the target is search-only',
            () async {
          final vocab = await database.vocabsDao.get(2868815);
          expect(vocab.definitions[0].crossReferences!.length, 2);
          expect(vocab.definitions[0].crossReferences![1].ids, [1383800]);
          expect(vocab.definitions[0].crossReferences![1].text, 'キリ');
        });

        test('Prefers exact matches over matches through the search form',
            () async {
          // ダブル and ダブる both become だぶる
          final vocab = await database.vocabsDao.get(1077100);
          expect(vocab.definitions[0].crossReferences!.length, 1);
          expect(vocab.definitions[0].crossReferences![0].ids, [1077110]);
          expect(vocab.definitions[0].crossReferences![0].text, 'ダブル');
        });
      });

      group('Iteration marks', () {
        test('Reading with an iteration mark', () async {
          final vocab = await database.vocabsDao.get(5000899);
          expect(vocab.readings[0].reading, 'いすゞ');
          expect(vocab.readings[0].readingSearchForm, 'いすず');
          expect(vocab.readings[0].readingRomaji, 'isuzu');
          expect(vocab.readings[0].readingRomajiSimplified, null);
        });

        test('Entry of an iteration mark itself', () async {
          // There is no kana for the mark to repeat
          final vocab = await database.vocabsDao.get(1000020);
          expect(vocab.readings[0].reading, 'ゝ');
          expect(vocab.readings[0].readingSearchForm, null);
          expect(vocab.readings[0].readingRomaji, 'ゝ');
          expect(vocab.readings[0].readingRomajiSimplified, null);
        });

        test('Iteration mark in a writing', () async {
          final vocab = await database.vocabsDao.get(5000900);
          expect(vocab.writings![0].writing, 'いすゞ自動車');
          expect(vocab.writings![0].writingSearchForm, 'いすず自動車');
          expect(vocab.readings[0].reading, 'いすずじどうしゃ');
          expect(vocab.readings[0].readingSearchForm, null);
        });

        test('Iteration mark repeating a kana that is simplified in romaji',
            () async {
          final vocab = await database.vocabsDao.get(5000901);
          expect(vocab.readings[0].reading, 'ゆうゝつ');
          expect(vocab.readings[0].readingSearchForm, 'ゆううつ');
          expect(vocab.readings[0].readingRomaji, 'yuuutsu');
          expect(vocab.readings[0].readingRomajiSimplified, 'yutsu');
        });
      });

      group('Frequency', () {
        // The score is the max rank in shortFrequencyListData minus the best rank of the vocab
        const maxRank = 415325;

        Future<int> score(int id) async =>
            (await database.vocabsDao.get(id)).frequencyScore;

        test(
            'Kanji spelling item goes to the vocab with the writing and reading',
            () async {
          expect(await score(1502560), maxRank - 7310);
          // 味/あじ goes to 1526960 but not to 2258680, which has 味 with the reading み
          expect(await score(1526960), maxRank - 986);
          expect(await score(2258680), maxRank - 15417);
        });

        test(
            'Kanji spelling item skips a vocab where it is a search-only writing',
            () async {
          // 味/み goes to 2258680 but not 2258670, which has 味 as a search-only writing
          // 2258670 only gets the plain み item, which skips vocab matched by a spelling
          final vocab = await database.vocabsDao.get(2258670);
          expect(vocab.writings![0].info, [WritingInfo.searchOnlyForm]);
          expect(await score(2258680), maxRank - 15417);
          expect(vocab.frequencyScore, maxRank - 7106);
        });

        test(
            'Kanji spelling item goes to a search-only writing if nothing else has it',
            () async {
          final vocab = await database.vocabsDao.get(1631370);
          expect(vocab.writings![0].info, [WritingInfo.searchOnlyForm]);
          expect(vocab.frequencyScore, maxRank - 1136);
        });

        test('Kana rank item goes to the kanji vocab written in kana',
            () async {
          // 鯵 is better ranked written as アジ than as 鯵
          expect(await score(1586400), maxRank - 45238);
          expect(await score(1310500), maxRank - 1351);
        });

        test('Plain kana item with a kana rank item does not go to other vocab',
            () async {
          // アジ is the kana usage of 鯵 so 1015830 (アジ, agitation) gets nothing
          expect(await score(1015830), 0);
        });

        test('Plain kana item goes to the vocab where it is a regular reading',
            () async {
          expect(await score(1099230), maxRank - 7524);
          expect(await score(2067590), maxRank - 47308);
        });

        test(
            'Plain kana item skips the vocab where it is a search-only reading',
            () async {
          final vocab = await database.vocabsDao.get(2478630);
          expect(vocab.readings[1].reading, 'バット');
          expect(vocab.readings[1].info, [ReadingInfo.searchOnlyForm]);
          expect(vocab.frequencyScore, 0);
        });

        test(
            'Plain kana item goes to a vocab whose writings are all search-only',
            () async {
          final vocab = await database.vocabsDao.get(1006980);
          expect(vocab.writings![0].info, [WritingInfo.searchOnlyForm]);
          expect(vocab.frequencyScore, maxRank - 2612);
        });

        test('Plain kana item skips vocab matched by a kanji spelling item',
            () async {
          // The plain あじ item is a better rank and 鯵 is usually written in kana, but 鯵/アジ
          // shows that 1586400 is a different entry
          expect(await score(1586400), maxRank - 45238);
        });

        test('Plain kana item goes to every kana-only vocab with it', () async {
          expect(await score(1001090), maxRank - 90);
          expect(await score(2759530), maxRank - 90);
        });

        test('Best rank wins', () async {
          // 行く is better ranked written as ゆく than as 行く
          expect(await score(1578850), maxRank - 2124);
          // 明白 is better ranked as 明白 than written as めいはく
          expect(await score(1000220), maxRank - 6381);
        });

        test('Max rank items give no score', () async {
          // モノ質/ものしち and ものしち only have the max rank, which is the bucket for forms with a score of zero
          expect(await score(2865888), 0);
        });
      });

      group('Primary pair', () {
        test('Search-only writing is never in the primary pair', () async {
          // So a vocab whose writings are all search-only has no primary writing
          final vocab = await database.vocabsDao.get(1006980);
          expect(vocab.writings!.every((e) => !e.primaryPair), true);
          expect(vocab.readings[0].primaryPair, true);
        });

        test('Uses the first reading associated with the primary writing',
            () async {
          final vocab = await database.vocabsDao.get(2059770);
          expect(vocab.writings![0].writing, '羆');
          expect(vocab.writings![0].primaryPair, true);
          expect(vocab.readings[0].reading, 'ヒグマ');
          expect(vocab.readings[0].associatedWritings, isEmpty);
          expect(vocab.readings[0].primaryPair, false);
          expect(vocab.readings[1].reading, 'ひぐま');
          expect(vocab.readings[1].associatedWritings, null);
          expect(vocab.readings[1].primaryPair, true);
        });
      });

      group('Pitch accents', () {
        test(
            'Given for the primary reading is shared with the first reading in the other script',
            () async {
          // ヒグマ is the first reading and ひぐま the primary reading
          final vocab = await database.vocabsDao.get(2059770);
          expect(vocab.readings[0].pitchAccents, [0, 1]);
          expect(vocab.readings[1].pitchAccents, [0, 1]);
        });

        test(
            'Given for the first reading is shared with the primary reading in the other script',
            () async {
          final vocab = await database.vocabsDao.get(2509520);
          expect(vocab.readings[0].reading, 'ビラ');
          expect(vocab.readings[0].primaryPair, false);
          expect(vocab.readings[0].pitchAccents, [1]);
          expect(vocab.readings[1].reading, 'びら');
          expect(vocab.readings[1].primaryPair, true);
          expect(vocab.readings[1].pitchAccents, [1]);
        });

        test('Each reading keeps its own when both are given', () async {
          final vocab = await database.vocabsDao.get(1171450);
          expect(vocab.readings[0].reading, 'カラス');
          expect(vocab.readings[0].pitchAccents, [0]);
          expect(vocab.readings[1].reading, 'からす');
          expect(vocab.readings[1].pitchAccents, [1]);
        });

        test('Not shared when the first reading is different kana', () async {
          final vocab = await database.vocabsDao.get(1662980);
          expect(vocab.readings[0].reading, 'なきっつら');
          expect(vocab.readings[0].primaryPair, false);
          expect(vocab.readings[0].pitchAccents, null);
          expect(vocab.readings[1].reading, 'なきつら');
          expect(vocab.readings[1].primaryPair, true);
          expect(vocab.readings[1].pitchAccents, [0]);
        });

        test('Kana only goes to a vocab whose writings are all search-only',
            () async {
          final vocab = await database.vocabsDao.get(1077100);
          expect(vocab.writings![0].info, [WritingInfo.searchOnlyForm]);
          expect(vocab.readings[0].reading, 'ダブる');
          expect(vocab.readings[0].pitchAccents, [2]);
        });
      });
    });

    group('Radicals', () {
      test('Radical with an importance and strokes', () async {
        final radical = await database.radicalsDao.get('一');
        expect(radical.radical, '一');
        expect(radical.kangxiId, 1);
        expect(radical.strokeCount, 1);
        expect(radical.meaning, 'one');
        expect(radical.reading, 'イチ');
        expect(radical.position, null);
        expect(radical.importance, RadicalImportance.top75);
        expect(radical.strokes!.length, 1);
        expect(radical.variants, null);
        expect(radical.variantOf, null);
      });

      test('Radical with a variant', () async {
        final radical = await database.radicalsDao.get('乙');
        expect(radical.radical, '乙');
        expect(radical.strokeCount, 1);
        expect(radical.meaning, 'second');
        expect(radical.kangxiId, 5);
        expect(radical.reading, 'オツ, おつにょう, つりばり');
        expect(radical.position, null);
        expect(radical.importance, null);
        expect(radical.variants, ['乚']);
        expect(radical.variantOf, null);
      });

      test('Variant of a radical', () async {
        final radical = await database.radicalsDao.get('乚');
        expect(radical.radical, '乚');
        expect(radical.kangxiId, null);
        expect(radical.strokeCount, 1);
        expect(radical.meaning, 'second');
        expect(radical.reading, 'オツ, おつにょう, つりばり');
        expect(radical.position, null);
        expect(radical.importance, null);
        expect(radical.variants, null);
        expect(radical.variantOf, '乙');
      });
    });

    group('Kanji', () {
      group('亜', () {
        late Kanji kanji;

        setUpAll(() async {
          kanji = (await database.kanjisDao.getKanji('亜'))!;
        });

        test('Properties', () {
          expect(kanji.kanji, '亜');
          expect(kanji.meaning, 'Asia; rank next; come after; -ous');
          expect(kanji.radical, '二');
          expect(kanji.components!.length, 2);
          expect(kanji.components![0], '一');
          expect(kanji.components![1], '口');
          expect(kanji.grade, KanjiGrade.middleSchool);
          expect(kanji.strokeCount, 7);
          expect(kanji.frequency, 1509);
          expect(kanji.jlpt, JlptLevel.n1);
          expect(kanji.strokes!.length, 7);
        });

        test('On readings', () {
          expect(kanji.onReadings!.length, 1);
          expect(kanji.onReadings![0].reading, 'ア');
          expect(kanji.onReadings![0].readingSearchForm, 'あ');
          expect(kanji.onReadings![0].readingRomaji, 'a');
          expect(kanji.onReadings![0].readingRomajiSimplified, null);
        });

        test('Kun readings', () {
          expect(kanji.kunReadings!.length, 1);
          expect(kanji.kunReadings![0].reading, 'つ.ぐ');
          expect(kanji.kunReadings![0].readingSearchForm, 'つぐ');
          expect(kanji.kunReadings![0].readingRomaji, 'tsugu');
          expect(kanji.kunReadings![0].readingRomajiSimplified, null);
        });

        test('Nanori', () {
          expect(kanji.nanori!.length, 3);
          expect(kanji.nanori![0].reading, 'や');
          expect(kanji.nanori![0].readingSearchForm, null);
          expect(kanji.nanori![0].readingRomaji, 'ya');
          expect(kanji.nanori![0].readingRomajiSimplified, null);
          expect(kanji.nanori![1].reading, 'つぎ');
          expect(kanji.nanori![1].readingSearchForm, null);
          expect(kanji.nanori![1].readingRomaji, 'tsugi');
          expect(kanji.nanori![1].readingRomajiSimplified, null);
          expect(kanji.nanori![2].reading, 'つぐ');
          expect(kanji.nanori![2].readingSearchForm, null);
          expect(kanji.nanori![2].readingRomaji, 'tsugu');
          expect(kanji.nanori![2].readingRomajiSimplified, null);
        });
      });

      group('悪', () {
        late Kanji kanji;

        setUpAll(() async {
          kanji = (await database.kanjisDao.getKanji('悪'))!;
        });

        test('Properties', () {
          expect(kanji.kanji, '悪');
          expect(kanji.meaning, 'bad; vice; rascal; false; evil; wrong');
          expect(kanji.radical, '心');
          expect(kanji.components!.length, 2);
          expect(kanji.components![0], '一');
          expect(kanji.components![1], '口');
          expect(kanji.grade, KanjiGrade.third);
          expect(kanji.strokeCount, 11);
          expect(kanji.frequency, 530);
          expect(kanji.jlpt, JlptLevel.n3);
          expect(kanji.strokes, null);
        });

        test('On readings', () {
          expect(kanji.onReadings!.length, 2);
          expect(kanji.onReadings![0].reading, 'アク');
          expect(kanji.onReadings![0].readingSearchForm, 'あく');
          expect(kanji.onReadings![0].readingRomaji, 'aku');
          expect(kanji.onReadings![0].readingRomajiSimplified, null);
          expect(kanji.onReadings![1].reading, 'オ');
          expect(kanji.onReadings![1].readingSearchForm, 'お');
          expect(kanji.onReadings![1].readingRomaji, 'o');
          expect(kanji.onReadings![1].readingRomajiSimplified, null);
        });

        test('Kun readings', () {
          expect(kanji.kunReadings!.length, 9);
          expect(kanji.kunReadings![0].reading, 'わる.い');
          expect(kanji.kunReadings![0].readingSearchForm, 'わるい');
          expect(kanji.kunReadings![0].readingRomaji, 'warui');
          expect(kanji.kunReadings![0].readingRomajiSimplified, null);
          expect(kanji.kunReadings![1].reading, 'わる-');
          expect(kanji.kunReadings![1].readingSearchForm, 'わる');
          expect(kanji.kunReadings![1].readingRomaji, 'waru');
          expect(kanji.kunReadings![1].readingRomajiSimplified, null);
          expect(kanji.kunReadings![2].reading, 'あ.し');
          expect(kanji.kunReadings![2].readingSearchForm, 'あし');
          expect(kanji.kunReadings![2].readingRomaji, 'ashi');
          expect(kanji.kunReadings![2].readingRomajiSimplified, null);
          expect(kanji.kunReadings![3].reading, 'にく.い');
          expect(kanji.kunReadings![3].readingSearchForm, 'にくい');
          expect(kanji.kunReadings![3].readingRomaji, 'nikui');
          expect(kanji.kunReadings![3].readingRomajiSimplified, null);
          expect(kanji.kunReadings![4].reading, '-にく.い');
          expect(kanji.kunReadings![4].readingSearchForm, 'にくい');
          expect(kanji.kunReadings![4].readingRomaji, 'nikui');
          expect(kanji.kunReadings![4].readingRomajiSimplified, null);
          expect(kanji.kunReadings![5].reading, 'ああ');
          expect(kanji.kunReadings![5].readingSearchForm, null);
          expect(kanji.kunReadings![5].readingRomaji, 'aa');
          expect(kanji.kunReadings![5].readingRomajiSimplified, null);
          expect(kanji.kunReadings![6].reading, 'いずくに');
          expect(kanji.kunReadings![6].readingSearchForm, null);
          expect(kanji.kunReadings![6].readingRomaji, 'izukuni');
          expect(kanji.kunReadings![6].readingRomajiSimplified, null);
          expect(kanji.kunReadings![7].reading, 'いずくんぞ');
          expect(kanji.kunReadings![7].readingSearchForm, null);
          expect(kanji.kunReadings![7].readingRomaji, 'izukunzo');
          expect(kanji.kunReadings![7].readingRomajiSimplified, null);
          expect(kanji.kunReadings![8].reading, 'にく.む');
          expect(kanji.kunReadings![8].readingSearchForm, 'にくむ');
          expect(kanji.kunReadings![8].readingRomaji, 'nikumu');
          expect(kanji.kunReadings![8].readingRomajiSimplified, null);
        });

        test('Nanori', () {
          expect(kanji.nanori, null);
        });
      });

      group('亞', () {
        late Kanji kanji;

        setUpAll(() async {
          kanji = (await database.kanjisDao.getKanji('亞'))!;
        });

        test('Properties', () {
          expect(kanji.kanji, '亞');
          expect(kanji.meaning, 'rank; follow');
          expect(kanji.radical, '二');
          expect(kanji.components!.length, 1);
          expect(kanji.components![0], '一');
          expect(kanji.grade, KanjiGrade.jinmeiyou);
          expect(kanji.strokeCount, 8);
          expect(kanji.frequency, null);
          expect(kanji.jlpt, null);
          expect(kanji.strokes, null);
        });

        test('On readings', () {
          expect(kanji.onReadings!.length, 1);
          expect(kanji.onReadings![0].reading, 'ア');
          expect(kanji.onReadings![0].readingSearchForm, 'あ');
          expect(kanji.onReadings![0].readingRomaji, 'a');
          expect(kanji.onReadings![0].readingRomajiSimplified, null);
        });

        test('Kun readings', () {
          expect(kanji.kunReadings!.length, 1);
          expect(kanji.kunReadings![0].reading, 'つ.ぐ');
          expect(kanji.kunReadings![0].readingSearchForm, 'つぐ');
          expect(kanji.kunReadings![0].readingRomaji, 'tsugu');
          expect(kanji.kunReadings![0].readingRomajiSimplified, null);
        });

        test('Nanori', () {
          expect(kanji.nanori, null);
        });
      });

      group('行', () {
        late Kanji kanji;

        setUpAll(() async {
          kanji = (await database.kanjisDao.getKanji('行'))!;
        });

        test('Properties', () {
          expect(kanji.kanji, '行');
          expect(
            kanji.meaning,
            'going; journey; carry out; conduct; act; line; row; bank',
          );
          expect(kanji.radical, '行');
          expect(kanji.components, null);
          expect(kanji.grade, KanjiGrade.second);
          expect(kanji.strokeCount, 6);
          expect(kanji.frequency, 20);
          expect(kanji.jlpt, JlptLevel.n5);
          expect(kanji.strokes, null);
        });

        test('On readings', () {
          expect(kanji.onReadings!.length, 3);
          expect(kanji.onReadings![0].reading, 'コウ');
          expect(kanji.onReadings![0].readingSearchForm, 'こう');
          expect(kanji.onReadings![0].readingRomaji, 'kou');
          expect(kanji.onReadings![0].readingRomajiSimplified, null);
          expect(kanji.onReadings![1].reading, 'ギョウ');
          expect(kanji.onReadings![1].readingSearchForm, 'ぎょう');
          expect(kanji.onReadings![1].readingRomaji, 'gyou');
          expect(kanji.onReadings![1].readingRomajiSimplified, null);
          expect(kanji.onReadings![2].reading, 'アン');
          expect(kanji.onReadings![2].readingSearchForm, 'あん');
          expect(kanji.onReadings![2].readingRomaji, 'an');
          expect(kanji.onReadings![2].readingRomajiSimplified, null);
        });

        test('Kun readings', () {
          expect(kanji.kunReadings!.length, 8);
          expect(kanji.kunReadings![0].reading, 'い.く');
          expect(kanji.kunReadings![0].readingSearchForm, 'いく');
          expect(kanji.kunReadings![0].readingRomaji, 'iku');
          expect(kanji.kunReadings![0].readingRomajiSimplified, null);
          expect(kanji.kunReadings![1].reading, 'ゆ.く');
          expect(kanji.kunReadings![1].readingSearchForm, 'ゆく');
          expect(kanji.kunReadings![1].readingRomaji, 'yuku');
          expect(kanji.kunReadings![1].readingRomajiSimplified, null);
          expect(kanji.kunReadings![2].reading, '-ゆ.き');
          expect(kanji.kunReadings![2].readingSearchForm, 'ゆき');
          expect(kanji.kunReadings![2].readingRomaji, 'yuki');
          expect(kanji.kunReadings![2].readingRomajiSimplified, null);
          expect(kanji.kunReadings![3].reading, '-ゆき');
          expect(kanji.kunReadings![3].readingSearchForm, 'ゆき');
          expect(kanji.kunReadings![3].readingRomaji, 'yuki');
          expect(kanji.kunReadings![3].readingRomajiSimplified, null);
          expect(kanji.kunReadings![4].reading, '-い.き');
          expect(kanji.kunReadings![4].readingSearchForm, 'いき');
          expect(kanji.kunReadings![4].readingRomaji, 'iki');
          expect(kanji.kunReadings![4].readingRomajiSimplified, null);
          expect(kanji.kunReadings![5].reading, '-いき');
          expect(kanji.kunReadings![5].readingSearchForm, 'いき');
          expect(kanji.kunReadings![5].readingRomaji, 'iki');
          expect(kanji.kunReadings![5].readingRomajiSimplified, null);
          expect(kanji.kunReadings![6].reading, 'おこな.う');
          expect(kanji.kunReadings![6].readingSearchForm, 'おこなう');
          expect(kanji.kunReadings![6].readingRomaji, 'okonau');
          expect(kanji.kunReadings![6].readingRomajiSimplified, null);
          expect(kanji.kunReadings![7].reading, 'おこ.なう');
          expect(kanji.kunReadings![7].readingSearchForm, 'おこなう');
          expect(kanji.kunReadings![7].readingRomaji, 'okonau');
          expect(kanji.kunReadings![7].readingRomajiSimplified, null);
        });

        test('Nanori', () {
          expect(kanji.nanori!.length, 6);
          expect(kanji.nanori![0].reading, 'いく');
          expect(kanji.nanori![0].readingSearchForm, null);
          expect(kanji.nanori![0].readingRomaji, 'iku');
          expect(kanji.nanori![0].readingRomajiSimplified, null);
          expect(kanji.nanori![1].reading, 'なみ');
          expect(kanji.nanori![1].readingSearchForm, null);
          expect(kanji.nanori![1].readingRomaji, 'nami');
          expect(kanji.nanori![1].readingRomajiSimplified, null);
          expect(kanji.nanori![2].reading, 'なめ');
          expect(kanji.nanori![2].readingSearchForm, null);
          expect(kanji.nanori![2].readingRomaji, 'name');
          expect(kanji.nanori![2].readingRomajiSimplified, null);
          expect(kanji.nanori![3].reading, 'みち');
          expect(kanji.nanori![3].readingSearchForm, null);
          expect(kanji.nanori![3].readingRomaji, 'michi');
          expect(kanji.nanori![3].readingRomajiSimplified, null);
          expect(kanji.nanori![4].reading, 'ゆき');
          expect(kanji.nanori![4].readingSearchForm, null);
          expect(kanji.nanori![4].readingRomaji, 'yuki');
          expect(kanji.nanori![4].readingRomajiSimplified, null);
          expect(kanji.nanori![5].reading, 'ゆく');
          expect(kanji.nanori![5].readingSearchForm, null);
          expect(kanji.nanori![5].readingRomaji, 'yuku');
          expect(kanji.nanori![5].readingRomajiSimplified, null);
        });
      });
    });

    group('Kanji component connections', () {
      test('Component in several kanji', () async {
        // 口 appears in both 亜 and 悪
        final results = await database.kanjisDao.getAllWithComponents(['口']);
        expect(results.kanji, containsAll(['亜', '悪']));
        expect(results.kanji.length, 2);
      });

      test('Component in one kanji', () async {
        // 心 appears only in 悪
        final results = await database.kanjisDao.getAllWithComponents(['心']);
        expect(results.kanji, ['悪']);
      });

      test('Several components', () async {
        // Requiring both 口 and 心 returns only 悪
        final results =
            await database.kanjisDao.getAllWithComponents(['口', '心']);
        expect(results.kanji, ['悪']);
      });

      test('Kanji are ordered by stroke count', () async {
        // ｜ appears in 亜, 悪, and 行
        final results = await database.kanjisDao.getAllWithComponents(['｜']);
        expect(results.kanji, ['行', '亜', '悪']);
      });
    });

    group('Predefined dictionary lists', () {
      test('JLPT N5 vocab', () async {
        final list = await database.predefinedDictionaryListsDao
            .get(SagaseDictionaryConstants.dictionaryListIdJlptVocabN5);
        expect(list.vocab.length, 1);
        expect(list.vocab[0], 1578850);
      });

      test('Jouyou kanji', () async {
        final list = await database.predefinedDictionaryListsDao
            .get(SagaseDictionaryConstants.dictionaryListIdJouyou);
        expect(list.kanji.length, 1);
        expect(list.kanji[0], '亜'.kanjiCodePoint());
      });

      test('JLPT N5 grammar', () async {
        final list = await database.predefinedDictionaryListsDao
            .get(SagaseDictionaryConstants.dictionaryListIdJlptGrammarN5);
        expect(list.grammar.length, 2);
        expect(list.grammar[0], 1);
        expect(list.grammar[1], 2);
      });
    });

    group('Proper nouns', () {
      late List<ProperNoun> properNouns;

      setUpAll(() async {
        properNouns = await database.select(database.properNouns).get();
      });

      Future<List<String>> romajiWords(ProperNoun properNoun) async {
        final words = await (database.select(database.properNounRomajiWords)
              ..where((word) => word.properNounId.equals(properNoun.id)))
            .get();
        return words.map((word) => word.word).toList();
      }

      test('Kana only with a single word romaji', () async {
        expect(properNouns[0].writing, null);
        expect(properNouns[0].writingSearchForm, null);
        expect(properNouns[0].reading, 'さくら');
        expect(properNouns[0].readingSearchForm, null);
        expect(properNouns[0].readingRomaji, 'sakura');
        expect(properNouns[0].readingRomajiSimplified, null);
        expect(properNouns[0].romaji, 'Sakura');
        expect(properNouns[0].types, [ProperNounType.femaleName]);
        expect(await romajiWords(properNouns[0]), isEmpty);
      });

      test('Kana only with a multiple word romaji', () async {
        expect(properNouns[1].writing, null);
        expect(properNouns[1].writingSearchForm, null);
        expect(properNouns[1].reading, 'たなかさくら');
        expect(properNouns[1].readingSearchForm, null);
        expect(properNouns[1].readingRomaji, 'tanakasakura');
        expect(properNouns[1].readingRomajiSimplified, null);
        expect(properNouns[1].romaji, 'Tanaka Sakura');
        expect(properNouns[1].types, [ProperNounType.fullName]);
        expect(
          await romajiWords(properNouns[1]),
          unorderedEquals(['tanaka', 'sakura']),
        );
      });

      test('Writing with multiple types', () async {
        expect(properNouns[2].writing, '東京');
        expect(properNouns[2].writingSearchForm, null);
        expect(properNouns[2].reading, 'とうきょう');
        expect(properNouns[2].readingSearchForm, null);
        expect(properNouns[2].readingRomaji, 'toukyou');
        expect(properNouns[2].readingRomajiSimplified, 'tokyo');
        expect(properNouns[2].romaji, 'Tokyo');
        expect(properNouns[2].types, [
          ProperNounType.placeName,
          ProperNounType.surname,
        ]);
        expect(await romajiWords(properNouns[2]), ['tokyo']);
      });

      test('Katakana reading', () async {
        expect(properNouns[3].writing, null);
        expect(properNouns[3].writingSearchForm, null);
        expect(properNouns[3].reading, 'ヴィナス');
        expect(properNouns[3].readingSearchForm, 'ゔぃなす');
        expect(properNouns[3].readingRomaji, 'vinasu');
        expect(properNouns[3].readingRomajiSimplified, null);
        expect(properNouns[3].romaji, 'Venus');
        expect(properNouns[3].types, [ProperNounType.personName]);
        expect(await romajiWords(properNouns[3]), ['venus']);
      });

      test('Romaji with parentheses', () async {
        expect(properNouns[4].writing, '宇宙機構');
        expect(properNouns[4].writingSearchForm, null);
        expect(properNouns[4].reading, 'うちゅうきかん');
        expect(properNouns[4].readingSearchForm, null);
        expect(properNouns[4].readingRomaji, 'uchuukikan');
        expect(properNouns[4].readingRomajiSimplified, 'uchukikan');
        expect(
          properNouns[4].romaji,
          'Japanese Aerospace Exploration Agency (JAXA) (formerly NASDA)',
        );
        expect(properNouns[4].types, [ProperNounType.organization]);
        expect(
          await romajiWords(properNouns[4]),
          unorderedEquals([
            'japanese',
            'aerospace',
            'exploration',
            'agency',
            'jaxa',
            'formerly',
            'nasda',
          ]),
        );
      });

      test('Romaji with a macron, dates and punctuation', () async {
        expect(properNouns[5].writing, '安倍晋三');
        expect(properNouns[5].writingSearchForm, null);
        expect(properNouns[5].reading, 'あべしんぞう');
        expect(properNouns[5].readingSearchForm, null);
        expect(properNouns[5].readingRomaji, 'abeshinzou');
        expect(properNouns[5].readingRomajiSimplified, 'abeshinzo');
        expect(
          properNouns[5].romaji,
          'Shinzō Abe (1954.9.21-2022.7.8; Prime Minister of Japan 2006-2007 and 2012-2020)',
        );
        expect(properNouns[5].types, [ProperNounType.fullName]);
        expect(
          await romajiWords(properNouns[5]),
          unorderedEquals([
            'shinzo',
            'abe',
            '1954.9.21-2022.7.8',
            'prime',
            'minister',
            'of',
            'japan',
            '2006-2007',
            'and',
            '2012-2020',
          ]),
        );
      });

      test('Entry without a type', () async {
        expect(properNouns[6].writing, null);
        expect(properNouns[6].writingSearchForm, null);
        expect(properNouns[6].reading, 'イントラスタット');
        expect(properNouns[6].readingSearchForm, 'いんとらすたっと');
        expect(properNouns[6].readingRomaji, 'intorasutatto');
        expect(properNouns[6].readingRomajiSimplified, 'intorasutato');
        expect(
          properNouns[6].romaji,
          'Intrastat (EU system for trade statistics)',
        );
        expect(properNouns[6].types, []);
        expect(
          await romajiWords(properNouns[6]),
          unorderedEquals([
            'intrastat',
            'eu',
            'system',
            'for',
            'trade',
            'statistics',
          ]),
        );
      });

      test('Entry with multiple senses and types where a sense is repeated',
          () async {
        expect(properNouns[7].writing, 'ＡＢＣ');
        expect(properNouns[7].writingSearchForm, 'abc');
        expect(properNouns[7].reading, 'エービーシー');
        expect(properNouns[7].readingSearchForm, 'ええびいしい');
        expect(properNouns[7].readingRomaji, 'eebiishii');
        expect(properNouns[7].readingRomajiSimplified, 'ebishi');
        expect(
          properNouns[7].romaji,
          'American Broadcasting Company; ABC; Audit Bureau of Circulations; ABC World Airways Guide',
        );
        expect(properNouns[7].types, [
          ProperNounType.company,
          ProperNounType.organization,
          ProperNounType.product,
        ]);
        expect(
          await romajiWords(properNouns[7]),
          unorderedEquals([
            'american',
            'broadcasting',
            'company',
            'abc',
            'audit',
            'bureau',
            'of',
            'circulations',
            'world',
            'airways',
            'guide',
          ]),
        );
      });

      test('Entry with multiple senses and one type', () async {
        expect(properNouns[8].writing, '＠ニフティ');
        expect(properNouns[8].writingSearchForm, '@にふてぃ');
        expect(properNouns[8].reading, 'アットニフティ');
        expect(properNouns[8].readingSearchForm, 'あっとにふてぃ');
        expect(properNouns[8].readingRomaji, 'attonifutei');
        expect(properNouns[8].readingRomajiSimplified, 'atonifutei');
        expect(properNouns[8].romaji, '@nifty; at nifty');
        expect(properNouns[8].types, [ProperNounType.product]);
        expect(
          await romajiWords(properNouns[8]),
          unorderedEquals(['nifty', '@nifty;', 'at']),
        );
      });

      test('Entry with a leading parenthesis in the sense', () async {
        expect(properNouns[9].writing, '日本英語検定協会');
        expect(properNouns[9].writingSearchForm, null);
        expect(properNouns[9].reading, 'にほんえいごけんていきょうかい');
        expect(properNouns[9].readingSearchForm, null);
        expect(properNouns[9].readingRomaji, 'nihoneigokenteikyoukai');
        expect(properNouns[9].readingRomajiSimplified, 'nihoneigokenteikyokai');
        expect(properNouns[9].romaji,
            'Eiken Foundation of Japan; (formerly) Society for Testing English Proficiency (STEP)');
        expect(properNouns[9].types, [ProperNounType.organization]);
        expect(
          await romajiWords(properNouns[9]),
          unorderedEquals([
            'eiken',
            'foundation',
            'of',
            'japan',
            'formerly',
            'society',
            'for',
            'testing',
            'english',
            'proficiency',
            'step',
          ]),
        );
      });

      test('Entry with ・ in the reading', () async {
        // Kana kit turns ・ into a slash
        expect(properNouns[10].writing, 'ＡＣＭ');
        expect(properNouns[10].writingSearchForm, 'acm');
        expect(properNouns[10].reading, 'エー・シー・エム');
        expect(properNouns[10].readingSearchForm, 'ええ・しい・えむ');
        expect(properNouns[10].readingRomaji, 'ee/shii/emu');
        expect(properNouns[10].readingRomajiSimplified, 'eshiemu');
        expect(
          properNouns[10].romaji,
          'Association for Computing Machinery; ACM',
        );
        expect(properNouns[10].types, [ProperNounType.organization]);
        expect(
          await romajiWords(properNouns[10]),
          unorderedEquals([
            'association',
            'for',
            'computing',
            'machinery',
            'acm',
          ]),
        );
      });

      group('Iteration marks', () {
        test('Voiced mark in a hiragana reading is expanded', () {
          expect(properNouns[11].reading, 'いすゞ');
          expect(properNouns[11].readingSearchForm, 'いすず');
          expect(properNouns[11].readingRomaji, 'isuzu');
          expect(properNouns[11].readingRomajiSimplified, null);
          expect(properNouns[11].types, [ProperNounType.company]);
        });

        test('Same name written without the mark', () {
          expect(properNouns[12].reading, 'いすず');
          expect(properNouns[12].readingSearchForm, null);
          expect(properNouns[12].readingRomaji, 'isuzu');
        });

        test('Unvoiced mark is expanded', () {
          expect(properNouns[13].reading, 'こゝろ');
          expect(properNouns[13].readingSearchForm, 'こころ');
          expect(properNouns[13].readingRomaji, 'kokoro');
        });

        test('Voiced mark in a katakana reading is expanded', () {
          expect(properNouns[14].reading, 'スヾキ');
          expect(properNouns[14].readingSearchForm, 'すずき');
          expect(properNouns[14].readingRomaji, 'suzuki');
        });

        test('Mark after a kanji is left as is', () {
          expect(properNouns[15].writing, '寿ゞ');
          expect(properNouns[15].writingSearchForm, null);
          expect(properNouns[15].reading, 'すず');
          expect(properNouns[15].readingSearchForm, null);
        });

        test('Mark at the start is left as is', () {
          expect(properNouns[16].writing, 'ゝ泉');
          expect(properNouns[16].writingSearchForm, null);
          expect(properNouns[16].reading, 'ちゅせん');
          expect(properNouns[16].readingSearchForm, null);
        });
      });

      test('Long vowel mark in hiragana and katakana', () async {
        expect(properNouns[19].reading, 'あやしいわーるど');
        expect(properNouns[19].readingRomaji, 'ayashiiwaarudo');
        expect(properNouns[19].readingRomajiSimplified, 'ayashiiwarudo');
        expect(properNouns[20].reading, 'にほんコカコーラ');
        expect(properNouns[20].readingRomaji, 'nihonkokakoora');
        expect(properNouns[20].readingRomajiSimplified, 'nihonkokakora');
        // Hyphens in English are kept
        expect(
          await romajiWords(properNouns[20]),
          unorderedEquals(['coca-cola', 'japan']),
        );
      });
    });

    group('Grammar', () {
      late List<Grammar> grammarList;

      setUpAll(() async {
        grammarList = await database.select(database.grammars).get();
      });

      test('です', () {
        expect(grammarList[0].id, 1);
        expect(grammarList[0].form, 'です');
        expect(grammarList[0].meaning, 'to be');
        expect(grammarList[0].jlptLevel, 5);
      });

      test('ほうがいい', () {
        expect(grammarList[1].id, 2);
        expect(grammarList[1].form, 'ほうがいい');
        expect(grammarList[1].meaning, 'It would be better to...');
        expect(grammarList[1].jlptLevel, 5);
      });
    });
  });

  group('DictionaryBuilderFrequencyTest', () {
    group('Plain kana item candidates', () {
      late Map<int, int> scores;

      setUpAll(() async {
        scores = await _buildFrequencyScores('''[
["あじ","freq",{"value":10,"displayValue":"10㋕"}],
["み","freq",{"value":20,"displayValue":"20㋕"}],
["めいはく","freq",{"value":30,"displayValue":"30㋕"}],
["ティーシャツ","freq",{"value":40,"displayValue":"40㋕"}],
["ものしち","freq",{"value":100,"displayValue":"100㋕"}]
]''');
      });

      test('Prefers usually kana vocab', () {
        // Scores use the max rank of this list
        expect(scores[1586400], 90);
        expect(scores[1526960], 0);
      });

      test('Prefers vocab without a regular writing', () {
        expect(scores[2258670], 80);
        expect(scores[2258680], 0);
      });

      test('Skips vocab with kanji in a regular writing', () {
        // 明白 is not usually written in kana, so めいはく belongs to a word missing from the dictionary
        expect(scores[1000220], 0);
      });

      test('Goes to vocab whose regular writings have no kanji', () {
        expect(scores[1000160], 60);
      });
    });

    test('Plain kana item prefers kana-only vocab to vocab without kanji',
        () async {
      final scores = await _buildFrequencyScores(
        '''[
["キー","freq",{"value":10,"displayValue":"10㋕"}],
["カイ","freq",{"value":20,"displayValue":"20㋕"}],
["ものしち","freq",{"value":100,"displayValue":"100㋕"}]
]''',
        jmdict: _jmdict('''
<entry>
<ent_seq>1040680</ent_seq>
<r_ele><reb>キー</reb></r_ele>
<sense><pos>&n;</pos><gloss>key</gloss></sense>
</entry>
<entry>
<ent_seq>2173830</ent_seq>
<k_ele><keb>Χ</keb></k_ele>
<k_ele><keb>χ</keb></k_ele>
<r_ele><reb>カイ</reb></r_ele>
<r_ele><reb>キー</reb></r_ele>
<sense><pos>&n;</pos><gloss>chi</gloss></sense>
</entry>
'''),
      );
      // キー goes to the kana-only vocab, カイ to the Greek letter as nothing else has it
      expect(scores[1040680], 90);
      expect(scores[2173830], 80);
    });

    group('Plain kana item that is the first reading of another vocab', () {
      Future<Map<int, int>> buildScores(
        String frequencyList, {
        required bool isOtherCommon,
      }) {
        return _buildFrequencyScores(
          frequencyList,
          jmdict: _jmdict('''
<entry>
<ent_seq>2028920</ent_seq>
<r_ele><reb>は</reb>${isOtherCommon ? '<re_pri>spec1</re_pri>' : ''}</r_ele>
<sense><pos>&prt;</pos><gloss>indicates sentence topic</gloss></sense>
</entry>
<entry>
<ent_seq>2069620</ent_seq>
<r_ele><reb>はあ</reb></r_ele>
<r_ele><reb>は</reb></r_ele>
<sense><pos>&int;</pos><gloss>yes</gloss></sense>
</entry>
'''),
        );
      }

      const frequencyList = '''[
["は","freq",{"value":10,"displayValue":"10㋕"}],
["はあ","freq",{"value":60,"displayValue":"60㋕"}],
["ものしち","freq",{"value":100,"displayValue":"100㋕"}]
]''';

      test('Uses the rank of the first reading', () async {
        final scores = await buildScores(frequencyList, isOtherCommon: true);
        expect(scores[2028920], 90);
        expect(scores[2069620], 40);
      });

      test('Does not depend on the order of the list', () async {
        final scores = await buildScores(
          '''[
["はあ","freq",{"value":60,"displayValue":"60㋕"}],
["は","freq",{"value":10,"displayValue":"10㋕"}],
["ものしち","freq",{"value":100,"displayValue":"100㋕"}]
]''',
          isOtherCommon: true,
        );
        expect(scores[2028920], 90);
        expect(scores[2069620], 40);
      });

      test('Is shared if the other vocab is not common', () async {
        final scores = await buildScores(frequencyList, isOtherCommon: false);
        expect(scores[2028920], 90);
        expect(scores[2069620], 90);
      });

      test('Is shared if the first reading has no rank', () async {
        final scores = await buildScores(
          '''[
["は","freq",{"value":10,"displayValue":"10㋕"}],
["はあ","freq",{"value":100,"displayValue":"100㋕"}],
["ものしち","freq",{"value":100,"displayValue":"100㋕"}]
]''',
          isOtherCommon: true,
        );
        expect(scores[2069620], 90);
      });
    });

    test('Kanji spelling item skips a vocab where it is a search-only reading',
        () async {
      final scores = await _buildFrequencyScores(
        '''[
["読手","freq",{"reading":"よみて","frequency":{"value":10,"displayValue":"10"}}],
["読手","freq",{"reading":"どくしゅ","frequency":{"value":30,"displayValue":"30"}}],
["ものしち","freq",{"value":100,"displayValue":"100㋕"}]
]''',
        jmdict: _jmdict('''
<entry>
<ent_seq>1456220</ent_seq>
<k_ele><keb>読み手</keb></k_ele>
<k_ele><keb>読手</keb></k_ele>
<r_ele><reb>よみて</reb></r_ele>
<sense><pos>&n;</pos><gloss>reader (person)</gloss></sense>
</entry>
<entry>
<ent_seq>2866360</ent_seq>
<k_ele><keb>読手</keb></k_ele>
<r_ele><reb>どくしゅ</reb></r_ele>
<r_ele><reb>よみて</reb><re_inf>&sk;</re_inf></r_ele>
<sense><pos>&n;</pos><gloss>reader (in competitive karuta)</gloss></sense>
</entry>
'''),
      );
      // 読手/よみて goes to 1456220 only, as よみて is a search-only reading of 2866360
      expect(scores[1456220], 90);
      expect(scores[2866360], 70);
    });

    test('Empty list', () async {
      final scores = await _buildFrequencyScores('[]');
      expect(scores.values.every((score) => score == 0), true);
    });

    for (final (description, frequencyList) in [
      ('Not JSON', 'めいはく\t1'),
      ('Not an array', '{}'),
      ('Item not an array', '[{"value":1}]'),
      ('Item with two elements', '[["めいはく","freq"]]'),
      ('Item not freq', '[["めいはく","pitch",{"value":1}]]'),
      ('Term not a string', '[[1,"freq",{"value":1}]]'),
      ('Value not an integer', '[["めいはく","freq",{"value":"1"}]]'),
      ('Value below 1', '[["めいはく","freq",{"value":0}]]'),
      (
        'Reading without frequency',
        '[["明白","freq",{"reading":"めいはく","value":1}]]'
      ),
      (
        'Frequency without displayValue',
        '[["明白","freq",{"reading":"めいはく","frequency":{"value":1}}]]'
      ),
      (
        'Frequency as a number',
        '[["明白","freq",{"reading":"めいはく","frequency":1}]]'
      ),
    ]) {
      test('Invalid input throws: $description', () async {
        await expectLater(
          _buildFrequencyScores(frequencyList),
          throwsFormatException,
        );
      });
    }
  });

  group('DictionaryBuilderProperNounTypeTest', () {
    late AppDatabase database;
    late List<ProperNoun> properNouns;

    setUpAll(() async {
      database = AppDatabase();

      await DictionaryBuilder.createProperNounDictionary(
        database,
        '''テスト [てすと] /(u) Foo/(abbr) Bar/
テストに [てすとに] /(col) Baz/
テストさん [てすとさん] /(c,zzz) Qux/
''',
      );

      properNouns = await database.select(database.properNouns).get();
    });

    tearDownAll(() async {
      await database.close();
    });

    test('Parenthetical that is not a type list in a later sense', () {
      // Stays part of the romaji
      expect(properNouns[0].romaji, 'Foo; (abbr) Bar');
      expect(properNouns[0].types, [ProperNounType.personName]);
    });

    test('Parenthetical that is not a type list in the first sense', () {
      expect(properNouns[1].romaji, '(col) Baz');
      expect(properNouns[1].types, []);
    });

    test('Type list containing an unknown code', () {
      // A list containing a known code is still used as a type
      expect(properNouns[2].romaji, 'Qux');
      expect(properNouns[2].types, [ProperNounType.company]);
    });
  });
}

Future<Map<int, int>> _buildFrequencyScores(
  String frequencyList, {
  String jmdict = shortJMdict,
}) async {
  final database = AppDatabase();
  try {
    await DictionaryBuilder.createVocabDictionary(
      database,
      jmdict,
      shortPitchAccentData,
      frequencyList,
    );
    return {
      for (final vocab in await database.select(database.vocabs).get())
        vocab.id: vocab.frequencyScore,
    };
  } finally {
    await database.close();
  }
}

String _jmdict(String entries) => '''
<?xml version="1.0" encoding="UTF-8"?>
<JMdict>
$entries</JMdict>
''';
