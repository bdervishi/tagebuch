import 'package:flutter/material.dart';

import '../../app/motion.dart';
import '../../l10n/app_localizations.dart';
import '../../services/platform_features.dart';
import 'insight_library.dart';

/// Widget-Keys für Tests.
const Key insightCalendarTimeKey = Key('insight-calendar-time');
const Key insightCalendarDownloadKey = Key('insight-calendar-download');

/// Zahl der Tage, die die Kalenderdatei abdeckt (ein Jahr).
const int insightCalendarDays = 365;

/// Dateiname der Kalenderdatei mit den Erkenntnissen.
const String insightCalendarFileName = 'tagebuch-erkenntnisse.ics';

/// Blatt "Täglich erinnern" (D27): Die Erkenntnis jedes Tages als eigener
/// Termin mit Alarm in einer Kalenderdatei für ein Jahr; der Titel des
/// Termins ist die Erkenntnis, so steht sie auf dem Sperrbildschirm. Eine
/// Benachrichtigung aus der Web-App selbst gibt es nicht (D16 Punkt 6);
/// mit den Store-Apps kommt sie. Übertragen werden nur die Sätze aus der
/// Sammlung, Buch und Autor; nie Tagebuchinhalte.
Future<void> showInsightCalendarSheet(
  BuildContext context, {
  required PlatformFeatures features,
  required InsightLibrary library,
  DateTime? now,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) =>
        _InsightCalendarSheet(features: features, library: library, now: now),
  );
}

class _InsightCalendarSheet extends StatefulWidget {
  const _InsightCalendarSheet({
    required this.features,
    required this.library,
    this.now,
  });

  final PlatformFeatures features;
  final InsightLibrary library;
  final DateTime? now;

  @override
  State<_InsightCalendarSheet> createState() => _InsightCalendarSheetState();
}

class _InsightCalendarSheetState extends State<_InsightCalendarSheet> {
  TimeOfDay _time = const TimeOfDay(hour: 7, minute: 30);

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  void _download() {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final from = widget.now ?? DateTime.now();
    final schedule = widget.library.schedule(from, insightCalendarDays);
    widget.features.downloadCalendarFile(insightCalendarFileName, [
      for (final d in schedule)
        CalendarEventSpec(
          hour: _time.hour,
          minute: _time.minute,
          title: d.insight.text(lang),
          description: l10n.insightCalendarDescription(
            d.book.title,
            d.book.author,
          ),
          date: d.day,
        ),
    ]);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.insightCalendarCreated(schedule.length))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      _time,
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return AnimatedPadding(
      duration: Motion.enter,
      curve: Motion.easeOut,
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.insightCalendarTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(l10n.insightCalendarBody, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            ListTile(
              key: insightCalendarTimeKey,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.schedule),
              title: Text(l10n.insightCalendarTime),
              trailing: Text(
                time,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              onTap: _pickTime,
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              key: insightCalendarDownloadKey,
              onPressed: widget.library.isEmpty ? null : _download,
              icon: const Icon(Icons.file_download_outlined),
              label: Text(l10n.insightCalendarDownload),
            ),
            const SizedBox(height: 12),
            Text(l10n.insightCalendarHowTo, style: muted),
            const SizedBox(height: 6),
            Text(l10n.insightCalendarPrivacyNote, style: muted),
          ],
        ),
      ),
    );
  }
}
