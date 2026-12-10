import 'package:sagase_dictionary/src/datamodels/flashcard_sets.dart';
import 'package:test/test.dart';

void main() {
  group('FlashcardSetReportTest', () {
    test('toBackupJson and fromBackupJson', () {
      final flashcardSetReport = FlashcardSetReport(
        id: 1,
        flashcardSetId: 2,
        date: 3,
        dueFlashcardsCompleted: 4,
        dueFlashcardsGotWrong: 5,
        newFlashcardsCompleted: 6,
      );

      final importedFlashcardSetReport =
          FlashcardSetReport.fromBackupJson(flashcardSetReport.toBackupJson());

      expect(importedFlashcardSetReport.id, 1);
      expect(importedFlashcardSetReport.flashcardSetId, 2);
      expect(importedFlashcardSetReport.date, 3);
      expect(importedFlashcardSetReport.dueFlashcardsCompleted, 4);
      expect(importedFlashcardSetReport.dueFlashcardsGotWrong, 5);
      expect(importedFlashcardSetReport.newFlashcardsCompleted, 6);
    });
  });
}
