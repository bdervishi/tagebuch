import 'package:diary_core/diary_core.dart';
import 'package:test/test.dart';

void main() {
  const dict = PersonalDictionary([
    DictionaryEntry(from: 'Meier', to: 'Maier'),
    DictionaryEntry(from: 'sankt gallen', to: 'St. Gallen'),
    DictionaryEntry(from: 'kita', to: 'KiTa'),
    DictionaryEntry(from: 'Anna Meier', to: 'Anna Mayer'),
  ]);

  group('PersonalDictionary.apply', () {
    test('ersetzt ganze Wörter, nicht Wortteile', () {
      expect(dict.apply('Heute traf ich Meier.'), 'Heute traf ich Maier.');
      expect(dict.apply('Der Meiersche Hof'), 'Der Meiersche Hof');
      expect(dict.apply('Familie Meier-Huber'), 'Familie Maier-Huber');
    });

    test('ohne Groß-/Kleinschreibung, Satzanfang bleibt groß', () {
      expect(dict.apply('meier kam spät'), 'Maier kam spät');
      expect(
        dict.apply('Kita heute zu. Die kita bleibt.'),
        'KiTa heute zu. Die KiTa bleibt.',
      );
    });

    test('mehrwortige Begriffe und längere vor kürzeren', () {
      expect(
        dict.apply('Wir waren in Sankt Gallen.'),
        'Wir waren in St. Gallen.',
      );
      expect(
        dict.apply('Anna Meier und Peter Meier'),
        'Anna Mayer und Peter Maier',
      );
    });

    test('leeres Wörterbuch ändert nichts', () {
      expect(PersonalDictionary.empty.apply('Meier'), 'Meier');
      expect(PersonalDictionary.empty.isEmpty, isTrue);
    });

    test('applyTo ändert Text und Absätze, nicht die Wortmarken', () {
      const result = TranscriptionResult(
        engine: 'e',
        modelVersion: 'v',
        locale: 'de-DE',
        text: 'Meier war da.',
        segments: [
          TranscriptSegment(
            index: 0,
            start: Duration.zero,
            end: Duration(seconds: 2),
            text: 'Meier war da.',
            boundarySource: BoundarySource.vad,
          ),
        ],
        words: [
          TranscriptWord(
            segmentIndex: 0,
            index: 0,
            start: Duration.zero,
            end: Duration(seconds: 1),
            text: 'Meier',
          ),
        ],
      );
      final out = dict.applyTo(result);
      expect(out.text, 'Maier war da.');
      expect(out.segments.single.text, 'Maier war da.');
      expect(out.words.single.text, 'Meier');
      expect(out.segments.single.end, const Duration(seconds: 2));
    });
  });

  group('PersonalDictionary JSON und Hilfen', () {
    test('Runde durch JSON, kaputte Einträge fallen weg', () {
      final json = PersonalDictionary.encodeList(dict.entries);
      expect(PersonalDictionary.decodeList(json), dict.entries);
      expect(PersonalDictionary.decodeList(null), isEmpty);
      expect(PersonalDictionary.decodeList('nicht json'), isEmpty);
      expect(
        PersonalDictionary.decodeList(
          '[{"from":"a","to":""},{"from":"b","to":"c"}]',
        ),
        [const DictionaryEntry(from: 'b', to: 'c')],
      );
    });

    test('contains ohne Groß-/Kleinschreibung', () {
      expect(dict.contains('meier'), isTrue);
      expect(dict.contains('Huber'), isFalse);
    });

    test('singleWordChange findet genau eine Wortänderung', () {
      expect(
        PersonalDictionary.singleWordChange(
          'Heute traf ich Meier.',
          'Heute traf ich Maier.',
        ),
        const DictionaryEntry(from: 'Meier', to: 'Maier'),
      );
      expect(
        PersonalDictionary.singleWordChange('a b c', 'a b c'),
        isNull,
        reason: 'keine Änderung',
      );
      expect(
        PersonalDictionary.singleWordChange('a b c', 'x b y'),
        isNull,
        reason: 'zwei Änderungen',
      );
      expect(
        PersonalDictionary.singleWordChange('a b c', 'a b'),
        isNull,
        reason: 'andere Wortzahl',
      );
      expect(
        PersonalDictionary.singleWordChange('meier kam', 'Meier kam'),
        isNull,
        reason: 'nur Groß-/Kleinschreibung',
      );
    });
  });
}
