import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../services/app_services.dart';
import '../../widgets/surface_card.dart';

/// Widget-Keys für Tests.
const Key updateCardKey = Key('update-card');
const Key updateReloadKey = Key('update-reload');

/// Ob eine neue Version bereitliegt: Startwert aus der Plattform, danach
/// jede Meldung während der Sitzung.
final updateReadyProvider = StreamProvider<bool>((ref) async* {
  final features = ref.watch(platformFeaturesProvider);
  yield features.updateReady;
  yield* features.updateReadyChanges;
});

/// Karte "Neue Version bereit" oben auf "Heute" (D16): erscheint, sobald ein
/// neuer Service Worker die Seite übernommen hat; "Neu laden" lädt die
/// Seite aus dem Cache neu. Daten bleiben erhalten, das sagt die Karte. Die
/// Taste steht in eigener Zeile, damit sie auch bei 200 % Text Platz hat.
class UpdateCard extends ConsumerWidget {
  const UpdateCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ready = ref.watch(updateReadyProvider).value ?? false;
    if (!ready) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SurfaceCard(
        key: updateCardKey,
        color: scheme.secondaryContainer,
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.system_update_alt, size: 20, color: scheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.updateReadyTitle,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.updateReadyBody,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              // Gefüllt, nicht tonal: auf der farbigen Karte wäre die tonale
              // Taste sonst kaum als Taste zu erkennen (Trifti B03).
              child: FilledButton(
                key: updateReloadKey,
                onPressed: ref.read(platformFeaturesProvider).reloadApp,
                child: Text(l10n.updateReload),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
