import 'dart:convert';

import 'package:diary_core/diary_core.dart';
import 'package:diary_epub/diary_epub.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/daten/yearbook.dart';
import 'package:tagebuch_app/features/daten/yearbook_screen.dart';
import 'package:tagebuch_app/features/einstellungen/settings_screen.dart';

import 'test_app.dart';

YearbookLabels _labels(int year) => YearbookLabels(
  title: 'Jahrbuch $year',
  statsHeading: 'Das Jahr in Zahlen',
  statsLine: '2 Tage mit Eintrag · 3 Min. 0 Sek. · 12 Wörter',
  recordingLabel: 'Aufnahme',
  moodLabel: 'Stimmung',
  readLabel: 'Gelesen',
  editedLabel: 'bearbeitet',
  footer: 'Aus deinem Tagebuch.',
  formatMonth: (m) => 'Monat ${m.month}/${m.year}',
  formatDate: (d) => '${d.day}.${d.month}.${d.year}',
  formatTime: (t) => '${t.hour}:${t.minute.toString().padLeft(2, '0')}',
  moodWord: (m) => 'Stufe $m',
  language: 'de',
);

/// Jahrbuch-Export (D31): Aufbau aus den Diensten, HTML und EPUB, Bildschirm.
void main() {
  Future<TestServices> seeded(FakePlatformFeatures features) async {
    final services = TestServices(
      features: features,
      clock: FixedClock(DateTime(2026, 11, 5, 12)),
      seed: [
        testEntry(
          id: 'a',
          day: DateTime(2026, 3, 2),
          transcript: 'Heute <war> ein guter Tag & mehr.',
          mood: 4,
          notes: {'good': 'Spaziergang.', 'next': 'Anrufen.'},
        ),
        testEntry(
          id: 'b',
          day: DateTime(2026, 10, 9),
          transcript: 'Zweiter Tag.',
          quickNotes: ['Kurz notiert.'],
        ),
        // Anderes Jahr: nicht im Jahrbuch 2026.
        testEntry(
          id: 'c',
          day: DateTime(2025, 12, 31),
          transcript: 'Altes Jahr.',
        ),
      ],
    );
    final projects = services.services.projectsUseCase();
    final project = await projects.createProject(name: 'Garten');
    await projects.logDay(project.id, done: 'Beete umgegraben.');
    final books = services.services.booksUseCase();
    final book = await books.addBook(title: 'Zarathustra', author: 'Nietzsche');
    await books.addPassage(
      book.id,
      text: 'Der Mensch ist ein Seil.',
      page: 'S. 12',
      thought: 'Merken.',
    );
    return services;
  }

  test('Yearbook.load: Monate, Tage, Etiketten, Zahlen, Jahre', () async {
    final services = await seeded(FakePlatformFeatures());
    final years = await Yearbook.years(services.services);
    expect(years, [2026, 2025]);

    final book = await Yearbook.load(
      services.services,
      2026,
      promptLabel: (key) => 'L:$key',
      recordingLabel: 'Aufnahme',
      projectName: (id) => 'Garten',
    );
    expect(book.isEmpty, isFalse);
    expect(book.baseName, 'jahrbuch-2026');
    expect(book.months.map((m) => m.month), [3, 10, 11]);
    expect(book.daysWithEntry, 3, reason: 'Projektnotiz am 5. 11. zählt');
    expect(book.recordings, 2);
    expect(book.duration, const Duration(seconds: 180));

    final march = book.months.first.days.single;
    expect(march.mood, 4);
    expect(march.items.map((i) => i.label), ['Aufnahme', 'L:good', 'L:next']);
    expect(march.items.first.text, 'Heute <war> ein guter Tag & mehr.');

    final november = book.months.last.days.single;
    expect(november.items.single.label, 'Garten · L:project_done');
    expect(november.passages.single.bookTitle, 'Zarathustra');
    expect(november.passages.single.page, 'S. 12');
    expect(november.passages.single.thought, 'Merken.');

    expect(
      (await Yearbook.load(
        services.services,
        2024,
        promptLabel: (k) => k,
        recordingLabel: 'Aufnahme',
        projectName: (_) => null,
      )).isEmpty,
      isTrue,
    );
  });

  test('HTML: eigenständig, maskiert, ohne Skripte', () async {
    final services = await seeded(FakePlatformFeatures());
    final book = await Yearbook.load(
      services.services,
      2026,
      promptLabel: (key) => key,
      recordingLabel: 'Aufnahme',
      projectName: (_) => 'Garten',
    );
    final html = book.toHtml(_labels(2026));
    expect(html, startsWith('<!DOCTYPE html>'));
    expect(html, contains('<title>Jahrbuch 2026</title>'));
    expect(html, contains('<h2>Monat 3/2026</h2>'));
    expect(html, contains('<h3>2.3.2026</h3>'));
    expect(html, contains('Stimmung: Stufe 4'));
    expect(html, contains('Heute &lt;war&gt; ein guter Tag &amp; mehr.'));
    expect(html, isNot(contains('<war>')));
    expect(html, contains('Der Mensch ist ein Seil.'));
    expect(html, contains('Zarathustra · Nietzsche · S. 12'));
    expect(html, contains('Aus deinem Tagebuch.'));
    expect(html, isNot(contains('<script')));
    expect(html, isNot(contains('http')));
    expect(html, isNot(contains('Altes Jahr.')));
    expect(utf8.decode(book.htmlBytes(_labels(2026))), html);
  });

  test('EPUB: Kapitel je Monat, lesbar durch den eigenen Parser', () async {
    final services = await seeded(FakePlatformFeatures());
    final book = await Yearbook.load(
      services.services,
      2026,
      promptLabel: (key) => key,
      recordingLabel: 'Aufnahme',
      projectName: (_) => 'Garten',
    );
    final doc = EpubDocument.open(book.toEpub(_labels(2026)));
    expect(doc.book.title, 'Jahrbuch 2026');
    expect(doc.book.chapters.map((c) => c.title), [
      'Das Jahr in Zahlen',
      'Monat 3/2026',
      'Monat 10/2026',
      'Monat 11/2026',
    ]);
    final blocks = doc.blocksOf(1);
    final texts = [
      for (final b in blocks)
        if (b is EpubTextBlock) b.spans.map((s) => s.text).join(),
    ];
    expect(texts, contains('2.3.2026'));
    expect(texts, contains('Heute <war> ein guter Tag & mehr.'));
    expect(blocks.whereType<Quote>(), isEmpty);
    expect(
      doc.blocksOf(3).whereType<Quote>().single.spans.single.text,
      'Der Mensch ist ein Seil.',
    );
  });

  testWidgets('Bildschirm: Jahr wählen, speichern, ins Lesebuch legen', (
    tester,
  ) async {
    final features = FakePlatformFeatures();
    final services = await seeded(features);
    await tester.pumpWidget(
      buildTestScreen(const SettingsScreen(), services: services),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(yearbookTileKey),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(yearbookTileKey));
    await tester.pumpAndSettle();
    expect(find.byType(YearbookScreen), findsOneWidget);
    expect(find.byKey(yearbookYearKey(2026)), findsOneWidget);
    expect(find.byKey(yearbookYearKey(2025)), findsOneWidget);
    expect(find.textContaining('unverschlüsselt'), findsOneWidget);

    // HTML ist vorgewählt: Datei speichern.
    await tester.tap(find.byKey(yearbookSaveKey));
    await tester.pumpAndSettle();
    expect(features.savedFiles.single.$1, 'jahrbuch-2026.html');
    final html = utf8.decode(features.savedFiles.single.$2);
    expect(html, contains('Jahrbuch 2026'));
    expect(html, contains('Spaziergang.'));
    expect(html, contains('Gut gelaufen'));
    expect(html, contains('Garten · Gemacht'));
    expect(html, contains('Stimmung: gut'));
    await tester.scrollUntilVisible(
      find.byKey(yearbookDoneKey),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Jahrbuch gespeichert: jahrbuch-2026.html'),
      findsOneWidget,
    );

    // Anderes Jahr, EPUB.
    await tester.scrollUntilVisible(
      find.byKey(yearbookYearKey(2025)),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(yearbookYearKey(2025)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(yearbookFormatEpubKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(yearbookSaveKey));
    await tester.pumpAndSettle();
    expect(features.savedFiles.last.$1, 'jahrbuch-2025.epub');
    final doc = EpubDocument.open(features.savedFiles.last.$2);
    expect(doc.book.title, 'Jahrbuch 2025');
    expect(doc.book.chapters, hasLength(2));

    // Ins Lesebuch: verschlüsselt in der App, keine Datei.
    await tester.tap(find.byKey(yearbookToBooksKey));
    await tester.pumpAndSettle();
    expect(features.savedFiles, hasLength(2));
    final yearbook = services.books.books.singleWhere(
      (b) => b.title == 'Jahrbuch 2025',
    );
    expect(yearbook.fileName, isNotNull);
    expect(yearbook.format, BookFormat.epub);
    await tester.scrollUntilVisible(
      find.byKey(yearbookDoneKey),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('„Jahrbuch 2025“ liegt jetzt im Lesebuch.'),
      findsOneWidget,
    );
  });
}
