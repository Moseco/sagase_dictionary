import 'package:drift/drift.dart';
import 'package:drift/extensions/json1.dart';
import 'package:kana_kit/kana_kit.dart';
import 'package:sagase_dictionary/src/database.dart';
import 'package:sagase_dictionary/src/datamodels/vocab/vocab_notes.dart';
import 'package:sagase_dictionary/src/datamodels/vocabs.dart';
import 'package:sagase_dictionary/src/utils/dao_utils.dart';
import 'package:sagase_dictionary/src/utils/definition_search_ranking.dart';
import 'package:sagase_dictionary/src/utils/english_word_forms.dart';
import 'package:sagase_dictionary/src/utils/enums.dart';
import 'package:sagase_dictionary/src/utils/romaji_long_vowels.dart';
import 'package:sagase_dictionary/src/utils/string_utils.dart';

part 'vocabs_dao.g.dart';

typedef _ScoredVocab = ({Vocab vocab, double score});
// The parts are the words of the search text that it consists of
typedef _HyphenatedWord = ({String text, Set<String> parts, bool hasLastWord});

@DriftAccessor(tables: [Vocabs, VocabWritings, VocabReadings, VocabDefinitions])
class VocabsDao extends DatabaseAccessor<AppDatabase> with _$VocabsDaoMixin {
  // Definitions are unlikely to match longer text, such as a pasted sentence
  static const _maxHyphenSearchWords = 20;
  // Popular vocab that match a base form or the start of a word can score higher than a definition that
  // is exactly the search text, so the first of those is moved up to this position
  static const _lowestExactMatchPosition = 5;
  // Also for the best readings that are exactly the search text, as many definitions can score higher if the
  // search text is also English, such as "take" for 竹. The second one is moved up to the next position.
  static const _lowestReadingPosition = 4;
  static const _maxMovedReadings = 2;
  // Vocab using a kanji that are not common are sorted as if their frequency rank was this many times lower.
  // Always having common vocab first would put frequent ones, such as 気になる, after hundreds of others.
  static const _uncommonRankFactor = 3;

  final _kanaKit = const KanaKit().copyWithConfig(passRomaji: true);

  // Cached as getting it requires reading all vocab
  int? _maxFrequencyScore;

  VocabsDao(super.db);

  Future<Vocab> get(int id, {FrontType? frontType}) async {
    final baseQuery = db.select(db.vocabs)
      ..where((vocab) => vocab.id.equals(id));

    late Vocab vocab;
    if (frontType == null) {
      // Get vocab only
      vocab = await baseQuery.getSingle();
    } else {
      // If front type is given get that spaced repetition data too
      vocab = await baseQuery
          .join([
            leftOuterJoin(
                db.spacedRepetitionDatas,
                Expression.and([
                  db.spacedRepetitionDatas.itemId.equals(id),
                  db.spacedRepetitionDatas.itemType
                      .equals(DictionaryItemType.vocab.index),
                  db.spacedRepetitionDatas.frontType.equals(frontType.index),
                ]))
          ])
          .map(
            (row) => row.readTable(db.vocabs)
              ..spacedRepetitionData =
                  row.readTableOrNull(db.spacedRepetitionDatas),
          )
          .getSingle();
    }

    final writings = await (db.select(db.vocabWritings)
          ..where((writing) => writing.vocabId.equals(vocab.id))
          ..orderBy([(writing) => OrderingTerm.asc(writing.id)]))
        .get();

    final readings = await (db.select(db.vocabReadings)
          ..where((reading) => reading.vocabId.equals(vocab.id))
          ..orderBy([(reading) => OrderingTerm.asc(reading.id)]))
        .get();

    final definitions = await (db.select(db.vocabDefinitions)
          ..where((definition) => definition.vocabId.equals(vocab.id))
          ..orderBy([(definition) => OrderingTerm.asc(definition.id)]))
        .get();

    final note = await getNote(vocab.id);

    return vocab
      ..writings = writings.isEmpty ? null : writings
      ..readings = readings
      ..definitions = definitions
      ..note = note?.note;
  }

  Future<List<Vocab>> getAll(List<int> idList, {FrontType? frontType}) async {
    if (idList.isEmpty) return [];

    final baseQuery = db.select(db.vocabs)
      ..where((vocab) => vocab.id.isIn(idList));

    final Map<int, Vocab> vocabMap;
    if (frontType == null) {
      // Get vocab only
      vocabMap = {for (var vocab in (await baseQuery.get())) vocab.id: vocab};
    } else {
      // If front type is given get that spaced repetition data too
      final query = baseQuery.join([
        leftOuterJoin(
            db.spacedRepetitionDatas,
            Expression.and([
              db.spacedRepetitionDatas.itemId.equalsExp(db.vocabs.id),
              db.spacedRepetitionDatas.itemType
                  .equals(DictionaryItemType.vocab.index),
              db.spacedRepetitionDatas.frontType.equals(frontType.index),
            ]))
      ]).map(
        (row) => row.readTable(db.vocabs)
          ..spacedRepetitionData =
              row.readTableOrNull(db.spacedRepetitionDatas),
      );

      vocabMap = {for (var vocab in (await query.get())) vocab.id: vocab};
    }

    final writings = await (db.select(db.vocabWritings)
          ..where((writing) => writing.vocabId.isIn(idList))
          ..orderBy([(writing) => OrderingTerm.asc(writing.id)]))
        .get();

    // Start loading readings while processing writings
    final readingsFuture = (db.select(db.vocabReadings)
          ..where((reading) => reading.vocabId.isIn(idList))
          ..orderBy([(reading) => OrderingTerm.asc(reading.id)]))
        .get();

    groupRowsById(writings, (writing) => writing.vocabId, (id, rows) {
      vocabMap[id]?.writings = rows;
    });

    final readings = await readingsFuture;
    // Start loading definitions while processing readings
    final definitionFuture = (db.select(db.vocabDefinitions)
          ..where((definition) => definition.vocabId.isIn(idList))
          ..orderBy([(definition) => OrderingTerm.asc(definition.id)]))
        .get();

    groupRowsById(readings, (reading) => reading.vocabId, (id, rows) {
      vocabMap[id]?.readings = rows;
    });

    final definitions = await definitionFuture;
    // Start loading notes while processing definitions
    final noteFuture =
        (db.select(db.vocabNotes)..where((note) => note.id.isIn(idList))).get();

    groupRowsById(definitions, (definition) => definition.vocabId, (id, rows) {
      vocabMap[id]?.definitions = rows;
    });

    final notes = await noteFuture;
    for (final note in notes) {
      vocabMap[note.id]?.note = note.note;
    }

    // Put the results in the same order as the input
    List<Vocab> vocabList = [];
    for (final id in idList) {
      final vocab = vocabMap[id];
      if (vocab != null) vocabList.add(vocab);
    }

    return vocabList;
  }

  Future<List<Vocab>> _getAllFromBase(List<Vocab> vocabList) async {
    if (vocabList.isEmpty) return vocabList;

    final vocabMap = {for (var vocab in vocabList) vocab.id: vocab};

    final writings = await (db.select(db.vocabWritings)
          ..where((writing) => writing.vocabId.isIn(vocabMap.keys))
          ..orderBy([(writing) => OrderingTerm.asc(writing.id)]))
        .get();

    // Start loading readings while processing writings
    final readingsFuture = (db.select(db.vocabReadings)
          ..where((reading) => reading.vocabId.isIn(vocabMap.keys))
          ..orderBy([(reading) => OrderingTerm.asc(reading.id)]))
        .get();

    groupRowsById(writings, (writing) => writing.vocabId, (id, rows) {
      vocabMap[id]!.writings = rows;
    });

    final readings = await readingsFuture;
    // Start loading definitions while processing readings
    final definitionFuture = (db.select(db.vocabDefinitions)
          ..where((definition) => definition.vocabId.isIn(vocabMap.keys))
          ..orderBy([(definition) => OrderingTerm.asc(definition.id)]))
        .get();

    groupRowsById(readings, (reading) => reading.vocabId, (id, rows) {
      vocabMap[id]!.readings = rows;
    });

    final definitions = await definitionFuture;
    // Start loading notes while processing definitions
    final noteFuture = (db.select(db.vocabNotes)
          ..where((note) => note.id.isIn(vocabMap.keys)))
        .get();

    groupRowsById(definitions, (definition) => definition.vocabId, (id, rows) {
      vocabMap[id]!.definitions = rows;
    });

    final notes = await noteFuture;
    for (final note in notes) {
      vocabMap[note.id]!.note = note.note;
    }

    return vocabList;
  }

  Future<List<Vocab>> validateAll(List<int> idList) async {
    if (idList.isEmpty) return [];

    final vocabMap = {
      for (var vocab in (await (db.select(db.vocabs)
            ..where((row) => row.id.isIn(idList)))
          .get()))
        vocab.id: vocab
    };

    // Put the results in the same order as the input
    List<Vocab> vocabList = [];
    for (final id in idList) {
      final vocab = vocabMap[id];
      if (vocab != null) vocabList.add(vocab);
    }

    return vocabList;
  }

  Future<List<Vocab>> getByWriting(String text) async {
    final matchingWriting = Subquery(
      db.select(db.vocabWritings)
        ..where((writing) => Expression.or([
              writing.writing.equals(text),
              writing.writingSearchForm.equals(
                  _kanaKit.toHiragana(text.toLowerCase().romajiToHalfWidth())),
            ])),
      'matching_writing',
    );

    final primaryPair = matchingWriting.ref(db.vocabWritings.primaryPair);
    final primaryPairRanks = _primaryPairRanks(
      primaryPair,
      primaryPair & matchingWriting.ref(db.vocabWritings.writing).equals(text),
    );
    final query = db.select(db.vocabs).join([
      innerJoin(
        matchingWriting,
        matchingWriting.ref(db.vocabWritings.vocabId).equalsExp(db.vocabs.id),
        useColumns: false,
      ),
    ])
      ..addColumns(primaryPairRanks)
      ..orderBy([
        ...primaryPairRanks.map(OrderingTerm.desc),
        OrderingTerm.desc(db.vocabs.common),
        OrderingTerm.desc(db.vocabs.frequencyScore),
      ])
      ..groupBy([db.vocabs.id]);

    final baseList = await query.map((row) => row.readTable(db.vocabs)).get();

    return _getAllFromBase(baseList);
  }

  Future<List<Vocab>> getByReading(String text) async {
    final matchingReading = Subquery(
      db.select(db.vocabReadings)
        ..where((reading) => Expression.or([
              reading.reading.equals(text),
              reading.readingSearchForm.equals(_kanaKit.toHiragana(text)),
            ])),
      'matching_reading',
    );

    final mainReading = _isMainReading(matchingReading);
    final primaryPairRanks = _primaryPairRanks(
      mainReading,
      mainReading & matchingReading.ref(db.vocabReadings.reading).equals(text),
    );
    final query = db.select(db.vocabs).join([
      innerJoin(
        matchingReading,
        matchingReading.ref(db.vocabReadings.vocabId).equalsExp(db.vocabs.id),
        useColumns: false,
      ),
    ])
      ..addColumns(primaryPairRanks)
      ..orderBy([
        ...primaryPairRanks.map(OrderingTerm.desc),
        OrderingTerm.desc(db.vocabs.common),
        OrderingTerm.desc(db.vocabs.frequencyScore),
      ])
      ..groupBy([db.vocabs.id]);

    final baseList = await query.map((row) => row.readTable(db.vocabs)).get();

    return _getAllFromBase(baseList);
  }

  Future<List<Vocab>> getByWritingAndReading(
    String writingText,
    String readingText,
  ) async {
    final matchWriting = Subquery(
      db.select(db.vocabWritings)
        ..where((writing) => Expression.or([
              writing.writing.equals(writingText),
              writing.writingSearchForm.equals(_kanaKit
                  .toHiragana(writingText.toLowerCase().romajiToHalfWidth())),
            ])),
      'match_writing',
    );

    final matchReading = Subquery(
      db.select(db.vocabReadings)
        ..where((reading) => Expression.or([
              reading.reading.equals(readingText),
              reading.readingSearchForm
                  .equals(_kanaKit.toHiragana(readingText)),
            ])),
      'match_reading',
    );

    final primaryPairWriting = matchWriting.ref(db.vocabWritings.primaryPair);
    final primaryPairReading = _isMainReading(matchReading);
    final primaryPairRanks = _primaryPairRanks(
      primaryPairWriting | primaryPairReading,
      (primaryPairWriting &
              matchWriting.ref(db.vocabWritings.writing).equals(writingText)) |
          (primaryPairReading &
              matchReading.ref(db.vocabReadings.reading).equals(readingText)),
    );
    final query = db.select(db.vocabs).join([
      innerJoin(
        matchWriting,
        matchWriting.ref(db.vocabWritings.vocabId).equalsExp(db.vocabs.id),
        useColumns: false,
      ),
      innerJoin(
        matchReading,
        matchReading.ref(db.vocabReadings.vocabId).equalsExp(db.vocabs.id),
        useColumns: false,
      ),
    ])
      ..addColumns(primaryPairRanks)
      ..orderBy([
        ...primaryPairRanks.map(OrderingTerm.desc),
        OrderingTerm.desc(db.vocabs.common),
        OrderingTerm.desc(db.vocabs.frequencyScore),
      ])
      ..groupBy([db.vocabs.id]);

    final baseList = await query.map((row) => row.readTable(db.vocabs)).get();

    return _getAllFromBase(baseList);
  }

  Future<List<Vocab>> getUsingKanji(String kanji, {int? limit}) async {
    final maxFrequencyScore = await _getMaxFrequencyScore();

    final matchingWritings = db.selectOnly(db.vocabWritings)
      ..addColumns([db.vocabWritings.vocabId])
      ..where(db.vocabWritings.writing.contains(kanji));

    final query = db.select(db.vocabs)
      ..where((vocab) => vocab.id.isInQuery(matchingWritings))
      ..orderBy([
        (vocab) =>
            OrderingTerm.asc(_kanjiUseRank(vocab, kanji, maxFrequencyScore)),
        (vocab) =>
            OrderingTerm.asc(_weightedFrequencyRank(vocab, maxFrequencyScore)),
        (vocab) => OrderingTerm.asc(vocab.id),
      ]);
    if (limit != null) query.limit(limit);

    return _getAllFromBase(await query.get());
  }

  Expression<int> _weightedFrequencyRank(
    $VocabsTable vocab,
    int maxFrequencyScore,
  ) {
    final frequencyRank =
        Constant(maxFrequencyScore + 1) - vocab.frequencyScore;
    return frequencyRank *
        vocab.common.caseMatch<int>(
          when: {const Constant(true): const Constant(1)},
          orElse: const Constant(_uncommonRankFactor),
        );
  }

  // Ranks vocab whose first writing is the kanji before those whose first writing contains it, then those
  // where only another writing does
  // Kanji such as 私 are the first writing of many rare vocab that would fill the start of the list, so only
  // common ones and the most frequent one go before those containing it
  // Search-only writings are not shown so vocab with the kanji only in those go last
  Expression<int> _kanjiUseRank(
    $VocabsTable vocab,
    String kanji,
    int maxFrequencyScore,
  ) {
    final firstWriting = _firstRegularWriting(vocab);

    final kanjiVocab = db.alias(db.vocabs, 'kanji_vocab');
    final kanjiWritings = db.selectOnly(db.vocabWritings)
      ..addColumns([db.vocabWritings.vocabId])
      ..where(db.vocabWritings.writing.equals(kanji));
    final mostFrequentId = subqueryExpression<int>(
      db.selectOnly(kanjiVocab)
        ..addColumns([kanjiVocab.id])
        ..where(kanjiVocab.id.isInQuery(kanjiWritings) &
            _firstRegularWriting(kanjiVocab).equals(kanji))
        ..orderBy([
          OrderingTerm.asc(
              _weightedFrequencyRank(kanjiVocab, maxFrequencyScore)),
          OrderingTerm.asc(kanjiVocab.id),
        ])
        ..limit(1),
    );

    final writing = db.alias(db.vocabWritings, 'regular_writing');

    return CaseWhenExpression<int>(
      cases: [
        CaseWhen(
          firstWriting.equals(kanji) &
              (vocab.common | vocab.id.equalsExp(mostFrequentId)),
          then: const Constant(0),
        ),
        CaseWhen(firstWriting.contains(kanji), then: const Constant(1)),
        CaseWhen(
          existsQuery(
            _selectRegularWritings(writing, vocab)
              ..where(writing.writing.contains(kanji)),
          ),
          then: const Constant(2),
        ),
      ],
      orElse: const Constant(3),
    );
  }

  // Writings are inserted in order so the first one has the lowest id
  Expression<String> _firstRegularWriting($VocabsTable vocab) {
    final writing = db.alias(db.vocabWritings, 'regular_writing');
    return subqueryExpression<String>(
      _selectRegularWritings(writing, vocab)
        ..orderBy([OrderingTerm.asc(writing.id)])
        ..limit(1),
    );
  }

  JoinedSelectStatement _selectRegularWritings(
    $VocabWritingsTable writing,
    $VocabsTable vocab,
  ) {
    final info = writing.info.jsonEach(db);
    final isSearchOnlyForm = db.selectOnly(info)
      ..addColumns([info.value])
      ..where(
          info.value.dartCast<int>().equals(WritingInfo.searchOnlyForm.index));

    return db.selectOnly(writing)
      ..addColumns([writing.writing])
      ..where(writing.vocabId.equalsExp(vocab.id) &
          notExistsQuery(isSearchOnlyForm));
  }

  Future<List<Vocab>> search(String text) async {
    String cleanedText = text.cleanSearchText();

    if (cleanedText.isEmpty) return [];

    if (_kanaKit.isRomaji(cleanedText)) {
      // Romaji
      final splits = cleanedText.splitWords();
      if (splits.isEmpty) splits.add(cleanedText);

      final ranker = DefinitionSearchRanker(
        cleanedText,
        await _getMaxFrequencyScore(),
      );

      if (splits.length > 1) {
        // Search by definition
        return _sortByScore(await _searchByDefinition(splits, ranker), ranker);
      } else {
        // Search by romaji reading and definition

        // Search by definition
        final definitionResults = await _searchByDefinition(splits, ranker);

        // Search by romaji reading
        final romaji = cleanedText.normalizeRomaji();
        final searchReading = Subquery(
          db.select(db.vocabReadings)
            ..where((reading) => Expression.or([
                  reading.readingRomaji.like('$romaji%'),
                  reading.readingRomajiSimplified.like('$romaji%'),
                ])),
          'search_reading',
        );

        final minReadingRomajiLength =
            searchReading.ref(db.vocabReadings.readingRomaji).length.min();
        final shortestMatchRank = _shortestMatchRank(
          searchReading.ref(db.vocabReadings.readingRomaji).length,
          _isMainReading(searchReading),
        );
        final query = db.select(db.vocabs).join([
          innerJoin(
            searchReading,
            searchReading.ref(db.vocabReadings.vocabId).equalsExp(db.vocabs.id),
            useColumns: false,
          ),
        ])
          ..addColumns([minReadingRomajiLength, shortestMatchRank])
          ..orderBy([
            OrderingTerm.asc(shortestMatchRank),
            OrderingTerm.desc(db.vocabs.common),
            OrderingTerm.desc(db.vocabs.frequencyScore),
          ])
          ..groupBy([db.vocabs.id])
          ..limit(1000);

        final rows = await query.get();
        List<_ScoredVocab> readingResults = [];
        List<Vocab> exactReadings = [];
        for (final row in rows) {
          final vocab = row.readTable(db.vocabs);
          final double score;
          if (row.read(minReadingRomajiLength) == romaji.length) {
            // The rank is only below length * 3 if a main reading matched
            final mainReading =
                row.read(shortestMatchRank)! < romaji.length * 3;
            score = ranker.scoreReadingMatch(vocab, mainReading: mainReading);
            if (mainReading) exactReadings.add(vocab);
          } else {
            // Starts with the search text or only matches when simplified
            score = ranker.scorePartialReadingMatch(vocab);
          }
          readingResults.add((vocab: vocab, score: score));
        }

        await _getAllFromBase([
          for (final match in readingResults) match.vocab,
        ]);

        final shortenedResults = await _searchByShortenedRomaji(romaji, ranker);

        final Map<int, _ScoredVocab> bestMatches = {};
        for (final match
            in shortenedResults + readingResults + definitionResults) {
          final current = bestMatches[match.vocab.id];
          if (current == null || match.score > current.score) {
            bestMatches[match.vocab.id] = match;
          }
        }

        return _sortByScore(
          bestMatches.values.toList(),
          ranker,
          // The query has common and frequent vocab first
          movedReadings: exactReadings
              .take(_maxMovedReadings)
              .where(ranker.isPopular)
              .toList(),
        );
      }
    } else {
      // Japanese text
      final kanaText = cleanedText.replaceAll('*', '').expandIterationMarks();
      final searchByReading =
          kanaText.isIterationMarks() || _kanaKit.isKana(kanaText);
      cleanedText = cleanedText.replaceAll('*', '_');
      final expandedText = cleanedText.expandIterationMarks();

      if (searchByReading) {
        // Search by reading
        final queryText = _kanaKit.toHiragana('$expandedText%');
        final searchReading = Subquery(
          db.select(db.vocabReadings)
            ..where((reading) => Expression.or([
                  reading.reading.like(queryText),
                  reading.readingSearchForm.like(queryText),
                ])),
          'search_reading',
        );

        final mainReading = _isMainReading(searchReading);
        final shortestMatchRank = _shortestMatchRank(
          searchReading.ref(db.vocabReadings.reading).length,
          mainReading,
          exactMainForm: mainReading &
              searchReading.ref(db.vocabReadings.reading).equals(cleanedText),
        );
        final query = db.select(db.vocabs).join([
          innerJoin(
            searchReading,
            searchReading.ref(db.vocabReadings.vocabId).equalsExp(db.vocabs.id),
            useColumns: false,
          ),
        ])
          ..addColumns([shortestMatchRank])
          ..orderBy([
            OrderingTerm.asc(shortestMatchRank),
            OrderingTerm.desc(db.vocabs.common),
            OrderingTerm.desc(db.vocabs.frequencyScore),
          ])
          ..groupBy([db.vocabs.id])
          ..limit(1000);

        final baseList =
            await query.map((row) => row.readTable(db.vocabs)).get();

        return _getAllFromBase(baseList);
      } else {
        // Search by writing
        final queryText = _kanaKit
            .toHiragana('$expandedText%'.toLowerCase().romajiToHalfWidth());
        final searchWriting = Subquery(
          db.select(db.vocabWritings)
            ..where((writing) => Expression.or([
                  writing.writing.like(queryText),
                  writing.writingSearchForm.like(queryText),
                ])),
          'search_writing',
        );

        final primaryWriting = searchWriting.ref(db.vocabWritings.primaryPair);
        final shortestMatchRank = _shortestMatchRank(
          searchWriting.ref(db.vocabWritings.writing).length,
          primaryWriting,
          exactMainForm: primaryWriting &
              searchWriting.ref(db.vocabWritings.writing).equals(cleanedText),
        );
        final query = db.select(db.vocabs).join([
          innerJoin(
            searchWriting,
            searchWriting.ref(db.vocabWritings.vocabId).equalsExp(db.vocabs.id),
            useColumns: false,
          ),
        ])
          ..addColumns([shortestMatchRank])
          ..orderBy([
            OrderingTerm.asc(shortestMatchRank),
            OrderingTerm.desc(db.vocabs.common),
            OrderingTerm.desc(db.vocabs.frequencyScore),
          ])
          ..groupBy([db.vocabs.id])
          ..limit(1000);

        final baseList =
            await query.map((row) => row.readTable(db.vocabs)).get();

        return _getAllFromBase(baseList);
      }
    }
  }

  // Ranks vocab with a primary form matching the text as given first, then vocab
  // with a primary form only matching through the search form (バレエ has the same search form as バレー)
  // Aggregated because a bare column would come from an arbitrary matching row
  List<Expression<bool>> _primaryPairRanks(
    Expression<bool> primaryPair,
    Expression<bool> exactPrimaryPair,
  ) {
    return [exactPrimaryPair.max(), primaryPair.max()];
  }

  // A reading counts as a main form if it is in the primary pair or is the first reading
  // They differ with re_nokanji or re_restr (鯵 has the primary pair 鯵/あじ but its first reading is アジ)
  // Readings are inserted in order so the first one has the lowest id
  Expression<bool> _isMainReading(Subquery<VocabReading> matchingReading) {
    final firstReading = db.alias(db.vocabReadings, 'first_reading');
    final firstReadingId = subqueryExpression<int>(
      selectOnly(firstReading)
        ..addColumns([firstReading.id.min()])
        ..where(firstReading.vocabId
            .equalsExp(matchingReading.ref(db.vocabReadings.vocabId))),
    );
    return matchingReading.ref(db.vocabReadings.primaryPair) |
        matchingReading.ref(db.vocabReadings.id).equalsExp(firstReadingId);
  }

  // Ranks vocab by their shortest match, then by whether one of those shortest matches is a main form
  // matching the text as given, then by whether one is a main form only matching through the search form
  // (searching アジ ranks 鯵 with its first reading アジ above 味 with its primary reading あじ)
  // length * 3 - mainForm - exactMainForm keeps length as the main sort with the forms as tie breakers
  // Aggregated because a bare column would come from an arbitrary matching row
  Expression<int> _shortestMatchRank(
    Expression<int> length,
    Expression<bool> mainForm, {
    Expression<bool> exactMainForm = const Constant(false),
  }) {
    return (length * const Constant(3) -
            mainForm.dartCast<int>() -
            exactMainForm.dartCast<int>())
        .min();
  }

  // Finds vocab with a reading that the text is when typed without long vowels, such as "koko" for こうこう
  // Results are not sorted by score
  Future<List<_ScoredVocab>> _searchByShortenedRomaji(
    String text,
    DefinitionSearchRanker ranker,
  ) async {
    final spellings = longVowelSpellings(text);
    if (spellings.isEmpty) return [];

    final query = db.select(db.vocabs).join([
      innerJoin(
        db.vocabReadings,
        db.vocabReadings.vocabId.equalsExp(db.vocabs.id),
        useColumns: false,
      ),
    ])
      ..where(db.vocabReadings.readingRomaji.isIn(spellings))
      ..groupBy([db.vocabs.id]);
    final vocabList = await _getAllFromBase(
      await query.map((row) => row.readTable(db.vocabs)).get(),
    );

    List<_ScoredVocab> matches = [];
    for (final vocab in vocabList) {
      final isGodanUVerb = [
        ...?vocab.pos,
        for (final definition in vocab.definitions) ...?definition.pos,
      ].any((pos) =>
          pos == PartOfSpeech.verbGodanU || pos == PartOfSpeech.verbGodanUS);
      final readings = vocab.readings.where((reading) =>
          spellings.contains(reading.readingRomaji) &&
          hasLongVowels(
            text,
            reading: reading.reading,
            readingRomaji: reading.readingRomaji,
            isGodanUVerb: isGodanUVerb,
          ));

      final double score;
      if (readings.isEmpty) {
        // The missing vowels are rarely left out, such as the い of 小さい in "chisai"
        score = ranker.scorePartialReadingMatch(vocab);
      } else {
        final mainReading = readings.any((reading) =>
            reading.primaryPair || reading.id == vocab.readings.first.id);
        score = ranker.scoreReadingMatch(
          vocab,
          mainReading: mainReading,
          shortened: true,
        );
      }
      matches.add((vocab: vocab, score: score));
    }
    return matches;
  }

  // Results are not sorted by score
  Future<List<_ScoredVocab>> _searchByDefinition(
    List<String> splits,
    DefinitionSearchRanker ranker,
  ) async {
    // Definition words are only split on whitespace, so "part time" does not match the words of
    // "part-time" and the other way around unless the hyphens are handled separately
    var words = [
      for (final split in splits)
        ...split.split('-').where((word) => word.isNotEmpty),
    ];
    var hyphenatedWords = const <_HyphenatedWord>[];
    if (words.length <= _maxHyphenSearchWords) {
      hyphenatedWords = await _getHyphenatedWords(words);
    } else {
      words = splits;
    }

    final vocabMap = {
      for (final vocab in [
        if (splits.length == 1) ...await _getByDefinitionWord(splits.single),
        if (words.length > 1)
          ...await _getByDefinitionWords(words, hyphenatedWords),
      ])
        vocab.id: vocab,
    };

    // Finish getting vocab
    final vocabList = await _getAllFromBase(vocabMap.values.toList());

    return [
      for (final vocab in vocabList)
        if (ranker.scoreDefinitionMatch(vocab) case final score?)
          (vocab: vocab, score: score),
    ];
  }

  // Finds the hyphenated words used in definitions that consist of neighboring words
  // Ones that include the last word can continue after it as the last word might be partial
  Future<List<_HyphenatedWord>> _getHyphenatedWords(List<String> words) async {
    final word = db.vocabDefinitionWords.word;

    Future<List<String>> getExisting(Expression<bool> filter) {
      return (db.selectOnly(db.vocabDefinitionWords, distinct: true)
            ..addColumns([word])
            ..where(filter))
          .map((row) => row.read(word)!)
          .get();
    }

    final last = words.length - 1;
    final joinedWords = {
      for (int start = 0; start < last; start++)
        for (int end = start + 2; end <= last; end++)
          words.sublist(start, end).join('-'): (start, end),
    };

    return [
      if (joinedWords.isNotEmpty)
        for (final text in await getExisting(word.isIn(joinedWords.keys)))
          if (joinedWords[text] case (final start, final end))
            (
              text: text,
              parts: words.sublist(start, end).toSet(),
              hasLastWord: false,
            ),
      for (int start = 0; start < last; start++)
        for (final text in await getExisting(
          word.like('${words.sublist(start).join('-')}%'),
        ))
          (
            text: text,
            parts: words.sublist(start).toSet(),
            hasLastWord: true,
          ),
    ];
  }

  // Finds vocab with a definition word that starts with the given word or is a base form of it
  // The returned vocab only have their base data
  Future<List<Vocab>> _getByDefinitionWord(String word) async {
    Future<List<Vocab>> getVocab(
      Expression<bool> Function($VocabDefinitionWordsTable) filter,
    ) {
      final searchDefinition = Subquery(
        db.select(db.vocabDefinitionWords)..where(filter),
        'search_definition',
      );
      final minWordLength =
          searchDefinition.ref(db.vocabDefinitionWords.word).length.min();
      return (db.select(db.vocabs).join([
        innerJoin(
          searchDefinition,
          searchDefinition
              .ref(db.vocabDefinitionWords.vocabId)
              .equalsExp(db.vocabs.id),
          useColumns: false,
        ),
      ])
            ..addColumns([minWordLength])
            ..orderBy([
              OrderingTerm.asc(minWordLength),
              OrderingTerm.desc(db.vocabs.common),
              OrderingTerm.desc(db.vocabs.frequencyScore),
            ])
            ..groupBy([db.vocabs.id])
            ..limit(1000))
          .map((row) => row.readTable(db.vocabs))
          .get();
    }

    // Base forms have their own limit as words starting with the given word could use up all of it
    final baseForms = englishBaseForms(word);
    return [
      ...await getVocab((definition) => definition.word.like('$word%')),
      if (baseForms.isNotEmpty)
        ...await getVocab((definition) => definition.word.isIn(baseForms)),
    ];
  }

  // Finds vocab with definitions containing all words, with the last one possibly being partial
  // Words can also be contained as part of one of the hyphenated words
  // The returned vocab only have their base data
  Future<List<Vocab>> _getByDefinitionWords(
    List<String> words,
    List<_HyphenatedWord> hyphenatedWords,
  ) async {
    final word = db.vocabDefinitionWords.word;
    final startsWithLastWord = word.like('${words.last}%');
    final allHyphenatedWords = {
      for (final hyphenated in hyphenatedWords) hyphenated.text,
    };

    // Create a join that matches all but the last word and starts with for the last word
    // Then use having to exclude results that don't contain all words
    final uniqueWords = words.toSet().toList();
    // Last word might match another word so make sure to separate words correctly
    late final List<String> wordsExceptLast;
    if (words.where((e) => e == words.last).length > 1) {
      wordsExceptLast = uniqueWords;
    } else {
      wordsExceptLast = uniqueWords.sublist(0, uniqueWords.length - 1);
    }

    Expression<bool> anyWord(Expression<bool> condition) =>
        word.count(filter: condition).isBiggerThanValue(0);

    return (db.select(db.vocabs).join([
      innerJoin(
        db.vocabDefinitionWords,
        db.vocabDefinitionWords.vocabId.equalsExp(db.vocabs.id),
      ),
    ])
          ..orderBy([
            // There are few of these, so have them first to not be removed by the limit
            if (allHyphenatedWords.isNotEmpty)
              OrderingTerm.desc(anyWord(word.isIn(allHyphenatedWords))),
            // Not by the length of the last word as popular vocab would be removed by the limit, such as
            // "to believe" for "to b"
            OrderingTerm.desc(anyWord(word.equals(words.last))),
            OrderingTerm.desc(db.vocabs.common),
            OrderingTerm.desc(db.vocabs.frequencyScore),
          ])
          ..where(Expression.or([
            word.isIn([...wordsExceptLast, ...allHyphenatedWords]),
            startsWithLastWord,
          ]))
          ..groupBy(
            [db.vocabs.id],
            having: Expression.and([
              // Counted together as long text has too many words for separate conditions
              if (hyphenatedWords.isEmpty)
                word
                    .caseMatch(when: {
                      for (final w in wordsExceptLast) Variable(w): Variable(w)
                    })
                    .count(distinct: true)
                    .equals(wordsExceptLast.length)
              else
                for (final part in wordsExceptLast)
                  anyWord(word.isIn([
                    part,
                    for (final hyphenated in hyphenatedWords)
                      if (hyphenated.parts.contains(part)) hyphenated.text,
                  ])),
              anyWord(startsWithLastWord |
                  word.isIn([
                    for (final hyphenated in hyphenatedWords)
                      if (hyphenated.hasLastWord) hyphenated.text,
                  ])),
            ]),
          )
          ..limit(500))
        .map((row) => row.readTable(db.vocabs))
        .get();
  }

  // Keeps the given order for equal scores
  List<Vocab> _sortByScore(
    List<_ScoredVocab> matches,
    DefinitionSearchRanker ranker, {
    List<Vocab> movedReadings = const [],
  }) {
    final indexed = matches.indexed.toList()
      ..sort((a, b) {
        final scoreComparison = b.$2.score.compareTo(a.$2.score);
        return scoreComparison != 0 ? scoreComparison : a.$1.compareTo(b.$1);
      });
    final sorted = [for (final (_, match) in indexed) match.vocab];

    void moveUp(int index, int lowestPosition) {
      if (index < lowestPosition) return;
      sorted.insert(lowestPosition - 1, sorted.removeAt(index));
    }

    // The exact match is last as moving up the readings can push it down
    for (final (i, reading) in movedReadings.indexed) {
      moveUp(
        sorted.indexWhere((vocab) => vocab.id == reading.id),
        _lowestReadingPosition + i,
      );
    }
    moveUp(sorted.indexWhere(ranker.hasExactGloss), _lowestExactMatchPosition);
    return sorted;
  }

  Future<int> _getMaxFrequencyScore() async {
    final maxScore = db.vocabs.frequencyScore.max();
    return _maxFrequencyScore ??= await (db.selectOnly(db.vocabs)
              ..addColumns([maxScore]))
            .map((row) => row.read(maxScore))
            .getSingle() ??
        0;
  }

  Future<VocabNote?> getNote(int vocabId) async {
    return (db.select(db.vocabNotes)..where((note) => note.id.equals(vocabId)))
        .getSingleOrNull();
  }

  Future<List<VocabNote>> getAllNotes() async {
    return db.select(db.vocabNotes).get();
  }

  Future<VocabNote> setNote(int vocabId, String note) async {
    await db.into(db.vocabNotes).insert(
          VocabNotesCompanion(
            id: Value(vocabId),
            note: Value(note),
          ),
          mode: InsertMode.insertOrReplace,
        );

    return (await getNote(vocabId))!;
  }

  Future<void> deleteNote(int vocabId) async {
    await (db.delete(db.vocabNotes)..where((note) => note.id.equals(vocabId)))
        .go();
  }

  Future<void> deleteAllNotes() async {
    await db.delete(db.vocabNotes).go();
  }
}
