import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/data/reminder_suggestion.dart';
import 'package:tagebuch_app/features/einstellungen/settings_screen.dart';

import 'test_app.dart';

/// Erinnerungs-Vorschlag aus den Aufnahmezeiten (D36).
void main() {
  List<DateTime> starts(List<(int, int)> times) => [
    for (var i = 0; i < times.length; i++)
      DateTime(2026, 10, 30 - i, times[i].$1, times[i].$2),
  ];

  test('ReminderSuggestion.suggest', () {
    const current = TimeOfDay(hour: 21, minute: 0);
    // Zu wenige Aufnahmen.
    expect(
      ReminderSuggestion.suggest(
        starts([(22, 30), (22, 40), (22, 10)]),
        current,
      ),
      isNull,
    );
    // Sieben Aufnahmen um 22:30: Median 22:30, mehr als 45 Minuten entfernt.
    final late = starts([
      (22, 30),
      (22, 41),
      (22, 15),
      (22, 33),
      (22, 55),
      (22, 28),
      (22, 20),
    ]);
    expect(
      ReminderSuggestion.suggest(late, current),
      const TimeOfDay(hour: 22, minute: 30),
    );
    // Nah genug: kein Vorschlag.
    final near = starts([
      (21, 10),
      (21, 20),
      (21, 30),
      (21, 5),
      (21, 40),
      (21, 25),
      (21, 15),
    ]);
    expect(ReminderSuggestion.suggest(near, current), isNull);
    // Nur die letzten 14 zählen: ältere, ganz andere Zeiten stören nicht.
    final mixed = [
      ...starts(List.filled(14, (22, 30))),
      ...starts(List.filled(20, (7, 0))),
    ];
    expect(
      ReminderSuggestion.suggest(mixed, current),
      const TimeOfDay(hour: 22, minute: 30),
    );
    expect(
      ReminderSuggestion.key(const TimeOfDay(hour: 7, minute: 5)),
      '07:05',
    );
  });

  testWidgets('Einstellungen: Vorschlag übernehmen oder ausblenden', (
    tester,
  ) async {
    final services = TestServices(
      seed: [
        for (var i = 0; i < 8; i++)
          testEntry(id: 'e$i', day: DateTime(2026, 10, 20 - i)),
      ],
    );
    // Die Aufnahmen der Seeds beginnen um 21:00; auf 22:40 verschieben.
    final items = services.recordings.items;
    for (var i = 0; i < items.length; i++) {
      final r = items[i];
      items[i] = Recording(
        id: r.id,
        entryId: r.entryId,
        startedAt: DateTime(
          r.startedAt.year,
          r.startedAt.month,
          r.startedAt.day,
          22,
          40,
        ),
        duration: r.duration,
        codec: r.codec,
        container: r.container,
        sampleRate: r.sampleRate,
        bitrate: r.bitrate,
        fileName: r.fileName,
        fileKeyWrapped: r.fileKeyWrapped,
        sizeBytes: r.sizeBytes,
        state: r.state,
        waveform: r.waveform,
      );
    }
    await tester.pumpWidget(
      buildTestScreen(const SettingsScreen(), services: services),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(reminderSuggestionKey), findsOneWidget);
    expect(find.text('Vorschlag: 22:40'), findsOneWidget);

    await tester.tap(find.byKey(reminderSuggestionDismissKey));
    await tester.pumpAndSettle();
    expect(find.byKey(reminderSuggestionKey), findsNothing);
    expect(await services.settings.get('reminderSuggestionDismissed'), '22:40');
  });

  testWidgets('Übernehmen setzt die Erinnerungszeit', (tester) async {
    final services = TestServices(
      seed: [
        for (var i = 0; i < 8; i++)
          testEntry(id: 'e$i', day: DateTime(2026, 10, 20 - i)),
      ],
    );
    // Erinnerung auf 19:00 stellen: die Seeds liegen um 21:00.
    await services.settings.saveReminder(
      const ReminderSettings(enabled: true, hour: 19, minute: 0),
    );
    await tester.pumpWidget(
      buildTestScreen(const SettingsScreen(), services: services),
    );
    await tester.pumpAndSettle();
    expect(find.text('Vorschlag: 21:00'), findsOneWidget);
    await tester.tap(find.byKey(reminderSuggestionApplyKey));
    await tester.pumpAndSettle();
    expect(find.byKey(reminderSuggestionKey), findsNothing);
    expect((await services.settings.reminder()).hour, 21);
  });
}
