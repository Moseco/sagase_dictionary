# Sagase 探せ Dictionary

Creates the dictionary for the [Sagase Japanese-English dictionary app](https://github.com/Moseco/sagase).

## Getting started

Download/install sqlite on your system and add it to your path.

Prepare source files to be placed in ```example/input_files/```

### Externally managed files

- [JMdict_e_examp](https://www.edrdg.org/wiki/index.php/JMdict-EDICT_Dictionary_Project)
    - Version used: English only with examples sentences
- [kanjidic2.xml](https://www.edrdg.org/wiki/index.php/KANJIDIC_Project)
    - Version used: kanjidic2 containing all 13,108 kanji
- [accents.txt](https://github.com/mifunetoshiro/kanjium/blob/master/data/source_files/raw/accents.txt)
    - Pitch accent information
- [jiten_freq_global.json](https://jiten.moe/frequency-dictionaries)
    - Version used: Jiten global frequency list, Yomitan download, with term_meta_bank_1.json renamed
- [enamdict_utf-8](http://www.edrdg.org/enamdict/enamdict_doc.html)
    - Proper nouns
- [kradfile](https://www.edrdg.org/krad/kradinf.html)
    - Kanji composition file (UTF-8 encoding)
- [mecab](https://taku910.github.io/mecab/)
    - Mecab parser zip file
- grammar_list.json
    - Grammar point list with JLPT levels

### Included files

- radicals.json
- kanji_components.json
- kanji_strokes.json
- vocab_lists.json
- kanji_lists.json

## Usage

```dart run example/sagase_dictionary_example.dart```

## Special thanks

Thanks to [Electronic Dictionary Research and Development Group](http://www.edrdg.org/) for managing the source vocab and kanji dictionary files.

Thanks to [Tatoeba](https://tatoeba.org) for managing the Japanese-English example sentence pairs.

Thanks to the [KanjiVG project](http://kanjivg.tagaini.net/) for the kanji stroke order and kanji component data.

Thanks to [mifunetoshiro on Github](https://github.com/mifunetoshiro/kanjium) for providing the pitch accent data.

Thanks to [Jiten](https://jiten.moe) for the frequency data, licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

Thanks to [WordNet](https://wordnet.princeton.edu/) for the irregular English words, used under the [WordNet license](https://wordnet.princeton.edu/license-and-commercial-use). The license is included in ```lib/src/utils/irregular_english_words.dart```.

Thanks to the [contributors on Github](https://github.com/donkuri/Kaishi) for creating the Kaishi 1.5k vocab list.
