import 'package:diary_core/diary_core.dart';
import 'package:flutter/foundation.dart';

/// Verbindung zwischen Player und Text einer Aufnahme (D35): Der Text
/// meldet Sprungwünsche, der Player meldet Position und Wiedergabe, damit
/// der laufende Absatz hervorgehoben wird. Kein Provider: gilt nur für eine
/// Aufnahme auf einem Bildschirm.
class PlayerLink {
  final ValueNotifier<Duration?> seekRequest = ValueNotifier(null);
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  final ValueNotifier<bool> playing = ValueNotifier(false);

  /// Springt an [position] und spielt ab.
  void jumpTo(Duration position) => seekRequest.value = position;

  void dispose() {
    seekRequest.dispose();
    position.dispose();
    playing.dispose();
  }

  /// Index des Absatzes, in dem [at] liegt, oder `null`.
  static int? segmentAt(List<TranscriptSegment> segments, Duration at) {
    for (var i = 0; i < segments.length; i++) {
      final s = segments[i];
      final end = i + 1 < segments.length ? segments[i + 1].start : s.end;
      if (at >= s.start && at < end) return i;
    }
    return null;
  }
}
