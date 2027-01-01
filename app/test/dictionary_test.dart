import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/einstellungen/dictionary_screen.dart';
import 'package:tagebuch_app/features/einstellungen/settings_screen.dart';
import 'package:tagebuch_app/features/einstellungen/transcription_section.dart';

import 'test_app.dart';

/// Persönliches Wörterbuch (D29): Zeile in den Einstellungen, Anlegen,
/// Bearbeiten und Entfernen von Begriffen; Speicherung als Einstellung.
void main() {
  testWidgets('Einstellungen führen zum Wörterbuch; Begriffe anlegen', (
    tester,
  ) async {
    final services = TestServices();
    await tester.pumpWidget(
      buildTestScreen(const SettingsScreen(), services: services),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(dictionaryManageKey),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('Persönliches Wörterbuch'), findsOneWidget);
    await tester.tap(find.byKey(dictionaryManageKey));
    await tester.pumpAndSettle();
    expect(find.byType(DictionaryScreen), findsOneWidget);
    expect(find.textContaining('Noch keine Begriffe'), findsOneWidget);

    await tester.tap(find.byKey(dictionaryAddKey));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byKey(dictionarySaveKey)).onPressed,
      isNull,
      reason: 'leere Felder speichern nichts',
    );
    await tester.enterText(find.byKey(dictionaryFromFieldKey), ' Meier ');
    await tester.enterText(find.byKey(dictionaryToFieldKey), 'Maier');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(dictionarySaveKey));
    await tester.pumpAndSettle();

    expect(find.byKey(dictionaryEntryKey('Meier')), findsOneWidget);
    expect(find.text('Maier'), findsOneWidget);
    expect(find.text('Erkannt als „Meier“'), findsOneWidget);
    expect(
      PersonalDictionary.decodeList(
        await services.settings.get(PersonalDictionary.settingsKey),
      ),
      [const DictionaryEntry(from: 'Meier', to: 'Maier')],
    );

    // Bearbeiten ersetzt den Eintrag statt ihn zu verdoppeln.
    await tester.tap(find.byKey(dictionaryEntryKey('Meier')));
    await tester.pumpAndSettle();
    expect(find.text('Begriff bearbeiten'), findsOneWidget);
    await tester.enterText(find.byKey(dictionaryToFieldKey), 'Mayer');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(dictionarySaveKey));
    await tester.pumpAndSettle();
    expect(find.text('Mayer'), findsOneWidget);
    expect(find.byType(ListTile), findsOneWidget);

    // Entfernen.
    await tester.tap(find.byKey(dictionaryDeleteKey('Meier')));
    await tester.pumpAndSettle();
    expect(find.byKey(dictionaryEntryKey('Meier')), findsNothing);
    expect(find.textContaining('Noch keine Begriffe'), findsOneWidget);
    expect(
      PersonalDictionary.decodeList(
        await services.settings.get(PersonalDictionary.settingsKey),
      ),
      isEmpty,
    );
  });

  testWidgets('Zeile zeigt die Zahl der Begriffe', (tester) async {
    final services = TestServices();
    services.settings.set(
      PersonalDictionary.settingsKey,
      PersonalDictionary.encodeList(const [
        DictionaryEntry(from: 'a', to: 'b'),
        DictionaryEntry(from: 'c', to: 'd'),
      ]),
    );
    await tester.pumpWidget(
      buildTestScreen(const SettingsScreen(), services: services),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(dictionaryManageKey),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('2 Begriffe'), findsOneWidget);
  });
}
