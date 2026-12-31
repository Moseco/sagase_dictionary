import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/datamodels/vocabs.dart';
import 'package:sagase_dictionary/src/utils/definition_search_ranking.dart';
import 'package:sagase_dictionary/src/utils/enums.dart';
import 'package:test/test.dart';

void main() {
  group('DefinitionSearchRanker', () {
    const maxFrequencyScore = 1000;
    // Match when only a base form of the search text is the same as the gloss
    const baseFormMatch = 0.82;

    DefinitionSearchRanker ranker(String searchText) =>
        DefinitionSearchRanker(searchText, maxFrequencyScore);

    VocabDefinition definition(
      String text, [
      List<MiscellaneousInfo>? miscInfo,
      List<PartOfSpeech>? pos,
    ]) {
      return VocabDefinition(
        id: 0,
        vocabId: 0,
        definition: text,
        pos: pos,
        miscInfo: miscInfo,
        waseieigo: false,
      );
    }

    Vocab vocab(
      String definitionText, {
      bool common = false,
      int frequencyScore = 0,
      List<PartOfSpeech>? pos,
    }) {
      return Vocab(
        id: 0,
        pos: pos,
        common: common,
        frequencyScore: frequencyScore,
      )..definitions = [definition(definitionText)];
    }

    group('splitGlosses', () {
      test('Lowercase without diacritics', () {
        expect(
          DefinitionSearchRanker.splitGlosses('Café; passé'),
          ['cafe', 'passe'],
        );
      });

      test('Removes parentheticals', () {
        // Including nested ones and ones containing the gloss separator
        expect(
          DefinitionSearchRanker.splitGlosses(
            'dog (Canis (lupus) familiaris); to scoop up (sand; earth) quickly',
          ),
          ['dog', 'to scoop up quickly'],
        );
      });
    });

    group('glossMatch', () {
      test('Exact', () {
        expect(ranker('eat').glossMatch('eat'), 1);
      });

      test('Exact ignoring a leading "to" or article', () {
        for (final gloss in ['to eat', 'a eat', 'an eat', 'the eat']) {
          expect(ranker('eat').glossMatch(gloss), 1);
        }
        expect(ranker('to eat').glossMatch('to eat'), 1);
        expect(ranker('to  eat').glossMatch('to eat'), 1);
        expect(ranker('the eat').glossMatch('eat'), 1);
      });

      test('Searching with "to" prefers verbs', () {
        expect(ranker('to like').glossMatch('like'), closeTo(0.9, 1e-9));
      });

      test('Punctuation not in the search text', () {
        expect(ranker('look').glossMatch('look!'), closeTo(0.9, 1e-9));
        expect(ranker('look!').glossMatch('look!'), 1);
      });

      test('Hyphenated words match with and without the hyphen', () {
        final gloss =
            DefinitionSearchRanker.splitGlosses('part-time job').single;
        expect(ranker('part time job').glossMatch(gloss), 1);
        expect(ranker('part-time job').glossMatch(gloss), 1);
        expect(ranker('part-time job').glossMatch('part time job'), 1);
      });

      test('Ending with a hyphen prefers glosses with the hyphen', () {
        final match = ranker('part-').glossMatch('part-time job');
        expect(match, closeTo(0.65, 1e-9));
        for (final gloss in ['part', 'part time job']) {
          expect(
            ranker('part-').glossMatch(gloss),
            lessThan(match),
            reason: gloss,
          );
        }
      });

      test('Ending with + or # prefers glosses with the symbol', () {
        expect(ranker('c++').glossMatch('c++'), 1);
        for (final text in ['c++', 'c#']) {
          final match = ranker(text).glossMatch('$text language');
          for (final gloss in ['c', 'c language', 'cry']) {
            expect(
              ranker(text).glossMatch(gloss),
              lessThan(match),
              reason: '$text $gloss',
            );
          }
        }
        // Abbreviations are not in the glosses of the whole word
        expect(
          ranker('prof.').glossMatch('professor'),
          ranker('prof').glossMatch('professor'),
        );
      });

      test('Text after a hyphen matches without the hyphen', () {
        for (final text in ['ice-c', 'ice-crea', 'ice-cream']) {
          expect(
            ranker(text).glossMatch('ice cream cone'),
            ranker(text).glossMatch('ice-cream cone'),
            reason: text,
          );
          expect(
            ranker(text).glossMatch('ice cream cone'),
            greaterThan(0.5),
            reason: text,
          );
        }
        // Not a plural of the word before the hyphen
        expect(ranker('ice-s').glossMatch('ice'), 0);
      });

      test('Hyphen that is part of the gloss', () {
        expect(ranker('semi-').glossMatch('semi-'), 1);
        expect(ranker('the semi-').glossMatch('semi-'), 1);
      });

      test('Hyphenated words starting with an article or "to"', () {
        expect(ranker('a-line').glossMatch('a-line'), 1);
        expect(ranker('a-line').glossMatch('line'), 0);
        expect(ranker('line').glossMatch('a-line'), lessThan(0.5));
        expect(ranker('to-go').glossMatch('to-go'), 1);
        expect(ranker('to-go').glossMatch('to go'), 0);
      });

      test('Base form of a hyphenated word', () {
        expect(
            ranker('x-rays').glossMatch('x-ray'), closeTo(baseFormMatch, 1e-9));
        expect(
            ranker('x-rays').glossMatch('x ray'), closeTo(baseFormMatch, 1e-9));
        expect(ranker('x-rays').glossMatch('ray'), 0);
      });

      test('Base form matches less than the word itself', () {
        expect(ranker('wrote').glossMatch('to write'),
            closeTo(baseFormMatch, 1e-9));
        expect(
          ranker('wrote').glossMatch('to write down'),
          closeTo(baseFormMatch * 0.675, 1e-9),
        );
        expect(ranker('running').glossMatch('running'), 1);
      });

      test('Base forms are not partial', () {
        expect(ranker('cats').glossMatch('catch'), 0);
      });

      test('Only a word that is otherwise ignored', () {
        expect(ranker('to').glossMatch('to'), 1);
        expect(ranker('to').glossMatch('to eat'), 0);
      });

      test('Starts with the search text', () {
        expect(ranker('eat').glossMatch('eat out'), closeTo(0.675, 1e-9));
        expect(
          ranker('eat out').glossMatch('to eat out often'),
          closeTo(0.7, 1e-9),
        );
      });

      test('Contains the search text', () {
        expect(ranker('eat').glossMatch('something to eat'),
            closeTo(0.25 + 0.25 / 3, 1e-9));
      });

      test('Verbs that only add "to be" match better than a base form', () {
        for (final verb in ['be', 'get', 'become', 'feel']) {
          expect(
            ranker('surprised').glossMatch('to $verb surprised'),
            closeTo(0.85, 1e-9),
            reason: verb,
          );
        }
        expect(
          ranker('surprised').glossMatch('to surprise'),
          closeTo(baseFormMatch, 1e-9),
        );
        for (final gloss in [
          'to look surprised',
          'to be very surprised',
          'to be surprised at',
        ]) {
          expect(
            ranker('surprised').glossMatch(gloss),
            lessThan(0.5),
            reason: gloss,
          );
        }
        // Not when only the start of the word matches
        expect(ranker('surpris').glossMatch('to be surprised'), lessThan(0.5));
      });

      test('Shorter glosses match better', () {
        expect(
          ranker('eat').glossMatch('eat out'),
          greaterThan(ranker('eat').glossMatch('eat out often')),
        );
      });

      test('Partial last word matches less than a whole word', () {
        expect(ranker('beautif').glossMatch('beautiful'), closeTo(0.8, 1e-9));
        expect(ranker('ice cre').glossMatch('ice cream'), closeTo(0.8, 1e-9));
        expect(
          ranker('beautif').glossMatch('beautiful person'),
          closeTo(0.8 * 0.675, 1e-9),
        );
      });

      test('Prefers a whole word over an earlier partial word', () {
        expect(
          ranker('eat').glossMatch('eating to eat'),
          closeTo(0.8 * 0.65, 1e-9),
        );
        expect(
          ranker('eat').glossMatch('not eating but to eat'),
          closeTo(0.25 + 0.25 / 5, 1e-9),
        );
      });

      test('No match', () {
        expect(ranker('eat').glossMatch('drink'), 0);
        // Only the last word can be partial
        expect(ranker('ea out').glossMatch('eat out'), 0);
        // Not at the start of a word
        expect(ranker('eat').glossMatch('great'), 0);
      });

      test('Only symbols', () {
        expect(ranker('.').glossMatch('.'), 1);
        expect(ranker('.').glossMatch('e.g. this'), 0);
      });
    });

    group('definitionMatch', () {
      test('Later definitions match less', () {
        final match = ranker('eat').definitionMatch([
          definition('to drink'),
          definition('to eat'),
        ]);
        expect(match, closeTo(1 / 1.15, 1e-9));
      });

      test('Later glosses match less up to a limit', () {
        double matchAt(int position) => ranker('eat').definitionMatch([
              definition([...List.filled(position, 'drink'), 'eat'].join('; ')),
            ]);
        expect(matchAt(0), 1);
        expect(matchAt(1), closeTo(0.95, 1e-9));
        expect(matchAt(5), closeTo(0.75, 1e-9));
        expect(matchAt(6), closeTo(0.75, 1e-9));
      });

      test('Uses the best match', () {
        final match = ranker('eat').definitionMatch([
          definition('eat out; to eat'),
          definition('eat'),
        ]);
        expect(match, closeTo(0.95, 1e-9));
      });

      group('Kinds of the search text', () {
        // Popular noun with one definition
        double match(String text, String definitionText) =>
            ranker(text).definitionMatch(
              [definition(definitionText)],
              vocabPos: [PartOfSpeech.noun],
              isPopular: true,
            );

        test('Match better than other glosses containing the search text', () {
          for (final (text, definitionText) in [
            ('station', 'railway station; train station'),
            ('shrine', '(a) Shinto shrine'),
            ('head', 'axe-head; axe head'),
            ('power station', 'nuclear power station'),
          ]) {
            expect(
              match(text, definitionText),
              closeTo(0.85, 1e-9),
              reason: definitionText,
            );
          }
        });

        test('All glosses have to be a kind', () {
          for (final definitionText in [
            'railway station; platform',
            'old railway station',
            'station master',
            'railway stations',
          ]) {
            expect(
              match('station', definitionText),
              lessThan(0.7),
              reason: definitionText,
            );
          }
        });

        test('Not for verbs', () {
          expect(match('home', 'to go home'), lessThan(0.7));
          expect(match('to station', 'railway station'), lessThan(0.7));
        });

        test('Later definitions match less', () {
          final definitions = [definition('stop'), definition('train station')];
          final match = ranker('station').definitionMatch(
            definitions,
            vocabPos: [PartOfSpeech.noun],
            isPopular: true,
          );
          expect(match, closeTo(0.85 / 1.15, 1e-9));
        });

        test('Only popular nouns', () {
          for (final (pos, isPopular) in [
            (PartOfSpeech.expressions, true),
            (PartOfSpeech.noun, false),
          ]) {
            final match = ranker('said').definitionMatch(
              [
                definition('you said; she said', null, [pos])
              ],
              isPopular: isPopular,
            );
            expect(match, lessThan(0.7), reason: '$pos $isPopular');
          }
        });
      });

      test('Uncommon definitions match less', () {
        for (final info in [
          MiscellaneousInfo.archaism,
          MiscellaneousInfo.obsoleteTerm,
          MiscellaneousInfo.rare,
          MiscellaneousInfo.datedTerm,
        ]) {
          expect(
            ranker('eat').definitionMatch([
              definition('eat', [info])
            ]),
            closeTo(0.6, 1e-9),
          );
        }
      });

      test('Vulgar and derogatory definitions match a bit less', () {
        for (final info in [
          MiscellaneousInfo.vulgar,
          MiscellaneousInfo.derogatory,
        ]) {
          final match = ranker('eat').definitionMatch([
            definition('eat', [info])
          ]);
          expect(match, closeTo(0.85, 1e-9));
          expect(
            match,
            greaterThan(
              ranker('eat').definitionMatch([definition('eating')]),
            ),
          );
        }
        expect(
          ranker('eat').definitionMatch([
            definition(
              'eat',
              [MiscellaneousInfo.vulgar, MiscellaneousInfo.archaism],
            )
          ]),
          closeTo(0.6, 1e-9),
        );
      });

      test('Phrases match less', () {
        for (final info in [
          MiscellaneousInfo.proverb,
          MiscellaneousInfo.idiomaticExpression,
          MiscellaneousInfo.yojijukugo,
          MiscellaneousInfo.quotation,
        ]) {
          expect(
            ranker('eat').definitionMatch([
              definition('eat', [info])
            ]),
            closeTo(0.85, 1e-9),
          );
        }
      });

      test('Ignores parentheses in the search text', () {
        for (final text in [
          'dealing (with)',
          'dealing (wi',
          'dealing (',
          '(not) dealing',
          'dealing (with (some) things)',
          'dealing (with (some) thi',
        ]) {
          expect(
            ranker(text).definitionMatch([definition('dealing')]),
            closeTo(0.6, 1e-9),
            reason: text,
          );
        }
      });

      test('Prefers definitions with the same parentheses', () {
        for (final text in ['cricket (game)', 'cricket (ga', 'the cricket (']) {
          expect(
            ranker(text).definitionMatch([definition('Cricket (game)')]),
            1,
            reason: text,
          );
        }
        expect(
          ranker('cricket (game)')
              .definitionMatch([definition('cricket (insect)')]),
          closeTo(0.6, 1e-9),
        );
        // Only applies to the definition without them
        expect(
          ranker('cricket (game)').definitionMatch([
            definition('cricket (insect)'),
            definition('cricket (game)'),
          ]),
          closeTo(1 / 1.15, 1e-9),
        );
      });

      test('Base form with parentheses in the search text', () {
        expect(
          ranker('dealt (with)')
              .definitionMatch([definition('to deal (with)')]),
          closeTo(baseFormMatch * 0.6, 1e-9),
        );
      });

      test('Info of other definitions does not matter', () {
        // Like 可愛い where only the last definition is idiomatic
        final match = ranker('cute').definitionMatch([
          definition('cute'),
          definition('precious', [MiscellaneousInfo.idiomaticExpression]),
        ]);
        expect(match, 1);
      });
    });

    test('hasExactGloss', () {
      for (final (text, gloss) in [
        ('eat', 'eat'),
        ('eat', 'to drink; to eat (food)'),
        ('to eat', 'eat'),
        ('part time', 'part-time'),
        ('-er', '-er'),
        ('eat (food)', 'to eat'),
      ]) {
        expect(
          ranker(text).hasExactGloss(vocab(gloss)),
          isTrue,
          reason: '$text $gloss',
        );
      }
      for (final (text, gloss) in [
        ('eat', 'eating'),
        ('eat', 'to eat out'),
        ('eats', 'to eat'),
        ('eat', 'drink (eat)'),
        ('-er', 'er'),
        ('look', 'look!'),
      ]) {
        expect(
          ranker(text).hasExactGloss(vocab(gloss)),
          isFalse,
          reason: '$text $gloss',
        );
      }
    });

    test('Can check for an exact gloss before and after scoring', () {
      final exact = vocab('to drink; to eat (food)');
      final other = vocab('to eat out');
      final scoredFirst = ranker('eat');
      final exactFirst = ranker('eat');
      for (final (vocab, isExact) in [(exact, isTrue), (other, isFalse)]) {
        final score = scoredFirst.scoreDefinitionMatch(vocab);
        expect(scoredFirst.hasExactGloss(vocab), isExact);
        expect(exactFirst.hasExactGloss(vocab), isExact);
        expect(exactFirst.scoreDefinitionMatch(vocab), score);
      }
    });

    group('Base forms by part of speech', () {
      test('Match nouns and verbs', () {
        for (final pos in [
          PartOfSpeech.noun,
          PartOfSpeech.nounSuffix,
          PartOfSpeech.verbIchidan,
          PartOfSpeech.verbSuru,
          PartOfSpeech.copula,
          PartOfSpeech.counter,
        ]) {
          expect(
            ranker('lights').scoreDefinitionMatch(vocab('light', pos: [pos])),
            closeTo(baseFormMatch, 1e-9),
            reason: pos.name,
          );
        }
      });

      test('Do not match others', () {
        for (final pos in [
          PartOfSpeech.adjectiveI,
          PartOfSpeech.adverb,
          PartOfSpeech.particle,
          PartOfSpeech.pronoun,
        ]) {
          for (final text in ['light', 'fine (light)']) {
            expect(
              ranker('lights').scoreDefinitionMatch(vocab(text, pos: [pos])),
              isNull,
              reason: '$text ${pos.name}',
            );
          }
          expect(
            ranker('lights').scoreDefinitionMatch(vocab('lights', pos: [pos])),
            1,
          );
        }
      });

      test('Match any gloss that is a verb', () {
        expect(
          ranker('made').scoreDefinitionMatch(
            vocab('to make', pos: [PartOfSpeech.expressions]),
          ),
          closeTo(baseFormMatch, 1e-9),
        );
        expect(
          ranker('made').scoreDefinitionMatch(
            vocab('to make', pos: [PartOfSpeech.adverb]),
          ),
          closeTo(baseFormMatch, 1e-9),
        );
      });

      test('Nouns match verb endings lower', () {
        for (final text in ['trained', 'training']) {
          double? score(String gloss, PartOfSpeech pos) =>
              ranker(text).scoreDefinitionMatch(vocab(gloss, pos: [pos]));

          expect(
            score('train', PartOfSpeech.noun),
            closeTo(baseFormMatch * 0.9, 1e-9),
          );
          expect(
            score('to train', PartOfSpeech.expressions),
            closeTo(baseFormMatch, 1e-9),
          );
          expect(
            score('train', PartOfSpeech.verbSuru),
            closeTo(baseFormMatch, 1e-9),
          );
          expect(score(text, PartOfSpeech.noun), 1);
        }
        // だ
        expect(
          ranker('being')
              .scoreDefinitionMatch(vocab('be', pos: [PartOfSpeech.copula])),
          closeTo(baseFormMatch, 1e-9),
        );
        expect(
          ranker('trains')
              .scoreDefinitionMatch(vocab('train', pos: [PartOfSpeech.noun])),
          closeTo(baseFormMatch, 1e-9),
        );
      });

      test('Uses both the vocab and definition', () {
        // Definitions only have the parts of speech that are not shared
        final definitions = [
          definition('light', null, [PartOfSpeech.noun]),
        ];
        expect(
          ranker('lights').definitionMatch(
            definitions,
            vocabPos: [PartOfSpeech.adjectiveNa],
          ),
          closeTo(baseFormMatch, 1e-9),
        );
        expect(
          ranker('lights').definitionMatch(
            [
              definition('light', null, [PartOfSpeech.adverb]),
            ],
            vocabPos: [PartOfSpeech.noun],
          ),
          closeTo(baseFormMatch, 1e-9),
        );
        expect(
          ranker('lights').definitionMatch([
            definition('light', null, [PartOfSpeech.adverb]),
            definition('light', null, [PartOfSpeech.noun]),
          ]),
          closeTo(baseFormMatch / 1.15, 1e-9),
        );
      });
    });

    group('scoreDefinitionMatch', () {
      test('Has a minimum when only matching inside of parentheses', () {
        expect(
          ranker('with stand')
              .scoreDefinitionMatch(vocab('photo frame (with stand)')),
          closeTo(0.1, 1e-9),
        );
        expect(
          ranker('stands').scoreDefinitionMatch(vocab('frame (with stand)')),
          closeTo(0.1, 1e-9),
        );
      });

      test('Words that are apart score lower than any match', () {
        final apart = ranker('on time').scoreDefinitionMatch(vocab(
          'on; time',
          common: true,
          frequencyScore: maxFrequencyScore,
        ))!;
        for (final definition in [
          'the state of being on time',
          'punctual (on time)',
        ]) {
          expect(
            ranker('on time').scoreDefinitionMatch(vocab(definition)),
            greaterThan(apart),
          );
        }
      });

      test('Words that are apart prefer a whole last word', () {
        double score(String text, {bool popular = false}) =>
            ranker('time on').scoreDefinitionMatch(vocab(
              text,
              common: popular,
              frequencyScore: popular ? maxFrequencyScore : 0,
            ))!;
        for (final text in ['on; time', 'on-going time', 'time (is on)']) {
          expect(
            score(text),
            greaterThan(score('only time', popular: true)),
            reason: text,
          );
        }
        // Still below any match
        expect(
          score('on; time', popular: true),
          lessThan(score('the time on a clock')),
        );
      });

      test('Only parentheses in the search text', () {
        expect(
          ranker('(with stand)')
              .scoreDefinitionMatch(vocab('photo frame (with stand)')),
          closeTo(0.1, 1e-9),
        );
        expect(
          ranker('(with').scoreDefinitionMatch(vocab('with')),
          closeTo(0.9, 1e-9),
        );
      });

      test('Vocab found by the text in parentheses is kept', () {
        // The words are "s)he" as only the ends are cleaned
        expect(
          ranker('(s)he').scoreDefinitionMatch(vocab('pronoun (as in (s)he)')),
          closeTo(0.1, 1e-9),
        );
        expect(
          ranker('goods (items)').scoreDefinitionMatch(
            vocab('good items', pos: [PartOfSpeech.adjectiveI]),
          ),
          isNotNull,
        );
        // Only "the" is left without the parentheses
        expect(
          ranker('the (dog)').scoreDefinitionMatch(vocab('guide dog')),
          closeTo(0.1, 1e-9),
        );
      });

      test('Only symbols', () {
        expect(ranker('.').scoreDefinitionMatch(vocab('e.g. this')), -1);
      });

      test('Common vocab score higher', () {
        expect(
          ranker('eat').scoreDefinitionMatch(vocab('eat', common: true)),
          closeTo(1.05, 1e-9),
        );
      });

      test('Frequent vocab score higher', () {
        double score(int frequencyScore) => ranker('eat').scoreDefinitionMatch(
              vocab('eat', frequencyScore: frequencyScore),
            )!;
        expect(score(0), 1);
        expect(score(maxFrequencyScore), closeTo(1.4, 1e-9));
        expect(score(900), greaterThan(score(500)));
        expect(score(500), greaterThan(score(1)));
      });

      test('No frequency data in the dictionary', () {
        final score =
            DefinitionSearchRanker('eat', 0).scoreDefinitionMatch(vocab('eat'));
        expect(score, 1);
      });
    });

    test('isPopular', () {
      final ranker = DefinitionSearchRanker('eat', 100000);
      expect(ranker.isPopular(vocab('eat', frequencyScore: 100000)), isTrue);
      expect(ranker.isPopular(vocab('eat', frequencyScore: 80001)), isTrue);
      expect(ranker.isPopular(vocab('eat', frequencyScore: 80000)), isFalse);
      // No frequency data
      expect(DefinitionSearchRanker('eat', 0).isPopular(vocab('eat')), isFalse);
    });

    test('scoreReadingMatch is between a whole and partial definition match',
        () {
      final reading =
          ranker('go').scoreReadingMatch(vocab('five'), mainReading: true);
      final otherReading =
          ranker('go').scoreReadingMatch(vocab('five'), mainReading: false);
      final shortenedReading = ranker('go')
          .scoreReadingMatch(vocab('five'), mainReading: true, shortened: true);
      expect(
          reading, lessThan(ranker('go').scoreDefinitionMatch(vocab('go'))!));
      expect(otherReading, lessThan(reading));
      expect(shortenedReading, lessThan(otherReading));
      expect(
        otherReading,
        greaterThan(ranker('go').scoreDefinitionMatch(vocab('goat'))!),
      );
    });

    test('scorePartialReadingMatch is below definitions unless popular', () {
      final definitionScore = ranker('go').scoreDefinitionMatch(vocab('goat'))!;
      expect(
        ranker('go').scorePartialReadingMatch(vocab('rice')),
        lessThan(definitionScore),
      );
      expect(
        ranker('go').scorePartialReadingMatch(
          vocab('rice', frequencyScore: maxFrequencyScore),
        ),
        greaterThan(definitionScore),
      );
    });
  });
}
