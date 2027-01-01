import 'dart:typed_data';

import 'package:diary_stt/diary_stt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/data/settings_notifier.dart';
import 'package:tagebuch_app/features/eintrag/entry_screen.dart';
import 'package:tagebuch_app/features/eintrag/retranscribe_sheet.dart';
import 'package:tagebuch_app/features/eintrag/transcript_edit_sheet.dart';
import 'package:tagebuch_app/services/memory_repositories.dart';

import 'test_app.dart';

/// Neu transkribieren mit anderer Sprache (D33): Blatt mit Sprachwahl, neue
/// primäre Fassung, bisheriger Text bleibt als Version.
void main() {
  Future<TestServices> pumpEntry(
    WidgetTester tester,
    FakeSttEngine fake,
  ) async {
    final services = TestServices(
      seed: [
        testEntry(
          id: 'a',
          day: DateTime(2026, 10, 26),
          transcript: 'Alter Text.',
        ),
      ],
      sttEngine: fake,
      fileTranscriber: fake,
    );
    (services.services.audioFiles as InMemoryAudioFiles).files['rec-a.tgbc'] =
        Uint8List(8000);
    await tester.pumpWidget(
      buildTestScreen(const EntryScreen(entryId: 'a'), services: services),
    );
    await tester.pumpAndSettle();
    return services;
  }

  testWidgets('Sprache wählen, neuer Text, alte Fassung bleibt', (
    tester,
  ) async {
    final services = await pumpEntry(
      tester,
      FakeSttEngine(text: 'New text in English.'),
    );
    expect(find.text('Alter Text.'), findsOneWidget);
    await tester.ensureVisible(find.byKey(transcriptRedoKey('rec-a')));
    await tester.tap(find.byKey(transcriptRedoKey('rec-a')));
    await tester.pumpAndSettle();
    expect(find.text('Neu transkribieren'), findsWidgets);
    expect(find.textContaining('bleibt als Fassung erhalten'), findsOneWidget);
    // Vorgewählt ist die Sprache des bisherigen Texts (de-DE).
    expect(
      tester
          .widget<RadioListTile<TranscriptionLanguage>>(
            find.byKey(retranscribeLanguageKey(TranscriptionLanguage.deDE)),
          )
          .value,
      TranscriptionLanguage.deDE,
    );
    await tester.tap(
      find.byKey(retranscribeLanguageKey(TranscriptionLanguage.en)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(retranscribeStartKey));
    await tester.pumpAndSettle();

    expect(find.text('New text in English.'), findsOneWidget);
    expect(find.text('Alter Text.'), findsNothing);
    final versions = services.transcripts.items
        .where((t) => t.recordingId == 'rec-a')
        .toList();
    expect(versions, hasLength(2));
    final primary = versions.singleWhere((t) => t.isPrimary);
    expect(primary.locale, 'en');
    expect(primary.editedByUser, isFalse);
    expect(versions.singleWhere((t) => !t.isPrimary).text, 'Alter Text.');
    expect(find.byKey(transcriptEditedLabelKey('rec-a')), findsNothing);
  });

  testWidgets('Bearbeiteter Text: Hinweis im Blatt, Bearbeitung bleibt', (
    tester,
  ) async {
    final services = await pumpEntry(
      tester,
      FakeSttEngine(text: 'Neu erkannt.'),
    );
    // Erst bearbeiten (D29).
    await tester.ensureVisible(find.byKey(transcriptEditKey('rec-a')));
    await tester.tap(find.byKey(transcriptEditKey('rec-a')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(transcriptEditFieldKey), 'Von Hand.');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(transcriptEditSaveKey));
    await tester.pumpAndSettle();
    expect(find.byKey(transcriptEditedLabelKey('rec-a')), findsOneWidget);

    await tester.ensureVisible(find.byKey(transcriptRedoKey('rec-a')));
    await tester.tap(find.byKey(transcriptRedoKey('rec-a')));
    await tester.pumpAndSettle();
    expect(find.textContaining('von Hand bearbeitet'), findsOneWidget);
    await tester.tap(find.byKey(retranscribeStartKey));
    await tester.pumpAndSettle();

    expect(find.text('Neu erkannt.'), findsOneWidget);
    expect(find.byKey(transcriptEditedLabelKey('rec-a')), findsNothing);
    final versions = services.transcripts.items
        .where((t) => t.recordingId == 'rec-a')
        .toList();
    expect(versions, hasLength(3), reason: 'Original, Bearbeitung, neu');
    expect(versions.where((t) => t.editedByUser).single.text, 'Von Hand.');
  });

  testWidgets('Ohne Datei-Erkennung keine Taste', (tester) async {
    final services = TestServices(
      seed: [testEntry(id: 'a', day: DateTime(2026, 10, 26))],
    );
    await tester.pumpWidget(
      buildTestScreen(const EntryScreen(entryId: 'a'), services: services),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(transcriptEditKey('rec-a')), findsOneWidget);
    expect(find.byKey(transcriptRedoKey('rec-a')), findsNothing);
  });
}
