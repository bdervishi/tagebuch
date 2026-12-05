import 'dart:convert';

import 'package:diary_epub/diary_epub.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Ein mitgebrachtes gemeinfreies Buch (D25): Eintrag aus
/// `assets/books/books.json`. Der Text liegt in [file] als Kapitel-JSON und
/// wird erst auf Tipp zu einem EPUB gebaut.
@immutable
class BundledBook {
  const BundledBook({
    required this.id,
    required this.title,
    required this.author,
    required this.year,
    required this.language,
    required this.file,
  });

  factory BundledBook.fromJson(Map<String, dynamic> json) => BundledBook(
    id: json['id'] as String,
    title: json['title'] as String,
    author: json['author'] as String,
    year: json['year'] as int,
    language: (json['language'] as String?) ?? 'de',
    file: json['file'] as String,
  );

  final String id;
  final String title;
  final String author;
  final int year;
  final String language;

  /// Asset-Pfad der Kapiteldatei.
  final String file;
}

/// Die Liste der mitgebrachten Bücher und der Bau des EPUB aus der
/// Kapiteldatei. Regeln in `app/assets/books/README.md`.
class BundledBookLibrary {
  const BundledBookLibrary({required this.books, this.bundle});

  static const BundledBookLibrary empty = BundledBookLibrary(books: []);

  /// Pfad der Liste im Asset-Bündel.
  static const String assetPath = 'assets/books/books.json';

  final List<BundledBook> books;

  /// Woher die Kapiteldateien kommen; ohne Angabe [rootBundle].
  final AssetBundle? bundle;

  bool get isEmpty => books.isEmpty;

  static Future<BundledBookLibrary> load({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    final raw = await b.loadString(assetPath);
    return BundledBookLibrary.fromJson(
      jsonDecode(raw) as Map<String, dynamic>,
      bundle: b,
    );
  }

  factory BundledBookLibrary.fromJson(
    Map<String, dynamic> json, {
    AssetBundle? bundle,
  }) => BundledBookLibrary(
    books: [
      for (final b in (json['books'] as List?) ?? const [])
        BundledBook.fromJson(b as Map<String, dynamic>),
    ],
    bundle: bundle,
  );

  BundledBook? byId(String id) => books.where((b) => b.id == id).firstOrNull;

  /// Liest die Kapiteldatei und baut das EPUB im Speicher (einige hundert
  /// Kilobyte, wenige hundert Millisekunden; im Web gibt es kein zweites
  /// Isolat, deshalb bewusst im selben).
  Future<Uint8List> epubOf(BundledBook book) async {
    final raw = await (bundle ?? rootBundle).loadString(book.file);
    return buildEpubFromJson(raw);
  }

  /// Kapitel-JSON zu EPUB-Bytes; reine Funktion, auch für Tests.
  static Uint8List buildEpubFromJson(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return EpubWriter.write(sourceFromJson(json));
  }

  /// Kapitel-JSON (siehe README) zu [EpubSource]: `p` Absatz, `h`
  /// Zwischenüberschrift (Ebene 2), `v` Vers, Zeile für Zeile als Zitat;
  /// `_Wort_` wird kursiv.
  static EpubSource sourceFromJson(Map<String, dynamic> json) {
    final chapters = <EpubSourceChapter>[];
    for (final c in (json['chapters'] as List?) ?? const []) {
      final chapter = c as Map<String, dynamic>;
      final blocks = <EpubBlock>[];
      for (final b in (chapter['blocks'] as List?) ?? const []) {
        final block = b as Map<String, dynamic>;
        final text = block['text'] as String;
        switch (block['t'] as String) {
          case 'h':
            blocks.add(Heading(2, spansOf(text)));
          case 'v':
            for (final line in text.split('\n')) {
              if (line.trim().isNotEmpty) blocks.add(Quote(spansOf(line)));
            }
          default:
            blocks.add(Paragraph(spansOf(text)));
        }
      }
      chapters.add(
        EpubSourceChapter(title: chapter['title'] as String, blocks: blocks),
      );
    }
    return EpubSource(
      identifier: 'urn:tagebuch:book:${json['id']}',
      title: json['title'] as String,
      author: json['author'] as String?,
      language: (json['language'] as String?) ?? 'de',
      chapters: chapters,
    );
  }

  static final RegExp _emphasis = RegExp(r'_([^_]+)_');

  /// Text mit `_Hervorhebung_` zu Spans.
  @visibleForTesting
  static List<EpubSpan> spansOf(String text) {
    final spans = <EpubSpan>[];
    var last = 0;
    for (final m in _emphasis.allMatches(text)) {
      if (m.start > last) spans.add(EpubSpan(text.substring(last, m.start)));
      spans.add(EpubSpan(m.group(1)!, italic: true));
      last = m.end;
    }
    if (last < text.length) spans.add(EpubSpan(text.substring(last)));
    if (spans.isEmpty) spans.add(const EpubSpan(''));
    return spans;
  }
}

/// Die mitgebrachten Bücher; Tests setzen eine feste Liste.
final bundledBooksProvider = FutureProvider<BundledBookLibrary>(
  (ref) => BundledBookLibrary.load(),
);
