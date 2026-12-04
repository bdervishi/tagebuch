import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/erkenntnisse/insight_library.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late InsightLibrary library;
  setUpAll(() async {
    library = await InsightLibrary.load();
  });

  test('Datei: achtzehn Bücher in drei Regalen, über 150 Erkenntnisse, alles belegt', () {
    expect(library.books.length, 18);
    expect(library.tiers.map((t) => t.key), [
      'normal',
      'millionaire',
      'billionaire',
    ]);
    expect(library.booksInTier('billionaire').length, 6);
    expect(library.booksInTier('millionaire').length, 6);
    expect(library.booksInTier('normal').length, 6);
    expect(library.insights.length, greaterThanOrEqualTo(150));
    final ids = <String>{};
    final bookIds = {for (final b in library.books) b.id};
    for (final i in library.insights) {
      expect(ids.add(i.id), isTrue, reason: 'doppelte ID ${i.id}');
      expect(bookIds, contains(i.bookId), reason: i.id);
      expect(i.de.trim(), isNotEmpty);
      expect(i.en.trim(), isNotEmpty);
      expect(i.de.length, lessThan(170), reason: '${i.id} zu lang');
    }
    for (final b in library.books) {
      expect(
        library.insightsOf(b.id).length,
        greaterThanOrEqualTo(8),
        reason: b.id,
      );
      expect(library.tierByKey(b.tier), isNotNull, reason: b.id);
    }
  });

  test('Erkenntnis des Tages: deterministisch, Nachbartage verschieden', () {
    final day = DateTime(2026, 11, 15);
    final a = library.forDay(day)!;
    expect(library.forDay(day)!.insight, a.insight);
    final next = library.forDay(DateTime(2026, 11, 16))!;
    expect(next.book.id, isNot(a.book.id));
    expect(next.insight, isNot(a.insight));
    expect(a.tier.key, a.book.tier);
  });

  test('Milliardär-Regal kommt im Jahr am häufigsten dran', () {
    final schedule = library.schedule(DateTime(2026, 11, 15), 365);
    expect(schedule.length, 365);
    final counts = <String, int>{};
    for (final d in schedule) {
      counts[d.tier.key] = (counts[d.tier.key] ?? 0) + 1;
    }
    expect(counts['billionaire']!, greaterThan(counts['millionaire']!));
    expect(counts['millionaire']!, greaterThan(counts['normal']!));
    expect(counts['billionaire']!, greaterThan(365 ~/ 2));
    // Jedes Buch kommt im Jahr vor, keine zwei Tage hintereinander dasselbe.
    expect({for (final d in schedule) d.book.id}.length, 18);
    for (var i = 1; i < schedule.length; i++) {
      expect(schedule[i].book.id, isNot(schedule[i - 1].book.id));
    }
  });

  test('Leere Sammlung liefert nichts', () {
    expect(InsightLibrary.empty.forDay(DateTime(2026, 1, 1)), isNull);
    expect(InsightLibrary.empty.schedule(DateTime(2026, 1, 1), 3), isEmpty);
  });
}
