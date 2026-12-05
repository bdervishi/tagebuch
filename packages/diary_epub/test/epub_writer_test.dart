import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:diary_epub/diary_epub.dart';
import 'package:test/test.dart';

void main() {
  const source = EpubSource(
    identifier: 'urn:tagebuch:test',
    title: 'Probe & Prüfung',
    author: 'Anna Beispiel',
    chapters: [
      EpubSourceChapter(
        title: 'Erstes Kapitel',
        blocks: [
          Paragraph([
            EpubSpan('Ein Absatz mit '),
            EpubSpan('Nachdruck', italic: true),
            EpubSpan(' und <spitzen> Klammern.'),
          ]),
          Heading(2, [EpubSpan('1.')]),
          Quote([EpubSpan('Erste Zeile')]),
          Quote([EpubSpan('Zweite Zeile')]),
          ListItem([EpubSpan('Punkt')]),
          Divider(),
          Paragraph([EpubSpan('Schluss', bold: true)]),
        ],
      ),
      EpubSourceChapter(
        title: 'Zweites Kapitel',
        blocks: [
          Paragraph([EpubSpan('Kurz.')]),
        ],
      ),
    ],
  );

  test('mimetype steht zuerst und ungepackt', () {
    final bytes = EpubWriter.write(source);
    // Signatur eines ZIP mit "mimetype" als erstem, gespeichertem Eintrag.
    expect(utf8.decode(bytes.sublist(30, 38)), 'mimetype');
    expect(bytes[8] | (bytes[9] << 8), 0, reason: 'Methode 0 = stored');
    final archive = ZipDecoder().decodeBytes(bytes);
    expect(archive.first.name, 'mimetype');
    expect(
      utf8.decode(archive.first.content as List<int>),
      'application/epub+zip',
    );
  });

  test('Parser liest Metadaten, Kapitel und Blöcke zurück', () {
    final Uint8List bytes = EpubWriter.write(source);
    final doc = EpubDocument.open(bytes);
    expect(doc.book.title, 'Probe & Prüfung');
    expect(doc.book.author, 'Anna Beispiel');
    expect(doc.book.language, 'de');
    expect(doc.chapterCount, 2);
    expect(doc.book.chapters.map((c) => c.title), [
      'Erstes Kapitel',
      'Zweites Kapitel',
    ]);
    final blocks = doc.blocksOf(0);
    expect(blocks.first, isA<Heading>());
    expect((blocks.first as Heading).level, 1);
    expect(blocks.first.text, 'Erstes Kapitel');
    // Blöcke haben keine Gleichheit; Darstellung und Spans vergleichen.
    expect(
      blocks.skip(1).map((b) => b.toString()).toList(),
      source.chapters.first.blocks.map((b) => b.toString()).toList(),
    );
    expect(
      (blocks[1] as Paragraph).spans,
      (source.chapters.first.blocks.first as Paragraph).spans,
    );
    expect(doc.blocksOf(1).last.text, 'Kurz.');
  });
}
