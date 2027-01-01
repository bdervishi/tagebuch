import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Kleine Formatierer für das Wunschbild (D28).
abstract final class ManifestTexts {
  static String time(BuildContext context, TimeOfDay t) =>
      MaterialLocalizations.of(context).formatTimeOfDay(t);

  /// Text der Notiz `manifest`: "Wunschbild „Titel“ · 5 Min."
  static String noteText(AppLocalizations l10n, Vision v, int minutes) =>
      l10n.manifestNoteText(v.title, minutes);

  /// Frage zum Sinn in der Phase Erleben.
  static String sense(AppLocalizations l10n, int index) => switch (index % 4) {
    0 => l10n.manifestSenseSee,
    1 => l10n.manifestSenseHear,
    2 => l10n.manifestSenseFeelBody,
    _ => l10n.manifestSenseEmotion,
  };
}
