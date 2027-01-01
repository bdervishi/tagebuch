import 'dart:convert';

import 'package:meta/meta.dart';

import '../ports/services.dart';
import 'transcript.dart';

/// Ein Begriff des persönlichen Wörterbuchs (D29): was die Erkennung
/// schreibt ([from]) und wie es richtig heißt ([to]). Vergleich ganzwortweise
/// und ohne Beachtung der Groß-/Kleinschreibung.
@immutable
class DictionaryEntry {
  const DictionaryEntry({required this.from, required this.to});

  final String from;
  final String to;

  Map<String, Object?> toJson() => {'from': from, 'to': to};

  static DictionaryEntry? fromJson(Map<String, Object?> m) {
    final from = (m['from'] as String? ?? '').trim();
    final to = (m['to'] as String? ?? '').trim();
    if (from.isEmpty || to.isEmpty) return null;
    return DictionaryEntry(from: from, to: to);
  }

  @override
  bool operator ==(Object other) =>
      other is DictionaryEntry && other.from == from && other.to == to;

  @override
  int get hashCode => Object.hash(from, to);
}

/// Persönliches Wörterbuch (D29): Namen und Begriffe, die die Erkennung
/// regelmäßig falsch schreibt, werden nach der Erkennung im Text ersetzt.
/// Reiner Mustervergleich auf dem Gerät, kein Kontext für die Engine.
///
/// Regeln: Treffer nur als ganzes Wort (Unicode-Buchstaben und Ziffern
/// zählen zum Wort, Bindestriche trennen nicht), Groß-/Kleinschreibung des
/// Treffers wird nicht beachtet; ist der Eintrag klein geschrieben und der
/// Treffer groß (Satzanfang), beginnt auch der Ersatz groß. Mehrwortige
/// Begriffe sind erlaubt ("sankt gallen" → "St. Gallen"). Längere Begriffe
/// werden vor kürzeren geprüft, damit "Anna Meier" vor "Meier" greift.
@immutable
class PersonalDictionary {
  const PersonalDictionary(this.entries);

  /// Schlüssel der Einstellung (JSON-Liste, verschlüsselt, im Backup).
  static const String settingsKey = 'dictionary';

  static const PersonalDictionary empty = PersonalDictionary([]);

  final List<DictionaryEntry> entries;

  bool get isEmpty => entries.isEmpty;

  /// Ersetzt die Begriffe im [text]; ohne Einträge kommt [text] unverändert.
  String apply(String text) {
    if (entries.isEmpty || text.isEmpty) return text;
    var out = text;
    final sorted = [...entries]
      ..sort((a, b) => b.from.length.compareTo(a.from.length));
    for (final e in sorted) {
      final pattern = RegExp(
        '(?<![\\p{L}\\p{N}])${RegExp.escape(e.from)}(?![\\p{L}\\p{N}])',
        caseSensitive: false,
        unicode: true,
      );
      out = out.replaceAllMapped(pattern, (m) {
        final hit = m.group(0)!;
        if (_startsLower(e.from) && _startsUpper(hit) && _startsLower(e.to)) {
          return e.to[0].toUpperCase() + e.to.substring(1);
        }
        return e.to;
      });
    }
    return out;
  }

  /// Wendet das Wörterbuch auf Text und Absätze eines Erkennungsergebnisses
  /// an. Wort-Zeitmarken bleiben unverändert: Sie tragen die Zeit, nicht den
  /// angezeigten Text.
  TranscriptionResult applyTo(TranscriptionResult result) {
    if (entries.isEmpty) return result;
    return TranscriptionResult(
      engine: result.engine,
      modelVersion: result.modelVersion,
      locale: result.locale,
      text: apply(result.text),
      segments: [
        for (final s in result.segments)
          TranscriptSegment(
            index: s.index,
            start: s.start,
            end: s.end,
            text: apply(s.text),
            boundarySource: s.boundarySource,
            confidence: s.confidence,
          ),
      ],
      words: result.words,
    );
  }

  /// Enthält bereits einen Eintrag für [from] (ohne Groß-/Kleinschreibung)?
  bool contains(String from) {
    final key = from.trim().toLowerCase();
    return entries.any((e) => e.from.toLowerCase() == key);
  }

  /// Findet die eine Wortänderung zwischen [before] und [after], falls genau
  /// ein Wort ersetzt wurde (gleiche Wortzahl, ein Unterschied). Damit bietet
  /// die Korrektur an, den Begriff ins Wörterbuch zu übernehmen. Satzzeichen
  /// am Wortrand zählen nicht; reine Änderungen der Groß-/Kleinschreibung
  /// liefern `null`.
  static DictionaryEntry? singleWordChange(String before, String after) {
    final a = _words(before);
    final b = _words(after);
    if (a.length != b.length || a.isEmpty) return null;
    DictionaryEntry? found;
    for (var i = 0; i < a.length; i++) {
      if (a[i] == b[i]) continue;
      if (found != null) return null;
      if (a[i].toLowerCase() == b[i].toLowerCase()) return null;
      found = DictionaryEntry(from: a[i], to: b[i]);
    }
    return found;
  }

  static List<String> _words(String text) => [
    for (final w in text.split(RegExp(r'\s+')))
      if (_trimPunctuation(w).isNotEmpty) _trimPunctuation(w),
  ];

  static String _trimPunctuation(String w) => w.replaceAll(
    RegExp(r'^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$', unicode: true),
    '',
  );

  static bool _startsLower(String s) =>
      s.isNotEmpty && s[0] == s[0].toLowerCase() && s[0] != s[0].toUpperCase();

  static bool _startsUpper(String s) =>
      s.isNotEmpty && s[0] == s[0].toUpperCase() && s[0] != s[0].toLowerCase();

  static List<DictionaryEntry> decodeList(String? json) {
    if (json == null || json.isEmpty) return const [];
    try {
      return [
        for (final v in jsonDecode(json) as List)
          ?DictionaryEntry.fromJson(Map<String, Object?>.from(v as Map)),
      ];
    } on Object {
      return const [];
    }
  }

  static String encodeList(List<DictionaryEntry> entries) =>
      jsonEncode([for (final e in entries) e.toJson()]);
}
