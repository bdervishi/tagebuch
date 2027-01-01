import 'dart:math';
import 'dart:typed_data';

import 'package:diary_audio/diary_audio.dart';
import 'package:diary_core/diary_core.dart';
import 'package:diary_keys/diary_keys.dart' show DeviceBoundSettings;
import 'package:diary_stt/diary_stt.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'create_services.dart';
import 'platform_features.dart';

/// Bündel aller Ports, mit denen die Oberfläche arbeitet. Welche Umsetzung
/// dahinter steckt, entscheidet `create_services.dart` beim Start: im Browser
/// die Web-Umsetzungen aus `diary_web` (verschlüsselt in IndexedDB, echtes
/// Mikrofon), sonst die In-Memory-Fakes und der `SimulatedRecorder`.
class AppServices {
  AppServices({
    required this.journalId,
    required this.entries,
    required this.recordings,
    required this.transcripts,
    required this.notes,
    required this.goals,
    required this.projects,
    required this.books,
    required this.settings,
    required this.search,
    required this.recorder,
    required this.transcriber,
    required this.playerFor,
    required this.playerForFile,
    required this.deleteFiles,
    required this.features,
    required this.audioFiles,
    required this.bookFiles,
    this.sttEngine,
    this.fileTranscriber,
    this.fileTranscriberCheck,
    this.sttDeviceInfo,
    this.sttReset,
    this.clock = const SystemClock(),
    this.argon2Params = Argon2Params.standard,
    this.pinKdfParams = Argon2Params.pin,
    Future<void> Function()? resetAll,
    IdGenerator? ids,
  }) : resetAll = resetAll ?? _noReset,
       ids = ids ?? RandomIdGenerator();

  static Future<void> _noReset() async {}

  /// Versionskennung im Manifest des Containers.
  static const String appVersion = '0.1.0';

  final String journalId;
  final EntryRepository entries;
  final RecordingRepository recordings;
  final TranscriptRepository transcripts;

  /// Geschriebene Texte und Rückblick-Antworten (D17).
  final NoteRepository notes;

  /// Ziele mit Etappen, "Wege" (D19).
  final GoalRepository goals;

  /// Projekte (D26).
  final ProjectRepository projects;

  /// Bücher und Passagen, "Lesebuch" (D21).
  final BookRepository books;
  final SettingsRepository settings;
  final SearchRepository search;
  final AudioRecorderPort recorder;

  /// Mitlaufende Erkennung (nativ) und Rückfall, wenn die Datei-Erkennung
  /// nicht nutzbar ist (Fake bis zu den Spikes).
  final TranscriberPort transcriber;

  /// Engine für Status und Modell-Laden in den Einstellungen; `null`, wenn
  /// die Plattform noch keine lokale Engine hat.
  final SttEngine? sttEngine;

  /// Erkennung nach der Aufnahme aus der Datei (Web: Whisper im Browser).
  final AudioFileTranscriberPort? fileTranscriber;

  /// Ob [fileTranscriber] gerade einsetzbar ist (Modell nicht als
  /// nicht verfügbar gemeldet); sonst greift [transcriber].
  final bool Function()? fileTranscriberCheck;

  /// Beschleunigung der Engine (`webgpu`, `wasm`) für die Anzeige.
  final String? Function()? sttDeviceInfo;

  /// Setzt eine fehlgeschlagene Engine zurück, damit ein neuer Ladeversuch
  /// möglich ist ("Erneut versuchen"; Web: neuer Worker). `null`, wenn die
  /// Engine das nicht braucht.
  final Future<void> Function()? sttReset;

  /// Liefert einen Player für eine Aufnahme (Dateischlüssel, Format und Dauer
  /// stehen im Datensatz).
  final DiaryPlayer Function(Recording recording) playerFor;

  /// Player für eine Datei außerhalb eines Eintrags (Wunschbild in eigener
  /// Stimme, D28): Dateiname, gewrappter Schlüssel, MIME-Typ, bekannte Dauer.
  final DiaryPlayer Function(
    String fileName,
    Uint8List fileKeyWrapped,
    String mimeType,
    Duration duration,
  )
  playerForFile;

  /// Entfernt Audiodateien nach dem Löschen ihrer Datensätze
  /// (Crypto-Shredding, D5).
  final Future<void> Function(List<String> fileNames) deleteFiles;

  /// Audiodateien lesen (Export) und schreiben (Import) für Backup und
  /// Gerätewechsel (D6).
  final AudioFiles audioFiles;

  /// Buchdateien des E-Readers (EPUB, D25), verschlüsselt wie Audio.
  final BookFileStore bookFiles;

  /// Argon2id-Parameter des Backups (Tests: `Argon2Params.testing`).
  final Argon2Params argon2Params;

  /// Argon2id-Parameter des PIN-Hashes der App-Sperre (D23; Tests:
  /// `Argon2Params.testing`).
  final Argon2Params pinKdfParams;

  /// "App zurücksetzen" (D23, "PIN vergessen"): vernichtet alle lokalen Daten
  /// samt Master-Key (Web: die ganze IndexedDB). Danach legt der Aufrufer die
  /// Dienste neu an; die App beginnt beim Onboarding.
  final Future<void> Function() resetAll;

  final PlatformFeatures features;
  final Clock clock;
  final IdGenerator ids;

  /// Ob die Datei-Erkennung für die nächste Aufnahme genutzt wird.
  bool get fileTranscriberUsable =>
      fileTranscriber != null && (fileTranscriberCheck?.call() ?? true);

  /// Der Kernablauf (Aufnahme, Erkennung, Speichern) mit diesen Ports.
  /// [transcribe] false: keine Erkennung (Einstellung "Transkription aktiv").
  /// [dictionary]: persönliches Wörterbuch (D29) für das Ergebnis.
  RecordDayUseCase recordDay({
    bool transcribe = true,
    PersonalDictionary dictionary = PersonalDictionary.empty,
  }) {
    final useFile = transcribe && fileTranscriberUsable;
    return RecordDayUseCase(
      journalId: journalId,
      entries: entries,
      recordings: recordings,
      transcripts: transcripts,
      recorder: recorder,
      transcriber: transcribe && !useFile ? transcriber : null,
      fileTranscriber: useFile ? fileTranscriber : null,
      clock: clock,
      ids: ids,
      dictionary: dictionary,
    );
  }

  /// Korrektur des erkannten Texts (D29) mit diesen Ports.
  TranscriptEditUseCase transcriptEdit() =>
      TranscriptEditUseCase(transcripts: transcripts, ids: ids, clock: clock);

  /// Ziele und Etappen (D19) mit diesen Ports.
  GoalsUseCase goalsUseCase() =>
      GoalsUseCase(journalId: journalId, goals: goals, ids: ids, clock: clock);

  /// Projekte (D26) mit diesen Ports.
  ProjectsUseCase projectsUseCase() => ProjectsUseCase(
    journalId: journalId,
    projects: projects,
    notes: notes,
    entries: entries,
    ids: ids,
    clock: clock,
  );

  /// Bücher und Passagen (D21) samt E-Book-Dateien (D25) mit diesen Ports.
  BooksUseCase booksUseCase() => BooksUseCase(
    journalId: journalId,
    books: books,
    ids: ids,
    clock: clock,
    files: bookFiles,
  );

  /// Backup und Gerätewechsel mit diesen Ports. Die Einstellungen der
  /// App-Sperre bleiben außen vor (D23 Punkt 6): Sie gehören zum Gerät, und
  /// ein eingespieltes Backup darf keinen vergessenen PIN zurückbringen.
  TransferUseCase transfer() => TransferUseCase(
    journalId: journalId,
    entries: entries,
    recordings: recordings,
    transcripts: transcripts,
    notes: notes,
    goals: goals,
    projects: projects,
    books: books,
    bookFiles: bookFiles,
    settings: DeviceBoundSettings(settings),
    audioSource: audioFiles,
    audioSink: audioFiles,
    ids: ids,
    clock: clock,
    appVersion: appVersion,
    argon2Params: argon2Params,
  );
}

/// Lesen und Schreiben von Audiodateien in einem Port.
abstract interface class AudioFiles implements AudioFileSource, AudioFileSink {}

/// Zufällige, nicht ratbare Kennungen (128 Bit als Hex).
class RandomIdGenerator implements IdGenerator {
  RandomIdGenerator([Random? random]) : _random = random ?? Random.secure();
  final Random _random;

  @override
  String next() {
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buffer.write(_random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}

/// Die Dienste der App; im Browser öffnet das die Datenbank, deshalb
/// asynchron. Tests überschreiben den Provider mit In-Memory-Fakes.
final appServicesProvider = FutureProvider<AppServices>(
  (ref) => createAppServices(),
);

/// Plattformfunktionen (Web: Installation, Speicherstatus, ICS), synchron
/// verfügbar.
final platformFeaturesProvider = Provider<PlatformFeatures>(
  (ref) => createPlatformFeatures(),
);
