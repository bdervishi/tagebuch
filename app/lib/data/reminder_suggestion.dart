import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/app_services.dart';
import 'entry_view.dart';
import 'settings_notifier.dart';

/// Vorschlag für die Erinnerungszeit aus den tatsächlichen Aufnahmezeiten
/// (D36, docs/03 Abschnitt 4): Median der letzten [take] Aufnahmen; liegt er
/// mehr als [thresholdMinutes] von der eingestellten Zeit entfernt, schlägt
/// die App die gerundete Zeit vor. Sie ändert nichts von selbst.
abstract final class ReminderSuggestion {
  static const int take = 14;
  static const int minCount = 7;
  static const int thresholdMinutes = 45;
  static const int roundToMinutes = 5;

  /// [starts]: Startzeiten, neueste zuerst. `null`, wenn zu wenige
  /// Aufnahmen vorliegen oder die Zeit nahe genug an [current] liegt.
  static TimeOfDay? suggest(List<DateTime> starts, TimeOfDay current) {
    final recent = starts.take(take).toList();
    if (recent.length < minCount) return null;
    final minutes = recent.map((t) => t.hour * 60 + t.minute).toList()..sort();
    final mid = minutes.length ~/ 2;
    final median = minutes.length.isOdd
        ? minutes[mid]
        : (minutes[mid - 1] + minutes[mid]) ~/ 2;
    final rounded =
        ((median / roundToMinutes).round() * roundToMinutes) % (24 * 60);
    final currentMinutes = current.hour * 60 + current.minute;
    if ((rounded - currentMinutes).abs() <= thresholdMinutes) return null;
    return TimeOfDay(hour: rounded ~/ 60, minute: rounded % 60);
  }

  /// Schlüssel der Einstellung, unter dem ein verworfener Vorschlag liegt.
  static String key(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

/// Der aktuelle Vorschlag oder `null` (auch, wenn genau dieser Vorschlag
/// schon verworfen oder übernommen wurde).
final reminderSuggestionProvider = FutureProvider<TimeOfDay?>((ref) async {
  ref.watch(dataVersionProvider);
  final settings = await ref.watch(settingsProvider.future);
  if (!settings.reminderEnabled) return null;
  final s = await ref.watch(appServicesProvider.future);
  final recordings = await s.recordings.listAll();
  final starts = recordings.map((r) => r.startedAt).toList()
    ..sort((a, b) => b.compareTo(a));
  final suggestion = ReminderSuggestion.suggest(starts, settings.reminderTime);
  if (suggestion == null) return null;
  if (settings.reminderSuggestionDismissed ==
      ReminderSuggestion.key(suggestion)) {
    return null;
  }
  return suggestion;
});
