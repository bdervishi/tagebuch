import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/formats.dart';
import '../../data/books_view.dart';
import '../../data/entry_view.dart';
import '../../data/projects_view.dart';
import '../../l10n/app_localizations.dart';
import '../../services/app_services.dart';
import '../rueckblick/prompts.dart';
import 'yearbook.dart';

/// Widget-Keys für Tests.
Key yearbookYearKey(int year) => Key('yearbook-year-$year');
const Key yearbookFormatHtmlKey = Key('yearbook-format-html');
const Key yearbookFormatEpubKey = Key('yearbook-format-epub');
const Key yearbookSaveKey = Key('yearbook-save');
const Key yearbookToBooksKey = Key('yearbook-to-books');
const Key yearbookDoneKey = Key('yearbook-done');

/// Jahre mit Einträgen oder Lesestellen, neueste zuerst (D31).
final yearbookYearsProvider = FutureProvider<List<int>>((ref) async {
  ref.watch(dataVersionProvider);
  final s = await ref.watch(appServicesProvider.future);
  return Yearbook.years(s);
});

enum YearbookFormat { html, epub }

/// "Jahrbuch" (D31): ein Kalenderjahr als lesbares Dokument, wahlweise als
/// HTML-Datei (lesen, drucken) oder EPUB (E-Reader), oder direkt ins
/// Lesebuch der App gelegt. Die Datei ist unverschlüsselt; die App sagt das.
class YearbookScreen extends ConsumerStatefulWidget {
  const YearbookScreen({super.key});

  @override
  ConsumerState<YearbookScreen> createState() => _YearbookScreenState();
}

class _YearbookScreenState extends ConsumerState<YearbookScreen> {
  int? _year;
  YearbookFormat _format = YearbookFormat.html;
  bool _busy = false;
  String? _doneFileName;
  String? _doneBookTitle;

  YearbookLabels _labels(BuildContext context, Yearbook book) {
    final l10n = AppLocalizations.of(context);
    final materialL10n = MaterialLocalizations.of(context);
    final now = DateTime.now();
    return YearbookLabels(
      title: l10n.yearbookFileTitle(book.year),
      statsHeading: l10n.yearbookStatsHeading,
      statsLine: l10n.monthStats(
        l10n.monthDaysCount(book.daysWithEntry),
        formatDuration(l10n, book.duration),
        l10n.wordCount(book.words),
      ),
      recordingLabel: l10n.yearbookRecordingLabel,
      moodLabel: l10n.yearbookMoodLabel,
      readLabel: l10n.yearbookReadLabel,
      editedLabel: l10n.transcriptEdited,
      footer: l10n.yearbookFooter(materialL10n.formatFullDate(now)),
      formatMonth: materialL10n.formatMonthYear,
      formatDate: materialL10n.formatFullDate,
      formatTime: (t) => formatTime(context, t),
      moodWord: (m) => PromptTexts.mood(l10n, m),
      language: Localizations.localeOf(context).languageCode,
    );
  }

  Future<Yearbook> _load(int year) async {
    final l10n = AppLocalizations.of(context);
    final services = await ref.read(appServicesProvider.future);
    final names = await ref.read(projectNamesProvider.future);
    return Yearbook.load(
      services,
      year,
      promptLabel: (key) => PromptTexts.label(l10n, key),
      recordingLabel: l10n.yearbookRecordingLabel,
      projectName: (id) => names[id],
    );
  }

  Future<void> _save(int year) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _doneFileName = null;
      _doneBookTitle = null;
    });
    try {
      final book = await _load(year);
      if (!mounted) return;
      final labels = _labels(context, book);
      final services = await ref.read(appServicesProvider.future);
      final (fileName, bytes, mime) = switch (_format) {
        YearbookFormat.html => (
          '${book.baseName}.html',
          book.htmlBytes(labels),
          'text/html',
        ),
        YearbookFormat.epub => (
          '${book.baseName}.epub',
          book.toEpub(labels),
          'application/epub+zip',
        ),
      };
      await services.features.saveExportFile(fileName, bytes, mimeType: mime);
      if (mounted) setState(() => _doneFileName = fileName);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toBooks(int year) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _doneFileName = null;
      _doneBookTitle = null;
    });
    try {
      final book = await _load(year);
      if (!mounted) return;
      final labels = _labels(context, book);
      final bytes = book.toEpub(labels);
      final actions = ref.read(bookActionsProvider);
      final created = await actions.create(
        title: labels.title,
        status: BookStatus.reading,
      );
      await actions.attachEpub(created.id, bytes);
      if (mounted) setState(() => _doneBookTitle = labels.title);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final years = ref.watch(yearbookYearsProvider).value;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
      height: 1.4,
    );
    final selected = years == null || years.isEmpty
        ? null
        : (years.contains(_year) ? _year! : years.first);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.yearbookTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(l10n.yearbookIntro, style: muted),
            const SizedBox(height: 16),
            if (years == null)
              Center(
                child: Semantics(
                  label: l10n.loadingLabel,
                  child: const CircularProgressIndicator(),
                ),
              )
            else if (years.isEmpty)
              Text(l10n.yearbookNoEntries, style: muted)
            else ...[
              Text(l10n.yearbookYearHeading, style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final y in years)
                    ChoiceChip(
                      key: yearbookYearKey(y),
                      label: Text('$y'),
                      selected: y == selected,
                      onSelected: (_) => setState(() {
                        _year = y;
                        _doneFileName = null;
                        _doneBookTitle = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                l10n.yearbookFormatHeading,
                style: theme.textTheme.titleSmall,
              ),
              RadioGroup<YearbookFormat>(
                groupValue: _format,
                onChanged: (v) => setState(() => _format = v!),
                child: Column(
                  children: [
                    RadioListTile<YearbookFormat>(
                      key: yearbookFormatHtmlKey,
                      value: YearbookFormat.html,
                      title: Text(l10n.yearbookFormatHtml),
                      subtitle: Text(l10n.yearbookFormatHtmlSubtitle),
                      contentPadding: EdgeInsets.zero,
                    ),
                    RadioListTile<YearbookFormat>(
                      key: yearbookFormatEpubKey,
                      value: YearbookFormat.epub,
                      title: Text(l10n.yearbookFormatEpub),
                      subtitle: Text(l10n.yearbookFormatEpubSubtitle),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(l10n.yearbookPlainWarning, style: muted),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: yearbookSaveKey,
                onPressed: _busy || selected == null
                    ? null
                    : () => _save(selected),
                icon: const Icon(Icons.save_alt),
                label: Text(l10n.yearbookSave),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: yearbookToBooksKey,
                onPressed: _busy || selected == null
                    ? null
                    : () => _toBooks(selected),
                icon: const Icon(Icons.auto_stories_outlined),
                label: Text(l10n.yearbookToBooks),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.yearbookToBooksHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (_busy) ...[
                const SizedBox(height: 16),
                const Center(child: CircularProgressIndicator()),
              ],
              if (_doneFileName != null) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.yearbookDone(_doneFileName!),
                  key: yearbookDoneKey,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(l10n.yearbookDoneHint, style: muted),
              ],
              if (_doneBookTitle != null) ...[
                const SizedBox(height: 16),
                Text(
                  l10n.yearbookInBooks(_doneBookTitle!),
                  key: yearbookDoneKey,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
