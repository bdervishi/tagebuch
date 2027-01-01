import 'package:diary_reminders/diary_reminders.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/platform_features.dart';
import 'manifest_texts.dart';

/// Widget-Keys für Tests.
const Key manifestCalendarIcsKey = Key('manifest-calendar-ics');
const Key manifestCalendarGoogleKey = Key('manifest-calendar-google');

/// Blatt "Wunschbild in den Kalender" (D28 Punkt 5, Muster D18/D24): ein
/// täglicher Termin zur gewählten Uhrzeit über Google-, Outlook-Link oder
/// Kalenderdatei. Übertragen werden nur Titel und Uhrzeit.
Future<void> showManifestCalendarSheet(
  BuildContext context, {
  required PlatformFeatures features,
  required TimeOfDay time,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    builder: (context) => _Sheet(features: features, time: time),
  );
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.features, required this.time});

  final PlatformFeatures features;
  final TimeOfDay time;

  void _open(BuildContext context, CalendarService service) {
    final l10n = AppLocalizations.of(context);
    features.openExternalLink(
      CalendarLinks.build(
        service,
        hour: time.hour,
        minute: time.minute,
        title: l10n.manifestIcsTitle,
        description: l10n.manifestIcsDescription,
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
    features.downloadCalendarFile('tagebuch-wunschbild.ics', [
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              l10n.manifestCalendarDaily(ManifestTexts.time(context, time)),
              style: theme.textTheme.titleSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (features.canOpenLinks)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Wrap(
                spacing: 4,
                children: [
                  TextButton.icon(
                    key: manifestCalendarGoogleKey,
                    onPressed: () => _open(context, CalendarService.google),
                    icon: const Icon(Icons.event_repeat, size: 18),
                    label: Text(l10n.reminderCalendarGoogle),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        _open(context, CalendarService.outlookPersonal),
                    icon: const Icon(Icons.event, size: 18),
                    label: Text(l10n.reminderCalendarOutlook),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        _open(context, CalendarService.outlookWork),
                    icon: const Icon(Icons.work_outline, size: 18),
                    label: Text(l10n.reminderCalendarOffice),
                  ),
                ],
              ),
            ),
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
