import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/daten/yearbook_screen.dart';
import 'package:tagebuch_app/features/einstellungen/dictionary_screen.dart';
import 'package:tagebuch_app/features/einstellungen/settings_screen.dart';
import 'package:tagebuch_app/features/eintrag/entry_screen.dart';
import 'package:tagebuch_app/features/eintrag/transcript_edit_sheet.dart';
import 'package:tagebuch_app/features/kalender/calendar_screen.dart';
import 'package:tagebuch_app/features/rueckblick/month_review_screen.dart';

import 'test_app.dart';

/// Tastaturbedienung über die neueren Bildschirme (docs/03 Abschnitt 9,
/// Punkt 6; D37): Tab erreicht die Hauptaktionen, Enter und Leertaste lösen
/// sie aus, Escape schließt Blätter.
Future<bool> tabTo(WidgetTester tester, Finder target, {int limit = 60}) async {
  for (var i = 0; i < limit; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final focus = FocusManager.instance.primaryFocus;
    if (focus == null || target.evaluate().isEmpty) continue;
    final rect = tester.getRect(target);
    if (rect.contains(focus.rect.center) || focus.rect.overlaps(rect)) {
      return true;
    }
  }
  return false;
}

void main() {
  testWidgets('Wörterbuch: Tab, Enter öffnet das Blatt, Felder, Speichern', (
    tester,
  ) async {
    final services = TestServices();
    await tester.pumpWidget(
      buildTestScreen(const DictionaryScreen(), services: services),
    );
    await tester.pumpAndSettle();
    expect(await tabTo(tester, find.byKey(dictionaryAddKey)), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byKey(dictionaryFromFieldKey), findsOneWidget);
    // Das erste Feld hat den Fokus; tippen, Tab, tippen, Enter speichert.
    await tester.enterText(find.byKey(dictionaryFromFieldKey), 'Meier');
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.enterText(find.byKey(dictionaryToFieldKey), 'Maier');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byKey(dictionaryEntryKey('Meier')), findsOneWidget);
    // Escape schließt ein offenes Blatt ohne Speichern.
    await tester.tap(find.byKey(dictionaryAddKey));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byKey(dictionaryFromFieldKey), findsNothing);
  });

  testWidgets(
    'Eintrag: Tab erreicht Bearbeiten, Enter öffnet, Escape schließt',
    (tester) async {
      final services = TestServices(
        seed: [testEntry(id: 'a', day: DateTime(2026, 9, 6))],
      );
      await tester.pumpWidget(
        buildTestScreen(const EntryScreen(entryId: 'a'), services: services),
      );
      await tester.pumpAndSettle();
      expect(
        await tabTo(tester, find.byKey(transcriptEditKey('rec-a'))),
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byKey(transcriptEditFieldKey), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(transcriptEditFieldKey), findsNothing);
    },
  );

  testWidgets('Einstellungen: Leertaste schaltet einen Schalter', (
    tester,
  ) async {
    final services = TestServices();
    await tester.pumpWidget(
      buildTestScreen(const SettingsScreen(), services: services),
    );
    await tester.pumpAndSettle();
    expect(await tabTo(tester, find.byKey(movementEnabledKey)), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(await services.settings.get('movementEnabled'), 'true');
  });

  testWidgets('Jahrbuch: Tab erreicht Speichern, Enter speichert', (
    tester,
  ) async {
    final features = FakePlatformFeatures();
    final services = TestServices(
      features: features,
      seed: [testEntry(id: 'a', day: DateTime(2026, 9, 6))],
    );
    await tester.pumpWidget(
      buildTestScreen(const YearbookScreen(), services: services),
    );
    await tester.pumpAndSettle();
    expect(await tabTo(tester, find.byKey(yearbookSaveKey)), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(features.savedFiles.single.$1, 'jahrbuch-2026.html');
  });

  testWidgets('Monat: Pfeile per Tab erreichbar, Enter blättert', (
    tester,
  ) async {
    final services = TestServices(
      clock: FixedClock(DateTime(2026, 10, 20)),
      seed: [testEntry(id: 'a', day: DateTime(2026, 10, 3))],
    );
    await tester.pumpWidget(
      buildTestScreen(const MonthReviewScreen(), services: services),
    );
    await tester.pumpAndSettle();
    expect(await tabTo(tester, find.byKey(monthPreviousKey)), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('September 2026'), findsOneWidget);
  });

  testWidgets('Kalender: Suchfeld und Tasten per Tab', (tester) async {
    await tester.pumpWidget(
      buildTestScreen(CalendarScreen(initialMonth: DateTime(2026, 9))),
    );
    await tester.pumpAndSettle();
    expect(await tabTo(tester, find.byKey(searchFieldKey)), isTrue);
    expect(await tabTo(tester, find.byKey(weekButtonKey)), isTrue);
    expect(await tabTo(tester, find.byKey(monthButtonKey)), isTrue);
    expect(await tabTo(tester, find.byKey(randomEntryKey)), isTrue);
  });
}
