import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/routes.dart';
import '../../data/books_view.dart';
import '../../data/size_format.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/reveal.dart';
import '../../widgets/surface_card.dart';
import '../reader/epub_import.dart';
import 'book_editor_sheet.dart';
import 'bundled_books.dart';

/// Widget-Keys für Tests.
const Key booksNewKey = Key('books-new');
const Key booksEmptyNewKey = Key('books-empty-new');
const Key booksLoadEpubKey = Key('books-load-epub');
const Key booksBundledSectionKey = Key('books-bundled');

/// Key der Taste "In den Reader laden" eines mitgebrachten Buchs.
Key bundledBookLoadKey(String id) => Key('bundled-load-$id');

/// Key der Taste "Lesen" eines schon geladenen mitgebrachten Buchs.
Key bundledBookOpenKey(String id) => Key('bundled-open-$id');

/// Key der Karte eines Buchs auf dem Bildschirm "Lesebuch".
Key bookCardKey(String bookId) => Key('book-card-$bookId');

/// Key der Abschnittsüberschrift je Status.
Key booksSectionKey(BookStatus status) => Key('books-section-${status.name}');

/// Bildschirm "Lesebuch" (D21): drei Abschnitte "Lese ich", "Vorgemerkt" und
/// "Gelesen" (mit Datum), je Buch eine Karte mit Titel, Autor und Zahl der
/// Passagen. Keine Cover, keine Statistik, keine Empfehlungen. "EPUB laden"
/// (D25) legt ein Buch mit Datei an oder hängt die Datei an ein Buch mit
/// ähnlichem Titel.
class BooksScreen extends ConsumerWidget {
  const BooksScreen({super.key});

  Future<void> _loadEpub(BuildContext context, WidgetRef ref) async {
    final book = await importEpub(context, ref);
    if (book != null && context.mounted) {
      await AppRoutes.openBook(context, book.id);
    }
  }

  static const List<BookStatus> _order = [
    BookStatus.reading,
    BookStatus.planned,
    BookStatus.finished,
  ];

  static String sectionTitle(AppLocalizations l10n, BookStatus status) =>
      switch (status) {
        BookStatus.reading => l10n.booksReadingHeading,
        BookStatus.planned => l10n.booksPlannedHeading,
        BookStatus.finished => l10n.booksFinishedHeading,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final books = ref.watch(booksProvider);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.booksTitle),
        actions: [
          IconButton(
            key: booksLoadEpubKey,
            tooltip: l10n.booksLoadEpub,
            icon: const Icon(Icons.file_open_outlined),
            onPressed: () => _loadEpub(context, ref),
          ),
          IconButton(
            key: booksNewKey,
            tooltip: l10n.booksNew,
            icon: const Icon(Icons.add),
            onPressed: () => showBookEditorSheet(context),
          ),
        ],
      ),
      body: SafeArea(
        child: switch (books) {
          AsyncData(value: final all) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Reveal(index: 0, child: Text(l10n.booksIntro, style: muted)),
              const SizedBox(height: 20),
              if (all.isEmpty)
                Reveal(
                  index: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.booksEmpty, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            key: booksEmptyNewKey,
                            onPressed: () => showBookEditorSheet(context),
                            icon: const Icon(Icons.add),
                            label: Text(l10n.booksNew),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => _loadEpub(context, ref),
                            icon: const Icon(Icons.file_open_outlined),
                            label: Text(l10n.booksLoadEpub),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(l10n.booksLoadEpubHint, style: muted),
                    ],
                  ),
                ),
              ..._bundled(context, ref, all),
              ..._sections(context, all),
            ],
          ),
          AsyncError() => Center(child: Text(l10n.startError)),
          _ => Center(
            child: Semantics(
              label: l10n.loadingLabel,
              child: const CircularProgressIndicator(),
            ),
          ),
        },
      ),
    );
  }

  /// Abschnitt "Mitgebracht" (D25): gemeinfreie Bücher aus dem Asset, je
  /// Buch eine Karte mit "In den Reader laden" oder, wenn ein Buch mit diesem
  /// Titel schon eine Datei hat, "Lesen". Fehlt die Liste oder ist sie leer,
  /// fehlt der Abschnitt.
  List<Widget> _bundled(
    BuildContext context,
    WidgetRef ref,
    List<BookView> all,
  ) {
    final library = ref.watch(bundledBooksProvider).value;
    if (library == null || library.isEmpty) return const [];
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return [
      Reveal(
        index: 1,
        child: Text(
          l10n.booksBundledHeading,
          key: booksBundledSectionKey,
          style: theme.textTheme.titleSmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
      const SizedBox(height: 4),
      Reveal(
        index: 1,
        child: Text(
          l10n.booksBundledHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
      const SizedBox(height: 10),
      for (final book in library.books)
        Reveal(
          index: 2,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _BundledBookCard(
              library: library,
              book: book,
              loaded: all
                  .where(
                    (v) =>
                        v.book.hasFile &&
                        v.book.title.trim().toLowerCase() ==
                            book.title.trim().toLowerCase(),
                  )
                  .firstOrNull
                  ?.book,
            ),
          ),
        ),
      const SizedBox(height: 10),
    ];
  }

  /// Die drei Abschnitte in fester Reihenfolge; leere Abschnitte fehlen. Die
  /// Reveal-Indizes laufen über alle Zeilen durch, damit die Staffelung
  /// gleichmäßig bleibt.
  List<Widget> _sections(BuildContext context, List<BookView> all) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final widgets = <Widget>[];
    var index = 1;
    for (final status in _order) {
      final views = all.where((v) => v.book.status == status).toList();
      if (views.isEmpty) continue;
      if (widgets.isNotEmpty) widgets.add(const SizedBox(height: 20));
      widgets.add(
        Reveal(
          index: index++,
          child: Text(
            sectionTitle(l10n, status),
            key: booksSectionKey(status),
            style: theme.textTheme.titleSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      );
      widgets.add(const SizedBox(height: 10));
      for (final view in views) {
        widgets.add(
          Reveal(
            index: index++,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _BookCard(view: view),
            ),
          ),
        );
      }
    }
    return widgets;
  }
}

/// Ein Buch: Titel, Autor, Zahl der Passagen; bei gelesenen das Datum.
class _BookCard extends StatelessWidget {
  const _BookCard({required this.view});

  final BookView view;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final materialL10n = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final book = view.book;
    final finished = book.status == BookStatus.finished;
    final finishedAt = book.finishedAt;
    final position = book.readingPosition;
    final meta = [
      l10n.bookPassageCount(view.passages.length),
      if (finished && finishedAt != null)
        l10n.bookFinishedOn(materialL10n.formatMediumDate(finishedAt)),
      if (book.hasFile && !finished)
        position == null
            ? l10n.bookFileInfo(formatBytes(l10n, book.fileSizeBytes ?? 0))
            : l10n.readerChapterPage(position.chapterIndex + 1),
    ].join(' · ');
    return SurfaceCard(
      key: bookCardKey(book.id),
      color: finished ? scheme.surfaceContainerLow : null,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      semanticLabel: l10n.openBook,
      onTap: () => AppRoutes.openBook(context, book.id),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            finished ? Icons.check_circle_outline : Icons.menu_book_outlined,
            size: 22,
            color: finished ? scheme.onSurfaceVariant : scheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(book.title, style: theme.textTheme.titleMedium),
                if (book.author != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    book.author!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  meta,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Karte eines mitgebrachten Buchs: Titel, Autor, Jahr, "gemeinfrei"; Taste
/// "In den Reader laden" baut das EPUB und legt es wie ein geladenes ab
/// (gleicher Ablauf, gleiche Rückfrage bei ähnlichem Titel), danach öffnet
/// sich das Buch. Hat ein Buch mit diesem Titel schon eine Datei: "Lesen".
class _BundledBookCard extends ConsumerStatefulWidget {
  const _BundledBookCard({
    required this.library,
    required this.book,
    required this.loaded,
  });

  final BundledBookLibrary library;
  final BundledBook book;
  final Book? loaded;

  @override
  ConsumerState<_BundledBookCard> createState() => _BundledBookCardState();
}

class _BundledBookCardState extends ConsumerState<_BundledBookCard> {
  bool _busy = false;

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final bytes = await widget.library.epubOf(widget.book);
      if (!mounted) return;
      final book = await importEpubBytes(context, ref, bytes);
      if (book != null && mounted) {
        await AppRoutes.openBook(context, book.id);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final book = widget.book;
    final loaded = widget.loaded;
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.auto_stories_outlined, size: 22, color: scheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(book.title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  l10n.booksBundledMeta(book.author, book.year),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                if (loaded != null)
                  FilledButton.tonalIcon(
                    key: bundledBookOpenKey(book.id),
                    onPressed: () => AppRoutes.openBook(context, loaded.id),
                    icon: const Icon(Icons.menu_book_outlined),
                    label: Text(l10n.booksBundledOpen),
                  )
                else if (_busy)
                  Row(
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: Semantics(
                          label: l10n.loadingLabel,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          l10n.booksBundledLoading,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  )
                else
                  FilledButton.icon(
                    key: bundledBookLoadKey(book.id),
                    onPressed: _load,
                    icon: const Icon(Icons.download_outlined),
                    label: Text(l10n.booksBundledLoad),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
