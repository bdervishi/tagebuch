import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/settings_notifier.dart';
import 'insight_library.dart';

/// Gebündelte Sammlung der Erkenntnisse (D27), einmal geladen.
final insightLibraryProvider = FutureProvider<InsightLibrary>(
  (ref) => InsightLibrary.load(),
);

/// Erkenntnis für [day]; `null`, solange die Sammlung lädt oder die
/// Nutzerin die Erkenntnisse ausgeschaltet hat.
final insightForProvider = Provider.family<DailyInsight?, DateTime>((ref, day) {
  final settings = ref.watch(settingsProvider).value;
  if (settings == null || !settings.insightsEnabled) return null;
  final library = ref.watch(insightLibraryProvider).value;
  if (library == null) return null;
  return library.forDay(day);
});
