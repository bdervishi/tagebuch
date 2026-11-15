import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../services/app_services.dart';
import '../../widgets/reveal.dart';
import '../../widgets/surface_card.dart';
import 'insight_calendar_sheet.dart';
import 'insight_card.dart';
import 'insight_library.dart';
import 'insight_providers.dart';

/// Widget-Keys für Tests.
const Key insightsRemindKey = Key('insights-remind');
Key insightBookTileKey(String bookId) => Key('insight-book-$bookId');

/// Bildschirm "Erkenntnisse" (D27): die Erkenntnis von heute, darunter die
/// drei Regale (Alltag, Millionär, Milliardär) mit ihren Büchern; ein Buch
/// klappt seine Erkenntnisse auf. "Täglich erinnern" erzeugt die
/// Kalenderdatei mit einem Termin je Tag. Keine Bewertung, kein Zähler.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final library = ref.watch(insightLibraryProvider).value;
    final features = ref.watch(platformFeaturesProvider);
    final moment = now ?? DateTime.now();
    final day = DateTime(moment.year, moment.month, moment.day);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.insightsTitle)),
      body: SafeArea(
        child: library == null
            ? Center(
                child: Semantics(
                  label: l10n.loadingLabel,
                  child: const CircularProgressIndicator(),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  Reveal(
                    index: 0,
                    child: Text(l10n.insightsIntro, style: muted),
                  ),
                  const SizedBox(height: 20),
                  if (library.forDay(day) case final today?) ...[
                    Reveal(
                      index: 1,
                      child: _Heading(l10n.insightsTodayHeading),
                    ),
                    const SizedBox(height: 10),
                    Reveal(index: 2, child: InsightTile(daily: today)),
                    const SizedBox(height: 12),
                  ],
                  Reveal(
                    index: 3,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.tonalIcon(
                        key: insightsRemindKey,
                        onPressed: () => showInsightCalendarSheet(
                          context,
                          features: features,
                          library: library,
                          now: now,
                        ),
                        icon: const Icon(Icons.notifications_active_outlined),
                        label: Text(l10n.insightsRemindDaily),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  for (final (t, tier) in library.tiers.reversed.indexed) ...[
                    Reveal(
                      index: 4 + t,
                      child: _Heading(
                        '${tier.name(lang)} · '
                        '${l10n.insightsBookCount(library.booksInTier(tier.key).length)}',
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final book in library.booksInTier(tier.key))
                      Reveal(
                        index: 4 + t,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _BookTile(
                            book: book,
                            insights: library.insightsOf(book.id),
                            lang: lang,
                          ),
                        ),
                      ),
                    const SizedBox(height: 14),
                  ],
                  Reveal(
                    index: 8,
                    child: Text(l10n.insightsLicenseNote, style: muted),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.titleSmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// Ein Buch als aufklappbare Karte mit seinen Erkenntnissen.
class _BookTile extends StatelessWidget {
  const _BookTile({
    required this.book,
    required this.insights,
    required this.lang,
  });

  final InsightBook book;
  final List<Insight> insights;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final year = book.year;
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: insightBookTileKey(book.id),
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          leading: Icon(Icons.menu_book_outlined, color: scheme.primary),
          title: Text(book.title, style: theme.textTheme.titleMedium),
          subtitle: Text(
            year == null ? book.author : '${book.author} · $year',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l10n.insightsPerBook(insights.length),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            for (final i in insights)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.circle, size: 6, color: scheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        i.text(lang),
                        style: theme.textTheme.bodyLarge?.copyWith(height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
