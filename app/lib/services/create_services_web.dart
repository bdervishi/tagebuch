import 'dart:async';
import 'dart:typed_data';

import 'package:diary_core/diary_core.dart';
import 'package:diary_stt/diary_stt.dart';
import 'package:diary_stt_web/diary_stt_web.dart';
import 'package:diary_web/diary_web.dart';

import 'app_services.dart';
import 'platform_features.dart';

/// Text der Fake-Erkennung (mitlaufender Weg). Auf dem Web kommt sie nicht
/// mehr zum Zug: Jede Aufnahme geht an die Browser-Erkennung; scheitert die,
/// bleibt der Eintrag ohne Text und wird nachgeholt, statt dass ein
/// Platzhalter als Transkript gespeichert würde. Ältere Einträge mit diesem
/// Platzhalter (Engine `fake`) ersetzt die App, sobald das Modell bereit ist.
const String fakeTranscriptText = 'Transkription folgt (experimentell)';

/// Web-Fassung (D16): Master-Key in WebCrypto, Datensätze und Audiodateien
/// verschlüsselt in IndexedDB, Aufnahme über MediaRecorder, Wiedergabe über
/// ein Audio-Element. Fordert beim Start dauerhaften Speicher an.
Future<AppServices> createAppServices() async {
  final db = await IndexedDbStore.open();
  final keys = WebMasterKeyStore(db);
  final records = await EncryptedRecordStore.open(db, keys);
  final files = EncryptedFileStore(db, keys);
  final ids = RandomIdGenerator();
  final journal = await WebJournalRepository(records)
      .ensureDefault(defaultLocale: 'de-DE');
  unawaited(const WebStorageInfo().persist());
  // Whisper im Browser (W5, experimentell): Worker `stt/stt_worker.js`,
  // Modell und Laufzeit vom eigenen Origin. Geladen wird beim Start der
  // App, solange "Transkription aktiv" ist (`sttStatusProvider`, von der
  // Hauptansicht am Leben gehalten), sonst bei der ersten Erkennung oder
  // auf "Modell jetzt laden".
  final stt = WasmSttEngine();
  return AppServices(
    journalId: journal.id,
    entries: WebEntryRepository(records, ids),
    recordings: WebRecordingRepository(records),
    transcripts: WebTranscriptRepository(records),
    notes: WebNoteRepository(records),
    goals: WebGoalRepository(records),
    projects: WebProjectRepository(records),
    books: WebBookRepository(records),
    settings: WebSettingsRepository(records),
    search: WebSearchRepository(records),
    recorder: MediaRecorderCapture(files),
    transcriber: FakeSttEngine(text: fakeTranscriptText),
    sttEngine: stt,
    fileTranscriber: stt,
    sttDeviceInfo: () => stt.status.device,
    sttReset: stt.reset,
    playerFor: (recording) => WebAudioPlayer(
      files,
      fileKeyWrapped: recording.fileKeyWrapped,
      mimeType: _mimeTypeFor(recording),
      knownDuration: recording.duration,
    ),
    playerForFile: (fileName, fileKeyWrapped, mimeType, duration) =>
        WebAudioPlayer(
          files,
          fileKeyWrapped: fileKeyWrapped,
          mimeType: mimeType,
          knownDuration: duration,
        ),
    deleteFiles: (names) async {
      for (final name in names) {
        await files.delete(name);
      }
    },
    features: const WebPlatformFeatures(),
    audioFiles: WebAudioFilesPort(files),
    bookFiles: WebBookFiles(files),
    // "App zurücksetzen" (D23): Verbindung schließen, dann die ganze
    // Datenbank samt Master-Key löschen (Crypto-Shredding, docs/05 3.4).
    resetAll: () async {
      await records.close();
      db.close();
      await IndexedDbStore.deleteDatabase();
    },
    ids: ids,
  );
}

PlatformFeatures createPlatformFeatures() => const WebPlatformFeatures();

/// Audiodateien für Export und Import über den [EncryptedFileStore].
class WebAudioFilesPort extends WebAudioFiles implements AudioFiles {
  WebAudioFilesPort(super.files);
}

String _mimeTypeFor(Recording recording) => switch (recording.container) {
  AudioContainer.webm => 'audio/webm',
  AudioContainer.ogg => 'audio/ogg',
  AudioContainer.m4a || AudioContainer.adts => 'audio/mp4',
};

/// Plattformfunktionen der PWA über `diary_web`.
class WebPlatformFeatures implements PlatformFeatures {
  const WebPlatformFeatures();

  static const _info = WebStorageInfo();

  @override
  bool get isWeb => true;

  @override
  bool get isStandalone => _info.isStandalone();

  @override
  bool get isIos => _info.isIos();

  @override
  bool get recordsRealAudio => true;

  @override
  bool get isOnline => _info.isOnline();

  static const _updates = WebUpdateWatcher();

  @override
  bool get updateReady => _updates.isReady;

  @override
  Stream<bool> get updateReadyChanges => _updates.changes;

  @override
  void reloadApp() => _updates.reload();

  @override
  void requestMicrophoneEarly() => MicrophoneAccess.requestEarly();

  @override
  void discardMicrophoneRequest() => MicrophoneAccess.discardPending();

  @override
  Future<String?> microphonePermissionState() =>
      MicrophoneAccess.permissionState();

  @override
  Future<StorageStatus?> storageStatus() async {
    final estimate = await _info.estimate();
    if (estimate == null) return null;
    return StorageStatus(
      persisted: await _info.persisted(),
      usageBytes: estimate.usageBytes,
      quotaBytes: estimate.quotaBytes,
    );
  }

  @override
  Future<bool> requestPersistentStorage() => _info.persist();

  @override
  bool get canOpenLinks => true;

  @override
  void openExternalLink(Uri url) => openInNewTab(url);

  @override
  void downloadReminderCalendar({
    required int hour,
    required int minute,
    required String title,
    String? description,
  }) {
    downloadText(
      IcsReminder.fileName,
      IcsReminder.build(
        hour: hour,
        minute: minute,
        title: title,
        description: description,
      ),
      mimeType: IcsReminder.mimeType,
    );
  }

  @override
  void downloadCalendarFile(String fileName, List<CalendarEventSpec> events) {
    if (events.isEmpty) return;
    downloadText(
      fileName,
      IcsReminder.buildMany([
        for (final e in events)
          IcsEvent(
            hour: e.hour,
            minute: e.minute,
            title: e.title,
            description: e.description,
            byDay: e.weekdays,
            date: e.date,
          ),
      ]),
      mimeType: IcsReminder.mimeType,
    );
  }

  @override
  Future<void> saveContainerFile(String fileName, Uint8List bytes) async =>
      downloadBytes(fileName, bytes);

  @override
  Future<void> saveExportFile(
    String fileName,
    Uint8List bytes, {
    required String mimeType,
  }) async => downloadBytes(fileName, bytes, mimeType: mimeType);

  @override
  Future<Uint8List?> pickContainerFile() =>
      pickFile(accept: '.${TransferUseCase.fileExtension}');

  @override
  Future<Uint8List?> pickEpubFile() =>
      pickFile(accept: '.epub,application/epub+zip');

  @override
  bool get canScanQr => QrCameraScanner.isSupported;

  /// Aus `?start=aufnahme|sprachnotiz|kurznotiz|schreiben` der Startadresse
  /// (Manifest-Shortcuts).
  static StartAction? _startAction =
      switch (Uri.base.queryParameters['start']) {
        'aufnahme' => StartAction.record,
        'sprachnotiz' => StartAction.quickVoice,
        'kurznotiz' => StartAction.quickText,
        'schreiben' => StartAction.write,
        _ => null,
      };

  @override
  StartAction? takeStartAction() {
    final action = _startAction;
    _startAction = null;
    return action;
  }

  @override
  QrScanner? createQrScanner() =>
      canScanQr ? _WebQrScanner(QrCameraScanner()) : null;
}

class _WebQrScanner implements QrScanner {
  _WebQrScanner(this._scanner);
  final QrCameraScanner _scanner;

  @override
  String get viewType => _scanner.viewType;
  @override
  Stream<String> get codes => _scanner.codes;
  @override
  Future<void> start() => _scanner.start();
  @override
  Future<void> stop() => _scanner.stop();
}
