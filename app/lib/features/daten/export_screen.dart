import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/formats.dart';
import '../../data/projects_view.dart';
import '../../data/size_format.dart';
import '../../l10n/app_localizations.dart';
import '../../services/app_services.dart';
import '../rueckblick/prompts.dart';
import 'full_export.dart';
import 'yearbook.dart';

/// Widget-Keys für Tests.
const Key exportAudioSwitchKey = Key('export-audio');
const Key exportStartKey = Key('export-start');
const Key exportDoneKey = Key('export-done');

/// Geschätzte Größe der Audiodateien für den Hinweis.
final exportAudioBytesProvider = FutureProvider<int>((ref) async {
  final s = await ref.watch(appServicesProvider.future);
  return FullExport.audioBytes(s);
});

/// "Alles exportieren" (D32): das ganze Tagebuch als ZIP mit Markdown je Tag,
/// JSON und wahlweise Audio. Unverschlüsselt; der Bildschirm sagt das.
class ExportScreen extends ConsumerStatefulWidget {
  const ExportScreen({super.key});

  @override
  ConsumerState<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends ConsumerState<ExportScreen> {
  bool _includeAudio = true;
  bool _busy = false;
  FullExportResult? _done;

  YearbookLabels _yearbookLabels(BuildContext context, Yearbook book) {
    final l10n = AppLocalizations.of(context);
    final materialL10n = MaterialLocalizations.of(context);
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
      footer: l10n.yearbookFooter(materialL10n.formatFullDate(DateTime.now())),
      formatMonth: materialL10n.formatMonthYear,
      formatDate: materialL10n.formatFullDate,
      formatTime: (t) => formatTime(context, t),
      moodWord: (m) => PromptTexts.mood(l10n, m),
      language: Localizations.localeOf(context).languageCode,
    );
  }

  Future<void> _start() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _done = null;
    });
    try {
      final l10n = AppLocalizations.of(context);
      final services = await ref.read(appServicesProvider.future);
      final names = await ref.read(projectNamesProvider.future);
      if (!mounted) return;
      final labels = FullExportLabels(
        readme: l10n.exportReadme,
        yearbookLabels: (book) => _yearbookLabels(context, book),
        moodLabel: l10n.yearbookMoodLabel,
        readLabel: l10n.yearbookReadLabel,
        editedLabel: l10n.transcriptEdited,
      );
      final result = await FullExport.build(
        services,
        labels: labels,
        promptLabel: (key) => PromptTexts.label(l10n, key),
        recordingLabel: l10n.yearbookRecordingLabel,
        projectName: (id) => names[id],
        includeAudio: _includeAudio,
      );
      await services.features.saveExportFile(
        result.fileName,
        result.bytes,
        mimeType: 'application/zip',
      );
      if (mounted) setState(() => _done = result);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
      height: 1.4,
    );
    final audioBytes = ref.watch(exportAudioBytesProvider).value;
    final done = _done;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.exportTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Text(l10n.exportIntro, style: muted),
            const SizedBox(height: 12),
            SwitchListTile(
              key: exportAudioSwitchKey,
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.exportIncludeAudio),
              subtitle: Text(
                audioBytes == null
                    ? l10n.exportIncludeAudioSubtitle
                    : l10n.exportIncludeAudioSize(
                        formatBytes(l10n, audioBytes),
                      ),
              ),
              value: _includeAudio,
              onChanged: _busy
                  ? null
                  : (v) => setState(() => _includeAudio = v),
            ),
            const SizedBox(height: 8),
            Text(l10n.yearbookPlainWarning, style: muted),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: exportStartKey,
              onPressed: _busy ? null : _start,
              icon: const Icon(Icons.archive_outlined),
              label: Text(l10n.exportStart),
            ),
            if (_busy) ...[
              const SizedBox(height: 16),
              const Center(child: CircularProgressIndicator()),
            ],
            if (done != null) ...[
              const SizedBox(height: 16),
              Text(
                l10n.exportDone(done.fileName),
                key: exportDoneKey,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.exportDoneDetail(
                  done.days,
                  done.audioFiles,
                  formatBytes(l10n, done.bytes.length),
                ),
                style: muted,
              ),
              const SizedBox(height: 4),
              Text(l10n.yearbookDoneHint, style: muted),
            ],
          ],
        ),
      ),
    );
  }
}
