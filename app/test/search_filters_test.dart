import 'package:diary_core/diary_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/kalender/calendar_screen.dart';
import 'package:tagebuch_app/features/kalender/search_filters.dart';

import 'test_app.dart';

/// Suchfilter (D33): mit Audio, bearbeitet, dieses Jahr, Sprache.
void main() {
  TestServices seeded() {
    final now = DateTime.now();
    final services = TestServices(
      seed: [
        // Aufnahme mit Audio, Deutsch, dieses Jahr.
        testEntry(
          id: 'a',
          day: DateTime(now.year, 2, 3),
          transcript: 'Kaffee im Park.',
        ),
        // Nur geschrieben, voriges Jahr.
        testEntry(
          id: 'b',
          day: DateTime(now.year - 1, 6, 7),
          withRecording: false,
          notes: {'': 'Kaffee mit Oma.'},
        ),
        // Aufnahme, Englisch, voriges Jahr, bearbeitet.
        testEntry(
          id: 'c',
          day: DateTime(now.year - 1, 9, 9),
          transcript: 'Coffee by the lake.',
        ),
      ],
    );
    final c = services.transcripts.items.singleWhere(
      (t) => t.recordingId == 'rec-c',
    );
    services.transcripts.items.remove(c);
    services.transcripts.items.add(
      Transcript(
        id: c.id,
        recordingId: c.recordingId,
        engine: c.engine,
        modelVersion: c.modelVersion,
        locale: 'en',
        createdAt: c.createdAt,
        text: c.text,
        segments: c.segments,
        words: c.words,
        editedByUser: true,
      ),
    );
    return services;
  }

  testWidgets('Chips schränken die Treffer ein', (tester) async {
    final services = seeded();
    await tester.pumpWidget(
      buildTestScreen(const CalendarScreen(), services: services),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(searchFilterAudioKey), findsNothing);

    await tester.enterText(find.byKey(searchFieldKey), 'kaffee');
    await tester.pumpAndSettle();
    expect(find.text('2 Einträge'), findsOneWidget);
    expect(find.byKey(searchFilterAudioKey), findsOneWidget);

    await tester.tap(find.byKey(searchFilterAudioKey));
    await tester.pumpAndSettle();
    expect(find.text('1 Eintrag'), findsOneWidget);
    expect(find.text('Kaffee im Park.'), findsOneWidget);
    expect(find.text('Kaffee mit Oma.'), findsNothing);

    await tester.tap(
      find.byKey(searchFilterLanguageKey(LanguageFilter.english)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nichts gefunden mit diesen Filtern.'), findsOneWidget);

    await tester.enterText(find.byKey(searchFieldKey), 'coffee');
    await tester.pumpAndSettle();
    expect(find.text('1 Eintrag'), findsOneWidget);
    await tester.tap(find.byKey(searchFilterEditedKey));
    await tester.pumpAndSettle();
    expect(find.text('1 Eintrag'), findsOneWidget);
    await tester.tap(find.byKey(searchFilterYearKey));
    await tester.pumpAndSettle();
    expect(find.text('Nichts gefunden mit diesen Filtern.'), findsOneWidget);
  });

  test('SearchFilters.apply: Bücher nur ohne Audio-/Sprachfilter', () {
    const filters = SearchFilters(withAudio: true);
    expect(filters.isActive, isTrue);
    expect(const SearchFilters().isActive, isFalse);
    expect(
      filters
          .copyWith(withAudio: false, language: LanguageFilter.german)
          .isActive,
      isTrue,
    );
  });
}
