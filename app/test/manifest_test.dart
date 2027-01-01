import 'dart:typed_data';

import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/data/settings_notifier.dart';
import 'package:tagebuch_app/features/heute/today_screen.dart';
import 'package:tagebuch_app/features/mehr/more_screen.dart';
import 'package:tagebuch_app/features/wunschbild/lesson_library.dart';
import 'package:tagebuch_app/features/wunschbild/manifest_card.dart';
import 'package:tagebuch_app/features/wunschbild/manifest_screen.dart';
import 'package:tagebuch_app/features/wunschbild/morning_card.dart';
import 'package:tagebuch_app/features/wunschbild/morning_screen.dart';
import 'package:tagebuch_app/features/wunschbild/session_screen.dart';
import 'package:tagebuch_app/features/wunschbild/vision_editor_sheet.dart';
import 'package:tagebuch_app/features/wunschbild/vision_record_sheet.dart';

import 'test_app.dart';

import 'package:tagebuch_app/features/wunschbild/session_script.dart';

/// Freitag, 2. 1. 2027, 21:45: die Standardzeit 21:30 ist erreicht.
final DateTime _evening = DateTime(2027, 1, 2, 21, 45);

Vision _vision() => Vision(
  id: 'v1',
  title: 'Mein Morgen',
  text: 'Ich wache in meinem Haus auf. Es riecht nach Kaffee! Ich bin ruhig.',
  createdAt: _evening,
  updatedAt: _evening,
);

TestServices _services(
  LessonLibrary lessons, {
  DateTime? now,
  bool enabled = true,
  List<Vision> visions = const [],
  int minutes = 3,
}) {
  final s = TestServices(
    clock: FixedClock(now ?? _evening),
    lessonLibrary: lessons,
  );
  if (enabled) {
    s.settings.set(AppSettings.keyManifestEnabled, 'true');
    s.settings.set(AppSettings.keyManifestCourseStart, '2027-01-01');
  }
  s.settings.set(AppSettings.keyManifestMinutes, '$minutes');
  if (visions.isNotEmpty) {
    s.settings.set(AppSettings.keyVisions, Vision.encodeList(visions));
  }
  return s;
}

Future<void> _scrollTo(WidgetTester tester, Type screen, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find
        .descendant(of: find.byType(screen), matching: find.byType(Scrollable))
        .first,
  );
  await tester.pumpAndSettle();
}

/// Pumpt in kleinen Schritten, bis [finder] da ist (während einer Aufnahme
/// kommt alle 100 ms ein Pegel, deshalb kein pumpAndSettle).
Future<void> _pumpUntil(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 40 && finder.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsOneWidget);
}

Future<void> _openScreen(WidgetTester tester) async {
  await openMoreTab(tester);
  await tester.tap(find.byKey(moreManifestRowKey));
  await tester.pumpAndSettle();
  expect(find.byType(ManifestScreen), findsOneWidget);
}

/// Wunschbild (D28).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  voiceTests();
  morningTests();

  late LessonLibrary lessons;
  setUpAll(() async {
    lessons = await LessonLibrary.load();
  });

  group('Modell', () {
    test('Sätze des Wunschbilds: an Satzzeichen und Zeilen getrennt', () {
      expect(_vision().sentences, [
        'Ich wache in meinem Haus auf.',
        'Es riecht nach Kaffee!',
        'Ich bin ruhig.',
      ]);
      final v = _vision().copyWith(text: 'nur ein text ohne punkt');
      expect(v.sentences, ['nur ein text ohne punkt']);
      final roundTrip = Vision.decodeList(Vision.encodeList([_vision()]));
      expect(roundTrip, [_vision()]);
      expect(Vision.decodeList('kaputt'), isEmpty);
    });

    test('Sitzungsplan: Phasen in Reihenfolge, Summe gleich Dauer', () {
      for (final m in AppSettings.manifestMinuteOptions) {
        final script = SessionScript(
          minutes: m,
          sentences: _vision().sentences,
        );
        expect(script.totalSeconds, m * 60, reason: '$m Minuten');
        expect(script.phaseAt(0), SessionPhase.arrive);
        expect(script.phaseAt(script.totalSeconds - 1), SessionPhase.leave);
        expect(script.isDone(script.totalSeconds), isTrue);
        expect(script.isDone(script.totalSeconds - 1), isFalse);
        var last = SessionPhase.arrive;
        for (var s = 0; s < script.totalSeconds; s++) {
          final p = script.phaseAt(s);
          expect(p.index, greaterThanOrEqualTo(last.index));
          last = p;
        }
      }
      final script = SessionScript(minutes: 3, sentences: _vision().sentences);
      expect(script.stepAt(0).detail, 'in');
      expect(script.stepAt(3).detail, 'out');
      final descend = script.startOf(SessionPhase.descend);
      expect(script.stepAt(descend).number, 10);
      expect(script.stepAt(descend + 29).number, 1);
      final exp = script.startOf(SessionPhase.experience);
      expect(script.stepAt(exp).text, 'Ich wache in meinem Haus auf.');
      expect(script.stepAt(exp).senseIndex, 0);
      expect(script.stepAt(exp + 8).senseIndex, 1);
      expect(script.stepAt(exp + 8).text, 'Ich wache in meinem Haus auf.');
      expect(script.stepAt(exp + 30).text, 'Es riecht nach Kaffee!');
      expect(script.stepAt(script.totalSeconds - 1).number, 5);
      expect(script.progress(90), closeTo(0.5, 0.001));
    });

    test('Lektionen: dreizehn Tage, kurz, beide Sprachen', () {
      expect(lessons.lessons.length, LessonLibrary.courseDays);
      for (var d = 1; d <= LessonLibrary.courseDays; d++) {
        final l = lessons.forDay(d)!;
        expect(l.day, d);
        for (final lang in ['de', 'en']) {
          expect(l.title(lang), isNotEmpty);
          expect(l.body(lang).length, lessThan(520), reason: '${l.id} $lang');
          expect(l.task(lang).length, lessThan(200), reason: '${l.id} $lang');
          expect(l.body(lang).toLowerCase(), isNot(contains('programmier')));
        }
      }
      expect(lessons.forDay(7)!.title('de'), 'Es geht auch rückwärts');
      expect(lessons.forDay(9)!.title('de'), 'Die Morgen-Minute');
      expect(lessons.forDay(14), isNull);
    });

    test('Kurstag aus dem Start, gedeckelt auf zwölf', () {
      const s = AppSettings(manifestCourseStart: LocalDay(2027, 1, 1));
      expect(s.manifestLessonDay(const LocalDay(2027, 1, 1)), 1);
      expect(s.manifestLessonDay(const LocalDay(2027, 1, 2)), 2);
      expect(s.manifestLessonDay(const LocalDay(2027, 2, 1)), 13);
      expect(
        const AppSettings().manifestLessonDay(const LocalDay(2027, 1, 1)),
        isNull,
      );
    });
  });

  group('Bildschirm', () {
    testWidgets('Einschalten startet den Kurs; Wunschbild anlegen', (
      tester,
    ) async {
      final services = _services(lessons, enabled: false);
      await tester.pumpWidget(buildTestApp(services: services));
      await tester.pumpAndSettle();
      await _openScreen(tester);
      expect(find.byKey(manifestLessonCardKey), findsNothing);

      await tester.tap(find.byKey(manifestSwitchKey));
      await tester.pumpAndSettle();
      expect(
        await services.settings.get(AppSettings.keyManifestEnabled),
        'true',
      );
      expect(
        await services.settings.get(AppSettings.keyManifestCourseStart),
        '2027-01-02',
      );
      await _scrollTo(
        tester,
        ManifestScreen,
        find.byKey(manifestLessonCardKey),
      );
      expect(find.text('Lektion 1 von 13'), findsOneWidget);
      expect(find.text('Vorstellen allein reicht nicht'), findsOneWidget);

      await _scrollTo(tester, ManifestScreen, find.byKey(visionAddKey));
      await tester.tap(find.byKey(visionAddKey));
      await tester.pumpAndSettle();
      expect(find.byKey(visionSaveKey), findsOneWidget);
      await tester.enterText(find.byKey(visionTitleFieldKey), 'Mein Morgen');
      await tester.enterText(
        find.byKey(visionTextFieldKey),
        'Ich wache auf. Es ist still.',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(visionSaveKey));
      await tester.pumpAndSettle();
      final saved = Vision.decodeList(
        await services.settings.get(AppSettings.keyVisions),
      );
      expect(saved.single.title, 'Mein Morgen');
      expect(saved.single.text, 'Ich wache auf. Es ist still.');
      expect(find.byKey(visionCardKey(saved.single.id)), findsOneWidget);
    });

    testWidgets('Am zweiten Kurstag: Lektion 2, frühere Lektion aufklappbar', (
      tester,
    ) async {
      final services = _services(lessons, visions: [_vision()]);
      await tester.pumpWidget(buildTestApp(services: services));
      await tester.pumpAndSettle();
      await _openScreen(tester);
      await _scrollTo(
        tester,
        ManifestScreen,
        find.byKey(manifestLessonCardKey),
      );
      expect(find.text('Lektion 2 von 13'), findsOneWidget);
      expect(find.text('Die Zitrone'), findsOneWidget);
      await _scrollTo(
        tester,
        ManifestScreen,
        find.byKey(manifestAllLessonsKey),
      );
      await tester.tap(find.byKey(manifestAllLessonsKey));
      await tester.pumpAndSettle();
      expect(find.byKey(lessonTileKey(1)), findsOneWidget);
      expect(find.byKey(lessonTileKey(2)), findsNothing);
    });
  });

  group('Sitzung', () {
    testWidgets('Drei Minuten durchlaufen: Notiz manifest, Karte weg', (
      tester,
    ) async {
      final services = _services(lessons, visions: [_vision()]);
      await tester.pumpWidget(buildTestApp(services: services));
      await tester.pumpAndSettle();

      // Karte "Dein Wunschbild" ab 21:30 auf "Heute".
      await scrollTodayTo(tester, find.byKey(manifestCardKey));
      expect(find.text('Dein Wunschbild'), findsOneWidget);
      await tester.tap(find.byKey(manifestCardStartKey('v1')));
      await tester.pumpAndSettle();
      expect(find.byType(SessionScreen), findsOneWidget);
      expect(find.text('Einatmen'), findsOneWidget);
      expect(find.text('Ankommen'), findsOneWidget);

      // Hinabzählen nach 20 s, Erleben nach 50 s.
      await tester.pump(const Duration(seconds: 21));
      await tester.pump();
      expect(find.text('10'), findsOneWidget);
      await tester.pump(const Duration(seconds: 30));
      await tester.pump();
      expect(find.text('Ich wache in meinem Haus auf.'), findsOneWidget);
      expect(find.text('Was siehst du?'), findsOneWidget);
      expect(
        services.notes.items.where(
          (n) => n.promptKey == ReviewPrompts.manifest,
        ),
        isEmpty,
      );

      // Bis zum Ende: Notiz einmal, Abschlusstext, "Schließen".
      await tester.pump(const Duration(seconds: 130));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Du bist zurück.'), findsOneWidget);
      final notes = services.notes.items
          .where((n) => n.promptKey == ReviewPrompts.manifest)
          .toList();
      expect(notes.single.text, 'Wunschbild „Mein Morgen“ · 3 Min.');
      expect(notes.single.createdAt, _evening);
      await tester.tap(find.byKey(sessionCloseKey));
      await tester.pumpAndSettle();
      expect(find.byType(TodayScreen), findsOneWidget);
      expect(find.byKey(manifestCardKey), findsNothing);
      // Die Sitzung steht in "Dein Tag".
      await scrollTodayTo(
        tester,
        find.text('Wunschbild „Mein Morgen“ · 3 Min.'),
      );

      // "Mehr": Zeile zeigt "heute festgehalten".
      await openMoreTab(tester);
      expect(find.text('heute festgehalten'), findsOneWidget);
    });

    testWidgets('Beenden vor dem Ende legt nichts an; "Heute nicht" schließt', (
      tester,
    ) async {
      final services = _services(lessons, visions: [_vision()]);
      await tester.pumpWidget(buildTestApp(services: services));
      await tester.pumpAndSettle();
      await scrollTodayTo(tester, find.byKey(manifestCardKey));
      await tester.tap(find.byKey(manifestCardStartKey('v1')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 10));
      await tester.tap(find.byKey(sessionEndKey));
      await tester.pumpAndSettle();
      expect(
        services.notes.items.where(
          (n) => n.promptKey == ReviewPrompts.manifest,
        ),
        isEmpty,
      );
      await scrollTodayTo(tester, find.byKey(manifestCardKey));
      await tester.tap(find.byKey(manifestCardSkipKey));
      await tester.pumpAndSettle();
      expect(find.byKey(manifestCardKey), findsNothing);
      expect(
        await services.settings.get(AppSettings.keyManifestDismissedOn),
        '2027-01-02',
      );
    });

    testWidgets('Vor der Uhrzeit und bei aus keine Karte', (tester) async {
      await tester.pumpWidget(
        buildTestApp(
          services: _services(
            lessons,
            now: DateTime(2027, 1, 2, 18, 0),
            visions: [_vision()],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await scrollTodayTo(tester, find.text('Heute noch nichts aufgenommen.'));
      expect(find.byKey(manifestCardKey), findsNothing);
    });
  });
}

/// Eigene Stimme (D28 Punkt 7).
void voiceTests() {
  late LessonLibrary lessons;
  setUpAll(() async {
    lessons = await LessonLibrary.load();
  });

  test(
    'Sitzungsplan: Erleben mindestens so lang wie die Aufnahme plus Nachlauf',
    () {
      final short = SessionScript(
        minutes: 3,
        sentences: const ['Eins.'],
        audioSeconds: 30,
      );
      expect(short.lengthOf(SessionPhase.experience), 90);
      expect(short.totalSeconds, 180);
      final long = SessionScript(
        minutes: 3,
        sentences: const ['Eins.'],
        audioSeconds: 150,
      );
      expect(long.lengthOf(SessionPhase.experience), 160);
      expect(long.totalSeconds, 250);
      expect(long.phaseAt(200), SessionPhase.experience);
    },
  );

  testWidgets('Aufnehmen: Blatt, Fertig hängt die Aufnahme ans Wunschbild; '
      'Neu aufnehmen löscht die alte Datei; Entfernen löscht', (tester) async {
    final services = _services(lessons, visions: [_vision()]);
    await tester.pumpWidget(buildTestApp(services: services));
    await tester.pumpAndSettle();
    await _openScreen(tester);
    await _scrollTo(tester, ManifestScreen, find.byKey(visionRecordKey('v1')));
    expect(find.text('Stimme aufnehmen'), findsOneWidget);
    // Während der Aufnahme kommt alle 100 ms ein Pegel (kein pumpAndSettle).
    await tester.tap(find.byKey(visionRecordKey('v1')));
    await _pumpUntil(tester, find.byKey(visionRecordStopKey));
    expect(find.text('In eigener Stimme'), findsOneWidget);
    expect(find.text(_vision().text), findsNWidgets(2));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byKey(visionRecordStopKey));
    await tester.pumpAndSettle();

    var saved = Vision.decodeList(
      await services.settings.get(AppSettings.keyVisions),
    ).single;
    expect(saved.hasAudio, isTrue);
    expect(saved.audioFileName, startsWith('vision-v1-'));
    expect(saved.audioFileName, endsWith('.audio.tgbc'));
    expect(saved.audioDuration, greaterThan(Duration.zero));
    final first = saved.audioFileName!;
    expect(find.text('Neu aufnehmen'), findsOneWidget);
    expect(find.byKey(visionPreviewKey('v1')), findsOneWidget);
    expect(
      find.text('Deine Stimme ist beim Wunschbild gespeichert.'),
      findsOneWidget,
    );

    // Anhören läuft über den Player, ohne Fehler.
    await tester.tap(find.byKey(visionPreviewKey('v1')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Pause'), findsOneWidget);
    await tester.tap(find.byKey(visionPreviewKey('v1')));
    await tester.pumpAndSettle();

    // Neu aufnehmen ersetzt die Datei; die alte wird gelöscht.
    await tester.tap(find.byKey(visionRecordKey('v1')));
    await _pumpUntil(tester, find.byKey(visionRecordStopKey));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(visionRecordStopKey));
    await tester.pumpAndSettle();
    saved = Vision.decodeList(
      await services.settings.get(AppSettings.keyVisions),
    ).single;
    expect(saved.audioFileName, isNot(first));
    expect(services.deletedFiles, contains(first));

    // Abbrechen verwirft die neue Aufnahme.
    final second = saved.audioFileName!;
    await tester.tap(find.byKey(visionRecordKey('v1')));
    await _pumpUntil(tester, find.byKey(visionRecordStopKey));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(visionRecordCancelKey));
    await tester.pumpAndSettle();
    saved = Vision.decodeList(
      await services.settings.get(AppSettings.keyVisions),
    ).single;
    expect(saved.audioFileName, second);
    expect(services.deletedFiles.where((n) => n == second), isEmpty);

    // Stimme entfernen.
    await tester.tap(find.byKey(visionMenuKey('v1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(visionVoiceDeleteKey('v1')));
    await tester.pumpAndSettle();
    saved = Vision.decodeList(
      await services.settings.get(AppSettings.keyVisions),
    ).single;
    expect(saved.hasAudio, isFalse);
    expect(services.deletedFiles, contains(second));
    expect(find.text('Stimme aufnehmen'), findsOneWidget);
  });

  testWidgets(
    'Sitzung mit Stimme: Hinweis statt Sinnesfrage, Erleben verlängert',
    (tester) async {
      final withVoice = _vision().copyWith(
        audioFileName: 'vision-v1-1.audio.tgbc',
        audioKeyWrapped: Uint8List.fromList([1, 2, 3]),
        audioSizeBytes: 10,
        audioDuration: const Duration(seconds: 100),
        audioMimeType: 'audio/webm',
      );
      final services = _services(lessons, visions: [withVoice]);
      await tester.pumpWidget(buildTestApp(services: services));
      await tester.pumpAndSettle();
      await scrollTodayTo(tester, find.byKey(manifestCardKey));
      await tester.tap(find.byKey(manifestCardStartKey('v1')));
      await tester.pumpAndSettle();
      // Erleben ab Sekunde 50, mit Stimme 110 s lang (100 + 10).
      await tester.pump(const Duration(seconds: 55));
      await tester.pump();
      expect(
        find.text(
          'Deine Stimme führt dich. Hör zu und lass das Bild entstehen.',
        ),
        findsOneWidget,
      );
      expect(find.text('Was siehst du?'), findsNothing);
      await tester.pump(const Duration(seconds: 100));
      await tester.pump();
      expect(find.text('Erleben'), findsOneWidget);
      await tester.pump(const Duration(seconds: 50));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.text('Du bist zurück.'), findsOneWidget);
      expect(
        services.notes.items
            .where((n) => n.promptKey == ReviewPrompts.manifest)
            .single
            .text,
        'Wunschbild „Mein Morgen“ · 3 Min.',
      );
    },
  );
}

/// Morgen-Minute und Als-ob-Frage (D28 Punkte 8 und 9).
void morningTests() {
  late LessonLibrary lessons;
  setUpAll(() async {
    lessons = await LessonLibrary.load();
  });

  /// Samstag, 2. 1. 2027, 7:30: die Morgenzeit 7:00 ist erreicht.
  final morning = DateTime(2027, 1, 2, 7, 30);

  TestServices services({DateTime? now, bool morningOn = true}) {
    final s = _services(lessons, now: now ?? morning, visions: [_vision()]);
    if (morningOn) {
      s.settings.set(AppSettings.keyManifestMorningEnabled, 'true');
    }
    return s;
  }

  testWidgets('Karte am Morgen; vier Schritte; Als-ob-Schritt steht im Tag', (
    tester,
  ) async {
    final s = services();
    await tester.pumpWidget(buildTestApp(services: s));
    await tester.pumpAndSettle();
    await scrollTodayTo(tester, find.byKey(morningCardKey));
    expect(find.text('Morgen-Minute'), findsOneWidget);
    // Abends-Karte nicht: 7:30 liegt vor 21:30.
    expect(find.byKey(manifestCardKey), findsNothing);

    await tester.tap(find.byKey(morningCardStartKey('v1')));
    await tester.pumpAndSettle();
    expect(find.byType(MorningScreen), findsOneWidget);
    expect(find.text('1 von 4 · Denken'), findsOneWidget);
    expect(find.text(_vision().text), findsOneWidget);
    // Denken wechselt nach 20 s von selbst.
    await tester.pump(const Duration(seconds: 21));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('2 von 4 · Sagen'), findsOneWidget);
    expect(
      find.text('Sag es laut, in der Gegenwart. Leise reicht.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(morningNextKey));
    await tester.pumpAndSettle();
    expect(find.text('3 von 4 · Fühlen'), findsOneWidget);
    await tester.tap(find.byKey(morningNextKey));
    await tester.pumpAndSettle();
    expect(find.text('4 von 4 · Handeln'), findsOneWidget);
    expect(find.byKey(morningNextKey), findsNothing);
    await tester.enterText(
      find.byKey(morningActFieldKey),
      'Die Mail an den Vermieter schreiben, ohne zu zögern.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(morningSaveKey));
    await tester.pumpAndSettle();
    expect(find.byType(TodayScreen), findsOneWidget);
    final act = s.notes.items
        .where((n) => n.promptKey == ReviewPrompts.act)
        .single;
    expect(act.text, 'Die Mail an den Vermieter schreiben, ohne zu zögern.');
    expect(find.byKey(morningCardKey), findsNothing);
    await scrollTodayTo(
      tester,
      find.text('Die Mail an den Vermieter schreiben, ohne zu zögern.'),
    );
  });

  testWidgets(
    'Ohne Schritt beenden legt nichts an; "Heute nicht" schließt; mittags keine Karte',
    (tester) async {
      final s = services();
      await tester.pumpWidget(buildTestApp(services: s));
      await tester.pumpAndSettle();
      await scrollTodayTo(tester, find.byKey(morningCardKey));
      await tester.tap(find.byKey(morningCardStartKey('v1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(morningEndKey));
      await tester.pumpAndSettle();
      expect(
        s.notes.items.where((n) => n.promptKey == ReviewPrompts.act),
        isEmpty,
      );
      await scrollTodayTo(tester, find.byKey(morningCardKey));
      await tester.tap(find.byKey(morningCardSkipKey));
      await tester.pumpAndSettle();
      expect(find.byKey(morningCardKey), findsNothing);
      expect(
        await s.settings.get(AppSettings.keyManifestMorningDismissedOn),
        '2027-01-02',
      );

      final noon = services(now: DateTime(2027, 1, 2, 12, 5));
      await tester.pumpWidget(buildTestApp(services: noon));
      await tester.pumpAndSettle();
      await scrollTodayTo(tester, find.text('Heute noch nichts aufgenommen.'));
      expect(find.byKey(morningCardKey), findsNothing);
    },
  );

  testWidgets('Bildschirm: Morgen-Minute einschalten zeigt Uhrzeit', (
    tester,
  ) async {
    final s = services(morningOn: false);
    await tester.pumpWidget(buildTestApp(services: s));
    await tester.pumpAndSettle();
    await _openScreen(tester);
    await _scrollTo(
      tester,
      ManifestScreen,
      find.byKey(manifestMorningSwitchKey),
    );
    expect(find.byKey(manifestMorningTimeKey), findsNothing);
    await tester.tap(find.byKey(manifestMorningSwitchKey));
    await tester.pumpAndSettle();
    expect(await s.settings.get(AppSettings.keyManifestMorningEnabled), 'true');
    await _scrollTo(tester, ManifestScreen, find.byKey(manifestMorningTimeKey));
    expect(find.text('07:00'), findsOneWidget);
  });

  test('Rückblick: fünfter Impuls nur mit Wunschbild', () {
    expect(ReviewPrompts.reviewWith(asIf: false), ReviewPrompts.review);
    expect(ReviewPrompts.reviewWith(asIf: true).last, ReviewPrompts.asIf);
    expect(ReviewPrompts.reviewWith(asIf: true).length, 5);
    expect(ReviewPrompts.isActivity(ReviewPrompts.act), isTrue);
    expect(ReviewPrompts.isActivity(ReviewPrompts.asIf), isFalse);
  });
}
