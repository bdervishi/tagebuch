import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/motion.dart';
import '../../data/settings_notifier.dart';
import '../../data/transcription_jobs.dart';
import '../../l10n/app_localizations.dart';
import '../einstellungen/settings_screen.dart';

/// Widget-Keys für Tests.
Key retranscribeLanguageKey(TranscriptionLanguage l) =>
    Key('retranscribe-language-${l.tag}');
const Key retranscribeStartKey = Key('retranscribe-start');

/// Öffnet das Blatt "Neu transkribieren" (D33): Sprache wählen, dann läuft
/// die Erkennung über die gespeicherte Aufnahme neu. Der bisherige Text
/// bleibt als Version erhalten; ein bearbeiteter Text bekommt den Hinweis.
Future<void> showRetranscribeSheet(
  BuildContext context,
  Recording recording,
  Transcript? current,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) =>
        RetranscribeSheet(recording: recording, current: current),
  );
}

class RetranscribeSheet extends ConsumerStatefulWidget {
  const RetranscribeSheet({
    super.key,
    required this.recording,
    required this.current,
  });

  final Recording recording;
  final Transcript? current;

  @override
  ConsumerState<RetranscribeSheet> createState() => _RetranscribeSheetState();
}

class _RetranscribeSheetState extends ConsumerState<RetranscribeSheet> {
  TranscriptionLanguage? _language;

  TranscriptionLanguage _initial() {
    final tag = widget.current?.locale;
    if (tag != null && TranscriptionLanguage.values.any((l) => l.tag == tag)) {
      return TranscriptionLanguage.fromTag(tag);
    }
    return ref.read(settingsProvider).value?.language ??
        TranscriptionLanguage.deDE;
  }

  Future<void> _start() async {
    final navigator = Navigator.of(context);
    final language = _language ?? _initial();
    await ref
        .read(transcriptionJobsProvider.notifier)
        .retranscribe(widget.recording, locale: language.tag);
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = _language ?? _initial();
    final edited = widget.current?.editedByUser ?? false;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedPadding(
      duration: Motion.enter,
      curve: Motion.easeOut,
      padding: EdgeInsets.only(bottom: bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.retranscribeTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              edited ? l10n.retranscribeEditedNote : l10n.retranscribeNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            RadioGroup<TranscriptionLanguage>(
              groupValue: selected,
              onChanged: (v) => setState(() => _language = v),
              child: Column(
                children: [
                  for (final language in TranscriptionLanguage.values)
                    RadioListTile<TranscriptionLanguage>(
                      key: retranscribeLanguageKey(language),
                      value: language,
                      title: Text(languageName(l10n, language)),
                      contentPadding: EdgeInsets.zero,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: retranscribeStartKey,
              onPressed: _start,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retranscribe),
            ),
          ],
        ),
      ),
    );
  }
}
