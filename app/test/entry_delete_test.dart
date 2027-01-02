import 'package:diary_core/diary_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/eintrag/entry_screen.dart';
import 'package:tagebuch_app/features/kalender/calendar_screen.dart';
import 'package:tagebuch_app/features/kalender/month_grid.dart';

import 'test_app.dart';

/// Eintrag löschen und Audio löschen (D34): Rückfrage, Crypto-Shredding der
/// Dateien, Text bleibt beim Audio-Löschen.
void main() {
  TestServices seeded() => TestServices(
    seed: [
      testEntry(
        id: 'a',
        day: DateTime(2026, 9, 6),
        transcript: 'Kaffee im Park.',
        notes: {'good': 'Sonne.'},
      ),
    ],
  );

  testWidgets('Audio löschen: Datei weg, Text und Notiz bleiben', (
    tester,
  ) async {
    final services = seeded();
    await tester.pumpWidget(
      buildTestScreen(const EntryScreen(entryId: 'a'), services: services),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mit Audio'), findsOneWidget);

    await tester.tap(find.byKey(entryMenuKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(entryDeleteAudioKey));
    await tester.pumpAndSettle();
    expect(find.text('Audio löschen?'), findsOneWidget);
    await tester.tap(find.text('Behalten'));
    await tester.pumpAndSettle();
    expect(services.deletedFiles, isEmpty, reason: 'abgebrochen');

    await tester.tap(find.byKey(entryMenuKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(entryDeleteAudioKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(entryDeleteConfirmKey));
    await tester.pumpAndSettle();

    expect(services.deletedFiles, ['rec-a.tgbc']);
    expect(services.recordings.items.single.state, RecordingState.audioDeleted);
    expect(find.text('Kaffee im Park.'), findsOneWidget);
    expect(find.text('Sonne.'), findsOneWidget);
    expect(find.text('Nur Text'), findsOneWidget);
    // Ohne Audio bietet das Menü das Audio-Löschen nicht mehr an.
    await tester.tap(find.byKey(entryMenuKey));
    await tester.pumpAndSettle();
    expect(find.byKey(entryDeleteAudioKey), findsNothing);
    expect(find.byKey(entryDeleteKey), findsOneWidget);
  });

  testWidgets('Eintrag löschen: alles weg, zurück zum Kalender', (
    tester,
  ) async {
    final services = seeded();
    await tester.pumpWidget(
      buildTestScreen(
        CalendarScreen(initialMonth: DateTime(2026, 9)),
        services: services,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(randomEntryKey));
    await tester.pumpAndSettle();
    expect(find.byType(EntryScreen), findsOneWidget);

    await tester.tap(find.byKey(entryMenuKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(entryDeleteKey));
    await tester.pumpAndSettle();
    expect(find.text('Eintrag löschen?'), findsOneWidget);
    await tester.tap(find.byKey(entryDeleteConfirmKey));
    await tester.pumpAndSettle();

    expect(find.byType(EntryScreen), findsNothing);
    expect(find.byType(CalendarScreen), findsOneWidget);
    expect(services.entries.items, isEmpty);
    expect(services.recordings.items, isEmpty);
    expect(services.transcripts.items, isEmpty);
    expect(services.notes.items, isEmpty);
    expect(services.deletedFiles, ['rec-a.tgbc']);
    expect(find.byKey(calendarMarkerKey(DateTime(2026, 9, 6))), findsNothing);
  });
}
