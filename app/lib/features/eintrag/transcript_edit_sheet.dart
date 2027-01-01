import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/motion.dart';
import '../../data/entry_view.dart';
import '../../data/settings_notifier.dart';
import '../../l10n/app_localizations.dart';
import '../../services/app_services.dart';

/// Widget-Keys für Tests.
const Key transcriptEditFieldKey = Key('transcript-edit-field');
const Key transcriptEditSaveKey = Key('transcript-edit-save');
const Key dictionaryOfferActionKey = Key('transcript-dictionary-offer');

/// Ergebnis des Blatts: der neue primäre Text und, falls genau ein Wort
/// ersetzt wurde, das Angebot für das Wörterbuch (D29).
class TranscriptEditOutcome {
  const TranscriptEditOutcome(this.transcript, this.suggestion);
  final Transcript transcript;
  final DictionaryEntry? suggestion;
}

/// Öffnet das Blatt "Text bearbeiten" für [transcript] und bietet danach,
/// wenn genau ein Wort geändert wurde und das Wörterbuch es noch nicht
/// kennt, per SnackBar "Ins Wörterbuch" an.
Future<void> editTranscript(
  BuildContext context,
  WidgetRef ref,
  Transcript transcript,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final outcome = await showModalBottomSheet<TranscriptEditOutcome?>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => TranscriptEditSheet(transcript: transcript),
  );
  final suggestion = outcome?.suggestion;
  if (suggestion == null) return;
  final settings = ref.read(settingsProvider).value ?? const AppSettings();
  if (settings.personalDictionary.contains(suggestion.from)) return;
  messenger.showSnackBar(
    SnackBar(
      content: Text(l10n.dictionaryOffer(suggestion.from, suggestion.to)),
      duration: const Duration(seconds: 8),
      action: SnackBarAction(
        key: dictionaryOfferActionKey,
        label: l10n.dictionaryOfferAction,
        onPressed: () =>
            ref.read(settingsProvider.notifier).addDictionaryEntry(suggestion),
      ),
    ),
  );
}

/// Blatt mit dem mehrzeiligen Text; "Speichern" legt die bearbeitete Version
/// an (das Original bleibt, D29). Unveränderter Text schließt nur.
class TranscriptEditSheet extends ConsumerStatefulWidget {
  const TranscriptEditSheet({super.key, required this.transcript});

  final Transcript transcript;

  @override
  ConsumerState<TranscriptEditSheet> createState() =>
      _TranscriptEditSheetState();
}

class _TranscriptEditSheetState extends ConsumerState<TranscriptEditSheet> {
  late final TextEditingController _text = TextEditingController(
    text: widget.transcript.text,
  );
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _changed =>
      _text.text.trim() != widget.transcript.text.trim() &&
      _text.text.trim().isNotEmpty;

  Future<void> _save() async {
    if (!_changed || _saving) return;
    setState(() => _saving = true);
    final navigator = Navigator.of(context);
    final services = await ref.read(appServicesProvider.future);
    final edited = await services.transcriptEdit().edit(
      widget.transcript,
      _text.text,
    );
    ref.read(dataVersionProvider.notifier).bump();
    final suggestion = PersonalDictionary.singleWordChange(
      widget.transcript.text,
      edited.text,
    );
    if (mounted) navigator.pop(TranscriptEditOutcome(edited, suggestion));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final height = MediaQuery.sizeOf(context).height;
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
            Text(l10n.transcriptEditTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              l10n.transcriptEditNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: height * 0.45),
              child: TextField(
                key: transcriptEditFieldKey,
                controller: _text,
                autofocus: true,
                maxLines: null,
                expands: false,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                autocorrect: true,
                enableSuggestions: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l10n.transcriptHeading,
                  alignLabelWithHint: true,
                ),
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: transcriptEditSaveKey,
              onPressed: _changed && !_saving ? _save : null,
              child: Text(l10n.transcriptEditSave),
            ),
          ],
        ),
      ),
    );
  }
}
