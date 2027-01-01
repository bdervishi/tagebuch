import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import 'manifest_providers.dart';

/// Widget-Keys für Tests.
const Key visionTitleFieldKey = Key('vision-title');
const Key visionTextFieldKey = Key('vision-text');
const Key visionSaveKey = Key('vision-save');

/// Blatt "Wunschbild" (D28 Punkt 2): Titel und Text in der Gegenwart. Der
/// Platzhalter zeigt zwei Beispielsätze; gespeichert wird nur, was die
/// Nutzerin schreibt. Liefert `true` nach dem Speichern.
Future<bool> showVisionEditorSheet(
  BuildContext context, {
  Vision? vision,
}) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _VisionEditor(vision: vision),
  );
  return saved ?? false;
}

class _VisionEditor extends ConsumerStatefulWidget {
  const _VisionEditor({this.vision});

  final Vision? vision;

  @override
  ConsumerState<_VisionEditor> createState() => _VisionEditorState();
}

class _VisionEditorState extends ConsumerState<_VisionEditor> {
  late final TextEditingController _title = TextEditingController(
    text: widget.vision?.title ?? '',
  );
  late final TextEditingController _text = TextEditingController(
    text: widget.vision?.text ?? '',
  );
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty || _text.text.trim().isEmpty) return;
    setState(() => _saving = true);
    final ok = await ref
        .read(manifestActionsProvider)
        .saveVision(
          id: widget.vision?.id,
          title: _title.text,
          text: _text.text,
        );
    if (!mounted) return;
    if (!ok) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).visionLimit)),
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.vision == null ? l10n.visionNew : l10n.visionEdit,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.visionEditorHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: visionTitleFieldKey,
              controller: _title,
              autofocus: widget.vision == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.visionTitleLabel),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              key: visionTextFieldKey,
              controller: _text,
              minLines: 4,
              maxLines: 10,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.visionTextLabel,
                hintText: l10n.visionTextPlaceholder,
                alignLabelWithHint: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                key: visionSaveKey,
                onPressed:
                    _saving ||
                        _title.text.trim().isEmpty ||
                        _text.text.trim().isEmpty
                    ? null
                    : _save,
                child: Text(l10n.visionSave),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
