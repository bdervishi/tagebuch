import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/routes.dart';
import '../../data/books_view.dart';
import '../../data/goals_view.dart';
import '../../data/projects_view.dart';
import '../../l10n/app_localizations.dart';
import '../../services/app_services.dart';
import '../../widgets/backup_reminder_card.dart';
import '../../widgets/reveal.dart';
import '../../widgets/surface_card.dart';
import '../bewegung/movement_providers.dart';
import '../bewegung/movement_texts.dart';
import '../wunschbild/manifest_providers.dart';
import '../daten/transfer_support.dart';
import '../erkenntnisse/insight_providers.dart';
import '../zitate/quote_providers.dart';

/// Widget-Keys der Zeilen (für Tests).
const Key moreGoalsRowKey = Key('more-goals');
const Key moreProjectsRowKey = Key('more-projects');
const Key moreBooksRowKey = Key('more-books');
const Key moreMovementRowKey = Key('more-movement');
const Key moreManifestRowKey = Key('more-manifest');
const Key moreQuotesRowKey = Key('more-quotes');
const Key moreInsightsRowKey = Key('more-insights');
const Key moreWeekRowKey = Key('more-week');
const Key moreMonthRowKey = Key('more-month');
const Key moreBackupRowKey = Key('more-backup');

/// Reiter "Mehr": alles, was nicht täglich gebraucht wird, als ruhige Liste
/// von Zeilen mit Symbol, Titel, einer Zeile Zustand und Pfeil: Wege (D19),
/// Projekte (D26), Lesebuch (D21), Bewegung (D24), Zitate (D20), Wochenrückblick (D17) und Backup samt
/// Gerätewechsel (D6, D16). Darunter bei Bedarf die Karte "Zeit für ein
/// Backup". Ein Tipp öffnet die bestehenden Routen. Die Zeilen erscheinen
/// gestaffelt (docs/12); kein Zähler drängt, der Zustand informiert nur.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.moreTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            Reveal(
              index: 0,
              child: _MoreRow(
                key: moreGoalsRowKey,
                icon: Icons.route_outlined,
                title: l10n.goalsTitle,
                state: _goalsState(ref, l10n),
                onTap: () => AppRoutes.openGoals(context),
              ),
            ),
            Reveal(
              index: 1,
              child: _MoreRow(
                key: moreProjectsRowKey,
                icon: Icons.work_outline,
                title: l10n.projectsTitle,
                state: _projectsState(context, ref, l10n),
                onTap: () => AppRoutes.openProjects(context),
              ),
            ),
            Reveal(
              index: 2,
              child: _MoreRow(
                key: moreBooksRowKey,
                icon: Icons.menu_book_outlined,
                title: l10n.booksTitle,
                state: _readingState(ref, l10n),
                onTap: () => AppRoutes.openBooks(context),
              ),
            ),
            Reveal(
              index: 3,
              child: _MoreRow(
                key: moreMovementRowKey,
                icon: Icons.directions_walk,
                title: l10n.movementTitle,
                state: _movementState(context, ref, l10n),
                onTap: () => AppRoutes.openMovement(context),
              ),
            ),
            Reveal(
              index: 4,
              child: _MoreRow(
                key: moreManifestRowKey,
                icon: Icons.self_improvement,
                title: l10n.manifestTitle,
                state: _manifestState(ref, l10n),
                onTap: () => AppRoutes.openManifest(context),
              ),
            ),
            Reveal(
              index: 4,
              child: _MoreRow(
                key: moreQuotesRowKey,
                icon: Icons.format_quote_outlined,
                title: l10n.quotesTitle,
                state: _quoteState(context, ref, l10n),
                onTap: () => AppRoutes.openQuotes(context),
              ),
            ),
            Reveal(
              index: 5,
              child: _MoreRow(
                key: moreInsightsRowKey,
                icon: Icons.auto_stories_outlined,
                title: l10n.insightsTitle,
                state: _insightState(context, ref, l10n),
                onTap: () => AppRoutes.openInsights(context),
              ),
            ),
            Reveal(
              index: 6,
              child: _MoreRow(
                key: moreWeekRowKey,
                icon: Icons.view_week_outlined,
                title: l10n.weekButton,
                state: l10n.moreWeekSubtitle,
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.week),
              ),
            ),
            Reveal(
              index: 6,
              child: _MoreRow(
                key: moreMonthRowKey,
                icon: Icons.calendar_view_month_outlined,
                title: l10n.monthButton,
                state: l10n.moreMonthSubtitle,
                onTap: () => AppRoutes.openMonth(context),
              ),
            ),
            Reveal(
              index: 7,
              child: _MoreRow(
                key: moreBackupRowKey,
                icon: Icons.save_alt,
                title: l10n.moreBackupTitle,
                state: _backupState(context, ref, l10n),
                onTap: () => Navigator.of(context).pushNamed(AppRoutes.backup),
              ),
            ),
            const SizedBox(height: 8),
            const Reveal(index: 8, child: BackupReminderCard()),
          ],
        ),
      ),
    );
  }

  /// "2 aktive Wege · Nächste Etappe: Kapitel 1"; ohne Wege der leise Hinweis.
  /// Während des Ladens leer, damit nichts springt.
  String? _goalsState(WidgetRef ref, AppLocalizations l10n) {
    final goals = ref.watch(activeGoalsProvider).value;
    if (goals == null) return null;
    if (goals.isEmpty) return l10n.moreGoalsEmpty;
    final next = goals.map((g) => g.nextOpen).nonNulls.firstOrNull;
    final nextText = next == null
        ? l10n.moreGoalsNoOpen
        : l10n.moreGoalsNext(next.title);
    return '${l10n.moreGoalsActive(goals.length)} · $nextText';
  }

  /// "2 Projekte · zuletzt 28. Okt.: App"; ohne Projekte der leise Hinweis.
  String? _projectsState(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    final projects = ref.watch(activeProjectsProvider).value;
    if (projects == null) return null;
    if (projects.isEmpty) return l10n.moreProjectsEmpty;
    ProjectView? newest;
    for (final p in projects) {
      final latest = p.latest;
      if (latest == null) continue;
      if (newest == null || latest.day.isAfter(newest.latest!.day)) {
        newest = p;
      }
    }
    final count = l10n.moreProjectsActive(projects.length);
    if (newest == null) return '$count · ${l10n.projectNoEntries}';
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(newest.latest!.day.startOfDay);
    return '$count · ${l10n.moreProjectsLast(date, newest.project.name)}';
  }

  /// "Lese ich: Titel · 2 Passagen"; bei einem angelesenen E-Book (D25)
  /// "Weiterlesen: Titel, Kap. 3"; ohne Buch in Arbeit die leise Frage.
  String? _readingState(WidgetRef ref, AppLocalizations l10n) {
    final state = ref.watch(readingBookProvider);
    if (state.isLoading && !state.hasValue) return null;
    final view = state.value;
    if (view == null) return l10n.moreReadingEmpty;
    final position = view.book.readingPosition;
    if (view.book.hasFile && position != null && position.progress > 0) {
      return l10n.moreContinueReading(
        view.book.title,
        position.chapterIndex + 1,
      );
    }
    return '${l10n.moreReadingLabel(view.book.title)} · '
        '${l10n.bookPassageCount(view.passages.length)}';
  }

  /// "Nächste Pause 15:00 · heute 1 Pause", "Aus" oder "Keine Pausen
  /// eingestellt" (D24). Liegt die nächste Pause nicht heute, steht der
  /// Wochentag davor. Die Zahl informiert nur; kein Soll, kein Vergleich.
  String? _manifestState(WidgetRef ref, AppLocalizations l10n) {
    final state = ref.watch(manifestTodayProvider).value;
    if (state == null) return null;
    if (!state.enabled) return l10n.moreManifestOff;
    final day = state.lessonDay;
    if (state.doneToday) return l10n.moreManifestDone;
    return day == null ? null : l10n.manifestLessonHeading(day, 12);
  }

  String? _movementState(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    final summary = ref.watch(movementSummaryProvider).value;
    if (summary == null) return null;
    if (!summary.enabled) return l10n.moreMovementOff;
    final next = summary.next;
    if (next == null) return l10n.moreMovementNoBreaks;
    final now =
        ref.watch(appServicesProvider).value?.clock.now() ?? DateTime.now();
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(next),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    final sameDay =
        next.year == now.year && next.month == now.month && next.day == now.day;
    final nextText = sameDay
        ? l10n.moreMovementNext(time)
        : l10n.moreMovementNextDay(
            MovementTexts.weekdayShort(
              Localizations.localeOf(context),
              next.weekday,
            ),
            time,
          );
    if (summary.todayCount == 0) return nextText;
    return '$nextText · ${l10n.moreMovementToday(summary.todayCount)}';
  }

  /// Das Zitat des Tages in einer Zeile (die Zeile kürzt mit Auslassung);
  /// ohne Zitat (ausgeschaltet oder leerer Schatz) eine Beschreibung.
  String _quoteState(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    final now =
        ref.watch(appServicesProvider).value?.clock.now() ?? DateTime.now();
    final day = DateTime(now.year, now.month, now.day);
    final quote = ref.watch(quoteForProvider((day, quoteSlotFor(now))));
    if (quote == null) return l10n.moreQuotesEmpty;
    final lang = Localizations.localeOf(context).languageCode;
    return '„${quote.text(lang)}“ · ${quote.author}';
  }

  /// Die Erkenntnis von heute in einer Zeile mit Buch; ausgeschaltet oder
  /// ohne Sammlung eine Beschreibung.
  String _insightState(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    final now =
        ref.watch(appServicesProvider).value?.clock.now() ?? DateTime.now();
    final daily = ref.watch(
      insightForProvider(DateTime(now.year, now.month, now.day)),
    );
    if (daily == null) return l10n.moreInsightsEmpty;
    final lang = Localizations.localeOf(context).languageCode;
    return '${daily.insight.text(lang)} · ${daily.book.title}';
  }

  /// "Letztes Backup: Datum", mit Hinweis ab sieben Tagen, oder "noch keins".
  String? _backupState(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) {
    final backup = ref.watch(lastBackupProvider);
    if (backup.isLoading && !backup.hasValue) return null;
    final last = backup.value;
    if (last == null) return l10n.moreBackupNone;
    final now =
        ref.watch(appServicesProvider).value?.clock.now() ?? DateTime.now();
    final date = MaterialLocalizations.of(context).formatMediumDate(last);
    return now.difference(last) >= BackupReminder.maxAge
        ? l10n.moreBackupStale(date)
        : l10n.backupLast(date);
  }
}

/// Eine Zeile der Liste: Symbol, Titel, eine Zeile Zustand, Pfeil. Die
/// ganze Karte ist tippbar (Ink plus Druck-Rückmeldung aus [SurfaceCard]).
class _MoreRow extends StatelessWidget {
  const _MoreRow({
    super.key,
    required this.icon,
    required this.title,
    required this.state,
    required this.onTap,
  });

  final IconData icon;
  final String title;

  /// Zustand in einer Zeile; `null`, solange er lädt.
  final String? state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = this.state;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SurfaceCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        onTap: onTap,
        child: Row(
          children: [
            Icon(icon, size: 22, color: scheme.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.bodyLarge),
                  if (state != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      state,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
