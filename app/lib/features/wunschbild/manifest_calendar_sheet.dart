import 'package:diary_reminders/diary_reminders.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/platform_features.dart';
import 'manifest_texts.dart';

/// Widget-Keys für Tests.
const Key manifestCalendarIcsKey = Key('manifest-calendar-ics');
const Key manifestCalendarGoogleKey = Key('manifest-calendar-google');

/// Blatt "Wunschbild in den Kalender" (D28 Punkt 5, Muster D18/D24): ein
/// täglicher Termin zur Sitzungszeit, dazu einer zur Morgen-Minute, wenn sie
/// an ist (Punkt 8), über Google-, Outlook-Link oder Kalenderdatei.
/// Übertragen werden nur Titel und Uhrzeit.
Future<void> showManifestCalendarSheet(
  BuildContext context, {
  required PlatformFeatures features,
  required TimeOfDay time,
  TimeOfDay? morningTime,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (context) =>
        _Sheet(features: features, time: time, morningTime: morningTime),
  );
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.features, required this.time, this.morningTime});

  final PlatformFeatures features;
  final TimeOfDay time;

  /// Morgen-Minute (D28 Punkt 8) oder `null`, wenn aus.
  final TimeOfDay? morningTime;

  void _open(
    BuildContext context,
    CalendarService service, {
    required bool morning,
  }) {
    final l10n = AppLocalizations.of(context);
    final t = morning ? morningTime! : time;
    features.openExternalLink(
      CalendarLinks.build(
        service,
        hour: t.hour,
        minute: t.minute,
        title: morning ? l10n.morningIcsTitle : l10n.manifestIcsTitle,
        description: morning
            ? l10n.morningIcsDescription
            : l10n.manifestIcsDescription,
      ),
    );
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          CalendarLinks.repeatsDaily(service)
              ? l10n.reminderCalendarOpened
              : l10n.reminderCalendarOpenedSetRepeat,
        ),
      ),
    );
  }

  void _download(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final morning = morningTime;
    features.downloadCalendarFile('tagebuch-wunschbild.ics', [
      if (morning != null)
        CalendarEventSpec(
          hour: morning.hour,
          minute: morning.minute,
          title: l10n.morningIcsTitle,
          description: l10n.morningIcsDescription,
        ),
      CalendarEventSpec(
        hour: time.hour,
        minute: time.minute,
        title: l10n.manifestIcsTitle,
        description: l10n.manifestIcsDescription,
      ),
    ]);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.manifestCalendarCreated)));
  }

  Widget _links(
    BuildContext context,
    AppLocalizations l10n, {
    required bool morning,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: Wrap(
      spacing: 4,
      children: [
        TextButton.icon(
          key: morning ? null : manifestCalendarGoogleKey,
          onPressed: () =>
              _open(context, CalendarService.google, morning: morning),
          icon: const Icon(Icons.event_repeat, size: 18),
          label: Text(l10n.reminderCalendarGoogle),
        ),
        TextButton.icon(
          onPressed: () =>
              _open(context, CalendarService.outlookPersonal, morning: morning),
          icon: const Icon(Icons.event, size: 18),
          label: Text(l10n.reminderCalendarOutlook),
        ),
        TextButton.icon(
          onPressed: () =>
              _open(context, CalendarService.outlookWork, morning: morning),
          icon: const Icon(Icons.work_outline, size: 18),
          label: Text(l10n.reminderCalendarOffice),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final timeStyle = theme.textTheme.titleSmall?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final morning = morningTime;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Text(
              l10n.manifestCalendar,
              style: theme.textTheme.titleMedium,
            ),
          ),
          if (morning != null) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(
                l10n.morningCalendarDaily(ManifestTexts.time(context, morning)),
                style: timeStyle,
              ),
            ),
            if (features.canOpenLinks) _links(context, l10n, morning: true),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              l10n.manifestCalendarDaily(ManifestTexts.time(context, time)),
              style: timeStyle,
            ),
          ),
          if (features.canOpenLinks) _links(context, l10n, morning: false),
          ListTile(
            key: manifestCalendarIcsKey,
            leading: const Icon(Icons.file_download_outlined),
            title: Text(l10n.manifestCalendarIcs),
            subtitle: Text(l10n.movementCalendarIcsSubtitle),
            onTap: () => _download(context),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(l10n.manifestCalendarPrivacyNote, style: muted),
          ),
        ],
      ),
    );
  }
}
