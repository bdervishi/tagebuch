import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:meta/meta.dart';

import 'model.dart';

/// Ein Kapitel, das [EpubWriter] schreibt: Titel und Blöcke (dasselbe Modell,
/// das der Parser liefert; Bilder werden ausgelassen).
@immutable
class EpubSourceChapter {
  const EpubSourceChapter({required this.title, required this.blocks});

  final String title;
  final List<EpubBlock> blocks;
}

/// Ein Buch, das [EpubWriter] schreibt.
@immutable
class EpubSource {
  const EpubSource({
    required this.identifier,
    required this.title,
    required this.chapters,
    this.author,
    this.language = 'de',
  });

  /// Eindeutige Kennung (`dc:identifier`), etwa `urn:tagebuch:zarathustra`.
  final String identifier;
  final String title;
  final String? author;
  final String language;
  final List<EpubSourceChapter> chapters;
}

/// Schreibt ein schlankes EPUB 3 im Speicher (D25): `mimetype` zuerst und
/// ungepackt, `container.xml`, OPF mit Manifest und Spine, NAV mit den
/// Kapiteltiteln, je Kapitel eine XHTML-Datei mit Überschrift und Blöcken.
/// Gegenstück zu [EpubDocument.open]: Was hier hineingeht, kommt dort als
/// dieselben Blöcke wieder heraus (Test im Paket). Kein Stil, keine Schrift,
/// keine Skripte, keine Bilder. Gedacht für mitgebrachte gemeinfreie Texte,
/// die die App als Buch in den Reader legt.
class EpubWriter {
  const EpubWriter._();

  static Uint8List write(EpubSource source) {
    final archive = Archive();
    const mimetype = 'application/epub+zip';
    archive.addFile(
      ArchiveFile.noCompress(
        'mimetype',
        mimetype.length,
        utf8.encode(mimetype),
      ),
    );
    void add(String path, String content) {
      final bytes = utf8.encode(content);
      archive.addFile(ArchiveFile(path, bytes.length, bytes));
    }

    add('META-INF/container.xml', _containerXml);
    add('OEBPS/content.opf', _opf(source));
    add('OEBPS/nav.xhtml', _nav(source));
    for (final (i, chapter) in source.chapters.indexed) {
      add('OEBPS/${_chapterFile(i)}', _chapterXhtml(source, chapter));
    }
    return Uint8List.fromList(ZipEncoder().encode(archive)!);
  }

  static String _chapterFile(int index) =>
      'ch${(index + 1).toString().padLeft(3, '0')}.xhtml';

  static const String _containerXml =
      '<?xml version="1.0" encoding="UTF-8"?>\n'
      '<container version="1.0" '
      'xmlns="urn:oasis:names:tc:opendocument:xmlns:container">\n'
      '  <rootfiles>\n'
      '    <rootfile full-path="OEBPS/content.opf" '
      'media-type="application/oebps-package+xml"/>\n'
      '  </rootfiles>\n'
      '</container>\n';

  static String _opf(EpubSource s) {
    final b = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln(
        '<package xmlns="http://www.idpf.org/2007/opf" version="3.0" '
        'unique-identifier="id" xml:lang="${_esc(s.language)}">',
      )
      ..writeln('  <metadata xmlns:dc="http://purl.org/dc/elements/1.1/">')
      ..writeln(
        '    <dc:identifier id="id">${_esc(s.identifier)}</dc:identifier>',
      )
      ..writeln('    <dc:title>${_esc(s.title)}</dc:title>')
      ..writeln('    <dc:language>${_esc(s.language)}</dc:language>');
    if (s.author != null) {
      b.writeln('    <dc:creator>${_esc(s.author!)}</dc:creator>');
    }
    b
      ..writeln('  </metadata>')
      ..writeln('  <manifest>')
      ..writeln(
        '    <item id="nav" href="nav.xhtml" '
        'media-type="application/xhtml+xml" properties="nav"/>',
      );
    for (var i = 0; i < s.chapters.length; i++) {
      b.writeln(
        '    <item id="c$i" href="${_chapterFile(i)}" '
        'media-type="application/xhtml+xml"/>',
      );
    }
    b
      ..writeln('  </manifest>')
      ..writeln('  <spine>');
    for (var i = 0; i < s.chapters.length; i++) {
      b.writeln('    <itemref idref="c$i"/>');
    }
    b
      ..writeln('  </spine>')
      ..writeln('</package>');
    return b.toString();
  }

  static String _nav(EpubSource s) {
    final b = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln(
        '<html xmlns="http://www.w3.org/1999/xhtml" '
        'xmlns:epub="http://www.idpf.org/2007/ops" xml:lang="${_esc(s.language)}">',
      )
      ..writeln('<head><title>${_esc(s.title)}</title></head>')
      ..writeln('<body><nav epub:type="toc"><ol>');
    for (final (i, c) in s.chapters.indexed) {
      b.writeln('<li><a href="${_chapterFile(i)}">${_esc(c.title)}</a></li>');
    }
    b.writeln('</ol></nav></body></html>');
    return b.toString();
  }

  static String _chapterXhtml(EpubSource s, EpubSourceChapter c) {
    final b = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln(
        '<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="${_esc(s.language)}">',
      )
      ..writeln('<head><title>${_esc(c.title)}</title></head>')
      ..writeln('<body>')
      ..writeln('<h1>${_esc(c.title)}</h1>');
    var inList = false;
    void closeList() {
      if (inList) {
        b.writeln('</ul>');
        inList = false;
      }
    }

    for (final block in c.blocks) {
      if (block is! ListItem) closeList();
      switch (block) {
        case Paragraph():
          b.writeln('<p>${_spans(block.spans)}</p>');
        case Heading():
          b.writeln(
            '<h${block.level}>${_spans(block.spans)}</h${block.level}>',
          );
        case Quote():
          b.writeln('<blockquote><p>${_spans(block.spans)}</p></blockquote>');
        case ListItem():
          if (!inList) {
            b.writeln('<ul>');
            inList = true;
          }
          b.writeln('<li>${_spans(block.spans)}</li>');
        case Divider():
          b.writeln('<hr/>');
        case ImageBlock():
          // Bilder werden nicht geschrieben (nur Text, D25).
          break;
      }
    }
    closeList();
    b.writeln('</body></html>');
    return b.toString();
  }

  static String _spans(List<EpubSpan> spans) {
    final b = StringBuffer();
    for (final span in spans) {
      var text = _esc(span.text);
      if (span.italic) text = '<em>$text</em>';
      if (span.bold) text = '<strong>$text</strong>';
      b.write(text);
    }
    return b.toString();
  }

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
