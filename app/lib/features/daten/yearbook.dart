import 'dart:convert';
import 'dart:typed_data';

import 'package:diary_core/diary_core.dart';
import 'package:diary_epub/diary_epub.dart';

import '../../data/entry_view.dart';
import '../../services/app_services.dart';

/// Ein Stück eines Tages im Jahrbuch (D31): Aufnahme-Text, Notiz oder
/// Projektnotiz, mit Uhrzeit und Etikett.
class YearbookItem {
  const YearbookItem({
    required this.at,
    required this.label,
    required this.text,
    this.edited = false,
  });

  final DateTime at;

  /// Etikett wie "Aufnahme", "Gut gelaufen", "Garten · Gemacht".
  final String label;
  final String text;

  /// Von Hand korrigierter Text (D29).
  final bool edited;
}

/// Eine festgehaltene Lesestelle (D21) im Jahrbuch.
class YearbookPassage {
  const YearbookPassage({
    required this.bookTitle,
    this.author,
    this.page,
    required this.text,
    this.thought,
  });

  final String bookTitle;
  final String? author;
  final String? page;
  final String text;
  final String? thought;
}

class YearbookDay {
  const YearbookDay({
    required this.day,
    this.mood,
    this.items = const [],
    this.passages = const [],
  });

  final LocalDay day;
  final int? mood;
  final List<YearbookItem> items;
  final List<YearbookPassage> passages;
}

class YearbookMonth {
  const YearbookMonth({required this.month, required this.days});

  /// 1 bis 12.
  final int month;
  final List<YearbookDay> days;
}

/// Die Texte, die das Jahrbuch aus der Oberfläche braucht; so bleibt der
/// Baustein ohne Flutter testbar.
class YearbookLabels {
  const YearbookLabels({
    required this.title,
    required this.statsHeading,
    required this.statsLine,
    required this.recordingLabel,
    required this.moodLabel,
    required this.readLabel,
    required this.editedLabel,
    required this.footer,
    required this.formatMonth,
    required this.formatDate,
    required this.formatTime,
    required this.moodWord,
    required this.language,
  });

  /// "Jahrbuch 2026".
  final String title;
  final String statsHeading;

  /// "12 Tage mit Eintrag · 48 Min. 10 Sek. · 3 210 Wörter".
  final String statsLine;
  final String recordingLabel;
  final String moodLabel;
  final String readLabel;
  final String editedLabel;
  final String footer;
  final String Function(DateTime month) formatMonth;
  final String Function(DateTime day) formatDate;
  final String Function(DateTime time) formatTime;
  final String Function(int mood) moodWord;

  /// BCP-47-Sprache des Dokuments.
  final String language;
}

/// Das Jahrbuch (D31): alle Einträge eines Kalenderjahres, nach Monaten und
/// Tagen, als lesbares Dokument. Nur Text; Audio bleibt in der App.
class Yearbook {
  const Yearbook({
    required this.year,
    required this.months,
    required this.daysWithEntry,
    required this.recordings,
    required this.duration,
    required this.words,
  });

  final int year;
  final List<YearbookMonth> months;
  final int daysWithEntry;
  final int recordings;
  final Duration duration;
  final int words;

  bool get isEmpty => months.isEmpty;

  /// Dateiname ohne Endung.
  String get baseName => 'jahrbuch-$year';

  /// Jahre mit mindestens einem Eintrag, neueste zuerst.
  static Future<List<int>> years(AppServices s) async {
    final entries = await s.entries.listAll(s.journalId);
    final set = {for (final e in entries) e.day.year};
    for (final p in await s.books.listAllPassages()) {
      set.add(p.day.year);
    }
    return set.toList()..sort((a, b) => b.compareTo(a));
  }

  /// Lädt das Jahr [year]. [promptLabel] liefert das Etikett zum Impuls,
  /// [projectName] den Projektnamen zur Kennung (oder `null`).
  static Future<Yearbook> load(
    AppServices s,
    int year, {
    required String Function(String promptKey) promptLabel,
    required String recordingLabel,
    required String? Function(String projectId) projectName,
  }) async {
    final entries = [
      for (final e in await s.entries.listAll(s.journalId))
        if (e.day.year == year) e,
    ];
    final byDay = <LocalDay, _DayDraft>{};
    var daysWithEntry = 0;
    var recordings = 0;
    var duration = Duration.zero;
    var words = 0;
    for (final e in entries) {
      final v = await EntryView.load(s, e);
      final items = <YearbookItem>[];
      for (final item in v.items) {
        switch (item) {
          case RecordingItem(:final recording, :final transcript):
            final text = transcript?.text.trim() ?? '';
            if (text.isEmpty) continue;
            items.add(
              YearbookItem(
                at: recording.startedAt,
                label: recordingLabel,
                text: text,
                edited: transcript?.editedByUser ?? false,
              ),
            );
          case NoteItem(:final note):
            if (ReviewPrompts.isActivity(note.promptKey)) continue;
            final key = note.promptKey;
            var label = key == null
                ? promptLabel(ReviewPrompts.free)
                : promptLabel(key);
            final project = note.projectId == null
                ? null
                : projectName(note.projectId!);
            if (project != null) label = '$project · $label';
            items.add(
              YearbookItem(
                at: note.createdAt,
                label: label,
                text: note.text.trim(),
              ),
            );
        }
      }
      if (items.isEmpty && v.mood == null) continue;
      daysWithEntry++;
      recordings += v.recordings.length;
      duration += v.duration;
      words += v.wordCount;
      byDay[e.day] = _DayDraft(mood: v.mood, items: items);
    }
    // Lesestellen des Jahres, auch an Tagen ohne Eintrag (D21).
    final books = <String, Book?>{};
    for (final p in await s.books.listAllPassages()) {
      if (p.day.year != year) continue;
      final book = books[p.bookId] ??= await s.books.bookById(p.bookId);
      if (book == null || book.journalId != s.journalId) continue;
      final draft = byDay.putIfAbsent(p.day, () => _DayDraft(items: []));
      draft.passages.add(
        YearbookPassage(
          bookTitle: book.title,
          author: book.author,
          page: p.page,
          text: p.text.trim(),
          thought: p.thought?.trim(),
        ),
      );
    }
    final days = byDay.keys.toList()..sort((a, b) => a.compareTo(b));
    final months = <YearbookMonth>[];
    for (var m = 1; m <= 12; m++) {
      final inMonth = [
        for (final d in days)
          if (d.month == m)
            YearbookDay(
              day: d,
              mood: byDay[d]!.mood,
              items: byDay[d]!.items,
              passages: byDay[d]!.passages,
            ),
      ];
      if (inMonth.isNotEmpty) {
        months.add(YearbookMonth(month: m, days: inMonth));
      }
    }
    return Yearbook(
      year: year,
      months: months,
      daysWithEntry: daysWithEntry,
      recordings: recordings,
      duration: duration,
      words: words,
    );
  }

  /// Das Jahrbuch als eigenständige HTML-Datei (UTF-8): lesbar im Browser,
  /// druckbar (Seitenumbruch je Monat), ohne Skripte, Bilder oder externe
  /// Quellen.
  String toHtml(YearbookLabels t) {
    final b = StringBuffer();
    b
      ..writeln('<!DOCTYPE html>')
      ..writeln('<html lang="${_esc(t.language)}">')
      ..writeln('<head>')
      ..writeln('<meta charset="utf-8">')
      ..writeln(
        '<meta name="viewport" content="width=device-width, initial-scale=1">',
      )
      ..writeln('<title>${_esc(t.title)}</title>')
      ..writeln('<style>')
      ..writeln(_css)
      ..writeln('</style>')
      ..writeln('</head>')
      ..writeln('<body>')
      ..writeln('<header>')
      ..writeln('<h1>${_esc(t.title)}</h1>')
      ..writeln(
        '<p class="stats"><span class="label">${_esc(t.statsHeading)}</span> ${_esc(t.statsLine)}</p>',
      )
      ..writeln('</header>');
    for (final m in months) {
      b
        ..writeln('<section class="month">')
        ..writeln('<h2>${_esc(t.formatMonth(DateTime(year, m.month)))}</h2>');
      for (final d in m.days) {
        b
          ..writeln('<article class="day">')
          ..writeln('<h3>${_esc(t.formatDate(d.day.startOfDay))}</h3>');
        if (d.mood != null) {
          b.writeln(
            '<p class="mood">${_esc(t.moodLabel)}: ${_esc(t.moodWord(d.mood!))}</p>',
          );
        }
        for (final item in d.items) {
          final edited = item.edited
              ? ' <span class="edited">${_esc(t.editedLabel)}</span>'
              : '';
          b
            ..writeln(
              '<p class="label">${_esc(t.formatTime(item.at))} · ${_esc(item.label)}$edited</p>',
            )
            ..writeln('<p class="text">${_paragraphs(item.text)}</p>');
        }
        if (d.passages.isNotEmpty) {
          b.writeln('<p class="label">${_esc(t.readLabel)}</p>');
          for (final p in d.passages) {
            final source = [
              p.bookTitle,
              if (p.author != null && p.author!.isNotEmpty) p.author!,
              if (p.page != null && p.page!.isNotEmpty) p.page!,
            ].join(' · ');
            b
              ..writeln('<blockquote>')
              ..writeln('<p>${_paragraphs(p.text)}</p>')
              ..writeln('<footer>${_esc(source)}</footer>')
              ..writeln('</blockquote>');
            if (p.thought != null && p.thought!.isNotEmpty) {
              b.writeln('<p class="thought">${_paragraphs(p.thought!)}</p>');
            }
          }
        }
        b.writeln('</article>');
      }
      b.writeln('</section>');
    }
    b
      ..writeln('<footer class="end"><p>${_esc(t.footer)}</p></footer>')
      ..writeln('</body>')
      ..writeln('</html>');
    return b.toString();
  }

  /// Das Jahrbuch als EPUB (ein Kapitel je Monat, davor die Zahlen), zum
  /// Lesen im Lesebuch der App (D25) oder auf einem E-Reader.
  EpubSource toEpubSource(YearbookLabels t) {
    final chapters = <EpubSourceChapter>[
      EpubSourceChapter(
        title: t.statsHeading,
        blocks: [
          Paragraph([EpubSpan(t.statsLine)]),
          Paragraph([EpubSpan(t.footer, italic: true)]),
        ],
      ),
    ];
    for (final m in months) {
      final blocks = <EpubBlock>[];
      for (final d in m.days) {
        blocks.add(Heading(2, [EpubSpan(t.formatDate(d.day.startOfDay))]));
        if (d.mood != null) {
          blocks.add(
            Paragraph([
              EpubSpan('${t.moodLabel}: ${t.moodWord(d.mood!)}', italic: true),
            ]),
          );
        }
        for (final item in d.items) {
          final head =
              '${t.formatTime(item.at)} · ${item.label}'
              '${item.edited ? ' · ${t.editedLabel}' : ''}';
          blocks.add(Paragraph([EpubSpan(head, bold: true)]));
          for (final para in _split(item.text)) {
            blocks.add(Paragraph([EpubSpan(para)]));
          }
        }
        if (d.passages.isNotEmpty) {
          blocks.add(Paragraph([EpubSpan(t.readLabel, bold: true)]));
          for (final p in d.passages) {
            final source = [
              p.bookTitle,
              if (p.author != null && p.author!.isNotEmpty) p.author!,
              if (p.page != null && p.page!.isNotEmpty) p.page!,
            ].join(' · ');
            blocks
              ..add(Quote([EpubSpan(p.text)]))
              ..add(Paragraph([EpubSpan(source, italic: true)]));
            if (p.thought != null && p.thought!.isNotEmpty) {
              blocks.add(Paragraph([EpubSpan(p.thought!)]));
            }
          }
        }
        blocks.add(const Divider());
      }
      chapters.add(
        EpubSourceChapter(
          title: t.formatMonth(DateTime(year, m.month)),
          blocks: blocks,
        ),
      );
    }
    return EpubSource(
      identifier: 'urn:tagebuch:jahrbuch:$year',
      title: t.title,
      language: t.language,
      chapters: chapters,
    );
  }

  Uint8List toEpub(YearbookLabels t) => EpubWriter.write(toEpubSource(t));

  Uint8List htmlBytes(YearbookLabels t) =>
      Uint8List.fromList(utf8.encode(toHtml(t)));

  static List<String> _split(String text) => [
    for (final p in text.split(RegExp(r'\n\s*\n')))
      if (p.trim().isNotEmpty) p.trim(),
  ];

  static String _paragraphs(String text) =>
      _split(text).map(_esc).join('</p>\n<p class="text">');

  static String _esc(String s) =>
      const HtmlEscape(HtmlEscapeMode.element)
          .convert(s)
          .replaceAll('"', '&quot;');

  static const String _css = '''
:root { color-scheme: light dark; }
body { font-family: Georgia, "Times New Roman", serif; line-height: 1.5;
  max-width: 42em; margin: 0 auto; padding: 1.5rem 1rem 3rem; }
header h1 { font-size: 2rem; margin: 0 0 .25rem; }
.stats { color: #555; margin: 0 0 2rem; }
.stats .label { font-weight: 600; }
.month { page-break-before: always; break-before: page; }
.month:first-of-type { page-break-before: auto; break-before: auto; }
h2 { font-size: 1.5rem; border-bottom: 1px solid #bbb; padding-bottom: .25rem;
  margin: 2rem 0 1rem; }
.day { margin: 0 0 1.75rem; break-inside: avoid; }
h3 { font-size: 1.1rem; margin: 0 0 .25rem; }
.mood { font-style: italic; color: #555; margin: 0 0 .5rem; }
.label { font-family: system-ui, sans-serif; font-size: .8rem; letter-spacing: .02em;
  text-transform: uppercase; color: #666; margin: .75rem 0 .15rem; }
.label .edited { text-transform: none; letter-spacing: 0; color: #888; }
.text { margin: 0 0 .5rem; white-space: pre-wrap; }
blockquote { margin: .5rem 0 .5rem 1rem; padding-left: .75rem;
  border-left: 3px solid #bbb; }
blockquote footer { font-size: .85rem; color: #666; }
.thought { margin: 0 0 .5rem 1rem; color: #444; }
footer.end { margin-top: 3rem; font-size: .85rem; color: #777; }
@media (prefers-color-scheme: dark) {
  .stats, .mood, .label, blockquote footer, footer.end { color: #aaa; }
  .thought { color: #ccc; }
  h2, blockquote { border-color: #555; }
}
@media print { body { max-width: none; padding: 0; } }
''';
}

class _DayDraft {
  _DayDraft({this.mood, required this.items});
  final int? mood;
  final List<YearbookItem> items;
  final List<YearbookPassage> passages = [];
}
