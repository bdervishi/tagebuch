import 'package:flutter/foundation.dart';

/// Die fünf Phasen einer Sitzung (D28 Punkt 3).
enum SessionPhase { arrive, descend, experience, anchor, leave }

/// Was der Bildschirm in einer Sekunde der Sitzung zeigt.
@immutable
class SessionStep {
  const SessionStep({
    required this.phase,
    required this.text,
    this.detail,
    this.number,
    this.senseIndex,
  });

  final SessionPhase phase;

  /// Haupttext (Anweisung oder ein Satz des Wunschbilds).
  final String text;

  /// Zweite Zeile, etwa "Einatmen".
  final String? detail;

  /// Zahl beim Hinab- und Heraufzählen.
  final int? number;

  /// Welcher Sinn in der Phase Erleben (0 sehen, 1 hören, 2 spüren,
  /// 3 fühlen) oder `null`.
  final int? senseIndex;
}

/// Zeitplan einer Sitzung: reine Funktion von Dauer, Wunschbild und
/// vergangener Sekunde zur Anzeige. Phasenlängen für 3, 5 und 10 Minuten
/// (Ankommen, Hinabzählen, Erleben, Verankern, Zurück), Summe exakt die
/// Dauer. Texte der Anweisungen liefert die Oberfläche (ARB); hier nur die
/// Struktur, damit sie ohne Widget testbar ist.
class SessionScript {
  SessionScript({
    required this.minutes,
    required this.sentences,
    this.audioSeconds = 0,
  }) : assert(sentences.isNotEmpty, 'mindestens ein Satz');

  final int minutes;
  final List<String> sentences;

  /// Länge der Aufnahme in eigener Stimme (D28 Punkt 7) oder 0. Die Phase
  /// Erleben dauert mindestens so lang wie die Aufnahme plus [audioTail],
  /// damit die Stimme nie abgeschnitten wird.
  final int audioSeconds;
  static const int audioTail = 10;

  static const Map<int, List<int>> _plan = {
    3: [20, 30, 90, 15, 25],
    5: [40, 50, 150, 30, 30],
    10: [60, 80, 360, 40, 60],
  };

  /// Atemzyklus beim Ankommen: 3 s ein, 5 s aus.
  static const int breathIn = 3;
  static const int breathOut = 5;

  /// In der Phase Erleben wechselt die Sinnesfrage alle acht Sekunden,
  /// damit ein Satz, der länger steht, nicht starr wirkt.
  static const int senseSeconds = 8;

  List<int> get _lengths {
    final plan = _plan[minutes] ?? _plan[5]!;
    final need = audioSeconds + audioTail;
    if (audioSeconds <= 0 || plan[2] >= need) return plan;
    return [plan[0], plan[1], need, plan[3], plan[4]];
  }

  int get totalSeconds => _lengths.fold(0, (a, b) => a + b);

  int lengthOf(SessionPhase phase) => _lengths[phase.index];

  int startOf(SessionPhase phase) =>
      _lengths.take(phase.index).fold(0, (a, b) => a + b);

  SessionPhase phaseAt(int second) {
    var acc = 0;
    for (final phase in SessionPhase.values) {
      acc += _lengths[phase.index];
      if (second < acc) return phase;
    }
    return SessionPhase.leave;
  }

  /// Fortschritt 0 bis 1 über die ganze Sitzung.
  double progress(int second) => (second / totalSeconds).clamp(0, 1).toDouble();

  bool isDone(int second) => second >= totalSeconds;

  /// Anzeige für die Sekunde [second] (0-basiert).
  SessionStep stepAt(int second) {
    final phase = phaseAt(second.clamp(0, totalSeconds - 1));
    final local = second - startOf(phase);
    final length = lengthOf(phase);
    switch (phase) {
      case SessionPhase.arrive:
        final inCycle = local % (breathIn + breathOut);
        return SessionStep(
          phase: phase,
          text: '',
          detail: inCycle < breathIn ? 'in' : 'out',
        );
      case SessionPhase.descend:
        // 10 bis 1, gleichmäßig über die Phase.
        final n = 10 - (local * 10 ~/ length);
        return SessionStep(phase: phase, text: '', number: n.clamp(1, 10));
      case SessionPhase.experience:
        final per = (length / sentences.length).ceil().clamp(6, 1 << 30);
        final slot = local ~/ per;
        final index = slot % sentences.length;
        return SessionStep(
          phase: phase,
          text: sentences[index],
          senseIndex: (local ~/ senseSeconds) % 4,
        );
      case SessionPhase.anchor:
        return SessionStep(phase: phase, text: '');
      case SessionPhase.leave:
        final n = 1 + (local * 5 ~/ length);
        return SessionStep(phase: phase, text: '', number: n.clamp(1, 5));
    }
  }
}
