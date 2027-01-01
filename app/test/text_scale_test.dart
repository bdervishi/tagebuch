import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/app/shell.dart';
import 'package:tagebuch_app/data/settings_notifier.dart';
import 'package:tagebuch_app/features/eintrag/entry_screen.dart';
import 'package:tagebuch_app/features/daten/export_screen.dart';
import 'package:tagebuch_app/features/daten/yearbook_screen.dart';
import 'package:tagebuch_app/features/einstellungen/dictionary_screen.dart';
import 'package:tagebuch_app/features/einstellungen/settings_screen.dart';
import 'package:tagebuch_app/features/erkenntnisse/insight_library.dart';
import 'package:tagebuch_app/features/erkenntnisse/insights_screen.dart';
import 'package:tagebuch_app/features/lesebuch/books_screen.dart';
import 'package:tagebuch_app/features/lesebuch/bundled_books.dart';
import 'package:tagebuch_app/features/wunschbild/lesson_library.dart';
import 'package:tagebuch_app/features/wunschbild/manifest_screen.dart';
import 'package:tagebuch_app/features/projekte/projects_screen.dart';
import 'package:tagebuch_app/features/rueckblick/month_review_screen.dart';
import 'package:tagebuch_app/features/rueckblick/week_review_screen.dart';
import 'package:tagebuch_app/features/zitate/quote_library.dart';

import 'test_app.dart';

/// Textvergrößerung 200 % (WCAG 1.4.4, Trifti-Standard F06): Die wichtigsten
/// Bildschirme müssen ohne Überlauf aufbauen, bei 360 Pixel Breite.
void main() {
  late QuoteLibrary quotes;
  late InsightLibrary insights;
  late BundledBookLibrary bundled;
  late LessonLibrary lessons;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    quotes = await QuoteLibrary.load();
    insights = await InsightLibrary.load();
    bundled = await BundledBookLibrary.load();
    lessons = await LessonLibrary.load();
  });

  Widget scaled(Widget child) => MediaQuery(
    data: const MediaQueryData(
      size: Size(360, 780),
      textScaler: TextScaler.linear(2.0),
    ),
    child: child,
  );

  Future<void> pumpScaled(WidgetTester tester, Widget app) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(scaled(app));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  testWidgets('Heute, Mehr und Einstellungen bei 200 %', (tester) async {
    final services = TestServices(
      seed: [
        testEntry(id: 'a', day: DateTime.now(), quickNotes: ['Kurz notiert.']),
      ],
      quoteLibrary: quotes,
      insightLibrary: insights,
    );
    await pumpScaled(tester, buildTestApp(services: services));
    await tester.tap(find.byKey(navMoreKey));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(navSettingsKey));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  for (final (name, screen) in <(String, Widget)>[
    ('Eintrag', const EntryScreen(entryId: 'a')),
    ('Woche', const WeekReviewScreen()),
    ('Projekte', const ProjectsScreen()),
    ('Erkenntnisse', const InsightsScreen()),
    ('Lesebuch', const BooksScreen()),
    ('Wunschbild', const ManifestScreen()),
    ('Wörterbuch', const DictionaryScreen()),
    ('Monat', const MonthReviewScreen()),
    ('Jahrbuch', const YearbookScreen()),
    ('Export', const ExportScreen()),
  ]) {
    testWidgets('$name bei 200 %', (tester) async {
      final services = TestServices(
        seed: [
          testEntry(
            id: 'a',
            day: DateTime.now(),
            notes: {
              'good': 'Ein langer Satz, der sich über mehrere Zeilen zieht.',
            },
            mood: 4,
          ),
        ],
        insightLibrary: insights,
        bundledBooks: bundled,
        lessonLibrary: lessons,
      );
      services.settings.set(AppSettings.keyManifestEnabled, 'true');
      services.settings.set(AppSettings.keyManifestCourseStart, '2026-01-01');
      services.settings.set(
        PersonalDictionary.settingsKey,
        PersonalDictionary.encodeList(const [
          DictionaryEntry(from: 'Meier', to: 'Maier'),
        ]),
      );
      await pumpScaled(tester, buildTestScreen(screen, services: services));
    });
  }
}
