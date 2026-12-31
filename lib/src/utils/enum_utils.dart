import 'package:sagase_dictionary/src/utils/enums.dart';

extension PartOfSpeechExtension on PartOfSpeech {
  bool isNoun() =>
      index >= PartOfSpeech.noun.index &&
      index <= PartOfSpeech.nounTemporal.index;

  bool isVerb() =>
      index >= PartOfSpeech.verb.index &&
      index <= PartOfSpeech.verbIchidanZuru.index;
}
