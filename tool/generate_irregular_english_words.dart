// Generates lib/src/utils/irregular_english_words.dart from the exception lists of WordNet
// Usage: dart run tool/generate_irregular_english_words.dart <WordNet dict folder> <dictionary.sqlite>
// The folder is in https://wordnetcode.princeton.edu/wn3.1.dict.tar.gz
import 'dart:io';

import 'package:drift/native.dart';
import 'package:path/path.dart' as path;
import 'package:sagase_dictionary/sagase_dictionary.dart';

// Common words that are missing in WordNet and get no or wrong results from the rules in
// english_word_forms.dart
const _additions = {
  'cpus': ['cpu'],
  'does': ['do'],
  'emus': ['emu'],
  'lenses': ['lens'],
  'pasted': ['paste'],
  'pasting': ['paste'],
  'people': ['person'],
  'skis': ['ski'],
  // The rules would also get another real word, such as "secret" from "secreted"
  'arched': ['arch'],
  'arching': ['arch'],
  'atoned': ['atone'],
  'atoning': ['atone'],
  'automated': ['automate'],
  'automating': ['automate'],
  'basted': ['baste'],
  'basting': ['baste'],
  'blanched': ['blanch'],
  'blanching': ['blanch'],
  'bombed': ['bomb'],
  'bombing': ['bomb'],
  'browsed': ['browse'],
  'browsing': ['browse'],
  'butted': ['butt'],
  'butting': ['butt'],
  'casted': ['cast'],
  'casting': ['cast'],
  'clothed': ['clothe'],
  'clothing': ['clothe'],
  'enveloped': ['envelop'],
  'enveloping': ['envelop'],
  'galled': ['gall'],
  'galling': ['gall'],
  'idled': ['idle'],
  'idling': ['idle'],
  'julienned': ['julienne'],
  'julienning': ['julienne'],
  'lolled': ['loll'],
  'lolling': ['loll'],
  'lunged': ['lunge'],
  'lunging': ['lunge'],
  'milled': ['mill'],
  'milling': ['mill'],
  'moored': ['moor'],
  'mooring': ['moor'],
  'paroled': ['parole'],
  'paroling': ['parole'],
  'parsed': ['parse'],
  'parsing': ['parse'],
  'pureed': ['puree'],
  'regaled': ['regale'],
  'regaling': ['regale'],
  'secreted': ['secrete'],
  'secreting': ['secrete'],
  'severed': ['sever'],
  'severing': ['sever'],
  'soused': ['souse'],
  'sousing': ['souse'],
  'stampeded': ['stampede'],
  'stampeding': ['stampede'],
  'suited': ['suit'],
  'suiting': ['suit'],
  'tensed': ['tense'],
  'tensing': ['tense'],
  'united': ['unite'],
  'uniting': ['unite'],
};

// Words that are more useful without their base form
// More can be found with find_wrong_base_forms.dart
const _exclusions = {
  // Would have vocab for "to bear" instead of "to be born"
  'born',
  // Only look inflected, such as "herring" from "her" and "species" from "specie"
  'adams',
  'ames',
  'anas',
  'ares',
  'aries',
  'aspis',
  'bellows',
  'bitters',
  'bloomers',
  'boing',
  'bok',
  'bolas',
  'brambling',
  'breeches',
  'briefs',
  'broking',
  'buildering',
  'carping',
  'ceres',
  'chagas',
  'chinos',
  'choux',
  'clove',
  'cocos',
  'coed',
  'cola',
  'commons',
  'coralling',
  'corned',
  'creed',
  'crooked',
  'dibs',
  'dogged',
  'dolmen',
  'dui',
  'dumas',
  'earring',
  'eimen',
  'entranced',
  'entrancing',
  'eventing',
  'fairing',
  'fulling',
  'gan',
  'gigas',
  'ginning',
  'golding',
  'goods',
  'greeking',
  'grenadines',
  'gruelling',
  'hachimen',
  'hans',
  'herring',
  'homeworking',
  'incoming',
  'inning',
  'james',
  'kent',
  'kitts',
  'kumis',
  'laos',
  'lees',
  'lessing',
  'manas',
  'manis',
  'marinos',
  'maris',
  'mays',
  'melos',
  'mers',
  'metis',
  'minos',
  'mips',
  'miri',
  'moped',
  'mores',
  'nanning',
  'naris',
  'nasus',
  'odds',
  'offing',
  'oled',
  'osar',
  'overalls',
  'philips',
  'pied',
  'pilling',
  'pinking',
  'privates',
  'ragged',
  'rainmen',
  'raring',
  'reeves',
  'rogers',
  'roma',
  'romen',
  'rounders',
  'rove',
  'rugged',
  'saas',
  'sans',
  'sars',
  'selfing',
  'shamen',
  'shilling',
  'somen',
  'sori',
  'species',
  'stamina',
  'stans',
  'stasis',
  'stocking',
  'stokes',
  'stove',
  'tapas',
  'testudines',
  'tights',
  'tongs',
  'untilled',
  'vegas',
  'vires',
  'vivos',
  'wales',
  'whiting',
  'wicked',
  'willies',
  'willowing',
  'worsted',
  'yaws',
};

void main(List<String> arguments) async {
  if (arguments.length != 2) {
    stderr.writeln(
      'Usage: dart run tool/generate_irregular_english_words.dart '
      '<WordNet dict folder> <dictionary.sqlite>',
    );
    exitCode = 64;
    return;
  }
  final [wordNetPath, databasePath] = arguments;

  final definitionWords = await _getDefinitionWords(databasePath);
  final baseForms = {
    for (final MapEntry(:key, :value) in _additions.entries) key: {...value},
  };
  for (final fileName in ['noun.exc', 'verb.exc']) {
    // Each line is an inflected word followed by its base forms
    for (final line
        in File(path.join(wordNetPath, fileName)).readAsLinesSync()) {
      final [word, ...bases] = line.trim().split(' ');
      // Words listed as their own base form, such as "seed", are not inflected
      if (bases.contains(word) || _exclusions.contains(word)) continue;
      // Underscores are used for phrases
      if (word.contains('_')) continue;
      // Other base forms would not find anything
      final usedBases = bases.where(definitionWords.contains);
      if (usedBases.isEmpty) continue;
      baseForms.putIfAbsent(word, () => {}).addAll(usedBases);
    }
  }

  // No base forms prevents the rules in english_word_forms.dart from being used
  for (final word in _exclusions) {
    baseForms[word] = {};
  }

  final outputPath = path.join(
    path.dirname(path.dirname(Platform.script.toFilePath())),
    'lib/src/utils/irregular_english_words.dart',
  );
  final buffer = StringBuffer()
    ..writeln(
      '// GENERATED by tool/generate_irregular_english_words.dart, '
      'do not modify by hand',
    )
    ..writeln('//')
    ..writeln('// Contains data from WordNet, which has the following license')
    ..writeln('//');
  for (final line in _getLicense(wordNetPath)) {
    buffer.writeln('// $line'.trimRight());
  }
  buffer
    ..writeln()
    ..writeln('// Base forms of nouns and verbs with irregular inflections')
    ..writeln('// Empty for words that only look inflected')
    ..writeln('const irregularEnglishWords = <String, List<String>>{');
  for (final word in baseForms.keys.toList()..sort()) {
    final bases = baseForms[word]!.map(_quote).join(', ');
    buffer.writeln('  ${_quote(word)}: [$bases],');
  }
  buffer.writeln('};');
  File(outputPath).writeAsStringSync(buffer.toString());
  print('Wrote ${baseForms.length} words to $outputPath');
}

String _quote(String text) => text.contains("'") ? '"$text"' : "'$text'";

// The license is at the start of the index files with a number before each line
List<String> _getLicense(String wordNetPath) {
  final license = File(path.join(wordNetPath, 'index.noun'))
      .readAsLinesSync()
      .takeWhile((line) => line.startsWith('  '))
      .map((line) => line.replaceFirst(RegExp(r'^ +\d+ ?'), '').trimRight())
      .toList();
  if (!license.any((line) => line.contains('Copyright'))) {
    throw const FormatException('No license in index.noun');
  }
  return license;
}

Future<Set<String>> _getDefinitionWords(String databasePath) async {
  if (!File(databasePath).existsSync()) {
    throw FileSystemException('No database', databasePath);
  }
  // query_only makes any write, including a schema migration, fail
  final database = AppDatabase(NativeDatabase(
    File(databasePath),
    setup: (rawDatabase) => rawDatabase.execute('PRAGMA query_only = ON'),
  ));
  try {
    final word = database.vocabDefinitionWords.word;
    final query = database.selectOnly(
      database.vocabDefinitionWords,
      distinct: true,
    )..addColumns([word]);
    return (await query.map((row) => row.read(word)!.toLowerCase()).get())
        .toSet();
  } finally {
    await database.close();
  }
}
