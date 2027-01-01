import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/formats.dart';
import '../../data/day.dart';
import '../../data/month_review.dart';
import '../../data/projects_view.dart';
import '../../l10n/app_localizations.dart';
import '../../services/app_services.dart';
import '../../widgets/mood_month.dart';
import '../../widgets/reveal.dart';
import '../../widgets/surface_card.dart';
import 'review_sections.dart';

/// Widget-Keys für Tests.
const Key monthPreviousKey = Key('month-previous');
const Key monthNextKey = Key('month-next');
const Key monthStatsKey = Key('month-stats');
const Key monthEmptyKey = Key('month-empty');

/// Monatsrückblick (D30): ein Kalendermonat mit Blättern, die drei schlichten
/// Zahlen (Tage mit Eintrag, Minuten, Wörter), die Stimmung als Raster und
/// dieselben Listen wie die Woche: gut gelaufen, gelernt, als ob, erledigte
/// Schritte, Wege, Projekte, Bewegung. Kein Mittelwert, kein Soll, kein
/// Vergleich mit dem Vormonat, keine KI.
class MonthReviewScreen extends ConsumerStatefulWidget {
  const MonthReviewScreen({super.key, this.initialMonth});

  /// Anfangs angezeigter Monat (erster Tag); sonst der aktuelle.
  final DateTime? initialMonth;

  @override
  ConsumerState<MonthReviewScreen> createState() => _MonthReviewScreenState();
}

class _MonthReviewScreenState extends ConsumerState<MonthReviewScreen> {
  DateTime? _month;

  DateTime _current(AppServices? s) =>
      monthOf(widget.initialMonth ?? s?.clock.now() ?? DateTime.now());

  void _shift(int delta) {
    final base = _month ?? _current(ref.read(appServicesProvider).value);
    setState(() => _month = DateTime(base.year, base.month + delta, 1));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final materialL10n = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final services = ref.watch(appServicesProvider).value;
    final month = _month ?? _current(services);
    final today = monthOf(services?.clock.now() ?? DateTime.now());
    final canGoForward = month.isBefore(today);
    final review = ref.watch(monthReviewProvider((month.year, month.month)));
    final projectNames =
        ref.watch(projectNamesProvider).value ?? const <String, String>{};
    return Scaffold(
      appBar: AppBar(title: Text(l10n.monthTitle)),
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    key: monthPreviousKey,
                    tooltip: l10n.previousMonth,
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _shift(-1),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        materialL10n.formatMonthYear(month),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ),
                  IconButton(
                    key: monthNextKey,
                    tooltip: l10n.nextMonth,
                    icon: const Icon(Icons.chevron_right),
                    onPressed: canGoForward ? () => _shift(1) : null,
                  ),
                ],
              ),
            ),
            Expanded(
              child: switch (review) {
                AsyncData(value: final r) => _MonthBody(
                  review: r,
                  projectNames: projectNames,
                ),
                AsyncError() => Center(child: Text(l10n.startError)),
                _ => Center(
                  child: Semantics(
                    label: l10n.loadingLabel,
                    child: const CircularProgressIndicator(),
                  ),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthBody extends StatelessWidget {
  const _MonthBody({required this.review, required this.projectNames});

  final MonthReview review;
  final Map<String, String> projectNames;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final materialL10n = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final format = materialL10n.formatMediumDate;
    if (review.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Reveal(
            index: 0,
            child: Text(key: monthEmptyKey, l10n.monthEmpty, style: muted),
          ),
        ],
      );
    }
    final anyMood = review.days.any((d) => d.mood != null);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Reveal(
          index: 0,
          child: Text(
            key: monthStatsKey,
            l10n.monthStats(
              l10n.monthDaysCount(review.daysWithEntry),
              formatDuration(l10n, review.duration),
              l10n.wordCount(review.words),
            ),
            style: muted,
          ),
        ),
        const SizedBox(height: 24),
        Reveal(
          index: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.weekMoodHeading, style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              if (anyMood)
                SurfaceCard(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                  child: MoodMonth(
                    days: [for (final d in review.days) d.day],
                    moods: [for (final d in review.days) d.mood],
                    withEntry: [for (final d in review.days) d.hasEntry],
                  ),
                )
              else
                Text(l10n.weekMoodEmpty, style: muted),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Reveal(
          index: 2,
          child: ReviewSection(
            key: const Key('month-good'),
            title: l10n.weekGoodHeading,
            icon: Icons.wb_sunny_outlined,
            items: review.good,
            format: format,
          ),
        ),
        Reveal(
          index: 3,
          child: ReviewSection(
            key: const Key('month-lesson'),
            title: l10n.weekLessonHeading,
            icon: Icons.lightbulb_outline,
            items: review.lesson,
            format: format,
          ),
        ),
        if (review.asIf.isNotEmpty)
          Reveal(
            index: 3,
            child: ReviewSection(
              key: const Key('month-as-if'),
              title: l10n.weekAsIfHeading,
              icon: Icons.self_improvement,
              items: review.asIf,
              format: format,
            ),
          ),
        Reveal(
          index: 4,
          child: ReviewSection(
            key: const Key('month-steps'),
            title: l10n.weekStepsHeading,
            icon: Icons.check_circle_outline,
            items: review.steps,
            format: format,
          ),
        ),
        Reveal(
          index: 5,
          child: ReviewGoalsSection(
            key: const Key('month-goals'),
            title: l10n.monthGoalsHeading,
            goals: review.goals,
            format: format,
          ),
        ),
        Reveal(
          index: 6,
          child: ReviewProjectsSection(
            key: const Key('month-projects'),
            title: l10n.monthProjectsHeading,
            notes: review.projectNotes,
            projectNames: projectNames,
            format: format,
          ),
        ),
        Reveal(
          index: 7,
          child: ReviewSection(
            key: const Key('month-movement'),
            title: l10n.weekMovementHeading,
            icon: Icons.directions_walk,
            items: review.movement,
            format: format,
          ),
        ),
      ],
    );
  }
}
