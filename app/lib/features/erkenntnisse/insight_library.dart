import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Ein Buch der gebündelten Sammlung (`assets/insights/insights.json`, D27):
/// Titel, Autor, Jahr und Regal ([tier]).
@immutable
class InsightBook {
  const InsightBook({
    required this.id,
    required this.title,
    required this.author,
    required this.tier,
    this.year,
  });

  factory InsightBook.fromJson(Map<String, Object?> json) => InsightBook(
    id: json['id'] as String,
    title: json['title'] as String,
    author: json['author'] as String,
    tier: json['tier'] as String,
    year: json['year'] as int?,
  );

  final String id;
  final String title;
  final String author;

  /// Schlüssel des Regals (`normal`, `millionaire`, `billionaire`).
  final String tier;
  final int? year;
}

/// Ein Regal: Schlüssel, Name in beiden Sprachen und Gewicht bei der
/// Tagesauswahl (Milliardär-Regal drei, Millionär zwei, Alltag eins).
@immutable
class InsightTier {
  const InsightTier({
    required this.key,
    required this.de,
    required this.en,
    required this.weight,
  });

  final String key;
  final String de;
  final String en;
  final int weight;

  String name(String languageCode) => languageCode == 'en' ? en : de;
}

/// Eine Erkenntnis: ein Gedanke aus einem Buch in eigenen Worten, beide
/// Sprachen.
@immutable
class Insight {
  const Insight({
    required this.id,
    required this.bookId,
    required this.de,
    required this.en,
  });

  factory Insight.fromJson(Map<String, Object?> json) => Insight(
    id: json['id'] as String,
    bookId: json['book'] as String,
    de: json['de'] as String,
    en: (json['en'] as String?) ?? json['de'] as String,
  );

  final String id;
  final String bookId;
  final String de;
  final String en;

  String text(String languageCode) => languageCode == 'en' ? en : de;

  @override
  bool operator ==(Object other) => other is Insight && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Erkenntnis eines Tages samt Buch und Regal.
@immutable
class DailyInsight {
  const DailyInsight({
    required this.day,
    required this.insight,
    required this.book,
    required this.tier,
  });

  final DateTime day;
  final Insight insight;
  final InsightBook book;
  final InsightTier tier;
}

/// Sammlung der Erkenntnisse (D27): lädt die gebündelte Datei und wählt je
/// Tag deterministisch eine Erkenntnis (gleiches Datum, gleiche Erkenntnis,
/// offline und nach Neustart). Erst wird das Regal nach Gewicht gewählt
/// (Milliardär-Regal am häufigsten), dann das Buch, dann die Erkenntnis;
/// aufeinanderfolgende Tage nehmen verschiedene Bücher, solange es mehr als
/// eines gibt.
@immutable
class InsightLibrary {
  const InsightLibrary({
    required this.books,
    required this.insights,
    required this.tiers,
  });

  static const String assetPath = 'assets/insights/insights.json';

  static Future<InsightLibrary> load() async =>
      InsightLibrary.fromJson(await rootBundle.loadString(assetPath));

  factory InsightLibrary.fromJson(String source) {
    final data = jsonDecode(source) as Map<String, Object?>;
    return InsightLibrary(
      books: [
        for (final b in data['books'] as List)
          InsightBook.fromJson(b as Map<String, Object?>),
      ],
      insights: [
        for (final i in data['insights'] as List)
          Insight.fromJson(i as Map<String, Object?>),
      ],
      tiers: [
        for (final t in (data['tiers'] as List?) ?? const [])
          InsightTier(
            key: (t as Map)['key'] as String,
            de: t['de'] as String,
            en: t['en'] as String,
            weight: (t['weight'] as int?) ?? 1,
          ),
      ],
    );
  }

  static const InsightLibrary empty = InsightLibrary(
    books: [],
    insights: [],
    tiers: [],
  );

  final List<InsightBook> books;
  final List<Insight> insights;
  final List<InsightTier> tiers;

  bool get isEmpty => insights.isEmpty;

  InsightBook? bookById(String id) =>
      books.where((b) => b.id == id).firstOrNull;

  InsightTier? tierByKey(String key) =>
      tiers.where((t) => t.key == key).firstOrNull;

  /// Bücher eines Regals in Dateireihenfolge.
  List<InsightBook> booksInTier(String tierKey) => [
    for (final b in books)
      if (b.tier == tierKey) b,
  ];

  /// Erkenntnisse eines Buchs in Dateireihenfolge.
  List<Insight> insightsOf(String bookId) => [
    for (final i in insights)
      if (i.bookId == bookId) i,
  ];

  /// Gewichtete Buchliste: jedes Buch so oft, wie sein Regal wiegt.
  List<InsightBook> get _weightedBooks => [
    for (final b in books)
      if (insightsOf(b.id).isNotEmpty)
        for (var k = 0; k < (tierByKey(b.tier)?.weight ?? 1); k++) b,
  ];

  /// Fester Anfang der Buchfolge: Von hier aus wird Tag für Tag gerechnet,
  /// damit die Regel "nicht dasselbe Buch wie gestern" an jedem Tag dieselbe
  /// Folge ergibt, egal von welchem Tag aus man fragt.
  static final DateTime _epoch = DateTime(2020, 1, 1);

  /// Erkenntnis für [day] oder `null` bei leerer Sammlung.
  DailyInsight? forDay(DateTime day) {
    final weighted = _weightedBooks;
    if (weighted.isEmpty) return null;
    final normalized = DateTime(day.year, day.month, day.day);
    final book = _booksUntil(normalized, weighted).last;
    return _daily(normalized, book);
  }

  /// Die Erkenntnisse ab [from] für [days] Tage (für die Kalenderdatei).
  List<DailyInsight> schedule(DateTime from, int days) {
    final weighted = _weightedBooks;
    if (weighted.isEmpty || days <= 0) return const [];
    final start = DateTime(from.year, from.month, from.day);
    final end = DateTime(from.year, from.month, from.day + days - 1);
    final books = _booksUntil(end, weighted);
    final offset = books.length - days;
    return [
      for (var i = 0; i < days; i++)
        _daily(
          DateTime(start.year, start.month, start.day + i),
          books[offset + i],
        ),
    ];
  }

  DailyInsight _daily(DateTime day, InsightBook book) {
    final list = insightsOf(book.id);
    final insight = list[_mix(_dayNumber(day) ^ 0x5bd1e995) % list.length];
    return DailyInsight(
      day: day,
      insight: insight,
      book: book,
      tier:
          tierByKey(book.tier) ??
          InsightTier(key: book.tier, de: book.tier, en: book.tier, weight: 1),
    );
  }

  /// Die Buchfolge vom Anfang bis [end] (letzter Eintrag = Buch für [end]):
  /// je Tag der Streuwert, und wenn er dasselbe Buch wie am Vortag trifft,
  /// ein anderes aus der gewichteten Liste. Vor dem Anfang nur der Streuwert.
  List<InsightBook> _booksUntil(DateTime end, List<InsightBook> weighted) {
    final distinct = {for (final b in weighted) b.id}.length;
    if (end.isBefore(_epoch)) return [_rawBook(end, weighted)];
    final days = end.difference(_epoch).inDays;
    final out = <InsightBook>[];
    InsightBook? previous;
    for (var i = 0; i <= days; i++) {
      final day = DateTime(_epoch.year, _epoch.month, _epoch.day + i);
      var book = _rawBook(day, weighted);
      if (distinct > 1 && previous != null && book.id == previous.id) {
        final others = [
          for (final b in weighted)
            if (b.id != previous.id) b,
        ];
        book = others[_mix(_dayNumber(day) ^ 0x9e3779b9) % others.length];
      }
      out.add(book);
      previous = book;
    }
    return out;
  }

  InsightBook _rawBook(DateTime day, List<InsightBook> weighted) =>
      weighted[_mix(_dayNumber(day)) % weighted.length];

  static int _dayNumber(DateTime day) =>
      day.year * 10000 + day.month * 100 + day.day;

  /// Kleine Streuung (wie beim Zitatenschatz), damit aufeinanderfolgende
  /// Tage nicht benachbarte Einträge liefern.
  static int _mix(int x) {
    var v = x & 0xffffffff;
    v ^= v << 13 & 0xffffffff;
    v ^= v >> 17;
    v ^= v << 5 & 0xffffffff;
    v = (v * 2654435761) & 0xffffffff;
    return v;
  }
}
