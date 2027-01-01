import 'dart:typed_data';

import 'package:diary_audio/diary_audio.dart';
import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/entry_view.dart';
import '../../data/settings_notifier.dart';
import '../../services/app_services.dart';
import 'lesson_library.dart';

/// Gebündelte Lektionen, einmal geladen (Tests überschreiben den Provider).
final lessonLibraryProvider = FutureProvider<LessonLibrary>(
  (ref) => LessonLibrary.load(),
);

/// Stand des Wunschbilds für heute (D28): an oder aus, Kurstag und Lektion,
/// Wunschbilder, ob heute schon eine Sitzung festgehalten ist, ob die
/// Uhrzeit erreicht ist und ob "Heute nicht" gewählt wurde.
class ManifestToday {
  const ManifestToday({
    required this.enabled,
    required this.visions,
    required this.lessonDay,
    required this.lesson,
    required this.doneToday,
    required this.due,
    required this.dismissed,
    required this.time,
    required this.minutes,
    required this.morningEnabled,
    required this.morningTime,
    required this.morningDone,
    required this.morningDue,
    required this.morningDismissed,
  });

  final bool enabled;
  final List<Vision> visions;

  /// 1 bis 12 oder `null`, solange der Kurs nicht begonnen hat.
  final int? lessonDay;
  final Lesson? lesson;
  final bool doneToday;
  final bool due;
  final bool dismissed;
  final TimeOfDay time;
  final int minutes;

  /// Morgen-Minute (D28 Punkt 8).
  final bool morningEnabled;
  final TimeOfDay morningTime;
  final bool morningDone;
  final bool morningDue;
  final bool morningDismissed;

  /// Karte auf "Heute": an, Uhrzeit erreicht, heute weder erledigt noch
  /// weggeklickt.
  bool get showCard => enabled && due && !doneToday && !dismissed;

  /// Karte "Morgen-Minute": an, Morgenzeit erreicht, noch Vormittag, heute
  /// weder erledigt noch weggeklickt.
  bool get showMorningCard =>
      enabled &&
      morningEnabled &&
      morningDue &&
      !morningDone &&
      !morningDismissed;
}

/// Bis zu dieser Stunde gilt die Morgen-Minute als Morgen.
const int morningEndsHour = 12;

final manifestTodayProvider = FutureProvider<ManifestToday?>((ref) async {
  ref.watch(dataVersionProvider);
  final settings = ref.watch(settingsProvider).value;
  if (settings == null) return null;
  final library = ref.watch(lessonLibraryProvider).value;
  final s = await ref.watch(appServicesProvider.future);
  final now = s.clock.now();
  final today = LocalDay.forMoment(now);
  final view = await EntryView.forDay(s, today);
  final done =
      view?.notes.any((n) => n.promptKey == ReviewPrompts.manifest) ?? false;
  final t = settings.manifestTime;
  final due =
      now.hour > t.hour || (now.hour == t.hour && now.minute >= t.minute);
  final m = settings.manifestMorningTime;
  final morningDue =
      (now.hour > m.hour || (now.hour == m.hour && now.minute >= m.minute)) &&
      now.hour < morningEndsHour;
  final morningDone =
      view?.notes.any((n) => n.promptKey == ReviewPrompts.act) ?? false;
  final day = settings.manifestLessonDay(today);
  return ManifestToday(
    enabled: settings.manifestEnabled,
    visions: settings.visions,
    lessonDay: day,
    lesson: day == null ? null : library?.forDay(day),
    doneToday: done,
    due: due,
    dismissed: settings.manifestDismissedOn == today,
    time: t,
    minutes: settings.manifestMinutes,
    morningEnabled: settings.manifestMorningEnabled,
    morningTime: m,
    morningDone: morningDone,
    morningDue: morningDue,
    morningDismissed: settings.manifestMorningDismissedOn == today,
  );
});

/// Schreibende Aktionen: Sitzung festhalten, Karte für heute schließen,
/// Wunschbilder pflegen.
class ManifestActions {
  const ManifestActions(this.ref);
  final Ref ref;

  /// Legt die Notiz `manifest` mit [text] am heutigen Eintrag an.
  Future<EntryNote?> logSession(String text) async {
    final body = text.trim();
    if (body.isEmpty) return null;
    final s = await ref.read(appServicesProvider.future);
    final now = s.clock.now();
    final entry = await s.entries.getOrCreate(
      s.journalId,
      LocalDay.forMoment(now),
      now,
    );
    final note = EntryNote(
      id: s.ids.next(),
      entryId: entry.id,
      createdAt: now,
      updatedAt: now,
      text: body,
      promptKey: ReviewPrompts.manifest,
    );
    await s.notes.insert(note);
    ref.read(dataVersionProvider.notifier).bump();
    return note;
  }

  /// Morgen-Minute (D28 Punkt 8): legt den Als-ob-Schritt als Notiz `act`
  /// am heutigen Eintrag an; leerer Text legt nichts an.
  Future<EntryNote?> logAct(String text) async {
    final body = text.trim();
    if (body.isEmpty) return null;
    final s = await ref.read(appServicesProvider.future);
    final now = s.clock.now();
    final entry = await s.entries.getOrCreate(
      s.journalId,
      LocalDay.forMoment(now),
      now,
    );
    final note = EntryNote(
      id: s.ids.next(),
      entryId: entry.id,
      createdAt: now,
      updatedAt: now,
      text: body,
      promptKey: ReviewPrompts.act,
    );
    await s.notes.insert(note);
    ref.read(dataVersionProvider.notifier).bump();
    return note;
  }

  Future<void> dismissMorning() async {
    final s = await ref.read(appServicesProvider.future);
    await ref
        .read(settingsProvider.notifier)
        .dismissMorning(LocalDay.forMoment(s.clock.now()));
  }

  Future<void> dismissToday() async {
    final s = await ref.read(appServicesProvider.future);
    await ref
        .read(settingsProvider.notifier)
        .dismissManifest(LocalDay.forMoment(s.clock.now()));
  }

  Future<void> setEnabled(bool value) async {
    final s = await ref.read(appServicesProvider.future);
    await ref
        .read(settingsProvider.notifier)
        .setManifestEnabled(value, LocalDay.forMoment(s.clock.now()));
  }

  /// Neues Wunschbild oder Änderung; liefert `false`, wenn drei voll sind.
  Future<bool> saveVision({
    String? id,
    required String title,
    required String text,
  }) async {
    final s = await ref.read(appServicesProvider.future);
    final now = s.clock.now();
    final current = ref.read(settingsProvider).value?.visions ?? const [];
    final List<Vision> next;
    if (id == null) {
      if (current.length >= Vision.maxCount) return false;
      next = [
        ...current,
        Vision(
          id: s.ids.next(),
          title: title.trim(),
          text: text.trim(),
          createdAt: now,
          updatedAt: now,
        ),
      ];
    } else {
      next = [
        for (final v in current)
          if (v.id == id)
            v.copyWith(title: title.trim(), text: text.trim(), updatedAt: now)
          else
            v,
      ];
    }
    await ref.read(settingsProvider.notifier).setVisions(next);
    return true;
  }

  Future<void> deleteVision(String id) async {
    final current = ref.read(settingsProvider).value?.visions ?? const [];
    final gone = current.where((v) => v.id == id).firstOrNull;
    await ref.read(settingsProvider.notifier).setVisions([
      for (final v in current)
        if (v.id != id) v,
    ]);
    final name = gone?.audioFileName;
    if (name != null) await _deleteFile(name);
  }

  // ----- Eigene Stimme (D28 Punkt 7) --------------------------------------

  /// Höchstens drei Minuten je Aufnahme; länger braucht ein Wunschbild nicht.
  static const Duration maxRecording = Duration(minutes: 3);

  /// Startet die Aufnahme für [vision]; die Datei heißt
  /// `vision-<id>-<Kennung>.audio.tgbc` (neue Kennung je Aufnahme, damit
  /// eine alte Datei nie überschrieben, sondern danach gelöscht wird) und
  /// liegt verschlüsselt im Dateispeicher wie jede Aufnahme. Wirft
  /// [MicrophoneException] wie die Tagesaufnahme.
  Future<RecordingSession> startRecording(Vision vision) async {
    final s = await ref.read(appServicesProvider.future);
    return s.recorder.start(
      fileName: 'vision-${vision.id}-${s.ids.next()}.audio.tgbc',
      sampleRate: RecordingConfig.standard.sampleRate,
    );
  }

  /// Hängt die fertige Aufnahme an [vision]; eine frühere Datei wird gelöscht.
  Future<void> attachRecording(Vision vision, RecordedAudio audio) async {
    final s = await ref.read(appServicesProvider.future);
    final current = ref.read(settingsProvider).value?.visions ?? const [];
    final old = current.where((v) => v.id == vision.id).firstOrNull;
    await ref.read(settingsProvider.notifier).setVisions([
      for (final v in current)
        if (v.id == vision.id)
          v.copyWith(
            updatedAt: s.clock.now(),
            audioFileName: audio.fileName,
            audioKeyWrapped: audio.fileKeyWrapped,
            audioSizeBytes: audio.sizeBytes,
            audioDuration: audio.duration,
            audioMimeType: audio.mimeType,
          )
        else
          v,
    ]);
    final previous = old?.audioFileName;
    if (previous != null && previous != audio.fileName) {
      await _deleteFile(previous);
    }
  }

  /// Verwirft eine abgebrochene Aufnahme (Datei weg, Wunschbild unverändert).
  Future<void> discardRecording(RecordedAudio audio) =>
      _deleteFile(audio.fileName);

  /// Entfernt die Stimme von [vision] (Crypto-Shredding der Datei).
  Future<void> deleteAudio(Vision vision) async {
    final s = await ref.read(appServicesProvider.future);
    final current = ref.read(settingsProvider).value?.visions ?? const [];
    await ref.read(settingsProvider.notifier).setVisions([
      for (final v in current)
        if (v.id == vision.id)
          v.copyWith(clearAudio: true, updatedAt: s.clock.now())
        else
          v,
    ]);
    final name = vision.audioFileName;
    if (name != null) await _deleteFile(name);
  }

  /// Player für die Stimme eines Wunschbilds oder `null` ohne Aufnahme.
  Future<DiaryPlayer?> playerFor(Vision vision) async {
    final name = vision.audioFileName;
    final key = vision.audioKeyWrapped;
    if (name == null || key == null) return null;
    final s = await ref.read(appServicesProvider.future);
    return s.playerForFile(
      name,
      Uint8List.fromList(key),
      vision.audioMimeType ?? 'audio/webm',
      vision.audioDuration ?? Duration.zero,
    );
  }

  Future<void> _deleteFile(String name) async {
    final s = await ref.read(appServicesProvider.future);
    await s.deleteFiles([name]);
  }
}

final manifestActionsProvider = Provider<ManifestActions>(
  (ref) => ManifestActions(ref),
);
