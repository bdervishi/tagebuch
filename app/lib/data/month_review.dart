import 'package:diary_core/diary_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/app_services.dart';
import 'entry_view.dart';

/// Ein Tag des Monatsrückblicks (D30): Stimmung, Antworten auf "gut
/// gelaufen", "gelernt" und "als ob", erledigter Schritt, Bewegungen und
/// Projektnotizen. Tage ohne Eintrag stehen mit `hasEntry == false` drin,
/// damit das Stimmungsraster alle Tage des Monats kennt.
class MonthDay {
  const MonthDay({
    required this.day,
    this.hasEntry = false,
    this.mood,
    this.good = const [],
    this.lesson = const [],
    this.asIf = const [],
    this.stepDone,
    this.movement = const [],
    this.projectNotes = const [],
  });

  final LocalDay day;
  final bool hasEntry;
  final int? mood;
  final List<String> good;
  final List<String> lesson;
  final List<String> asIf;
  final String? stepDone;
  final List<String> movement;
  final List<EntryNote> projectNotes;
}

/// Der Monatsrückblick (D30): alle Tage des Monats (1. zuerst), die drei
/// schlichten Zahlen (Tage mit Eintrag, Minuten, Wörter) und die im Monat
/// erledigten Etappen je Weg. Keine Mittelwerte, kein Soll, keine Wertung.
class MonthReview {
  const MonthReview({
    required this.year,
    required this.month,
    required this.days,
    required this.daysWithEntry,
    required this.recordings,
    required this.duration,
    required this.words,
    required this.goals,
  });

  final int year;
  final int month;
  final List<MonthDay> days;
  final int daysWithEntry;
  final int recordings;
  final Duration duration;
  final int words;
  final List<(Goal, List<Milestone>)> goals;

  bool get isEmpty => daysWithEntry == 0;

  List<(LocalDay, String)> get good => [
    for (final d in days)
      for (final t in d.good) (d.day, t),
  ];
  List<(LocalDay, String)> get lesson => [
    for (final d in days)
      for (final t in d.lesson) (d.day, t),
  ];
  List<(LocalDay, String)> get asIf => [
    for (final d in days)
      for (final t in d.asIf) (d.day, t),
  ];
  List<(LocalDay, String)> get steps => [
    for (final d in days)
      if (d.stepDone != null) (d.day, d.stepDone!),
  ];
  List<(LocalDay, String)> get movement => [
    for (final d in days)
      for (final t in d.movement) (d.day, t),
  ];
  List<(LocalDay, EntryNote)> get projectNotes => [
    for (final d in days)
      for (final n in d.projectNotes) (d.day, n),
  ];

  /// Baut den Rückblick für `(Jahr, Monat)` aus den Diensten.
  static Future<MonthReview> load(AppServices s, int year, int month) async {
    final first = LocalDay(year, month, 1);
    final dayCount = DateTime(year, month + 1, 0).day;
    final entries = await s.entries.watchMonth(s.journalId, year, month).first;
    final views = <LocalDay, EntryView>{};
    for (final e in entries) {
      views[e.day] = await EntryView.load(s, e);
    }
    // Der Schritt des 1. stammt vom letzten Tag des Vormonats.
    final before = await EntryView.forDay(s, first.previous);
    var daysWithEntry = 0;
    var recordings = 0;
    var duration = Duration.zero;
    var words = 0;
    final days = <MonthDay>[];
    for (var i = 0; i < dayCount; i++) {
      final day = LocalDay(year, month, i + 1);
      final v = views[day];
      if (v == null) {
        days.add(MonthDay(day: day));
        continue;
      }
      daysWithEntry++;
      recordings += v.recordings.length;
      duration += v.duration;
      words += v.wordCount;
      final previous = i == 0 ? before : views[day.previous];
      final notes = v.visibleNotes;
      days.add(
        MonthDay(
          day: day,
          hasEntry: true,
          mood: v.mood,
          good: [
            for (final n in notes)
              if (n.promptKey == ReviewPrompts.good) n.text.trim(),
          ],
          lesson: [
            for (final n in notes)
              if (n.promptKey == ReviewPrompts.lesson) n.text.trim(),
          ],
          asIf: [
            for (final n in notes)
              if (n.promptKey == ReviewPrompts.asIf ||
                  n.promptKey == ReviewPrompts.act)
                n.text.trim(),
          ],
          stepDone: v.stepDone ? (previous?.nextStep ?? '') : null,
          movement: v.movementTexts,
          projectNotes: v.projectNotes,
        ),
      );
    }
    final done = await s.goalsUseCase().doneSince(
      first.startOfDay,
      until: DateTime(year, month + 1, 1),
    );
    return MonthReview(
      year: year,
      month: month,
      days: days,
      daysWithEntry: daysWithEntry,
      recordings: recordings,
      duration: duration,
      words: words,
      goals: [for (final e in done.entries) (e.key, e.value)],
    );
  }
}

/// Monatsrückblick zu `(Jahr, Monat)`; lädt nach jeder Datenänderung neu.
final monthReviewProvider = FutureProvider.family<MonthReview, (int, int)>((
  ref,
  month,
) async {
  ref.watch(dataVersionProvider);
  final s = await ref.watch(appServicesProvider.future);
  return MonthReview.load(s, month.$1, month.$2);
});
