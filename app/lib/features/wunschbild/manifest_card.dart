import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/routes.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/surface_card.dart';
import 'manifest_providers.dart';
import 'manifest_texts.dart';

/// Widget-Keys für Tests.
const Key manifestCardKey = Key('manifest-card');
const Key manifestCardSkipKey = Key('manifest-card-skip');
const Key manifestCardOpenKey = Key('manifest-card-open');
Key manifestCardStartKey(String visionId) => Key('manifest-start-$visionId');

/// Karte "Dein Wunschbild" auf "Heute" (D28 Punkt 5): ab der Uhrzeit bis
/// zum Tagesende, wenn an und heute keine Sitzung festgehalten; je Wunschbild
/// ein Chip, der die Sitzung startet. Ohne Wunschbild führt sie zum
/// Bildschirm. "Heute nicht" schließt sie ohne Eintrag.
class ManifestCard extends ConsumerWidget {
  const ManifestCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(manifestTodayProvider).value;
    if (state == null || !state.showCard) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final actions = ref.read(manifestActionsProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SurfaceCard(
        key: manifestCardKey,
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.self_improvement, size: 20, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.manifestCardTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  ManifestTexts.time(context, state.time),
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
              state.visions.isEmpty
                  ? l10n.manifestCardNoVision
                  : l10n.manifestCardHint(state.minutes),
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            if (state.visions.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final v in state.visions)
                    ActionChip(
                      key: manifestCardStartKey(v.id),
                      avatar: const Icon(Icons.play_arrow, size: 18),
                      label: Text(v.title),
                      onPressed: () => AppRoutes.openManifestSession(
                        context,
                        vision: v,
                        minutes: state.minutes,
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                TextButton(
                  key: manifestCardOpenKey,
                  onPressed: () => AppRoutes.openManifest(context),
                  child: Text(
                    state.visions.isEmpty
                        ? l10n.visionNew
                        : l10n.manifestCardOpen,
                  ),
                ),
                const Spacer(),
                TextButton(
                  key: manifestCardSkipKey,
                  onPressed: actions.dismissToday,
                  child: Text(l10n.movementSkip),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
