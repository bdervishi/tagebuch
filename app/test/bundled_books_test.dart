import 'dart:convert';

import 'package:diary_epub/diary_epub.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/lesebuch/book_detail_screen.dart';
import 'package:tagebuch_app/features/lesebuch/books_screen.dart';
import 'package:tagebuch_app/features/lesebuch/bundled_books.dart';
import 'package:tagebuch_app/features/mehr/more_screen.dart';
import 'package:tagebuch_app/features/reader/reader_screen.dart';

import 'test_app.dart';

/// Mitgebrachte gemeinfreie Bücher (D25): Liste und Dateien im Asset, EPUB
/// im Speicher, Abschnitt "Mitgebracht" im Lesebuch.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late BundledBookLibrary library;
  late BundledBookLibrary preloaded;
  setUpAll(() async {
    library = await BundledBookLibrary.load();
    // Widget-Tests laufen in Fake-Zeit; echtes Lesen aus dem Asset-Bündel
    // käme dort nie an. Deshalb die Kapiteldateien vorab laden.
    final texts = {
      for (final b in library.books)
        b.file: await rootBundle.loadString(b.file),
    };
    preloaded = BundledBookLibrary(
      books: library.books,
      bundle: _MemoryBundle(texts),
    );
  });

  test(
    'Liste: jedes Buch hat Datei, Kapitel mit Text und öffnet als EPUB',
    () async {
      expect(library.books, isNotEmpty);
      for (final book in library.books) {
        final bytes = await library.epubOf(book);
        final doc = EpubDocument.open(bytes);
        expect(doc.book.title, book.title, reason: book.id);
        expect(doc.book.author, book.author);
        expect(doc.chapterCount, greaterThan(0));
        for (var i = 0; i < doc.chapterCount; i++) {
          final blocks = doc.blocksOf(i);
          expect(
            blocks.length,
            greaterThan(1),
            reason: '${book.id} Kapitel $i',
          );
          expect(doc.book.chapters[i].title, isNotEmpty);
        }
      }
    },
  );

  test(
    'Zarathustra: 81 Kapitel, Vorrede beginnt richtig, Hervorhebung',
    () async {
      final book = library.byId('zarathustra')!;
      expect(book.year, 1883);
      final doc = EpubDocument.open(await library.epubOf(book));
      expect(doc.chapterCount, 81);
      expect(doc.book.chapters.first.title, 'Zarathustra’s Vorrede');
      expect(doc.book.chapters.last.title, 'Das Zeichen');
      final blocks = doc.blocksOf(0);
      expect(blocks[1], isA<Heading>());
      expect(blocks[1].text, '1.');
      expect(
        blocks[2].text,
        startsWith('Als Zarathustra dreissig Jahr alt war'),
      );
      final italic = blocks
          .whereType<Paragraph>()
          .expand((p) => p.spans)
          .where((s) => s.italic);
      expect(italic.map((s) => s.text), contains('untergehen'));
      expect(BundledBookLibrary.spansOf('a _b_ c').map((s) => s.toString()), [
        'EpubSpan("a ")',
        'EpubSpan("b" italic)',
        'EpubSpan(" c")',
      ]);
    },
  );

  testWidgets(
    'Lesebuch: "In den Reader laden" legt das Buch verschlüsselt an',
    (tester) async {
      final services = TestServices(bundledBooks: preloaded);
      await tester.pumpWidget(buildTestApp(services: services));
      await tester.pumpAndSettle();
      await openMoreTab(tester);
      await tester.tap(find.byKey(moreBooksRowKey));
      await tester.pumpAndSettle();
      expect(find.byKey(booksBundledSectionKey), findsOneWidget);
      expect(find.text('Also sprach Zarathustra'), findsOneWidget);
      expect(
        find.text('Friedrich Nietzsche · 1883 · gemeinfrei'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(bundledBookLoadKey('zarathustra')));
      await tester.pumpAndSettle();
      final book = services.books.books.single;
      expect(book.title, 'Also sprach Zarathustra');
      expect(book.author, 'Friedrich Nietzsche');
      expect(book.hasFile, isTrue);
      expect(find.byType(BookDetailScreen), findsOneWidget);

      // Lesen öffnet den Reader mit dem ersten Kapitel.
      await tester.tap(find.byKey(bookReadKey));
      await tester.pumpAndSettle();
      expect(find.byType(ReaderScreen), findsOneWidget);
      expect(find.textContaining('Zarathustra’s Vorrede'), findsWidgets);

      // Zurück im Lesebuch: die Karte bietet jetzt "Lesen".
      await tester.tap(find.byKey(readerBackKey));
      await tester.pumpAndSettle();
      // Die Buchdetails haben keinen Material-Zurück-Knopf; wie in books_test.
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop();
      await tester.pumpAndSettle();
      expect(find.byType(BooksScreen), findsOneWidget);
      expect(find.byKey(bundledBookOpenKey('zarathustra')), findsOneWidget);
      expect(find.byKey(bundledBookLoadKey('zarathustra')), findsNothing);
    },
  );
}

/// Asset-Bündel aus vorgeladenen Strings (fertige Futures, keine Ein-/Ausgabe).
class _MemoryBundle extends CachingAssetBundle {
  _MemoryBundle(this.texts);

  final Map<String, String> texts;

  @override
  Future<ByteData> load(String key) async {
    final text = texts[key];
    if (text == null) throw FlutterError('Kein Asset: $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(text)));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) {
    final text = texts[key];
    if (text == null) throw FlutterError('Kein Asset: $key');
    return SynchronousFuture(text);
  }
}
