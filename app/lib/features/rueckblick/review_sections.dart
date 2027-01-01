import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Gemeinsame Abschnitte von Wochen- und Monatsrückblick (D17, D19, D26,
/// D30): eine Liste datierter Texte, die erledigten Etappen je Weg und die
/// Projektnotizen je Projekt. Keine Zähler als Soll, keine Wertung.
class ReviewSection extends StatelessWidget {
  const ReviewSection({
    super.key,
    required this.title,
    required this.icon,
    required this.items,
    required this.format,
  });

  final String title;
  final IconData icon;
  final List<(LocalDay, String)> items;
  final String Function(DateTime) format;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReviewHeading(title: title, icon: icon),
        const SizedBox(height: 8),
        if (items.isEmpty)
          Text(
            l10n.weekSectionEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          )
        else
          for (final (day, text) in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    format(day.startOfDay),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    text.isEmpty ? l10n.stepCardDone : text,
                    style: theme.textTheme.bodyLarge?.copyWith(height: 1.4),
                  ),
                ],
              ),
            ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// Überschrift eines Abschnitts: Symbol in Primärfarbe und Titel.
class ReviewHeading extends StatelessWidget {
  const ReviewHeading({super.key, required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
      ],
    );
  }
}

/// "Wege diese Woche" / "Wege diesen Monat": je Weg die erledigten Etappen
/// mit Datum, ohne Zähler.
class ReviewGoalsSection extends StatelessWidget {
  const ReviewGoalsSection({
    super.key,
    required this.title,
    required this.goals,
    required this.format,
  });

  final String title;
  final List<(Goal, List<Milestone>)> goals;
  final String Function(DateTime) format;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReviewHeading(title: title, icon: Icons.route_outlined),
        const SizedBox(height: 8),
        if (goals.isEmpty)
          Text(
            l10n.weekSectionEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          )
        else
          for (final (goal, milestones) in goals)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(goal.title, style: theme.textTheme.titleSmall),
                  for (final m in milestones)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.check,
                            size: 18,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              m.title,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                height: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            format(m.doneAt!),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        const SizedBox(height: 24),
      ],
    );
  }
}

/// "Projekte diese Woche" / "Projekte diesen Monat" (D26): je Projekt die
/// Notizen des Zeitraums mit Datum und Etikett ("Gemacht", "Gut gelaufen").
/// Projekte ohne Notizen fehlen; ohne jede nur die leise Leerzeile.
class ReviewProjectsSection extends StatelessWidget {
  const ReviewProjectsSection({
    super.key,
    required this.title,
    required this.notes,
    required this.projectNames,
    required this.format,
  });

  final String title;

  /// Projektnotizen mit ihrem Tag, älteste zuerst.
  final List<(LocalDay, EntryNote)> notes;
  final Map<String, String> projectNames;
  final String Function(DateTime) format;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final byProject = <String, List<(LocalDay, EntryNote)>>{};
    for (final (day, n) in notes) {
      final id = n.projectId;
      if (id == null) continue;
      byProject.putIfAbsent(id, () => []).add((day, n));
    }
    final ids = byProject.keys.toList()
      ..sort((a, b) => (projectNames[a] ?? a).compareTo(projectNames[b] ?? b));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReviewHeading(title: title, icon: Icons.work_outline),
        const SizedBox(height: 8),
        if (ids.isEmpty)
          Text(
            l10n.weekSectionEmpty,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          )
        else
          for (final id in ids)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    projectNames[id] ?? l10n.projectsTitle,
                    style: theme.textTheme.titleSmall,
                  ),
                  for (final (day, n) in byProject[id]!)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            n.promptKey == ReviewPrompts.projectGood
                                ? Icons.wb_sunny_outlined
                                : Icons.check,
                            size: 18,
                            color: scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              n.text.trim(),
                              style: theme.textTheme.bodyLarge?.copyWith(
                                height: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            format(day.startOfDay),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        const SizedBox(height: 24),
      ],
    );
  }
}
