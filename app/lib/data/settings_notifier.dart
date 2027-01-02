import 'dart:convert';

import 'package:diary_core/diary_core.dart';
import 'package:diary_keys/diary_keys.dart' show AppLockKeys;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/bewegung/movement_library.dart';
import '../features/wunschbild/lesson_library.dart';
import '../features/reader/reader_theme.dart';
import '../features/zitate/quote_library.dart';
import '../services/app_services.dart';
import 'app_lock.dart';
import 'day.dart';

/// Sprachen der Transkription (D12): Standarddeutsch in drei Varianten und
/// Englisch.
enum TranscriptionLanguage {
  deDE('de-DE'),
  deAT('de-AT'),
  deCH('de-CH'),
  en('en');

  const TranscriptionLanguage(this.tag);

  /// BCP-47-Kennung.
  final String tag;

  static TranscriptionLanguage fromTag(String? tag) => values.firstWhere(
    (l) => l.tag == tag,
    orElse: () => TranscriptionLanguage.deDE,
  );
}

/// Alle Einstellungen der App, wie die Oberfläche sie hält. Persistiert über
/// das `SettingsRepository` (Web: verschlüsselt in IndexedDB).
@immutable
class AppSettings {
  const AppSettings({
    this.reminderEnabled = true,
    this.reminderTime = const TimeOfDay(hour: 21, minute: 0),
    this.reminderSkippedOn,
    this.reminderSuggestionDismissed,
    this.reminderPausedUntil,
    this.language = TranscriptionLanguage.deDE,
    this.keepAudio = true,
    this.appLockEnabled = false,
    this.appLockAfter = LockAfter.standard,
    this.onboardingDone = false,
    this.transcriptionEnabled = true,
    this.guidedReview = true,
    this.quotesEnabled = true,
    this.insightsEnabled = true,
    this.quoteThemes = const {},
    this.quoteFavorites = const {},
    this.ownQuotes = const [],
    this.movementEnabled = false,
    this.movementBreaks = MovementBreak.defaults,
    this.ownExercises = const [],
    this.movementDismissed = const {},
    this.visions = const [],
    this.dictionary = const [],
    this.manifestEnabled = false,
    this.manifestTime = const TimeOfDay(hour: 21, minute: 30),
    this.manifestMinutes = 5,
    this.manifestCourseStart,
    this.manifestDismissedOn,
    this.manifestMorningEnabled = false,
    this.manifestMorningTime = const TimeOfDay(hour: 7, minute: 0),
    this.manifestMorningDismissedOn,
    this.readerFontScale = 1.0,
    this.readerLineHeight = 1.5,
    this.readerTheme = ReaderTheme.system,
  });

  /// Schlüssel im `SettingsRepository`.
  static const keyLanguage = 'language';
  static const keyKeepAudio = 'keepAudio';

  /// App-Sperre (D23): an/aus und "Sperren nach"; Hash, Salt, Fehlversuche
  /// und Wartezeit verwaltet `AppLockNotifier` unter den Schlüsseln aus
  /// `AppLockKeys`. Alle `appLock*`-Schlüssel sind gerätegebunden und wandern
  /// nicht in Backup oder Gerätewechsel.
  static const keyAppLock = AppLockKeys.enabled;
  static const keyAppLockAfter = AppLockKeys.lockAfter;
  static const keyOnboardingDone = 'onboardingDone';

  /// "Transkription aktiv" (W5): Standard an; aus speichert nur Audio.
  static const keyTranscription = 'transcription';
  static const keyReminderSkippedOn = 'reminderSkippedOn';

  /// Verworfener oder übernommener Erinnerungs-Vorschlag (D36) als `HH:mm`.
  static const keyReminderSuggestionDismissed = 'reminderSuggestionDismissed';

  /// "Geführter Rückblick" (D17): vier Impulse beim Sprechen und Schreiben.
  static const keyGuidedReview = 'guidedReview';

  /// Zitat zum Tag (D20): an/aus, gewählte Themen (Kommaliste), markierte
  /// Zitate (Kommaliste von IDs) und eigene Zitate (JSON-Liste); alles liegt
  /// wie jede Einstellung verschlüsselt im Store und im Backup.
  static const keyQuotesEnabled = 'quotesEnabled';

  /// Erkenntnis des Tages aus den Büchern (D27), Standard an.
  static const keyInsightsEnabled = 'insightsEnabled';
  static const keyQuoteThemes = 'quoteThemes';
  static const keyQuoteFavorites = 'quoteFavorites';
  static const keyOwnQuotes = 'ownQuotes';

  /// Bewegungspausen (D24): an/aus (Standard aus), Pausenzeiten mit
  /// Wochentagen (JSON-Liste), eigene Übungen (JSON-Liste) und der
  /// Tageszustand "Heute nicht" je Pause (Kommaliste `JJJJ-MM-TT:index`);
  /// alles verschlüsselt im Store und im Backup, kein neues Format.
  static const keyMovementEnabled = 'movementEnabled';
  static const keyMovementBreaks = 'movementBreaks';
  static const keyOwnExercises = 'ownExercises';
  static const keyMovementDismissed = 'movementDismissed';

  /// Wunschbild (D28): Wunschbilder (JSON-Liste), an/aus (Standard aus),
  /// Uhrzeit `HH:mm`, Dauer in Minuten, Kursstart `JJJJ-MM-TT` und der Tag,
  /// an dem "Heute nicht" gewählt wurde; verschlüsselt im Store und im Backup.
  static const keyVisions = 'visions';

  /// Persönliches Wörterbuch (D29): JSON-Liste von Begriffspaaren,
  /// verschlüsselt im Store und im Backup.
  static const keyDictionary = PersonalDictionary.settingsKey;
  static const keyManifestEnabled = 'manifestEnabled';
  static const keyManifestTime = 'manifestTime';
  static const keyManifestMinutes = 'manifestMinutes';
  static const keyManifestCourseStart = 'manifestCourseStart';
  static const keyManifestDismissedOn = 'manifestDismissedOn';

  /// Morgen-Minute (D28 Punkt 8): an/aus, Uhrzeit `HH:mm`, "Heute nicht".
  static const keyManifestMorningEnabled = 'manifestMorningEnabled';
  static const keyManifestMorningTime = 'manifestMorningTime';
  static const keyManifestMorningDismissedOn = 'manifestMorningDismissedOn';

  /// Erlaubte Sitzungslängen in Minuten.
  static const List<int> manifestMinuteOptions = [3, 5, 10];

  /// E-Reader (D25): Schriftgröße als Faktor, Zeilenhöhe, Farbstimmung;
  /// global für alle Bücher, verschlüsselt im Store und im Backup.
  static const keyReaderFontScale = 'readerFontScale';
  static const keyReaderLineHeight = 'readerLineHeight';
  static const keyReaderTheme = 'readerTheme';

  /// Grenzen der Reader-Schrift (Faktor auf den Fließtext) und Zeilenhöhe.
  static const double readerFontScaleMin = 0.8;
  static const double readerFontScaleMax = 2.0;
  static const double readerFontScaleStep = 0.1;
  static const double readerLineHeightMin = 1.3;
  static const double readerLineHeightMax = 1.9;
  static const double readerLineHeightStep = 0.1;

  /// Zeitpunkt des letzten Backups (ISO-8601) für die Backup-Erinnerung.
  static const keyLastBackupAt = 'lastBackupAt';

  /// Tag, bis zu dem die Backup-Erinnerung zurückgestellt ist.
  static const keyBackupRemindAfter = 'backupRemindAfter';

  /// Laufende Empfangssitzung des Gerätewechsels (JSON mit privatem
  /// Schlüssel; liegt wie alle Einstellungen verschlüsselt im Store).
  static const keyTransferSession = 'transferSession';

  final bool reminderEnabled;

  /// Standard 21:00 (docs/03 Abschnitt 4).
  final TimeOfDay reminderTime;

  /// Kalendertag, an dem "Heute nicht" gewählt wurde.
  final DateTime? reminderSkippedOn;

  /// Vorschlag (D36), der nicht erneut erscheinen soll, als `HH:mm`.
  final String? reminderSuggestionDismissed;

  /// "Pause bis Datum".
  final DateTime? reminderPausedUntil;

  final TranscriptionLanguage language;
  final bool keepAudio;

  /// App-Sperre mit PIN (D23); gepflegt vom `AppLockNotifier`.
  final bool appLockEnabled;

  /// Hintergrundzeit, nach der die Sperre greift (Standard eine Minute).
  final LockAfter appLockAfter;

  final bool onboardingDone;

  /// Ob Aufnahmen nach dem Speichern erkannt werden (Fake oder Engine).
  final bool transcriptionEnabled;

  /// Ob die vier Impulse des Abendrückblicks erscheinen (Standard an).
  final bool guidedReview;

  /// Zitat zum Tag auf "Heute" (Standard an).
  final bool quotesEnabled;

  /// Erkenntnis des Tages auf "Heute" (D27).
  final bool insightsEnabled;

  /// Gewählte Themen; leer = alle.
  final Set<String> quoteThemes;

  /// IDs markierter Zitate (gebündelte und eigene).
  final Set<String> quoteFavorites;

  /// Eigene Zitate der Nutzerin.
  final List<Quote> ownQuotes;

  /// Bewegungspausen eingeschaltet (D24, Standard aus).
  final bool movementEnabled;

  /// Ein bis drei Pausenzeiten mit Wochentagen.
  final List<MovementBreak> movementBreaks;

  /// Eigene Übungen der Nutzerin.
  final List<Exercise> ownExercises;

  /// "Heute nicht" je Pause als `JJJJ-MM-TT:index`; nur der heutige Tag
  /// zählt, ältere Einträge werden beim nächsten Schreiben verworfen.
  final Set<String> movementDismissed;

  /// Wunschbild (D28).
  final List<Vision> visions;

  /// Persönliches Wörterbuch (D29), in Eingabereihenfolge.
  final List<DictionaryEntry> dictionary;

  PersonalDictionary get personalDictionary => PersonalDictionary(dictionary);
  final bool manifestEnabled;
  final TimeOfDay manifestTime;
  final int manifestMinutes;
  final LocalDay? manifestCourseStart;
  final LocalDay? manifestDismissedOn;
  final bool manifestMorningEnabled;
  final TimeOfDay manifestMorningTime;
  final LocalDay? manifestMorningDismissedOn;

  /// Lektion des Tages (1 bis 13) ab dem Kursstart; `null` ohne Start.
  int? manifestLessonDay(LocalDay today) {
    final start = manifestCourseStart;
    if (start == null) return null;
    final days = today.startOfDay.difference(start.startOfDay).inDays;
    return (days + 1).clamp(1, LessonLibrary.courseDays);
  }

  /// Schriftgröße im Reader als Faktor (D25), 0,8 bis 2,0.
  final double readerFontScale;

  /// Zeilenhöhe im Reader, 1,3 bis 1,9.
  final double readerLineHeight;

  /// Farbstimmung des Readers.
  final ReaderTheme readerTheme;

  /// Kennung des Tageszustands einer Pause (D24).
  static String dismissKey(LocalDay day, int breakIndex) =>
      '${day.iso}:$breakIndex';

  /// Wahr, wenn für die Pause [breakIndex] an [day] "Heute nicht" gilt.
  bool isMovementDismissed(LocalDay day, int breakIndex) =>
      movementDismissed.contains(dismissKey(day, breakIndex));

  /// Wahr, wenn für [day] "Heute nicht" gewählt wurde.
  bool isSkippedOn(DateTime day) =>
      reminderSkippedOn != null && isSameDay(reminderSkippedOn!, day);

  ReminderSettings get reminder => ReminderSettings(
    enabled: reminderEnabled,
    hour: reminderTime.hour,
    minute: reminderTime.minute,
    pausedUntil: reminderPausedUntil == null
        ? null
        : LocalDay.forMoment(reminderPausedUntil!),
  );

  /// Liest alle Werte aus dem Repository.
  static Future<AppSettings> load(SettingsRepository repo) async {
    final reminder = await repo.reminder();
    final skipped = await repo.get(keyReminderSkippedOn);
    final suggestionDismissed = await repo.get(keyReminderSuggestionDismissed);
    return AppSettings(
      reminderEnabled: reminder.enabled,
      reminderTime: TimeOfDay(hour: reminder.hour, minute: reminder.minute),
      reminderSkippedOn: skipped == null
          ? null
          : LocalDay.parse(skipped).startOfDay,
      reminderSuggestionDismissed: suggestionDismissed,
      reminderPausedUntil: reminder.pausedUntil?.startOfDay,
      language: TranscriptionLanguage.fromTag(await repo.get(keyLanguage)),
      keepAudio: await repo.get(keyKeepAudio) != 'false',
      appLockEnabled: await repo.get(keyAppLock) == 'true',
      appLockAfter: LockAfter.fromSetting(await repo.get(keyAppLockAfter)),
      onboardingDone: await repo.get(keyOnboardingDone) == 'true',
      transcriptionEnabled: await repo.get(keyTranscription) != 'false',
      guidedReview: await repo.get(keyGuidedReview) != 'false',
      quotesEnabled: await repo.get(keyQuotesEnabled) != 'false',
      insightsEnabled: await repo.get(keyInsightsEnabled) != 'false',
      quoteThemes: _splitList(await repo.get(keyQuoteThemes)),
      quoteFavorites: _splitList(await repo.get(keyQuoteFavorites)),
      ownQuotes: _decodeQuotes(await repo.get(keyOwnQuotes)),
      movementEnabled: await repo.get(keyMovementEnabled) == 'true',
      movementBreaks: MovementBreak.decodeList(
        await repo.get(keyMovementBreaks),
      ),
      ownExercises: Exercise.decodeList(await repo.get(keyOwnExercises)),
      movementDismissed: _splitList(await repo.get(keyMovementDismissed)),
      visions: Vision.decodeList(await repo.get(keyVisions)),
      dictionary: PersonalDictionary.decodeList(await repo.get(keyDictionary)),
      manifestEnabled: await repo.get(keyManifestEnabled) == 'true',
      manifestTime:
          _parseTime(await repo.get(keyManifestTime)) ??
          const TimeOfDay(hour: 21, minute: 30),
      manifestMinutes: _minutes(await repo.get(keyManifestMinutes)),
      manifestCourseStart: _parseDay(await repo.get(keyManifestCourseStart)),
      manifestDismissedOn: _parseDay(await repo.get(keyManifestDismissedOn)),
      manifestMorningEnabled:
          await repo.get(keyManifestMorningEnabled) == 'true',
      manifestMorningTime:
          _parseTime(await repo.get(keyManifestMorningTime)) ??
          const TimeOfDay(hour: 7, minute: 0),
      manifestMorningDismissedOn: _parseDay(
        await repo.get(keyManifestMorningDismissedOn),
      ),
      readerFontScale: _clampedDouble(
        await repo.get(keyReaderFontScale),
        1.0,
        readerFontScaleMin,
        readerFontScaleMax,
      ),
      readerLineHeight: _clampedDouble(
        await repo.get(keyReaderLineHeight),
        1.5,
        readerLineHeightMin,
        readerLineHeightMax,
      ),
      readerTheme: ReaderTheme.fromSetting(await repo.get(keyReaderTheme)),
    );
  }

  static double _clampedDouble(
    String? value,
    double fallback,
    double min,
    double max,
  ) {
    final parsed = value == null ? null : double.tryParse(value);
    return (parsed ?? fallback).clamp(min, max);
  }

  static Set<String> _splitList(String? value) => {
    if (value != null)
      for (final v in value.split(','))
        if (v.trim().isNotEmpty) v.trim(),
  };

  static String joinList(Iterable<String> values) => values.join(',');

  static TimeOfDay? _parseTime(String? value) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value ?? '');
    if (m == null) return null;
    final h = int.parse(m[1]!);
    final min = int.parse(m[2]!);
    if (h > 23 || min > 59) return null;
    return TimeOfDay(hour: h, minute: min);
  }

  static String timeKey(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  static LocalDay? _parseDay(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      return LocalDay.parse(value);
    } on FormatException {
      return null;
    }
  }

  static int _minutes(String? value) {
    final n = int.tryParse(value ?? '');
    return n != null && manifestMinuteOptions.contains(n) ? n : 5;
  }

  static List<Quote> _decodeQuotes(String? json) {
    if (json == null || json.isEmpty) return const [];
    try {
      return [
        for (final q in jsonDecode(json) as List)
          Quote.fromJson(q as Map<String, Object?>),
      ];
    } on Object {
      return const [];
    }
  }

  static String encodeQuotes(List<Quote> quotes) =>
      jsonEncode([for (final q in quotes) q.toJson()]);

  AppSettings copyWith({
    bool? reminderEnabled,
    TimeOfDay? reminderTime,
    Object? reminderSkippedOn = _unset,
    Object? reminderSuggestionDismissed = _unset,
    Object? reminderPausedUntil = _unset,
    TranscriptionLanguage? language,
    bool? keepAudio,
    bool? appLockEnabled,
    LockAfter? appLockAfter,
    bool? onboardingDone,
    bool? transcriptionEnabled,
    bool? guidedReview,
    bool? quotesEnabled,
    bool? insightsEnabled,
    Set<String>? quoteThemes,
    Set<String>? quoteFavorites,
    List<Quote>? ownQuotes,
    bool? movementEnabled,
    List<MovementBreak>? movementBreaks,
    List<Exercise>? ownExercises,
    Set<String>? movementDismissed,
    List<Vision>? visions,
    List<DictionaryEntry>? dictionary,
    bool? manifestEnabled,
    TimeOfDay? manifestTime,
    int? manifestMinutes,
    Object? manifestCourseStart = _unset,
    Object? manifestDismissedOn = _unset,
    bool? manifestMorningEnabled,
    TimeOfDay? manifestMorningTime,
    Object? manifestMorningDismissedOn = _unset,
    double? readerFontScale,
    double? readerLineHeight,
    ReaderTheme? readerTheme,
  }) {
    return AppSettings(
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderTime: reminderTime ?? this.reminderTime,
      reminderSkippedOn: identical(reminderSkippedOn, _unset)
          ? this.reminderSkippedOn
          : reminderSkippedOn as DateTime?,
      reminderSuggestionDismissed:
          identical(reminderSuggestionDismissed, _unset)
          ? this.reminderSuggestionDismissed
          : reminderSuggestionDismissed as String?,
      reminderPausedUntil: identical(reminderPausedUntil, _unset)
          ? this.reminderPausedUntil
          : reminderPausedUntil as DateTime?,
      language: language ?? this.language,
      keepAudio: keepAudio ?? this.keepAudio,
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      appLockAfter: appLockAfter ?? this.appLockAfter,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      transcriptionEnabled: transcriptionEnabled ?? this.transcriptionEnabled,
      guidedReview: guidedReview ?? this.guidedReview,
      quotesEnabled: quotesEnabled ?? this.quotesEnabled,
      insightsEnabled: insightsEnabled ?? this.insightsEnabled,
      quoteThemes: quoteThemes ?? this.quoteThemes,
      quoteFavorites: quoteFavorites ?? this.quoteFavorites,
      ownQuotes: ownQuotes ?? this.ownQuotes,
      movementEnabled: movementEnabled ?? this.movementEnabled,
      movementBreaks: movementBreaks ?? this.movementBreaks,
      ownExercises: ownExercises ?? this.ownExercises,
      movementDismissed: movementDismissed ?? this.movementDismissed,
      visions: visions ?? this.visions,
      dictionary: dictionary ?? this.dictionary,
      manifestEnabled: manifestEnabled ?? this.manifestEnabled,
      manifestTime: manifestTime ?? this.manifestTime,
      manifestMinutes: manifestMinutes ?? this.manifestMinutes,
      manifestCourseStart: identical(manifestCourseStart, _unset)
          ? this.manifestCourseStart
          : manifestCourseStart as LocalDay?,
      manifestDismissedOn: identical(manifestDismissedOn, _unset)
          ? this.manifestDismissedOn
          : manifestDismissedOn as LocalDay?,
      manifestMorningEnabled:
          manifestMorningEnabled ?? this.manifestMorningEnabled,
      manifestMorningTime: manifestMorningTime ?? this.manifestMorningTime,
      manifestMorningDismissedOn: identical(manifestMorningDismissedOn, _unset)
          ? this.manifestMorningDismissedOn
          : manifestMorningDismissedOn as LocalDay?,
      readerFontScale: readerFontScale ?? this.readerFontScale,
      readerLineHeight: readerLineHeight ?? this.readerLineHeight,
      readerTheme: readerTheme ?? this.readerTheme,
    );
  }

  static const Object _unset = Object();
}

/// Lädt die Einstellungen beim Start aus dem Repository und schreibt jede
/// Änderung sofort zurück. Die Oberfläche sieht den neuen Wert ohne Wartezeit.
class SettingsNotifier extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    final services = await ref.watch(appServicesProvider.future);
    return AppSettings.load(services.settings);
  }

  AppSettings get _current => state.value ?? const AppSettings();

  Future<SettingsRepository> get _repo async =>
      (await ref.read(appServicesProvider.future)).settings;

  Future<void> _update(
    AppSettings next,
    Future<void> Function(SettingsRepository repo) persist,
  ) async {
    state = AsyncData(next);
    await persist(await _repo);
  }

  Future<void> _updateReminder(AppSettings next) =>
      _update(next, (repo) => repo.saveReminder(next.reminder));

  Future<void> setReminderEnabled(bool value) =>
      _updateReminder(_current.copyWith(reminderEnabled: value));

  Future<void> setReminderTime(TimeOfDay time) =>
      _updateReminder(_current.copyWith(reminderTime: time));

  /// Merkt einen Erinnerungs-Vorschlag (D36) als erledigt, damit derselbe
  /// Vorschlag nicht wiederkommt.
  Future<void> dismissReminderSuggestion(String key) => _update(
    _current.copyWith(reminderSuggestionDismissed: key),
    (repo) => repo.set(AppSettings.keyReminderSuggestionDismissed, key),
  );

  /// "Heute nicht": die Erinnerung für [day] entfällt einmalig.
  Future<void> skipReminderOn(DateTime day) => _update(
    _current.copyWith(reminderSkippedOn: dayOf(day)),
    (repo) =>
        repo.set(AppSettings.keyReminderSkippedOn, LocalDay.forMoment(day).iso),
  );

  /// "Pause bis Datum"; `null` beendet die Pause.
  Future<void> pauseReminderUntil(DateTime? date) => _updateReminder(
    _current.copyWith(reminderPausedUntil: date == null ? null : dayOf(date)),
  );

  Future<void> setLanguage(TranscriptionLanguage language) => _update(
    _current.copyWith(language: language),
    (repo) => repo.set(AppSettings.keyLanguage, language.tag),
  );

  Future<void> setKeepAudio(bool value) => _update(
    _current.copyWith(keepAudio: value),
    (repo) => repo.set(AppSettings.keyKeepAudio, '$value'),
  );

  /// Nur vom `AppLockNotifier` gerufen, der den PIN-Hash dazu verwaltet.
  Future<void> setAppLockEnabled(bool value) => _update(
    _current.copyWith(appLockEnabled: value),
    (repo) => repo.set(AppSettings.keyAppLock, '$value'),
  );

  Future<void> setAppLockAfter(LockAfter value) => _update(
    _current.copyWith(appLockAfter: value),
    (repo) => repo.set(AppSettings.keyAppLockAfter, value.setting),
  );

  Future<void> setTranscriptionEnabled(bool value) => _update(
    _current.copyWith(transcriptionEnabled: value),
    (repo) => repo.set(AppSettings.keyTranscription, '$value'),
  );

  Future<void> setGuidedReview(bool value) => _update(
    _current.copyWith(guidedReview: value),
    (repo) => repo.set(AppSettings.keyGuidedReview, '$value'),
  );

  Future<void> setInsightsEnabled(bool value) => _update(
    _current.copyWith(insightsEnabled: value),
    (repo) => repo.set(AppSettings.keyInsightsEnabled, '$value'),
  );

  Future<void> setQuotesEnabled(bool value) => _update(
    _current.copyWith(quotesEnabled: value),
    (repo) => repo.set(AppSettings.keyQuotesEnabled, '$value'),
  );

  Future<void> setQuoteThemes(Set<String> themes) => _update(
    _current.copyWith(quoteThemes: themes),
    (repo) =>
        repo.set(AppSettings.keyQuoteThemes, AppSettings.joinList(themes)),
  );

  /// Markierung umschalten (Herz).
  Future<void> toggleQuoteFavorite(String id) {
    final next = {..._current.quoteFavorites};
    if (!next.remove(id)) next.add(id);
    return _update(
      _current.copyWith(quoteFavorites: next),
      (repo) =>
          repo.set(AppSettings.keyQuoteFavorites, AppSettings.joinList(next)),
    );
  }

  /// Die neue Liste wird einmal gebildet: `_update` setzt erst den Zustand,
  /// deshalb darf die Speicherfunktion `_current` nicht erneut lesen (sonst
  /// stünde das Zitat doppelt in der Datei).
  Future<void> addOwnQuote(Quote quote) {
    final next = [..._current.ownQuotes, quote];
    return _update(
      _current.copyWith(ownQuotes: next),
      (repo) =>
          repo.set(AppSettings.keyOwnQuotes, AppSettings.encodeQuotes(next)),
    );
  }

  Future<void> removeOwnQuote(String id) {
    final next = [
      for (final q in _current.ownQuotes)
        if (q.id != id) q,
    ];
    final favorites = {..._current.quoteFavorites}..remove(id);
    return _update(
      _current.copyWith(ownQuotes: next, quoteFavorites: favorites),
      (repo) async {
        await repo.set(
          AppSettings.keyOwnQuotes,
          AppSettings.encodeQuotes(next),
        );
        await repo.set(
          AppSettings.keyQuoteFavorites,
          AppSettings.joinList(favorites),
        );
      },
    );
  }

  // ----- Persönliches Wörterbuch (D29) ------------------------------------

  /// Ersetzt die Liste; leere Begriffe fallen weg, doppelte "Erkannt als"
  /// behalten den letzten Eintrag.
  Future<void> setDictionary(List<DictionaryEntry> entries) {
    final byKey = <String, DictionaryEntry>{};
    for (final e in entries) {
      final from = e.from.trim();
      final to = e.to.trim();
      if (from.isEmpty || to.isEmpty) continue;
      byKey.remove(from.toLowerCase());
      byKey[from.toLowerCase()] = DictionaryEntry(from: from, to: to);
    }
    final next = byKey.values.toList();
    return _update(
      _current.copyWith(dictionary: next),
      (repo) => repo.set(
        AppSettings.keyDictionary,
        PersonalDictionary.encodeList(next),
      ),
    );
  }

  Future<void> addDictionaryEntry(DictionaryEntry entry) =>
      setDictionary([..._current.dictionary, entry]);

  Future<void> removeDictionaryEntry(String from) => setDictionary([
    for (final e in _current.dictionary)
      if (e.from.toLowerCase() != from.trim().toLowerCase()) e,
  ]);

  // ----- Wunschbild (D28) --------------------------------------------------

  /// An oder aus; beim ersten Einschalten beginnt der Kurs an [today].
  Future<void> setManifestEnabled(bool value, LocalDay today) {
    final start = _current.manifestCourseStart ?? (value ? today : null);
    return _update(
      _current.copyWith(manifestEnabled: value, manifestCourseStart: start),
      (repo) async {
        await repo.set(AppSettings.keyManifestEnabled, '$value');
        if (start != null) {
          await repo.set(AppSettings.keyManifestCourseStart, start.iso);
        }
      },
    );
  }

  Future<void> setManifestTime(TimeOfDay time) => _update(
    _current.copyWith(manifestTime: time),
    (repo) => repo.set(AppSettings.keyManifestTime, AppSettings.timeKey(time)),
  );

  Future<void> setManifestMinutes(int minutes) => _update(
    _current.copyWith(manifestMinutes: minutes),
    (repo) => repo.set(AppSettings.keyManifestMinutes, '$minutes'),
  );

  /// Ersetzt die Wunschbilder (höchstens [Vision.maxCount]).
  Future<void> setVisions(List<Vision> visions) {
    final next = visions.take(Vision.maxCount).toList();
    return _update(
      _current.copyWith(visions: next),
      (repo) => repo.set(AppSettings.keyVisions, Vision.encodeList(next)),
    );
  }

  Future<void> setManifestMorningEnabled(bool value) => _update(
    _current.copyWith(manifestMorningEnabled: value),
    (repo) => repo.set(AppSettings.keyManifestMorningEnabled, '$value'),
  );

  Future<void> setManifestMorningTime(TimeOfDay time) => _update(
    _current.copyWith(manifestMorningTime: time),
    (repo) =>
        repo.set(AppSettings.keyManifestMorningTime, AppSettings.timeKey(time)),
  );

  /// "Heute nicht" für die Karte "Morgen-Minute".
  Future<void> dismissMorning(LocalDay day) => _update(
    _current.copyWith(manifestMorningDismissedOn: day),
    (repo) => repo.set(AppSettings.keyManifestMorningDismissedOn, day.iso),
  );

  /// "Heute nicht" für die Karte "Dein Wunschbild".
  Future<void> dismissManifest(LocalDay day) => _update(
    _current.copyWith(manifestDismissedOn: day),
    (repo) => repo.set(AppSettings.keyManifestDismissedOn, day.iso),
  );

  // ----- Bewegungspausen (D24) -------------------------------------------

  Future<void> setMovementEnabled(bool value) => _update(
    _current.copyWith(movementEnabled: value),
    (repo) => repo.set(AppSettings.keyMovementEnabled, '$value'),
  );

  /// Ersetzt die Pausenzeiten (ein bis drei; die Oberfläche hält die
  /// Grenze, hier wird nur gekürzt).
  Future<void> setMovementBreaks(List<MovementBreak> breaks) {
    final next = breaks.take(MovementBreak.maxCount).toList();
    return _update(
      _current.copyWith(movementBreaks: next),
      (repo) => repo.set(
        AppSettings.keyMovementBreaks,
        MovementBreak.encodeList(next),
      ),
    );
  }

  /// "Heute nicht" für die Pause [breakIndex] an [day]; ältere Tage werden
  /// dabei verworfen, damit die Einstellung nicht wächst.
  Future<void> dismissMovementBreak(LocalDay day, int breakIndex) {
    final prefix = '${day.iso}:';
    final next = {
      for (final k in _current.movementDismissed)
        if (k.startsWith(prefix)) k,
      AppSettings.dismissKey(day, breakIndex),
    };
    return _update(
      _current.copyWith(movementDismissed: next),
      (repo) => repo.set(
        AppSettings.keyMovementDismissed,
        AppSettings.joinList(next),
      ),
    );
  }

  Future<void> addOwnExercise(Exercise exercise) {
    final next = [..._current.ownExercises, exercise];
    return _update(
      _current.copyWith(ownExercises: next),
      (repo) =>
          repo.set(AppSettings.keyOwnExercises, Exercise.encodeList(next)),
    );
  }

  Future<void> removeOwnExercise(String id) {
    final next = [
      for (final e in _current.ownExercises)
        if (e.id != id) e,
    ];
    return _update(
      _current.copyWith(ownExercises: next),
      (repo) =>
          repo.set(AppSettings.keyOwnExercises, Exercise.encodeList(next)),
    );
  }

  // ----- E-Reader (D25) --------------------------------------------------

  /// Schriftgröße in Schritten von 0,1 zwischen 0,8 und 2,0; der Wert wird
  /// gerundet, damit A-/A+ nicht driftet.
  Future<void> setReaderFontScale(double value) {
    final clamped =
        (value.clamp(
                  AppSettings.readerFontScaleMin,
                  AppSettings.readerFontScaleMax,
                ) *
                10)
            .round() /
        10;
    return _update(
      _current.copyWith(readerFontScale: clamped),
      (repo) => repo.set(AppSettings.keyReaderFontScale, '$clamped'),
    );
  }

  Future<void> setReaderLineHeight(double value) {
    final clamped =
        (value.clamp(
                  AppSettings.readerLineHeightMin,
                  AppSettings.readerLineHeightMax,
                ) *
                10)
            .round() /
        10;
    return _update(
      _current.copyWith(readerLineHeight: clamped),
      (repo) => repo.set(AppSettings.keyReaderLineHeight, '$clamped'),
    );
  }

  Future<void> setReaderTheme(ReaderTheme theme) => _update(
    _current.copyWith(readerTheme: theme),
    (repo) => repo.set(AppSettings.keyReaderTheme, theme.name),
  );

  Future<void> completeOnboarding() => _update(
    _current.copyWith(onboardingDone: true),
    (repo) => repo.set(AppSettings.keyOnboardingDone, 'true'),
  );
}

final settingsProvider = AsyncNotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
