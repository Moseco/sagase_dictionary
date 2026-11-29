import 'package:sagase_dictionary/src/database.dart';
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

    test('Vocab', () async {
      // Dictionary info
      final dictionaryInfo = await database.dictionaryInfosDao.get();
      expect(dictionaryInfo!.id, 0);
      expect(
        dictionaryInfo.version,
        SagaseDictionaryConstants.dictionaryVersion,
      );

      // Vocab
      final vocab0 = await database.vocabsDao.get(1000220);
      expect(vocab0.pos, [PartOfSpeech.adjectiveNa]);
      expect(vocab0.common, true);
      expect(vocab0.frequencyScore, 15145);
      // Writings
      expect(vocab0.writings!.length, 1);
      expect(vocab0.writings![0].writing, '明白');
      expect(vocab0.writings![0].writingSearchForm, null);
      expect(vocab0.writings![0].info, null);
      // Readings
      expect(vocab0.readings.length, 1);
      expect(vocab0.readings[0].reading, 'めいはく');
      expect(vocab0.readings[0].readingSearchForm, null);
      expect(vocab0.readings[0].readingRomaji, 'meihaku');
      expect(vocab0.readings[0].readingRomajiSimplified, null);
      expect(vocab0.readings[0].associatedWritings, null);
      expect(vocab0.readings[0].info, null);
      expect(vocab0.readings[0].pitchAccents, [0]);
      // Definitions
      expect(vocab0.definitions.length, 1);
      expect(vocab0.definitions[0].definition,
          'obvious; clear; plain; evident; apparent; explicit; overt');
      expect(vocab0.definitions[0].additionalInfo, null);
      expect(vocab0.definitions[0].pos, null);
      expect(vocab0.definitions[0].appliesTo, null);
      expect(vocab0.definitions[0].miscInfo, null);
      expect(vocab0.definitions[0].dialects, null);
      expect(vocab0.definitions[0].examples!.length, 1);
      expect(vocab0.definitions[0].examples![0].japanese, '何をしなければならないかは明白です。');
      expect(vocab0.definitions[0].examples![0].english,
          'It is clear what must be done.');
      expect(vocab0.definitions[0].crossReferences, null);
      expect(vocab0.definitions[0].antonyms, null);

      final vocab1 = await database.vocabsDao.get(1000390);
      expect(vocab1.pos, [PartOfSpeech.expressions, PartOfSpeech.adverb]);
      expect(vocab1.common, true);
      expect(vocab1.frequencyScore, 0);
      // Writings
      expect(vocab1.writings!.length, 6);
      expect(vocab1.writings![0].writing, 'あっという間に');
      expect(vocab1.writings![0].writingSearchForm, null);
      expect(vocab1.writings![0].info, null);
      expect(vocab1.writings![1].writing, 'あっと言う間に');
      expect(vocab1.writings![1].writingSearchForm, null);
      expect(vocab1.writings![1].info, null);
      expect(vocab1.writings![2].writing, 'アッという間に');
      expect(vocab1.writings![2].writingSearchForm, 'あっという間に');
      expect(vocab1.writings![2].info, null);
      expect(vocab1.writings![3].writing, 'アッと言う間に');
      expect(vocab1.writings![3].writingSearchForm, 'あっと言う間に');
      expect(vocab1.writings![3].info, null);
      expect(vocab1.writings![4].writing, 'あっとゆう間に');
      expect(vocab1.writings![4].writingSearchForm, null);
      expect(vocab1.writings![4].info, [WritingInfo.searchOnlyForm]);
      expect(vocab1.writings![5].writing, 'アッとゆう間に');
      expect(vocab1.writings![5].writingSearchForm, 'あっとゆう間に');
      expect(vocab1.writings![5].info, [WritingInfo.searchOnlyForm]);
      // Readings
      expect(vocab1.readings.length, 1);
      expect(vocab1.readings[0].reading, 'あっというまに');
      expect(vocab1.readings[0].readingSearchForm, null);
      expect(vocab1.readings[0].readingRomaji, 'attoiumani');
      expect(vocab1.readings[0].readingRomajiSimplified, 'atoimani');
      expect(vocab1.readings[0].associatedWritings, null);
      expect(vocab1.readings[0].info, null);
      expect(vocab1.readings[0].pitchAccents, null);
      // Definition
      expect(vocab1.definitions.length, 1);
      expect(vocab1.definitions[0].definition,
          'in an instant; in a flash; in the blink of an eye; in no time at all; just like that');
      expect(vocab1.definitions[0].pos, null);
      expect(vocab1.definitions[0].examples!.length, 1);
      expect(vocab1.definitions[0].examples![0].japanese, '休暇はあっという間に終わった。');
      expect(vocab1.definitions[0].examples![0].english,
          'The holiday ended all too soon.');

      final vocab2 = await database.vocabsDao.get(1003430);
      expect(vocab2.pos, [PartOfSpeech.adverb]);
      expect(vocab2.common, true);
      expect(vocab2.frequencyScore, 0);
      // Writings
      expect(vocab2.writings!.length, 2);
      expect(vocab2.writings![0].writing, '屹度');
      expect(vocab2.writings![0].writingSearchForm, null);
      expect(vocab2.writings![0].info,
          [WritingInfo.ateji, WritingInfo.rareKanjiForm]);
      expect(vocab2.writings![0].primaryPair, true);
      expect(vocab2.writings![1].writing, '急度');
      expect(vocab2.writings![1].writingSearchForm, null);
      expect(vocab2.writings![1].info,
          [WritingInfo.ateji, WritingInfo.rareKanjiForm]);
      expect(vocab2.writings![1].primaryPair, false);
      // Readings
      expect(vocab2.readings.length, 2);
      expect(vocab2.readings[0].reading, 'きっと');
      expect(vocab2.readings[0].readingSearchForm, null);
      expect(vocab2.readings[0].readingRomaji, 'kitto');
      expect(vocab2.readings[0].readingRomajiSimplified, 'kito');
      expect(vocab2.readings[0].associatedWritings, null);
      expect(vocab2.readings[0].info, null);
      expect(vocab2.readings[0].pitchAccents, [0, 1]);
      expect(vocab2.readings[0].primaryPair, true);
      expect(vocab2.readings[1].reading, 'キッと');
      expect(vocab2.readings[1].readingSearchForm, 'きっと');
      expect(vocab2.readings[1].readingRomaji, 'kitto');
      expect(vocab2.readings[1].readingRomajiSimplified, 'kito');
      // Reading has no kanji so is not associated with any writing
      expect(vocab2.readings[1].associatedWritings, isEmpty);
      expect(vocab2.readings[1].info, null);
      expect(vocab2.readings[1].pitchAccents, null);
      expect(vocab2.readings[1].primaryPair, false);
      // Definitions
      expect(vocab2.definitions.length, 4);
      // Definition 1
      expect(vocab2.definitions[0].definition,
          'surely; undoubtedly; almost certainly; most likely (e.g. 90 percent)');
      expect(vocab2.definitions[0].pos, null);
      expect(vocab2.definitions[0].miscInfo, [
        MiscellaneousInfo.usuallyKanaAlone,
        MiscellaneousInfo.onomatopoeicOrMimeticWord
      ]);
      expect(vocab2.definitions[0].examples!.length, 1);
      expect(vocab2.definitions[0].examples![0].japanese,
          'でもよー、オラのおとうさんは良い気しねーよ、きっと。');
      expect(vocab2.definitions[0].examples![0].english,
          'But I don\'t think Dad would like me to.');
      // Definition 2
      expect(vocab2.definitions[1].definition, 'sternly; severely');
      expect(vocab2.definitions[1].additionalInfo, 'esp. キッと');
      expect(vocab2.definitions[1].pos, null);
      expect(vocab2.definitions[1].miscInfo, [
        MiscellaneousInfo.usuallyKanaAlone,
        MiscellaneousInfo.onomatopoeicOrMimeticWord
      ]);
      // Definition 3
      expect(vocab2.definitions[2].definition,
          'having no slack; rigid; stiff; tight');
      expect(vocab2.definitions[2].pos, null);
      expect(vocab2.definitions[2].miscInfo, [
        MiscellaneousInfo.usuallyKanaAlone,
        MiscellaneousInfo.onomatopoeicOrMimeticWord
      ]);
      // Definition 4
      expect(vocab2.definitions[3].definition, 'suddenly; abruptly; instantly');
      expect(vocab2.definitions[3].pos, null);
      expect(vocab2.definitions[3].miscInfo, [
        MiscellaneousInfo.usuallyKanaAlone,
        MiscellaneousInfo.onomatopoeicOrMimeticWord,
        MiscellaneousInfo.archaism
      ]);

      final vocab3 = await database.vocabsDao.get(1578850);
      expect(vocab3.pos, [PartOfSpeech.verbGodanKS]);
      expect(vocab3.common, true);
      expect(vocab3.frequencyScore, 0);
      // Writings
      expect(vocab3.writings!.length, 3);
      expect(vocab3.writings![0].writing, '行く');
      expect(vocab3.writings![0].writingSearchForm, null);
      expect(vocab3.writings![0].info, null);
      expect(vocab3.writings![1].writing, '逝く');
      expect(vocab3.writings![1].writingSearchForm, null);
      expect(vocab3.writings![1].info, null);
      expect(vocab3.writings![2].writing, '往く');
      expect(vocab3.writings![2].writingSearchForm, null);
      expect(vocab3.writings![2].info, [WritingInfo.outdatedKanji]);
      // Readings
      expect(vocab3.readings.length, 2);
      expect(vocab3.readings[0].reading, 'いく');
      expect(vocab3.readings[0].readingSearchForm, null);
      expect(vocab3.readings[0].readingRomaji, 'iku');
      expect(vocab3.readings[0].readingRomajiSimplified, null);
      expect(vocab3.readings[0].associatedWritings, null);
      expect(vocab3.readings[0].info, null);
      expect(vocab3.readings[0].pitchAccents, null);
      expect(vocab3.readings[1].reading, 'ゆく');
      expect(vocab3.readings[1].readingSearchForm, null);
      expect(vocab3.readings[1].readingRomaji, 'yuku');
      expect(vocab3.readings[1].readingRomajiSimplified, null);
      expect(vocab3.readings[1].associatedWritings, null);
      expect(vocab3.readings[1].info, null);
      expect(vocab3.readings[1].pitchAccents, null);
      // Definitions
      expect(vocab3.definitions.length, 10);
      // Definition 1
      expect(vocab3.definitions[0].definition,
          'to go; to move (in a direction or towards a specific location); to head (towards); to be transported (towards); to reach');
      expect(vocab3.definitions[0].pos, [PartOfSpeech.verbIntransitive]);
      expect(vocab3.definitions[0].examples!.length, 1);
      expect(vocab3.definitions[0].examples![0].japanese, 'お母さん、泳ぎに行ってもいい。');
      expect(vocab3.definitions[0].examples![0].english,
          'Can I go swimming, Mother?');
      expect(vocab3.definitions[0].crossReferences!.length, 1);
      expect(vocab3.definitions[0].crossReferences![0].ids, null);
      expect(vocab3.definitions[0].crossReferences![0].text, '来る');
      expect(vocab3.definitions[0].antonyms, null);
      // Definition 2
      expect(vocab3.definitions[1].definition, 'to proceed; to take place');
      expect(vocab3.definitions[1].additionalInfo,
          'い sometimes omitted in auxiliary use');
      expect(vocab3.definitions[1].pos, [PartOfSpeech.verbIntransitive]);
      expect(vocab3.definitions[1].examples!.length, 1);
      expect(vocab3.definitions[1].examples![0].japanese,
          '私達はそれを禍とせず最善を尽くして頑張っていかなくてはならない。');
      expect(vocab3.definitions[1].examples![0].english,
          'We\'ll have to try and make the best of it.');
      expect(vocab3.definitions[1].crossReferences!.length, 1);
      expect(vocab3.definitions[1].crossReferences![0].ids, [1310500]);
      expect(vocab3.definitions[1].crossReferences![0].text, '旨く行く');
      expect(vocab3.definitions[1].antonyms, null);
      // Definition 3
      expect(
          vocab3.definitions[2].definition, 'to pass through; to come and go');
      expect(vocab3.definitions[2].pos, [PartOfSpeech.verbIntransitive]);
      expect(vocab3.definitions[2].examples!.length, 1);
      expect(vocab3.definitions[2].examples![0].japanese,
          'これらの規則はずっと守られてきたし、これからもいつも守られていくだろう。');
      expect(vocab3.definitions[2].examples![0].english,
          'These rules have been and always will be observed.');
      // Definition 4
      expect(vocab3.definitions[3].definition, 'to walk');
      expect(vocab3.definitions[3].pos, [PartOfSpeech.verbIntransitive]);
      // Definition 5
      expect(vocab3.definitions[4].definition, 'to die; to pass away');
      expect(vocab3.definitions[4].pos, [PartOfSpeech.verbIntransitive]);
      expect(vocab3.definitions[4].appliesTo!.length, 1);
      expect(vocab3.definitions[4].appliesTo![0], '逝く');
      // Definition 6
      expect(vocab3.definitions[5].definition, 'to do (in a specific way)');
      expect(vocab3.definitions[5].pos, [PartOfSpeech.verbIntransitive]);
      // Definition 7
      expect(vocab3.definitions[6].definition, 'to stream; to flow');
      expect(vocab3.definitions[6].pos, [PartOfSpeech.verbIntransitive]);
      // Definition 8
      expect(vocab3.definitions[7].definition, 'to continue');
      expect(
          vocab3.definitions[7].additionalInfo, 'after the -te form of a verb');
      expect(vocab3.definitions[7].pos, [PartOfSpeech.auxiliaryV]);
      expect(
          vocab3.definitions[7].miscInfo, [MiscellaneousInfo.usuallyKanaAlone]);
      // Definition 9
      expect(vocab3.definitions[8].definition,
          'to have an orgasm; to come; to cum');
      expect(vocab3.definitions[8].pos, [PartOfSpeech.verbIntransitive]);
      expect(
          vocab3.definitions[8].miscInfo, [MiscellaneousInfo.usuallyKanaAlone]);
      // Definition 10
      expect(vocab3.definitions[9].definition,
          'to trip; to get high; to have a drug-induced hallucination');
      expect(vocab3.definitions[9].pos, [PartOfSpeech.verbIntransitive]);
      expect(vocab3.definitions[9].miscInfo,
          [MiscellaneousInfo.usuallyKanaAlone, MiscellaneousInfo.slang]);

      final vocab4 = await database.vocabsDao.get(2002400);
      expect(vocab4.pos, [PartOfSpeech.interjection]);
      expect(vocab4.common, true);
      expect(vocab4.frequencyScore, 0);
      // Writings
      expect(vocab4.writings, null);
      //Readings
      expect(vocab4.readings.length, 3);
      expect(vocab4.readings[0].reading, 'ううん');
      expect(vocab4.readings[0].readingSearchForm, null);
      expect(vocab4.readings[0].readingRomaji, 'uun');
      expect(vocab4.readings[0].readingRomajiSimplified, 'un');
      expect(vocab4.readings[0].associatedWritings, null);
      expect(vocab4.readings[0].info, null);
      expect(vocab4.readings[0].pitchAccents, null);
      expect(vocab4.readings[1].reading, 'うーん');
      expect(vocab4.readings[1].readingSearchForm, null);
      expect(vocab4.readings[1].readingRomaji, 'u-n');
      expect(vocab4.readings[1].readingRomajiSimplified, 'un');
      expect(vocab4.readings[1].associatedWritings, null);
      expect(vocab4.readings[1].info, null);
      expect(vocab4.readings[1].pitchAccents, null);
      expect(vocab4.readings[2].reading, 'ウーン');
      expect(vocab4.readings[2].readingSearchForm, 'ううん');
      expect(vocab4.readings[2].readingRomaji, 'uun');
      expect(vocab4.readings[2].readingRomajiSimplified, 'un');
      expect(vocab4.readings[2].associatedWritings, null);
      expect(vocab4.readings[2].info, null);
      expect(vocab4.readings[2].pitchAccents, null);
      // Definitions
      expect(vocab4.definitions.length, 3);
      // Definition 1
      expect(vocab4.definitions[0].definition, 'um; er; well');
      expect(vocab4.definitions[0].pos, null);
      expect(vocab4.definitions[0].examples!.length, 1);
      expect(vocab4.definitions[0].examples![0].japanese,
          'ウーン、どっちの道に行っても迷いそうな気がする。');
      expect(vocab4.definitions[0].examples![0].english,
          'Hmm. I have a feeling I\'m going to get lost whichever road I take.');
      expect(vocab4.definitions[0].crossReferences!.length, 1);
      // Reference is うん・2 and 2759530 only has one sense
      expect(vocab4.definitions[0].crossReferences![0].ids, [1001090]);
      expect(vocab4.definitions[0].crossReferences![0].text, 'うん');
      expect(vocab4.definitions[0].antonyms, null);
      // Definition 2
      expect(vocab4.definitions[1].definition, 'nuh-uh; no');
      expect(vocab4.definitions[1].pos, null);
      expect(vocab4.definitions[1].appliesTo!.length, 1);
      expect(vocab4.definitions[1].appliesTo![0], 'ううん');
      expect(vocab4.definitions[1].examples!.length, 2);
      expect(vocab4.definitions[1].examples![0].japanese, 'うーんいいなあ。そこへ行こう。');
      expect(vocab4.definitions[1].examples![0].english,
          'Hm, that\'s a good idea. Let\'s go there.');
      expect(vocab4.definitions[1].examples![1].japanese,
          'ううん、由美ちゃんが魔法瓶に入れて、部室に持って来てくれたの。');
      expect(vocab4.definitions[1].examples![1].english,
          'No, Yumi put it in a thermos flask and brought it into the club room.');
      // Definition 3
      expect(vocab4.definitions[2].definition, 'oof');
      expect(vocab4.definitions[2].pos, null);
      expect(vocab4.definitions[2].crossReferences!.length, 1);
      // Reference is うん・3 and 2759530 only has one sense
      expect(vocab4.definitions[2].crossReferences![0].ids, [1001090]);
      expect(vocab4.definitions[2].crossReferences![0].text, 'うん');
      expect(vocab4.definitions[2].antonyms, null);

      final vocab5 = await database.vocabsDao.get(1002360);
      expect(vocab5.pos, [PartOfSpeech.expressions]);
      expect(vocab5.common, false);
      expect(vocab5.frequencyScore, 0);
      // Writings
      expect(vocab5.writings!.length, 7);
      expect(vocab5.writings![0].writing, 'お待ちどおさま');
      expect(vocab5.writings![0].writingSearchForm, null);
      expect(vocab5.writings![0].info, null);
      expect(vocab5.writings![1].writing, 'お待ち遠様');
      expect(vocab5.writings![1].writingSearchForm, null);
      expect(vocab5.writings![1].info, null);
      expect(vocab5.writings![2].writing, '御待ち遠様');
      expect(vocab5.writings![2].writingSearchForm, null);
      expect(vocab5.writings![2].info, null);
      expect(vocab5.writings![3].writing, 'お待ち遠さま');
      expect(vocab5.writings![3].writingSearchForm, null);
      expect(vocab5.writings![3].info, null);
      expect(vocab5.writings![4].writing, 'お待ちどお様');
      expect(vocab5.writings![4].writingSearchForm, null);
      expect(vocab5.writings![4].info, null);
      expect(vocab5.writings![5].writing, 'お待ちどうさま');
      expect(vocab5.writings![5].writingSearchForm, null);
      expect(vocab5.writings![5].info, [WritingInfo.irregularKana]);
      expect(vocab5.writings![6].writing, 'お待ちどう様');
      expect(vocab5.writings![6].writingSearchForm, null);
      expect(vocab5.writings![6].info, [WritingInfo.irregularKana]);
      // Readings
      expect(vocab5.readings.length, 2);
      expect(vocab5.readings[0].reading, 'おまちどおさま');
      expect(vocab5.readings[0].readingSearchForm, null);
      expect(vocab5.readings[0].readingRomaji, 'omachidoosama');
      expect(vocab5.readings[0].readingRomajiSimplified, null);
      expect(vocab5.readings[0].associatedWritings!.length, 5);
      expect(vocab5.readings[0].associatedWritings![0], 'お待ちどおさま');
      expect(vocab5.readings[0].associatedWritings![1], 'お待ち遠様');
      expect(vocab5.readings[0].associatedWritings![2], '御待ち遠様');
      expect(vocab5.readings[0].associatedWritings![3], 'お待ち遠さま');
      expect(vocab5.readings[0].associatedWritings![4], 'お待ちどお様');
      expect(vocab5.readings[0].info, null);
      expect(vocab5.readings[0].pitchAccents, null);
      expect(vocab5.readings[1].reading, 'おまちどうさま');
      expect(vocab5.readings[1].readingSearchForm, null);
      expect(vocab5.readings[1].readingRomaji, 'omachidousama');
      expect(vocab5.readings[1].readingRomajiSimplified, 'omachidosama');
      expect(vocab5.readings[1].associatedWritings!.length, 5);
      expect(vocab5.readings[1].associatedWritings![0], 'お待ち遠様');
      expect(vocab5.readings[1].associatedWritings![1], '御待ち遠様');
      expect(vocab5.readings[1].associatedWritings![2], 'お待ち遠さま');
      expect(vocab5.readings[1].associatedWritings![3], 'お待ちどうさま');
      expect(vocab5.readings[1].associatedWritings![4], 'お待ちどう様');
      expect(vocab5.readings[1].info, [ReadingInfo.irregularKana]);
      expect(vocab5.readings[1].pitchAccents, null);
      // Definition
      expect(vocab5.definitions.length, 1);
      expect(vocab5.definitions[0].definition,
          'I\'m sorry to have kept you waiting');
      expect(vocab5.definitions[0].pos, null);

      final vocab6 = await database.vocabsDao.get(1001390);
      expect(vocab6.pos, [PartOfSpeech.noun]);
      expect(vocab6.common, true);
      expect(vocab6.frequencyScore, 0);
      // Writings
      expect(vocab6.writings!.length, 2);
      expect(vocab6.writings![0].writing, '御田');
      expect(vocab6.writings![0].writingSearchForm, null);
      expect(vocab6.writings![0].info, [WritingInfo.rareKanjiForm]);
      expect(vocab6.writings![1].writing, 'お田');
      expect(vocab6.writings![1].writingSearchForm, null);
      expect(vocab6.writings![1].info, [WritingInfo.rareKanjiForm]);
      // Readings
      expect(vocab6.readings.length, 1);
      expect(vocab6.readings[0].reading, 'おでん');
      expect(vocab6.readings[0].readingSearchForm, null);
      expect(vocab6.readings[0].readingRomaji, 'oden');
      expect(vocab6.readings[0].readingRomajiSimplified, null);
      expect(vocab6.readings[0].associatedWritings, null);
      expect(vocab6.readings[0].info, null);
      expect(vocab6.readings[0].pitchAccents, [2]);
      // Definition
      expect(vocab6.definitions.length, 1);
      expect(vocab6.definitions[0].definition,
          'oden; dish of various ingredients, e.g. egg, daikon, potato, chikuwa, konnyaku stewed in soy-flavored dashi');
      expect(vocab6.definitions[0].pos, null);
      expect(vocab6.definitions[0].fields!.length, 1);
      expect(vocab6.definitions[0].fields![0], Field.foodCooking);
      expect(
          vocab6.definitions[0].miscInfo, [MiscellaneousInfo.usuallyKanaAlone]);

      final vocab7 = await database.vocabsDao.get(2067590);
      expect(vocab7.pos![0], PartOfSpeech.adjectiveI);
      expect(vocab7.common, false);
      expect(vocab7.frequencyScore, 0);
      // Writings
      expect(vocab7.writings, null);
      // Readings
      expect(vocab7.readings.length, 3);
      expect(vocab7.readings[0].reading, 'めんこい');
      expect(vocab7.readings[0].readingSearchForm, null);
      expect(vocab7.readings[0].readingRomaji, 'menkoi');
      expect(vocab7.readings[0].readingRomajiSimplified, null);
      expect(vocab7.readings[0].associatedWritings, null);
      expect(vocab7.readings[0].info, null);
      expect(vocab7.readings[0].pitchAccents, null);
      expect(vocab7.readings[1].reading, 'めごい');
      expect(vocab7.readings[1].readingSearchForm, null);
      expect(vocab7.readings[1].readingRomaji, 'megoi');
      expect(vocab7.readings[1].readingRomajiSimplified, null);
      expect(vocab7.readings[1].associatedWritings, null);
      expect(vocab7.readings[1].info, null);
      expect(vocab7.readings[1].pitchAccents, null);
      expect(vocab7.readings[2].reading, 'めんごい');
      expect(vocab7.readings[2].readingSearchForm, null);
      expect(vocab7.readings[2].readingRomaji, 'mengoi');
      expect(vocab7.readings[2].readingRomajiSimplified, null);
      expect(vocab7.readings[2].associatedWritings, null);
      expect(vocab7.readings[2].info, null);
      expect(vocab7.readings[2].pitchAccents, null);
      // Definition
      expect(vocab7.definitions.length, 1);
      expect(vocab7.definitions[0].definition,
          'dear; darling; adorable; precious; cute; lovely; sweet; beloved; charming');
      expect(vocab7.definitions[0].pos, null);
      expect(vocab7.definitions[0].dialects!.length, 2);
      expect(vocab7.definitions[0].dialects![0], Dialect.touhokuBen);
      expect(vocab7.definitions[0].dialects![1], Dialect.hokkaidoBen);

      final vocab8 = await database.vocabsDao.get(1000160);
      expect(vocab8.pos, [PartOfSpeech.noun]);
      expect(vocab8.common, true);
      expect(vocab8.frequencyScore, 0);
      // Writings
      expect(vocab8.writings!.length, 1);
      expect(vocab8.writings![0].writing, 'Ｔシャツ');
      expect(vocab8.writings![0].writingSearchForm, 'tしゃつ');
      expect(vocab8.writings![0].info, null);
      // Readings
      expect(vocab8.readings.length, 1);
      expect(vocab8.readings[0].reading, 'ティーシャツ');
      expect(vocab8.readings[0].readingSearchForm, 'てぃいしゃつ');
      expect(vocab8.readings[0].readingRomaji, 'teiishatsu');
      expect(vocab8.readings[0].readingRomajiSimplified, 'teishatsu');
      expect(vocab8.readings[0].associatedWritings, null);
      expect(vocab8.readings[0].info, null);
      expect(vocab8.readings[0].pitchAccents, null);
      // Definition
      expect(vocab8.definitions.length, 1);
      expect(vocab8.definitions[0].definition, 'T-shirt; tee shirt');
      expect(vocab8.definitions[0].pos, null);

      final vocab9 = await database.vocabsDao.get(1310840);
      expect(vocab9.definitions[0].crossReferences, null);
      expect(vocab9.definitions[0].antonyms!.length, 1);
      expect(vocab9.definitions[0].antonyms![0].ids, null);
      expect(vocab9.definitions[0].antonyms![0].text, '活語');

      final vocab10 = await database.vocabsDao.get(1006450);
      expect(vocab10.common, true);

      // Reading with an iteration mark
      final vocab11 = await database.vocabsDao.get(5000899);
      expect(vocab11.readings[0].reading, 'いすゞ');
      expect(vocab11.readings[0].readingSearchForm, 'いすず');
      expect(vocab11.readings[0].readingRomaji, 'isuzu');
      expect(vocab11.readings[0].readingRomajiSimplified, null);

      // Entry of an iteration mark itself, which has no kana to repeat
      final vocab12 = await database.vocabsDao.get(1000020);
      expect(vocab12.readings[0].reading, 'ゝ');
      expect(vocab12.readings[0].readingSearchForm, null);
      expect(vocab12.readings[0].readingRomaji, 'ゝ');
      expect(vocab12.readings[0].readingRomajiSimplified, null);

      // Iteration mark in a writing
      final vocab13 = await database.vocabsDao.get(5000900);
      expect(vocab13.writings![0].writing, 'いすゞ自動車');
      expect(vocab13.writings![0].writingSearchForm, 'いすず自動車');
      expect(vocab13.readings[0].reading, 'いすずじどうしゃ');
      expect(vocab13.readings[0].readingSearchForm, null);

      // Iteration mark that repeats a kana which is simplified in romaji
      final vocab14 = await database.vocabsDao.get(5000901);
      expect(vocab14.readings[0].reading, 'ゆうゝつ');
      expect(vocab14.readings[0].readingSearchForm, 'ゆううつ');
      expect(vocab14.readings[0].readingRomaji, 'yuuutsu');
      expect(vocab14.readings[0].readingRomajiSimplified, 'yutsu');

      // Frequency of a kanji lemma goes to the vocab where it is a regular writing
      final vocab15 = await database.vocabsDao.get(1502560);
      expect(vocab15.frequencyScore, 68874);
      // Not to the vocab where it is a search-only writing
      final vocab16 = await database.vocabsDao.get(2865888);
      expect(vocab16.writings![1].info, [WritingInfo.searchOnlyForm]);
      expect(vocab16.frequencyScore, 0);

      // Frequency of a kana lemma goes to the vocab where it is a regular reading
      final vocab17 = await database.vocabsDao.get(1099230);
      expect(vocab17.frequencyScore, 19072);
      // Not to the vocab where it is a search-only reading
      final vocab18 = await database.vocabsDao.get(2478630);
      expect(vocab18.readings[1].info, [ReadingInfo.searchOnlyForm]);
      expect(vocab18.frequencyScore, 0);

      // Frequency of a kana lemma goes to a vocab whose writings are all search-only
      final vocab19 = await database.vocabsDao.get(1006980);
      expect(vocab19.writings![0].info, [WritingInfo.searchOnlyForm]);
      expect(vocab19.frequencyScore, 22186);
      // A search-only writing is never in the primary pair, so such a vocab has no primary writing
      expect(vocab19.writings!.every((e) => !e.primaryPair), true);
      expect(vocab19.readings[0].primaryPair, true);

      // Cross reference skips vocab where it only matches a search-only form
      final vocab20 = await database.vocabsDao.get(2039580);
      expect(vocab20.definitions[0].crossReferences!.length, 1);
      expect(vocab20.definitions[0].crossReferences![0].ids, [2078440]);
      expect(vocab20.definitions[0].crossReferences![0].text, 'メー');
      // Unless only search-only forms match
      final vocab21 = await database.vocabsDao.get(1015970);
      expect(vocab21.definitions[0].crossReferences!.length, 1);
      expect(vocab21.definitions[0].crossReferences![0].ids, [1015950]);
      expect(vocab21.definitions[0].crossReferences![0].text, 'アステリスク');
      // Sense number excludes vocab without that many senses even if the target is search-only
      final vocab23 = await database.vocabsDao.get(2868815);
      expect(vocab23.definitions[0].crossReferences!.length, 2);
      expect(vocab23.definitions[0].crossReferences![1].ids, [1383800]);
      expect(vocab23.definitions[0].crossReferences![1].text, 'キリ');
      // Exact matches are preferred over matches through the search form (ダブル and ダブる both become だぶる)
      final vocab24 = await database.vocabsDao.get(1077100);
      expect(vocab24.definitions[0].crossReferences!.length, 1);
      expect(vocab24.definitions[0].crossReferences![0].ids, [1077110]);
      expect(vocab24.definitions[0].crossReferences![0].text, 'ダブル');

      // Primary pair uses the first reading associated with the primary writing
      final vocab22 = await database.vocabsDao.get(2059770);
      expect(vocab22.writings![0].writing, '羆');
      expect(vocab22.writings![0].primaryPair, true);
      expect(vocab22.readings[0].reading, 'ヒグマ');
      expect(vocab22.readings[0].associatedWritings, isEmpty);
      expect(vocab22.readings[0].primaryPair, false);
      expect(vocab22.readings[1].reading, 'ひぐま');
      expect(vocab22.readings[1].associatedWritings, null);
      expect(vocab22.readings[1].primaryPair, true);

      // Pitch accent given for the primary reading is shared with the first reading
      // when it is the same kana in the other script
      expect(vocab22.readings[0].pitchAccents, [0, 1]);
      expect(vocab22.readings[1].pitchAccents, [0, 1]);
      // And the other way around when it is given for the first reading
      final vocab25 = await database.vocabsDao.get(2509520);
      expect(vocab25.readings[0].reading, 'ビラ');
      expect(vocab25.readings[0].primaryPair, false);
      expect(vocab25.readings[0].pitchAccents, [1]);
      expect(vocab25.readings[1].reading, 'びら');
      expect(vocab25.readings[1].primaryPair, true);
      expect(vocab25.readings[1].pitchAccents, [1]);
      // Each reading keeps its own pitch accent when both are given
      final vocab26 = await database.vocabsDao.get(1171450);
      expect(vocab26.readings[0].reading, 'カラス');
      expect(vocab26.readings[0].pitchAccents, [0]);
      expect(vocab26.readings[1].reading, 'からす');
      expect(vocab26.readings[1].pitchAccents, [1]);
      // Pitch accent is not shared when the first reading is different kana
      final vocab27 = await database.vocabsDao.get(1662980);
      expect(vocab27.readings[0].reading, 'なきっつら');
      expect(vocab27.readings[0].primaryPair, false);
      expect(vocab27.readings[0].pitchAccents, null);
      expect(vocab27.readings[1].reading, 'なきつら');
      expect(vocab27.readings[1].primaryPair, true);
      expect(vocab27.readings[1].pitchAccents, [0]);
      // Kana only pitch accent goes to a vocab whose writings are all search-only
      expect(vocab24.writings![0].info, [WritingInfo.searchOnlyForm]);
      expect(vocab24.readings[0].reading, 'ダブる');
      expect(vocab24.readings[0].pitchAccents, [2]);
    });

    test('Radicals', () async {
      // Radicals
      final radical1 = await database.radicalsDao.get('一');
      expect(radical1.radical, '一');
      expect(radical1.kangxiId, 1);
      expect(radical1.strokeCount, 1);
      expect(radical1.meaning, 'one');
      expect(radical1.reading, 'イチ');
      expect(radical1.position, null);
      expect(radical1.importance, RadicalImportance.top75);
      expect(radical1.strokes!.length, 1);
      expect(radical1.variants, null);
      expect(radical1.variantOf, null);

      final radical2 = await database.radicalsDao.get('乙');
      expect(radical2.radical, '乙');
      expect(radical2.strokeCount, 1);
      expect(radical2.meaning, 'second');
      expect(radical2.kangxiId, 5);
      expect(radical2.reading, 'オツ, おつにょう, つりばり');
      expect(radical2.position, null);
      expect(radical2.importance, null);
      expect(radical2.variants, ['乚']);
      expect(radical2.variantOf, null);

      final radical3 = await database.radicalsDao.get('乚');
      expect(radical3.radical, '乚');
      expect(radical3.kangxiId, null);
      expect(radical3.strokeCount, 1);
      expect(radical3.meaning, 'second');
      expect(radical3.reading, 'オツ, おつにょう, つりばり');
      expect(radical3.position, null);
      expect(radical3.importance, null);
      expect(radical3.variants, null);
      expect(radical3.variantOf, '乙');
    });

    test('Kanji', () async {
      // Kanji
      final kanji1 = await database.kanjisDao.getKanji('亜');
      expect(kanji1!.kanji, '亜');
      expect(kanji1.meaning, 'Asia; rank next; come after; -ous');
      expect(kanji1.radical, '二');
      expect(kanji1.components!.length, 2);
      expect(kanji1.components![0], '一');
      expect(kanji1.components![1], '口');
      expect(kanji1.grade, KanjiGrade.middleSchool);
      expect(kanji1.strokeCount, 7);
      expect(kanji1.frequency, 1509);
      expect(kanji1.jlpt, JlptLevel.n1);
      expect(kanji1.strokes!.length, 7);
      expect(kanji1.compounds, null);
      expect(kanji1.onReadings!.length, 1);
      expect(kanji1.onReadings![0].reading, 'ア');
      expect(kanji1.onReadings![0].readingSearchForm, 'あ');
      expect(kanji1.onReadings![0].readingRomaji, 'a');
      expect(kanji1.onReadings![0].readingRomajiSimplified, null);
      expect(kanji1.kunReadings!.length, 1);
      expect(kanji1.kunReadings![0].reading, 'つ.ぐ');
      expect(kanji1.kunReadings![0].readingSearchForm, 'つぐ');
      expect(kanji1.kunReadings![0].readingRomaji, 'tsugu');
      expect(kanji1.kunReadings![0].readingRomajiSimplified, null);
      expect(kanji1.nanori!.length, 3);
      expect(kanji1.nanori![0].reading, 'や');
      expect(kanji1.nanori![0].readingSearchForm, null);
      expect(kanji1.nanori![0].readingRomaji, 'ya');
      expect(kanji1.nanori![0].readingRomajiSimplified, null);
      expect(kanji1.nanori![1].reading, 'つぎ');
      expect(kanji1.nanori![1].readingSearchForm, null);
      expect(kanji1.nanori![1].readingRomaji, 'tsugi');
      expect(kanji1.nanori![1].readingRomajiSimplified, null);
      expect(kanji1.nanori![2].reading, 'つぐ');
      expect(kanji1.nanori![2].readingSearchForm, null);
      expect(kanji1.nanori![2].readingRomaji, 'tsugu');
      expect(kanji1.nanori![2].readingRomajiSimplified, null);

      final kanji2 = await database.kanjisDao.getKanji('悪');
      expect(kanji2!.kanji, '悪');
      expect(kanji2.meaning, 'bad; vice; rascal; false; evil; wrong');
      expect(kanji2.radical, '心');
      expect(kanji2.components!.length, 2);
      expect(kanji2.components![0], '一');
      expect(kanji2.components![1], '口');
      expect(kanji2.grade, KanjiGrade.third);
      expect(kanji2.strokeCount, 11);
      expect(kanji2.frequency, 530);
      expect(kanji2.jlpt, JlptLevel.n3);
      expect(kanji2.strokes, null);
      expect(kanji2.compounds, null);
      expect(kanji2.onReadings!.length, 2);
      expect(kanji2.onReadings![0].reading, 'アク');
      expect(kanji2.onReadings![0].readingSearchForm, 'あく');
      expect(kanji2.onReadings![0].readingRomaji, 'aku');
      expect(kanji2.onReadings![0].readingRomajiSimplified, null);
      expect(kanji2.onReadings![1].reading, 'オ');
      expect(kanji2.onReadings![1].readingSearchForm, 'お');
      expect(kanji2.onReadings![1].readingRomaji, 'o');
      expect(kanji2.onReadings![1].readingRomajiSimplified, null);
      expect(kanji2.kunReadings!.length, 9);
      expect(kanji2.kunReadings![0].reading, 'わる.い');
      expect(kanji2.kunReadings![0].readingSearchForm, 'わるい');
      expect(kanji2.kunReadings![0].readingRomaji, 'warui');
      expect(kanji2.kunReadings![0].readingRomajiSimplified, null);
      expect(kanji2.kunReadings![1].reading, 'わる-');
      expect(kanji2.kunReadings![1].readingSearchForm, 'わる');
      expect(kanji2.kunReadings![1].readingRomaji, 'waru');
      expect(kanji2.kunReadings![1].readingRomajiSimplified, null);
      expect(kanji2.kunReadings![2].reading, 'あ.し');
      expect(kanji2.kunReadings![2].readingSearchForm, 'あし');
      expect(kanji2.kunReadings![2].readingRomaji, 'ashi');
      expect(kanji2.kunReadings![2].readingRomajiSimplified, null);
      expect(kanji2.kunReadings![3].reading, 'にく.い');
      expect(kanji2.kunReadings![3].readingSearchForm, 'にくい');
      expect(kanji2.kunReadings![3].readingRomaji, 'nikui');
      expect(kanji2.kunReadings![3].readingRomajiSimplified, null);
      expect(kanji2.kunReadings![4].reading, '-にく.い');
      expect(kanji2.kunReadings![4].readingSearchForm, 'にくい');
      expect(kanji2.kunReadings![4].readingRomaji, 'nikui');
      expect(kanji2.kunReadings![4].readingRomajiSimplified, null);
      expect(kanji2.kunReadings![5].reading, 'ああ');
      expect(kanji2.kunReadings![5].readingSearchForm, null);
      expect(kanji2.kunReadings![5].readingRomaji, 'aa');
      expect(kanji2.kunReadings![5].readingRomajiSimplified, null);
      expect(kanji2.kunReadings![6].reading, 'いずくに');
      expect(kanji2.kunReadings![6].readingSearchForm, null);
      expect(kanji2.kunReadings![6].readingRomaji, 'izukuni');
      expect(kanji2.kunReadings![6].readingRomajiSimplified, null);
      expect(kanji2.kunReadings![7].reading, 'いずくんぞ');
      expect(kanji2.kunReadings![7].readingSearchForm, null);
      expect(kanji2.kunReadings![7].readingRomaji, 'izukunzo');
      expect(kanji2.kunReadings![7].readingRomajiSimplified, null);
      expect(kanji2.kunReadings![8].reading, 'にく.む');
      expect(kanji2.kunReadings![8].readingSearchForm, 'にくむ');
      expect(kanji2.kunReadings![8].readingRomaji, 'nikumu');
      expect(kanji2.kunReadings![8].readingRomajiSimplified, null);
      expect(kanji2.nanori, null);

      final kanji3 = await database.kanjisDao.getKanji('亞');
      expect(kanji3!.kanji, '亞');
      expect(kanji3.meaning, 'rank; follow');
      expect(kanji3.radical, '二');
      expect(kanji3.components!.length, 1);
      expect(kanji3.components![0], '一');
      expect(kanji3.grade, KanjiGrade.jinmeiyou);
      expect(kanji3.strokeCount, 8);
      expect(kanji3.frequency, null);
      expect(kanji3.jlpt, null);
      expect(kanji3.strokes, null);
      expect(kanji3.compounds, null);
      expect(kanji3.onReadings!.length, 1);
      expect(kanji3.onReadings![0].reading, 'ア');
      expect(kanji3.onReadings![0].readingSearchForm, 'あ');
      expect(kanji3.onReadings![0].readingRomaji, 'a');
      expect(kanji3.onReadings![0].readingRomajiSimplified, null);
      expect(kanji3.kunReadings!.length, 1);
      expect(kanji3.kunReadings![0].reading, 'つ.ぐ');
      expect(kanji3.kunReadings![0].readingSearchForm, 'つぐ');
      expect(kanji3.kunReadings![0].readingRomaji, 'tsugu');
      expect(kanji3.kunReadings![0].readingRomajiSimplified, null);
      expect(kanji3.nanori, null);

      final kanji4 = await database.kanjisDao.getKanji('行');
      expect(kanji4!.kanji, '行');
      expect(
        kanji4.meaning,
        'going; journey; carry out; conduct; act; line; row; bank',
      );
      expect(kanji4.radical, '行');
      expect(kanji4.components, null);
      expect(kanji4.grade, KanjiGrade.second);
      expect(kanji4.strokeCount, 6);
      expect(kanji4.frequency, 20);
      expect(kanji4.jlpt, JlptLevel.n5);
      expect(kanji4.strokes, null);
      // Vocab with the kanji only in a search-only writing go last
      // 1631370 is 行ける (search-only) with a higher frequency than the others
      // 2752010 is いける口 with 行ける口 as a search-only writing
      expect(kanji4.compounds, [1310500, 1578850, 1631370, 2752010]);
      expect(kanji4.onReadings!.length, 3);
      expect(kanji4.onReadings![0].reading, 'コウ');
      expect(kanji4.onReadings![0].readingSearchForm, 'こう');
      expect(kanji4.onReadings![0].readingRomaji, 'kou');
      expect(kanji4.onReadings![0].readingRomajiSimplified, null);
      expect(kanji4.onReadings![1].reading, 'ギョウ');
      expect(kanji4.onReadings![1].readingSearchForm, 'ぎょう');
      expect(kanji4.onReadings![1].readingRomaji, 'gyou');
      expect(kanji4.onReadings![1].readingRomajiSimplified, null);
      expect(kanji4.onReadings![2].reading, 'アン');
      expect(kanji4.onReadings![2].readingSearchForm, 'あん');
      expect(kanji4.onReadings![2].readingRomaji, 'an');
      expect(kanji4.onReadings![2].readingRomajiSimplified, null);
      expect(kanji4.kunReadings!.length, 8);
      expect(kanji4.kunReadings![0].reading, 'い.く');
      expect(kanji4.kunReadings![0].readingSearchForm, 'いく');
      expect(kanji4.kunReadings![0].readingRomaji, 'iku');
      expect(kanji4.kunReadings![0].readingRomajiSimplified, null);
      expect(kanji4.kunReadings![1].reading, 'ゆ.く');
      expect(kanji4.kunReadings![1].readingSearchForm, 'ゆく');
      expect(kanji4.kunReadings![1].readingRomaji, 'yuku');
      expect(kanji4.kunReadings![1].readingRomajiSimplified, null);
      expect(kanji4.kunReadings![2].reading, '-ゆ.き');
      expect(kanji4.kunReadings![2].readingSearchForm, 'ゆき');
      expect(kanji4.kunReadings![2].readingRomaji, 'yuki');
      expect(kanji4.kunReadings![2].readingRomajiSimplified, null);
      expect(kanji4.kunReadings![3].reading, '-ゆき');
      expect(kanji4.kunReadings![3].readingSearchForm, 'ゆき');
      expect(kanji4.kunReadings![3].readingRomaji, 'yuki');
      expect(kanji4.kunReadings![3].readingRomajiSimplified, null);
      expect(kanji4.kunReadings![4].reading, '-い.き');
      expect(kanji4.kunReadings![4].readingSearchForm, 'いき');
      expect(kanji4.kunReadings![4].readingRomaji, 'iki');
      expect(kanji4.kunReadings![4].readingRomajiSimplified, null);
      expect(kanji4.kunReadings![5].reading, '-いき');
      expect(kanji4.kunReadings![5].readingSearchForm, 'いき');
      expect(kanji4.kunReadings![5].readingRomaji, 'iki');
      expect(kanji4.kunReadings![5].readingRomajiSimplified, null);
      expect(kanji4.kunReadings![6].reading, 'おこな.う');
      expect(kanji4.kunReadings![6].readingSearchForm, 'おこなう');
      expect(kanji4.kunReadings![6].readingRomaji, 'okonau');
      expect(kanji4.kunReadings![6].readingRomajiSimplified, null);
      expect(kanji4.kunReadings![7].reading, 'おこ.なう');
      expect(kanji4.kunReadings![7].readingSearchForm, 'おこなう');
      expect(kanji4.kunReadings![7].readingRomaji, 'okonau');
      expect(kanji4.kunReadings![7].readingRomajiSimplified, null);
      expect(kanji4.nanori!.length, 6);
      expect(kanji4.nanori![0].reading, 'いく');
      expect(kanji4.nanori![0].readingSearchForm, null);
      expect(kanji4.nanori![0].readingRomaji, 'iku');
      expect(kanji4.nanori![0].readingRomajiSimplified, null);
      expect(kanji4.nanori![1].reading, 'なみ');
      expect(kanji4.nanori![1].readingSearchForm, null);
      expect(kanji4.nanori![1].readingRomaji, 'nami');
      expect(kanji4.nanori![1].readingRomajiSimplified, null);
      expect(kanji4.nanori![2].reading, 'なめ');
      expect(kanji4.nanori![2].readingSearchForm, null);
      expect(kanji4.nanori![2].readingRomaji, 'name');
      expect(kanji4.nanori![2].readingRomajiSimplified, null);
      expect(kanji4.nanori![3].reading, 'みち');
      expect(kanji4.nanori![3].readingSearchForm, null);
      expect(kanji4.nanori![3].readingRomaji, 'michi');
      expect(kanji4.nanori![3].readingRomajiSimplified, null);
      expect(kanji4.nanori![4].reading, 'ゆき');
      expect(kanji4.nanori![4].readingSearchForm, null);
      expect(kanji4.nanori![4].readingRomaji, 'yuki');
      expect(kanji4.nanori![4].readingRomajiSimplified, null);
      expect(kanji4.nanori![5].reading, 'ゆく');
      expect(kanji4.nanori![5].readingSearchForm, null);
      expect(kanji4.nanori![5].readingRomaji, 'yuku');
      expect(kanji4.nanori![5].readingRomajiSimplified, null);
    });

    test('Predefined dictionary lists', () async {
      // Predefined dictionary lists
      final n5VocabList = await database.predefinedDictionaryListsDao
          .get(SagaseDictionaryConstants.dictionaryListIdJlptVocabN5);
      expect(n5VocabList.vocab.length, 1);
      expect(n5VocabList.vocab[0], 1578850);

      final jouyouList = await database.predefinedDictionaryListsDao
          .get(SagaseDictionaryConstants.dictionaryListIdJouyou);
      expect(jouyouList.kanji.length, 1);
      expect(jouyouList.kanji[0], '亜'.kanjiCodePoint());

      final n5GrammarList = await database.predefinedDictionaryListsDao
          .get(SagaseDictionaryConstants.dictionaryListIdJlptGrammarN5);
      expect(n5GrammarList.grammar.length, 2);
      expect(n5GrammarList.grammar[0], 1);
      expect(n5GrammarList.grammar[1], 2);
    });

    test('Proper nouns', () async {
      // Proper nouns
      final properNouns = await database.select(database.properNouns).get();

      expect(properNouns[0].writing, null);
      expect(properNouns[0].writingSearchForm, null);
      expect(properNouns[0].reading, 'さくら');
      expect(properNouns[0].readingSearchForm, null);
      expect(properNouns[0].readingRomaji, 'sakura');
      expect(properNouns[0].readingRomajiSimplified, null);
      expect(properNouns[0].romaji, 'Sakura');
      expect(properNouns[0].types, [ProperNounType.femaleName]);
      var properNounRomajiWords =
          await (database.select(database.properNounRomajiWords)
                ..where((word) => word.properNounId.equals(properNouns[0].id)))
              .get();
      expect(properNounRomajiWords.length, 0);

      expect(properNouns[1].writing, null);
      expect(properNouns[1].writingSearchForm, null);
      expect(properNouns[1].reading, 'たなかさくら');
      expect(properNouns[1].readingSearchForm, null);
      expect(properNouns[1].readingRomaji, 'tanakasakura');
      expect(properNouns[1].readingRomajiSimplified, null);
      expect(properNouns[1].romaji, 'Tanaka Sakura');
      expect(properNouns[1].types, [ProperNounType.fullName]);
      properNounRomajiWords =
          await (database.select(database.properNounRomajiWords)
                ..where((word) => word.properNounId.equals(properNouns[1].id)))
              .get();
      expect(properNounRomajiWords.length, 2);
      expect(properNounRomajiWords[0].word, 'tanaka');
      expect(properNounRomajiWords[1].word, 'sakura');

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
      properNounRomajiWords =
          await (database.select(database.properNounRomajiWords)
                ..where((word) => word.properNounId.equals(properNouns[2].id)))
              .get();
      expect(properNounRomajiWords.length, 0);

      expect(properNouns[3].writing, null);
      expect(properNouns[3].writingSearchForm, null);
      expect(properNouns[3].reading, 'ヴィナス');
      expect(properNouns[3].readingSearchForm, 'ゔぃなす');
      expect(properNouns[3].readingRomaji, 'vyinasu');
      expect(properNouns[3].readingRomajiSimplified, null);
      expect(properNouns[3].romaji, 'Venus');
      expect(properNouns[3].types, [ProperNounType.personName]);
      properNounRomajiWords =
          await (database.select(database.properNounRomajiWords)
                ..where((word) => word.properNounId.equals(properNouns[3].id)))
              .get();
      expect(properNounRomajiWords.length, 0);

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
      properNounRomajiWords =
          await (database.select(database.properNounRomajiWords)
                ..where((word) => word.properNounId.equals(properNouns[4].id)))
              .get();
      expect(properNounRomajiWords.length, 7);
      expect(properNounRomajiWords[0].word, 'japanese');
      expect(properNounRomajiWords[1].word, 'aerospace');
      expect(properNounRomajiWords[2].word, 'exploration');
      expect(properNounRomajiWords[3].word, 'agency');
      expect(properNounRomajiWords[4].word, 'jaxa');
      expect(properNounRomajiWords[5].word, 'formerly');
      expect(properNounRomajiWords[6].word, 'nasda');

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
      properNounRomajiWords =
          await (database.select(database.properNounRomajiWords)
                ..where((word) => word.properNounId.equals(properNouns[5].id)))
              .get();
      expect(properNounRomajiWords.length, 10);
      expect(properNounRomajiWords[0].word, 'shinzo');
      expect(properNounRomajiWords[1].word, 'abe');
      expect(properNounRomajiWords[2].word, '1954.9.21-2022.7.8');
      expect(properNounRomajiWords[3].word, 'prime');
      expect(properNounRomajiWords[4].word, 'minister');
      expect(properNounRomajiWords[5].word, 'of');
      expect(properNounRomajiWords[6].word, 'japan');
      expect(properNounRomajiWords[7].word, '2006-2007');
      expect(properNounRomajiWords[8].word, 'and');
      expect(properNounRomajiWords[9].word, '2012-2020');

      // Entry without a type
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
      properNounRomajiWords =
          await (database.select(database.properNounRomajiWords)
                ..where((word) => word.properNounId.equals(properNouns[6].id)))
              .get();
      expect(properNounRomajiWords.length, 6);
      expect(properNounRomajiWords[0].word, 'intrastat');
      expect(properNounRomajiWords[1].word, 'eu');
      expect(properNounRomajiWords[2].word, 'system');
      expect(properNounRomajiWords[3].word, 'for');
      expect(properNounRomajiWords[4].word, 'trade');
      expect(properNounRomajiWords[5].word, 'statistics');

      // Entry with multiple senses and types where a sense is repeated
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
      properNounRomajiWords =
          await (database.select(database.properNounRomajiWords)
                ..where((word) => word.properNounId.equals(properNouns[7].id)))
              .get();
      expect(properNounRomajiWords.length, 11);
      expect(properNounRomajiWords[0].word, 'american');
      expect(properNounRomajiWords[1].word, 'broadcasting');
      expect(properNounRomajiWords[2].word, 'company');
      expect(properNounRomajiWords[3].word, 'abc');
      expect(properNounRomajiWords[4].word, 'audit');
      expect(properNounRomajiWords[5].word, 'bureau');
      expect(properNounRomajiWords[6].word, 'of');
      expect(properNounRomajiWords[7].word, 'circulations');
      expect(properNounRomajiWords[8].word, 'world');
      expect(properNounRomajiWords[9].word, 'airways');
      expect(properNounRomajiWords[10].word, 'guide');

      // Entry with multiple senses and one type
      expect(properNouns[8].writing, '＠ニフティ');
      expect(properNouns[8].writingSearchForm, '@にふてぃ');
      expect(properNouns[8].reading, 'アットニフティ');
      expect(properNouns[8].readingSearchForm, 'あっとにふてぃ');
      expect(properNouns[8].readingRomaji, 'attonifutei');
      expect(properNouns[8].readingRomajiSimplified, 'atonifutei');
      expect(properNouns[8].romaji, '@nifty; at nifty');
      expect(properNouns[8].types, [ProperNounType.product]);
      properNounRomajiWords =
          await (database.select(database.properNounRomajiWords)
                ..where((word) => word.properNounId.equals(properNouns[8].id)))
              .get();
      expect(properNounRomajiWords.length, 2);
      expect(properNounRomajiWords[0].word, 'nifty');
      expect(properNounRomajiWords[1].word, 'at');

      // Entry with a leading parenthesis in the sense
      expect(properNouns[9].writing, '日本英語検定協会');
      expect(properNouns[9].writingSearchForm, null);
      expect(properNouns[9].reading, 'にほんえいごけんていきょうかい');
      expect(properNouns[9].readingSearchForm, null);
      expect(properNouns[9].readingRomaji, "nihon'eigokenteikyoukai");
      expect(properNouns[9].readingRomajiSimplified, 'nihoneigokenteikyokai');
      expect(properNouns[9].romaji,
          'Eiken Foundation of Japan; (formerly) Society for Testing English Proficiency (STEP)');
      expect(properNouns[9].types, [ProperNounType.organization]);
      properNounRomajiWords =
          await (database.select(database.properNounRomajiWords)
                ..where((word) => word.properNounId.equals(properNouns[9].id)))
              .get();
      expect(properNounRomajiWords.length, 11);
      expect(properNounRomajiWords[0].word, 'eiken');
      expect(properNounRomajiWords[1].word, 'foundation');
      expect(properNounRomajiWords[2].word, 'of');
      expect(properNounRomajiWords[3].word, 'japan');
      expect(properNounRomajiWords[4].word, 'formerly');
      expect(properNounRomajiWords[5].word, 'society');
      expect(properNounRomajiWords[6].word, 'for');
      expect(properNounRomajiWords[7].word, 'testing');
      expect(properNounRomajiWords[8].word, 'english');
      expect(properNounRomajiWords[9].word, 'proficiency');
      expect(properNounRomajiWords[10].word, 'step');

      // Entry with ・ in the reading, which kana kit turns into a slash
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
      properNounRomajiWords =
          await (database.select(database.properNounRomajiWords)
                ..where((word) => word.properNounId.equals(properNouns[10].id)))
              .get();
      expect(properNounRomajiWords.length, 5);
      expect(properNounRomajiWords[0].word, 'association');
      expect(properNounRomajiWords[4].word, 'acm');

      // Entry with an iteration mark, which is expanded in the search form
      expect(properNouns[11].reading, 'いすゞ');
      expect(properNouns[11].readingSearchForm, 'いすず');
      expect(properNouns[11].readingRomaji, 'isuzu');
      expect(properNouns[11].readingRomajiSimplified, null);
      expect(properNouns[11].types, [ProperNounType.company]);

      // The same name written without the mark
      expect(properNouns[12].reading, 'いすず');
      expect(properNouns[12].readingSearchForm, null);
      expect(properNouns[12].readingRomaji, 'isuzu');

      expect(properNouns[13].reading, 'こゝろ');
      expect(properNouns[13].readingSearchForm, 'こころ');
      expect(properNouns[13].readingRomaji, 'kokoro');

      expect(properNouns[14].reading, 'スヾキ');
      expect(properNouns[14].readingSearchForm, 'すずき');
      expect(properNouns[14].readingRomaji, 'suzuki');

      // Entries with unexpandable repetition marker
      expect(properNouns[15].writing, '寿ゞ');
      expect(properNouns[15].writingSearchForm, null);
      expect(properNouns[15].reading, 'すず');
      expect(properNouns[15].readingSearchForm, null);

      expect(properNouns[16].writing, 'ゝ泉');
      expect(properNouns[16].writingSearchForm, null);
      expect(properNouns[16].reading, 'ちゅせん');
      expect(properNouns[16].readingSearchForm, null);
    });

    test('Kanji component connections', () async {
      // 口 appears in both 亜 and 悪
      final byMouth = await database.kanjisDao.getAllWithComponents(['口']);
      expect(byMouth.kanji, containsAll(['亜', '悪']));
      expect(byMouth.kanji.length, 2);

      // 心 appears only in 悪
      final byHeart = await database.kanjisDao.getAllWithComponents(['心']);
      expect(byHeart.kanji, ['悪']);

      // Requiring both 口 and 心 returns only 悪
      final byMouthAndHeart =
          await database.kanjisDao.getAllWithComponents(['口', '心']);
      expect(byMouthAndHeart.kanji, ['悪']);

      // ｜ appears in 亜, 悪, and 行 (ordered by stroke count ascending)
      final byStroke = await database.kanjisDao.getAllWithComponents(['｜']);
      expect(byStroke.kanji, ['行', '亜', '悪']);
    });

    test('Grammar', () async {
      final grammarList = await database.select(database.grammars).get();

      expect(grammarList[0].id, 1);
      expect(grammarList[0].form, 'です');
      expect(grammarList[0].meaning, 'to be');
      expect(grammarList[0].jlptLevel, 5);

      expect(grammarList[1].id, 2);
      expect(grammarList[1].form, 'ほうがいい');
      expect(grammarList[1].meaning, 'It would be better to...');
      expect(grammarList[1].jlptLevel, 5);
    });
  });

  group('DictionaryBuilderProperNounTypeTest', () {
    late AppDatabase database;

    setUpAll(() async {
      database = AppDatabase();

      await DictionaryBuilder.createProperNounDictionary(
        database,
        '''テスト [てすと] /(u) Foo/(abbr) Bar/
テストに [てすとに] /(col) Baz/
テストさん [てすとさん] /(c,zzz) Qux/
''',
      );
    });

    tearDownAll(() async {
      await database.close();
    });

    test('Sense starting with an English parenthetical', () async {
      final properNouns = await database.select(database.properNouns).get();

      // A parenthetical that is not a type list stays part of the romaji
      expect(properNouns[0].romaji, 'Foo; (abbr) Bar');
      expect(properNouns[0].types, [ProperNounType.personName]);

      expect(properNouns[1].romaji, '(col) Baz');
      expect(properNouns[1].types, []);

      // A list containing a known code is still used as a type
      expect(properNouns[2].romaji, 'Qux');
      expect(properNouns[2].types, [ProperNounType.company]);
    });
  });
}
