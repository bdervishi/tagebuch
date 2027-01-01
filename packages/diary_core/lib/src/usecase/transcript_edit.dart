import '../model/transcript.dart';
import '../ports/clock.dart';
import '../ports/repositories.dart';
import '../ports/services.dart';

/// Korrektur des erkannten Texts (D29): Die Nutzerin bearbeitet den primären
/// Text einer Aufnahme; das Original der Erkennung bleibt als eigene, nicht
/// primäre Version erhalten und lässt sich wiederherstellen. Das Audio wird
/// nie verändert.
class TranscriptEditUseCase {
  const TranscriptEditUseCase({
    required this.transcripts,
    required this.ids,
    required this.clock,
  });

  final TranscriptRepository transcripts;
  final IdGenerator ids;
  final Clock clock;

  /// Speichert [text] als primären Text der Aufnahme von [current].
  ///
  /// Ist [current] noch das Original der Erkennung, wird es als nicht primäre
  /// Version behalten und eine neue, als bearbeitet gekennzeichnete Version
  /// angelegt (gleiche Engine, Sprache, Absätze und Wortmarken). Ist
  /// [current] bereits bearbeitet, wird nur ihr Text ersetzt. Unveränderter
  /// Text ändert nichts. Liefert die nun primäre Version.
  Future<Transcript> edit(Transcript current, String text) async {
    final next = text.trim();
    if (next == current.text.trim()) return current;
    if (current.editedByUser) {
      await transcripts.updateText(current.id, next, editedByUser: true);
      return current.copyWith(text: next);
    }
    await transcripts.insert(current.copyWith(isPrimary: false));
    final edited = Transcript(
      id: ids.next(),
      recordingId: current.recordingId,
      engine: current.engine,
      modelVersion: current.modelVersion,
      locale: current.locale,
      createdAt: clock.now(),
      text: next,
      segments: current.segments,
      words: current.words,
      editedByUser: true,
    );
    await transcripts.insert(edited);
    return edited;
  }

  /// Das jüngste unbearbeitete Original zu [recordingId], falls vorhanden.
  Future<Transcript?> originalFor(String recordingId) async {
    final versions = await transcripts.listForRecording(recordingId);
    Transcript? best;
    for (final t in versions) {
      if (t.editedByUser) continue;
      if (best == null || t.createdAt.isAfter(best.createdAt)) best = t;
    }
    return best;
  }

  /// Macht das Original wieder zum primären Text; die bearbeitete Version
  /// bleibt als nicht primäre erhalten. Liefert `false`, wenn kein Original
  /// vorliegt oder der primäre Text nicht bearbeitet ist.
  Future<bool> restoreOriginal(String recordingId) async {
    final primary = await transcripts.primaryForRecording(recordingId);
    if (primary == null || !primary.editedByUser) return false;
    final original = await originalFor(recordingId);
    if (original == null) return false;
    await transcripts.insert(primary.copyWith(isPrimary: false));
    await transcripts.insert(original.copyWith(isPrimary: true));
    return true;
  }
}
