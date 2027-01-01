import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';

import '../features/rueckblick/prompts.dart';
import '../l10n/app_localizations.dart';

/// Widget-Key für Tests.
const Key moodMonthKey = Key('mood-month');

/// Stimmung eines Monats als Raster (D30): sieben Spalten wie der Kalender,
/// je Tag ein Punkt, dessen Füllung mit der Stimmung wächst (1 blass bis
/// 5 voll); Tage mit Eintrag ohne Stimmung tragen einen leeren Ring, Tage
/// ohne Eintrag nur die Zahl. Eine Legende nennt die Stufen als Wörter, der
/// Screenreader hört alle Werte als Liste. Kein Mittelwert, keine Kurve.
class MoodMonth extends StatelessWidget {
  const MoodMonth({
    super.key,
    required this.days,
    required this.moods,
    required this.withEntry,
  });

  /// Alle Tage des Monats, 1. zuerst.
  final List<LocalDay> days;

  /// Stimmung 1 bis 5 je Tag oder `null`.
  final List<int?> moods;

  /// Ob der Tag einen Eintrag hat.
  final List<bool> withEntry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final materialL10n = MaterialLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final firstWeekday = materialL10n.firstDayOfWeekIndex;
    final weekdayLabels = [
      for (var i = 0; i < 7; i++)
        materialL10n.narrowWeekdays[(firstWeekday + i) % 7],
    ];
    final first = days.first.startOfDay;
    final leadingBlanks = ((first.weekday % 7) - firstWeekday + 7) % 7;
    // Größere Schrift braucht höhere Zellen (Tageszahl unter dem Punkt).
    final textScale = (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(
      1.0,
      3.0,
    );
    final values = [
      for (var i = 0; i < days.length; i++)
        if (moods[i] != null)
          '${materialL10n.formatShortDate(days[i].startOfDay)}: '
              '${PromptTexts.mood(l10n, moods[i]!)}',
    ].join(', ');
    return Semantics(
      label: l10n.monthMoodSemantics(
        values.isEmpty ? l10n.moodDotMissing : values,
      ),
      child: ExcludeSemantics(
        child: Column(
          key: moodMonthKey,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                for (final label in weekdayLabels)
                  Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            GridView.count(
              crossAxisCount: 7,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.15 / textScale,
              children: [
                for (var i = 0; i < leadingBlanks; i++) const SizedBox.shrink(),
                for (var i = 0; i < days.length; i++)
                  _DayDot(
                    dayNumber: days[i].day,
                    mood: moods[i],
                    hasEntry: withEntry[i],
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                for (var m = MoodScale.min; m <= MoodScale.max; m++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Dot(mood: m, hasEntry: true, size: 10),
                      const SizedBox(width: 4),
                      Text(
                        PromptTexts.mood(l10n, m),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.dayNumber,
    required this.mood,
    required this.hasEntry,
  });

  final int dayNumber;
  final int? mood;
  final bool hasEntry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Passt sich der Zelle an, falls Schrift oder Zeilenhöhe größer sind als
    // berechnet; die Zelle wächst ohnehin mit der Textgröße.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Dot(mood: mood, hasEntry: hasEntry, size: 14),
          const SizedBox(height: 2),
          Text(
            '$dayNumber',
            style: theme.textTheme.labelSmall?.copyWith(
              color: hasEntry ? scheme.onSurface : scheme.outline,
              fontWeight: hasEntry ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.mood, required this.hasEntry, required this.size});

  final int? mood;
  final bool hasEntry;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (!hasEntry) return SizedBox(width: size, height: size);
    final m = mood;
    if (m == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: scheme.outlineVariant, width: 1.5),
        ),
      );
    }
    // Stufe 1 blass, Stufe 5 voll; die Legende trägt zusätzlich die Wörter.
    final t = (m - MoodScale.min) / (MoodScale.max - MoodScale.min);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.lerp(scheme.primaryContainer, scheme.primary, t),
        border: Border.all(color: scheme.primary, width: 1),
      ),
    );
  }
}
