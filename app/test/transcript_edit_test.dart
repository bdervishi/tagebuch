import 'dart:typed_data';

import 'package:diary_core/diary_core.dart';
import 'package:diary_stt/diary_stt.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/eintrag/entry_screen.dart';
import 'package:tagebuch_app/features/eintrag/transcript_edit_sheet.dart';
import 'package:tagebuch_app/services/memory_repositories.dart';

import 'test_app.dart';

/// Transkript korrigieren (D29): Bearbeiten legt eine bearbeitete Version an,
/// das Original bleibt und lässt sich wiederherstellen; eine einzelne
/// Wortänderung wird fürs Wörterbuch angeboten; das Wörterbuch wirkt bei
/// "Erneut transkribieren".
void main() {
  Future<TestServices> pumpEntry(
    WidgetTester tester, {
    String transcript = 'Heute traf ich Meier.',
  }) async {
    final services = TestServices(
      seed: [
        testEntry(id: 'a', day: DateTime(2026, 10, 26), transcript: transcript),
      ],
    );
    await tester.pumpWidget(
      buildTestScreen(const EntryScreen(entryId: 'a'), services: services),
    );
    await tester.pumpAndSettle();
    return services;
  }

  testWidgets('Bearbeiten: neue Version, Kennzeichen, Wörterbuch-Angebot', (
    tester,
  ) async {
    final services = await pumpEntry(tester);
    expect(find.byKey(transcriptEditedLabelKey('rec-a')), findsNothing);
    expect(find.byKey(transcriptRestoreKey('rec-a')), findsNothing);

    await tester.ensureVisible(find.byKey(transcriptEditKey('rec-a')));
    await tester.tap(find.byKey(transcriptEditKey('rec-a')));
    await tester.pumpAndSettle();
    expect(find.byKey(transcriptEditFieldKey), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byKey(transcriptEditSaveKey)).onPressed,
      isNull,
      reason: 'unverändert: nichts zu speichern',
    );

    await tester.enterText(
      find.byKey(transcriptEditFieldKey),
      'Heute traf ich Maier.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(transcriptEditSaveKey));
    await tester.pumpAndSettle();

    expect(find.text('Heute traf ich Maier.'), findsOneWidget);
    expect(find.byKey(transcriptEditedLabelKey('rec-a')), findsOneWidget);
    expect(find.text('bearbeitet'), findsOneWidget);
    expect(find.byKey(transcriptRestoreKey('rec-a')), findsOneWidget);

    final versions = services.transcripts.items
        .where((t) => t.recordingId == 'rec-a')
        .toList();
    expect(versions, hasLength(2));
    final primary = versions.singleWhere((t) => t.isPrimary);
    expect(primary.editedByUser, isTrue);
    expect(primary.text, 'Heute traf ich Maier.');
    final original = versions.singleWhere((t) => !t.isPrimary);
    expect(original.editedByUser, isFalse);
    expect(original.text, 'Heute traf ich Meier.');

    // Genau ein Wort geändert: Angebot fürs Wörterbuch.
    expect(find.text('„Meier“ künftig als „Maier“ schreiben?'), findsOneWidget);
    await tester.tap(find.byKey(dictionaryOfferActionKey));
    await tester.pumpAndSettle();
    final stored = PersonalDictionary.decodeList(
      await services.settings.get(PersonalDictionary.settingsKey),
    );
    expect(stored, [const DictionaryEntry(from: 'Meier', to: 'Maier')]);
  });

  testWidgets('Original wiederherstellen tauscht zurück', (tester) async {
    final services = await pumpEntry(tester);
    await tester.ensureVisible(find.byKey(transcriptEditKey('rec-a')));
    await tester.tap(find.byKey(transcriptEditKey('rec-a')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(transcriptEditFieldKey),
      'Heute traf ich niemanden und blieb zu Hause.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(transcriptEditSaveKey));
    await tester.pumpAndSettle();
    expect(
      find.byKey(dictionaryOfferActionKey),
      findsNothing,
      reason: 'mehrere Wörter geändert: kein Angebot',
    );

    await tester.ensureVisible(find.byKey(transcriptRestoreKey('rec-a')));
    await tester.tap(find.byKey(transcriptRestoreKey('rec-a')));
    await tester.pumpAndSettle();

    expect(find.text('Heute traf ich Meier.'), findsOneWidget);
    expect(find.byKey(transcriptEditedLabelKey('rec-a')), findsNothing);
    expect(find.byKey(transcriptRestoreKey('rec-a')), findsNothing);
    final primary = services.transcripts.items.singleWhere((t) => t.isPrimary);
    expect(primary.editedByUser, isFalse);
    expect(services.transcripts.items, hasLength(2), reason: 'Version bleibt');
  });

  testWidgets('Wörterbuch wirkt bei "Erneut transkribieren"', (tester) async {
    final fake = FakeSttEngine(text: 'Mit Meier in Sankt Gallen.');
    final services = TestServices(
      seed: [testEntry(id: 'a', day: DateTime(2026, 10, 26))],
      sttEngine: fake,
      fileTranscriber: fake,
    );
    services.transcripts.items.clear();
    (services.services.audioFiles as InMemoryAudioFiles).files['rec-a.tgbc'] =
        Uint8List(8000);
    services.settings.set(
      PersonalDictionary.settingsKey,
      PersonalDictionary.encodeList(const [
        DictionaryEntry(from: 'Meier', to: 'Maier'),
        DictionaryEntry(from: 'sankt gallen', to: 'St. Gallen'),
      ]),
    );

    await tester.pumpWidget(
      buildTestScreen(const EntryScreen(entryId: 'a'), services: services),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(retranscribeButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(retranscribeButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Mit Maier in St. Gallen.'), findsOneWidget);
    final transcript = services.transcripts.items.single;
    expect(
      transcript.editedByUser,
      isFalse,
      reason: 'Wörterbuch ist keine Bearbeitung',
    );
    expect(transcript.segments.single.text, 'Mit Maier in St. Gallen.');
  });
}
