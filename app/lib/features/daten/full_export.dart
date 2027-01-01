import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:diary_core/diary_core.dart';

import '../../services/app_services.dart';
import 'yearbook.dart';

/// Texte für den Vollexport (D32), aus der Oberfläche übergeben.
class FullExportLabels {
  const FullExportLabels({
    required this.readme,
    required this.yearbookLabels,
    required this.moodLabel,
    required this.readLabel,
    required this.editedLabel,
  });

  /// Inhalt der Datei `LIESMICH.txt`.
  final String readme;

  /// Texte des Jahrbuchs je Jahr (Datum, Uhrzeit, Stimmungswörter).
  final YearbookLabels Function(Yearbook yearbook) yearbookLabels;
  final String moodLabel;
  final String readLabel;
  final String editedLabel;
}

/// Ergebnis des Vollexports: die ZIP-Datei und ein paar Zahlen für die
/// Anzeige.
class FullExportResult {
  const FullExportResult({
    required this.fileName,
    required this.bytes,
    required this.days,
    required this.audioFiles,
  });

  final String fileName;
  final Uint8List bytes;
  final int days;
  final int audioFiles;
}

/// Vollexport (D32): das ganze Tagebuch als ZIP, gegen Lock-in. Enthält
/// `LIESMICH.txt`, je Tag eine Markdown-Datei (`eintraege/JJJJ/JJJJ-MM-TT.md`),
/// `tagebuch.json` mit allen Datensätzen ohne Schlüssel und Wellenformen und
/// wahlweise die Audiodateien entschlüsselt in ihrem Container
/// (`audio/<Name>.<Endung>`). Unverschlüsselt; nur auf Tipp.
class FullExport {
  const FullExport._();

  /// Geschätzte Größe der Audiodateien (Summe der gespeicherten Bytes).
  static Future<int> audioBytes(AppServices s) async {
    var sum = 0;
    for (final r in await s.recordings.listAll()) {
      if (r.state != RecordingState.audioDeleted) sum += r.sizeBytes;
    }
    return sum;
  }

  static Future<FullExportResult> build(
    AppServices s, {
    required FullExportLabels labels,
    required String Function(String promptKey) promptLabel,
    required String recordingLabel,
    required String? Function(String projectId) projectName,
    required bool includeAudio,
  }) async {
    final archive = Archive();
    void addText(String path, String text) {
      final bytes = utf8.encode(text);
      archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    addText('LIESMICH.txt', labels.readme);

    // Markdown je Tag über das Jahrbuch (gleiche Auswahl und Etiketten).
    var days = 0;
    for (final year in await Yearbook.years(s)) {
      final book = await Yearbook.load(
        s,
        year,
        promptLabel: promptLabel,
        recordingLabel: recordingLabel,
        projectName: projectName,
      );
      final t = labels.yearbookLabels(book);
      for (final m in book.months) {
        for (final d in m.days) {
          days++;
          addText('eintraege/$year/${d.day.iso}.md', _markdown(d, t, labels));
        }
      }
    }

    // Audio: entschlüsselt in seinem Container.
    var audioFiles = 0;
    final audioPaths = <String, String>{};
    final recordings = await s.recordings.listAll();
    if (includeAudio) {
      for (final r in recordings) {
        if (r.state == RecordingState.audioDeleted) continue;
        final bytes = await s.audioFiles.read(r);
        if (bytes == null) continue;
        final path = 'audio/${_audioName(r)}';
        audioPaths[r.id] = path;
        archive.addFile(ArchiveFile.noCompress(path, bytes.length, bytes));
        audioFiles++;
      }
    }

    addText('tagebuch.json', await _json(s, recordings, audioPaths));

    final now = s.clock.now();
    final stamp = LocalDay.forMoment(now).iso;
    return FullExportResult(
      fileName: 'tagebuch-export-$stamp.zip',
      bytes: Uint8List.fromList(ZipEncoder().encode(archive)!),
      days: days,
      audioFiles: audioFiles,
    );
  }

  static String _audioName(Recording r) {
    var base = r.fileName;
    for (final suffix in const ['.audio.tgbc', '.tgbc']) {
      if (base.endsWith(suffix)) {
        base = base.substring(0, base.length - suffix.length);
        break;
      }
    }
    final ext = switch (r.container) {
      AudioContainer.m4a => 'm4a',
      AudioContainer.adts => 'aac',
      AudioContainer.ogg => 'ogg',
      AudioContainer.webm => 'webm',
    };
    return '$base.$ext';
  }

  static String _markdown(
    YearbookDay d,
    YearbookLabels t,
    FullExportLabels labels,
  ) {
    final b = StringBuffer()
      ..writeln('# ${t.formatDate(d.day.startOfDay)}')
      ..writeln();
    if (d.mood != null) {
      b
        ..writeln('${labels.moodLabel}: ${t.moodWord(d.mood!)}')
        ..writeln();
    }
    for (final item in d.items) {
      final edited = item.edited ? ' · ${labels.editedLabel}' : '';
      b
        ..writeln('## ${t.formatTime(item.at)} · ${item.label}$edited')
        ..writeln()
        ..writeln(item.text)
        ..writeln();
    }
    if (d.passages.isNotEmpty) {
      b
        ..writeln('## ${labels.readLabel}')
        ..writeln();
      for (final p in d.passages) {
        final source = [
          p.bookTitle,
          if (p.author != null && p.author!.isNotEmpty) p.author!,
          if (p.page != null && p.page!.isNotEmpty) p.page!,
        ].join(' · ');
        for (final line in p.text.split('\n')) {
          b.writeln('> $line');
        }
        b
          ..writeln('>')
          ..writeln('> — $source')
          ..writeln();
        if (p.thought != null && p.thought!.isNotEmpty) {
          b
            ..writeln(p.thought)
            ..writeln();
        }
      }
    }
    return b.toString();
  }

  static Future<String> _json(
    AppServices s,
    List<Recording> recordings,
    Map<String, String> audioPaths,
  ) async {
    final entries = await s.entries.listAll(s.journalId);
    final byEntry = <String, List<Recording>>{};
    for (final r in recordings) {
      byEntry.putIfAbsent(r.entryId, () => []).add(r);
    }
    final entryList = <Map<String, Object?>>[];
    for (final e in entries) {
      final recs = <Map<String, Object?>>[];
      for (final r in byEntry[e.id] ?? const <Recording>[]) {
        final m = ModelJson.encodeRecording(r)
          ..remove('fileKeyWrapped')
          ..remove('waveform')
          ..remove('fileName');
        m['audioFile'] = audioPaths[r.id];
        m['transcripts'] = [
          for (final t in await s.transcripts.listForRecording(r.id))
            ModelJson.encodeTranscript(t)..remove('recordingId'),
        ];
        recs.add(m);
      }
      entryList.add({
        ...ModelJson.encodeEntry(e)..remove('journalId'),
        'recordings': recs,
        'notes': [
          for (final n in await s.notes.listForEntry(e.id))
            ModelJson.encodeNote(n)..remove('entryId'),
        ],
      });
    }
    final milestones = <String, List<Map<String, Object?>>>{};
    for (final m in await s.goals.listAllMilestones()) {
      milestones
          .putIfAbsent(m.goalId, () => [])
          .add(ModelJson.encodeMilestone(m)..remove('goalId'));
    }
    final books = <Map<String, Object?>>[];
    for (final b in await s.books.listBooks(s.journalId)) {
      final m = ModelJson.encodeBook(b)
        ..remove('journalId')
        ..remove('fileName')
        ..remove('fileKeyWrapped')
        ..remove('fileSizeBytes')
        ..remove('readingPosition');
      m['passages'] = [
        for (final p in await s.books.listPassages(b.id))
          ModelJson.encodePassage(p)..remove('bookId'),
      ];
      books.add(m);
    }
    final visions = Vision.decodeList(await s.settings.get(Vision.settingsKey));
    final dictionary = PersonalDictionary.decodeList(
      await s.settings.get(PersonalDictionary.settingsKey),
    );
    final out = {
      'format': 'tagebuch-export',
      'version': 1,
      'exportedAt': s.clock.now().toIso8601String(),
      'entries': entryList,
      'goals': [
        for (final g in await s.goals.listAllGoals(s.journalId))
          {
            ...ModelJson.encodeGoal(g)..remove('journalId'),
            'milestones': milestones[g.id] ?? const [],
          },
      ],
      'projects': [
        for (final p in await s.projects.listAll(s.journalId))
          ModelJson.encodeProject(p)..remove('journalId'),
      ],
      'books': books,
      'visions': [
        for (final v in visions) {'title': v.title, 'text': v.text},
      ],
      'dictionary': PersonalDictionary.encodeList(dictionary),
    };
    return const JsonEncoder.withIndent('  ').convert(out);
  }
}
