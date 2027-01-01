import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/routes.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/surface_card.dart';
import 'manifest_providers.dart';
import 'manifest_texts.dart';

/// Widget-Keys für Tests.
const Key morningCardKey = Key('morning-card');
const Key morningCardSkipKey = Key('morning-card-skip');
Key morningCardStartKey(String visionId) => Key('morning-start-$visionId');

/// Karte "Morgen-Minute" auf "Heute" (D28 Punkt 8): ab der Morgenzeit bis
/// zum Mittag, wenn an und heute noch kein Als-ob-Schritt; je Wunschbild ein
/// Chip. "Heute nicht" schließt sie ohne Eintrag.
class MorningCard extends ConsumerWidget {
  const MorningCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(manifestTodayProvider).value;
    if (state == null || !state.showMorningCard || state.visions.isEmpty) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SurfaceCard(
        key: morningCardKey,
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.wb_twilight, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.morningTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  ManifestTexts.time(context, state.morningTime),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              l10n.morningCardHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in state.visions)
                  ActionChip(
                    key: morningCardStartKey(v.id),
                    avatar: const Icon(Icons.play_arrow, size: 18),
                    label: Text(v.title),
                    onPressed: () => AppRoutes.openMorning(context, vision: v),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: morningCardSkipKey,
                onPressed: ref.read(manifestActionsProvider).dismissMorning,
                child: Text(l10n.movementSkip),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
