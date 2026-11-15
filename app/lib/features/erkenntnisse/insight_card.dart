import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/routes.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/surface_card.dart';
import 'insight_library.dart';
import 'insight_providers.dart';

/// Widget-Key für Tests.
const Key insightCardKey = Key('insight-card');

/// Karte "Erkenntnis des Tages" auf "Heute" (D27): ein Gedanke aus einem der
/// Bücher, mit Buch, Autor und Regal. Ein Tipp öffnet die Sammlung.
/// Erscheint nicht, wenn die Nutzerin Erkenntnisse ausgeschaltet hat.
class InsightCard extends ConsumerWidget {
  const InsightCard({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moment = now ?? DateTime.now();
    final day = DateTime(moment.year, moment.month, moment.day);
    final daily = ref.watch(insightForProvider(day));
    if (daily == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: InsightTile(
        key: insightCardKey,
        daily: daily,
        onTap: () => AppRoutes.openInsights(context),
        semanticLabel: l10n.insightOpenSemantics,
      ),
    );
  }
}

/// Darstellung einer Erkenntnis als weiche Karte: Regal-Etikett, Gedanke,
/// Buch und Autor.
class InsightTile extends StatelessWidget {
  const InsightTile({
    super.key,
    required this.daily,
    this.onTap,
    this.semanticLabel,
  });

  final DailyInsight daily;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    return SurfaceCard(
      onTap: onTap,
      semanticLabel: semanticLabel,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.auto_stories_outlined,
                size: 18,
                color: scheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  daily.tier.name(lang),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            daily.insight.text(lang),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w500,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${daily.book.title} · ${daily.book.author}',
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
