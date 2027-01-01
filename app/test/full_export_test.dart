import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/daten/export_screen.dart';
import 'package:tagebuch_app/features/daten/full_export.dart';
import 'package:tagebuch_app/features/daten/yearbook.dart';
import 'package:tagebuch_app/features/einstellungen/settings_screen.dart';
import 'package:tagebuch_app/features/eintrag/entry_screen.dart';
import 'package:tagebuch_app/features/kalender/calendar_screen.dart';
import 'package:tagebuch_app/services/memory_repositories.dart';

import 'test_app.dart';

/// Vollexport (D32): ZIP mit LIESMICH, Markdown je Tag, JSON und Audio;
/// Bildschirm; zufälliger Eintrag im Kalender.
void main() {
  Future<TestServices> seeded(FakePlatformFeatures features) async {
    final services = TestServices(
      features: features,
      clock: FixedClock(DateTime(2026, 11, 5, 12)),
      seed: [
        testEntry(
          id: 'a',
          day: DateTime(2026, 3, 2),
          transcript: 'Heute ein guter Tag.',
          mood: 4,
          notes: {'good': 'Spaziergang.'},
        ),
        testEntry(
          id: 'b',
          day: DateTime(2025, 12, 31),
          transcript: 'Altes Jahr.',
        ),
      ],
    );
    (services.services.audioFiles as InMemoryAudioFiles).files['rec-a.tgbc'] =
        Uint8List.fromList(List.generate(300, (i) => i % 251));
    final goals = services.services.goalsUseCase();
    final goal = await goals.createGoal(title: 'Laufen');
    await goals.addMilestone(goal.id, 'Schuhe kaufen');
    await services.settings.set(
      PersonalDictionary.settingsKey,
      PersonalDictionary.encodeList(const [
        DictionaryEntry(from: 'Meier', to: 'Maier'),
      ]),
    );
    return services;
  }

  FullExportLabels labels() => FullExportLabels(
    readme: 'LIESMICH-Text',
    yearbookLabels: (book) => YearbookLabels(
      title: 'Jahrbuch ${book.year}',
      statsHeading: 'Zahlen',
      statsLine: 'Zahlen',
      recordingLabel: 'Aufnahme',
      moodLabel: 'Stimmung',
      readLabel: 'Gelesen',
      editedLabel: 'bearbeitet',
      footer: 'Fuß',
      formatMonth: (m) => '${m.month}/${m.year}',
      formatDate: (d) => '${d.day}.${d.month}.${d.year}',
      formatTime: (t) => '${t.hour}:${t.minute.toString().padLeft(2, '0')}',
      moodWord: (m) => 'Stufe $m',
      language: 'de',
    ),
    moodLabel: 'Stimmung',
    readLabel: 'Gelesen',
    editedLabel: 'bearbeitet',
  );

  test('ZIP: LIESMICH, Markdown je Tag, JSON ohne Schlüssel, Audio', () async {
    final services = await seeded(FakePlatformFeatures());
    final result = await FullExport.build(
      services.services,
      labels: labels(),
      promptLabel: (key) => 'L:$key',
      recordingLabel: 'Aufnahme',
      projectName: (_) => null,
      includeAudio: true,
    );
    expect(result.fileName, 'tagebuch-export-2026-11-05.zip');
    expect(result.days, 2);
    expect(result.audioFiles, 1, reason: 'nur rec-a hat eine Datei');

    final zip = ZipDecoder().decodeBytes(result.bytes);
    final names = zip.files.map((f) => f.name).toList();
    expect(
      names,
      containsAll([
        'LIESMICH.txt',
        'eintraege/2026/2026-03-02.md',
        'eintraege/2025/2025-12-31.md',
        'tagebuch.json',
        'audio/rec-a.m4a',
      ]),
    );
    String text(String name) =>
        utf8.decode(zip.findFile(name)!.content as List<int>);
    expect(text('LIESMICH.txt'), 'LIESMICH-Text');
    final md = text('eintraege/2026/2026-03-02.md');
    expect(md, startsWith('# 2.3.2026\n\nStimmung: Stufe 4\n'));
    expect(md, contains('## 21:00 · Aufnahme\n\nHeute ein guter Tag.\n'));
    expect(md, contains('## 21:10 · L:good\n\nSpaziergang.\n'));
    expect(zip.findFile('audio/rec-a.m4a')!.content, hasLength(300));

    final json = jsonDecode(text('tagebuch.json')) as Map<String, Object?>;
    expect(json['format'], 'tagebuch-export');
    expect(json['version'], 1);
    final entries = json['entries'] as List;
    expect(entries, hasLength(2));
    final a = entries.firstWhere((e) => (e as Map)['id'] == 'a') as Map;
    final rec = (a['recordings'] as List).single as Map;
    expect(rec['audioFile'], 'audio/rec-a.m4a');
    expect(rec.containsKey('fileKeyWrapped'), isFalse);
    expect(rec.containsKey('waveform'), isFalse);
    expect(
      ((rec['transcripts'] as List).single as Map)['text'],
      'Heute ein guter Tag.',
    );
    expect((a['notes'] as List).single, containsPair('text', 'Spaziergang.'));
    final goals = json['goals'] as List;
    expect((goals.single as Map)['title'], 'Laufen');
    expect(((goals.single as Map)['milestones'] as List), hasLength(1));
    expect(json['dictionary'], contains('Maier'));
    expect(text('tagebuch.json'), isNot(contains('fileKeyWrapped')));
  });

  test('ohne Audio: keine Audiodateien, audioFile null', () async {
    final services = await seeded(FakePlatformFeatures());
    final result = await FullExport.build(
      services.services,
      labels: labels(),
      promptLabel: (key) => key,
      recordingLabel: 'Aufnahme',
      projectName: (_) => null,
      includeAudio: false,
    );
    final zip = ZipDecoder().decodeBytes(result.bytes);
    expect(zip.files.where((f) => f.name.startsWith('audio/')), isEmpty);
    expect(result.audioFiles, 0);
    final json = utf8.decode(
      zip.findFile('tagebuch.json')!.content as List<int>,
    );
    expect(json, contains('"audioFile": null'));
  });

  testWidgets('Bildschirm: Schalter, ZIP erstellen, Ergebnis', (tester) async {
    final features = FakePlatformFeatures();
    final services = await seeded(features);
    await tester.pumpWidget(
      buildTestScreen(const SettingsScreen(), services: services),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(exportTileKey),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(exportTileKey));
    await tester.pumpAndSettle();
    expect(find.byType(ExportScreen), findsOneWidget);
    expect(find.textContaining('rund 2 kB'), findsOneWidget);

    await tester.tap(find.byKey(exportStartKey));
    await tester.pumpAndSettle();
    expect(features.savedFiles.single.$1, 'tagebuch-export-2026-11-05.zip');
    expect(
      find.text('Export gespeichert: tagebuch-export-2026-11-05.zip'),
      findsOneWidget,
    );
    expect(find.textContaining('2 Tage, 1 Audiodatei'), findsOneWidget);
    final zip = ZipDecoder().decodeBytes(features.savedFiles.single.$2);
    final md = utf8.decode(
      zip.findFile('eintraege/2026/2026-03-02.md')!.content as List<int>,
    );
    expect(md, contains('Gut gelaufen'));
    expect(md, contains('Stimmung: gut'));
    expect(
      utf8.decode(zip.findFile('LIESMICH.txt')!.content as List<int>),
      contains('unverschlüsselt'),
    );
  });

  testWidgets('Kalender: "Zufällig" öffnet einen Eintrag', (tester) async {
    final services = await seeded(FakePlatformFeatures());
    await tester.pumpWidget(
      buildTestScreen(const CalendarScreen(), services: services),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(randomEntryKey));
    await tester.pumpAndSettle();
    expect(find.byType(EntryScreen), findsOneWidget);
    expect(
      find.textContaining(RegExp('Heute ein guter Tag|Altes Jahr')),
      findsOneWidget,
    );
  });

  testWidgets('Kalender: "Zufällig" ohne Einträge zeigt den Hinweis', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestScreen(const CalendarScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(randomEntryKey));
    await tester.pumpAndSettle();
    expect(find.byType(EntryScreen), findsNothing);
    expect(find.text('Noch kein Eintrag.'), findsOneWidget);
  });
}
