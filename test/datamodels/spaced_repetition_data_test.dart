import 'dart:convert';

import 'package:sagase_dictionary/src/datamodels/spaced_repetition_datas.dart';
import 'package:sagase_dictionary/src/utils/constants.dart';
import 'package:sagase_dictionary/src/utils/enums.dart';
import 'package:test/test.dart';

void main() {
  group('SpacedRepetitionDataTest', () {
    test('toBackupJson and fromBackupJson', () {
      final data = SpacedRepetitionData(
        itemId: 1,
        itemType: DictionaryItemType.vocab,
        frontType: FrontType.japanese,
        interval: 1,
        repetitions: 2,
        easeFactor: 3,
        dueDate: 2022,
        totalAnswers: 5,
        totalWrongAnswers: 4,
      );

      // Backup and import
      final newData =
          SpacedRepetitionData.fromBackupJson(jsonDecode(data.toBackupJson()));

      expect(newData.itemId, 1);
      expect(newData.itemType, DictionaryItemType.vocab);
      expect(newData.frontType, FrontType.japanese);
      expect(newData.interval, 1);
      expect(newData.repetitions, 2);
      expect(newData.easeFactor, 3);
      expect(newData.dueDate, 2022);
      expect(newData.totalAnswers, 5);
      expect(newData.totalWrongAnswers, 4);
    });

    group('fromBackupJsonOld', () {
      test('Vocab', () {
        final newData = SpacedRepetitionData.fromBackupJsonOld(
          {
            SagaseDictionaryConstants.backupSpacedRepetitionDataInterval: 1,
            SagaseDictionaryConstants.backupSpacedRepetitionDataRepetitions: 2,
            SagaseDictionaryConstants.backupSpacedRepetitionDataEaseFactor: 3.0,
            SagaseDictionaryConstants.backupSpacedRepetitionDataDueDate: 2022,
            SagaseDictionaryConstants.backupSpacedRepetitionDataTotalAnswers: 5,
            SagaseDictionaryConstants
                .backupSpacedRepetitionDataTotalWrongAnswers: 4,
          },
          1,
          DictionaryItemType.vocab,
          FrontType.japanese,
        );

        expect(newData.itemId, 1);
        expect(newData.itemType, DictionaryItemType.vocab);
        expect(newData.frontType, FrontType.japanese);
        expect(newData.interval, 1);
        expect(newData.repetitions, 2);
        expect(newData.easeFactor, 3);
        expect(newData.dueDate, 2022);
        expect(newData.totalAnswers, 5);
        expect(newData.totalWrongAnswers, 4);
      });

      test('Kanji', () {
        final newData = SpacedRepetitionData.fromBackupJsonOld(
          {
            SagaseDictionaryConstants.backupSpacedRepetitionDataInterval: 1,
            SagaseDictionaryConstants.backupSpacedRepetitionDataRepetitions: 2,
            SagaseDictionaryConstants.backupSpacedRepetitionDataEaseFactor: 3.0,
            SagaseDictionaryConstants.backupSpacedRepetitionDataDueDate: 2022,
            SagaseDictionaryConstants.backupSpacedRepetitionDataTotalAnswers: 5,
            SagaseDictionaryConstants
                .backupSpacedRepetitionDataTotalWrongAnswers: 4,
          },
          1,
          DictionaryItemType.kanji,
          FrontType.japanese,
        );

        expect(newData.itemId, 1);
        expect(newData.itemType, DictionaryItemType.kanji);
        expect(newData.frontType, FrontType.japanese);
        expect(newData.interval, 1);
        expect(newData.repetitions, 2);
        expect(newData.easeFactor, 3);
        expect(newData.dueDate, 2022);
        expect(newData.totalAnswers, 5);
        expect(newData.totalWrongAnswers, 4);
      });
    });
  });
}
