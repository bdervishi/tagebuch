import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/motion.dart';
import '../../data/settings_notifier.dart';
import '../../l10n/app_localizations.dart';

/// Widget-Keys für Tests.
const Key dictionaryAddKey = Key('dictionary-add');
const Key dictionaryFromFieldKey = Key('dictionary-from');
const Key dictionaryToFieldKey = Key('dictionary-to');
const Key dictionarySaveKey = Key('dictionary-save');
Key dictionaryEntryKey(String from) => Key('dictionary-entry-$from');
Key dictionaryDeleteKey(String from) => Key('dictionary-delete-$from');

/// Persönliches Wörterbuch (D29): Begriffe, die die Erkennung regelmäßig
/// falsch schreibt, mit ihrer richtigen Schreibweise. Gilt für neue
/// Transkripte und für "Erneut transkribieren"; bestehende Texte bleiben.
class DictionaryScreen extends ConsumerWidget {
  const DictionaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final entries =
        ref.watch(settingsProvider).value?.dictionary ??
        const <DictionaryEntry>[];
    final notifier = ref.read(settingsProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.dictionaryTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Text(
                l10n.dictionaryIntro,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonalIcon(
                  key: dictionaryAddKey,
                  onPressed: () => showDictionaryEntrySheet(context),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.dictionaryAdd),
                ),
              ),
            ),
            if (entries.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(
                  l10n.dictionaryEmpty,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final e in entries)
                ListTile(
                  key: dictionaryEntryKey(e.from),
                  leading: const Icon(Icons.spellcheck),
                  title: Text(e.to),
                  subtitle: Text(l10n.dictionaryRecognizedAs(e.from)),
                  onTap: () => showDictionaryEntrySheet(context, initial: e),
                  trailing: IconButton(
                    key: dictionaryDeleteKey(e.from),
                    tooltip: l10n.dictionaryDelete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => notifier.removeDictionaryEntry(e.from),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// Öffnet das Blatt "Begriff" zum Anlegen oder Bearbeiten eines Eintrags.
/// [initial] füllt beide Felder vor (Bearbeiten ersetzt den alten Eintrag);
/// [from] füllt nur "Erkannt als" (Angebot aus der Textkorrektur).
Future<void> showDictionaryEntrySheet(
  BuildContext context, {
  DictionaryEntry? initial,
  String? from,
  String? to,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => DictionaryEntrySheet(
      initial: initial,
      from: from ?? initial?.from ?? '',
      to: to ?? initial?.to ?? '',
    ),
  );
}

class DictionaryEntrySheet extends ConsumerStatefulWidget {
  const DictionaryEntrySheet({
    super.key,
    this.initial,
    this.from = '',
    this.to = '',
  });

  final DictionaryEntry? initial;
  final String from;
  final String to;

  @override
  ConsumerState<DictionaryEntrySheet> createState() =>
      _DictionaryEntrySheetState();
}

class _DictionaryEntrySheetState extends ConsumerState<DictionaryEntrySheet> {
  late final TextEditingController _from = TextEditingController(
    text: widget.from,
  );
  late final TextEditingController _to = TextEditingController(text: widget.to);

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  bool get _complete =>
      _from.text.trim().isNotEmpty && _to.text.trim().isNotEmpty;

  Future<void> _save() async {
    if (!_complete) return;
    final navigator = Navigator.of(context);
    final notifier = ref.read(settingsProvider.notifier);
    final current =
        ref.read(settingsProvider).value?.dictionary ??
        const <DictionaryEntry>[];
    final entry = DictionaryEntry(from: _from.text.trim(), to: _to.text.trim());
    final old = widget.initial;
    await notifier.setDictionary([
      for (final e in current)
        if (old == null || e != old) e,
      entry,
    ]);
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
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
            Text(
              widget.initial == null
                  ? l10n.dictionaryAdd
                  : l10n.dictionaryEditTitle,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              key: dictionaryFromFieldKey,
              controller: _from,
              autofocus: widget.from.isEmpty,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: l10n.dictionaryFromLabel,
                hintText: l10n.dictionaryFromHint,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: dictionaryToFieldKey,
              controller: _to,
              autofocus: widget.from.isNotEmpty,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(
                labelText: l10n.dictionaryToLabel,
                hintText: l10n.dictionaryToHint,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: dictionarySaveKey,
              onPressed: _complete ? _save : null,
              child: Text(l10n.dictionarySave),
            ),
          ],
        ),
      ),
    );
  }
}
