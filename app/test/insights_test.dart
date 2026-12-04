import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/data/settings_notifier.dart';
import 'package:tagebuch_app/features/einstellungen/settings_screen.dart';
import 'package:tagebuch_app/features/erkenntnisse/insight_calendar_sheet.dart';
import 'package:tagebuch_app/features/erkenntnisse/insight_card.dart';
import 'package:tagebuch_app/features/erkenntnisse/insight_library.dart';
import 'package:tagebuch_app/features/erkenntnisse/insights_screen.dart';
import 'package:tagebuch_app/features/mehr/more_screen.dart';

import 'test_app.dart';

/// Erkenntnisse aus Büchern (D27): Karte auf "Heute", Bildschirm mit
/// Regalen, Kalenderdatei mit einem Termin je Tag, Abschalten.
void main() {
  late InsightLibrary library;
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    library = await InsightLibrary.load();
  });

  testWidgets(
    '"Heute" zeigt die Erkenntnis des Tages, Tipp öffnet die Sammlung',
    (tester) async {
      final services = TestServices(insightLibrary: library);
      await tester.pumpWidget(buildTestApp(services: services));
      await tester.pumpAndSettle();
      await scrollTodayTo(tester, find.byKey(insightCardKey));
      final now = DateTime.now();
      final expected = library.forDay(DateTime(now.year, now.month, now.day))!;
      expect(find.text(expected.insight.de), findsOneWidget);
      expect(find.textContaining(expected.book.title), findsOneWidget);
      expect(find.text(expected.tier.de), findsOneWidget);

      await tester.tap(find.byKey(insightCardKey));
      await tester.pumpAndSettle();
      expect(find.byType(InsightsScreen), findsOneWidget);
      expect(find.text('Regal: Milliardär · 6 Bücher'), findsOneWidget);
      // Ein Buch aufklappen zeigt seine Erkenntnisse.
      await tester.scrollUntilVisible(
        find.byKey(insightBookTileKey('zero_to_one')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(insightBookTileKey('zero_to_one')));
      await tester.pumpAndSettle();
      expect(find.textContaining('von null auf eins'), findsOneWidget);
    },
  );

  testWidgets('Kalenderdatei: 365 einzelne Termine, Titel ist die Erkenntnis', (
    tester,
  ) async {
    final features = FakePlatformFeatures();
    final services = TestServices(insightLibrary: library, features: features);
    await tester.pumpWidget(
      buildTestScreen(
        InsightsScreen(now: DateTime(2026, 11, 15, 9)),
        services: services,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(insightsRemindKey));
    await tester.pumpAndSettle();
    expect(find.text('Täglich erinnern'), findsWidgets);
    await tester.tap(find.byKey(insightCalendarDownloadKey));
    await tester.pumpAndSettle();

    final (name, events) = features.calendarFiles.single;
    expect(name, insightCalendarFileName);
    expect(events.length, 365);
    final first = library.forDay(DateTime(2026, 11, 15))!;
    expect(events.first.title, first.insight.de);
    expect(events.first.date, DateTime(2026, 11, 15));
    expect(events.first.hour, 7);
    expect(events.first.minute, 30);
    expect(events.first.description, contains(first.book.title));
    expect(events.first.weekdays, isNull);
    expect(events.last.date, DateTime(2027, 11, 14));
    // Kein Tagebuchinhalt, nur Sätze der Sammlung.
    final texts = {for (final i in library.insights) i.de};
    expect(events.every((e) => texts.contains(e.title)), isTrue);
    expect(find.textContaining('365 Terminen erzeugt'), findsOneWidget);
  });

  testWidgets('Einstellungen: Erkenntnisse aus, Karte verschwindet', (
    tester,
  ) async {
    final services = TestServices(insightLibrary: library);
    await tester.pumpWidget(
      buildTestScreen(const SettingsScreen(), services: services),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(insightsEnabledKey),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.byKey(insightsEnabledKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(insightsEnabledKey));
    await tester.pumpAndSettle();
    expect(
      await services.settings.get(AppSettings.keyInsightsEnabled),
      'false',
    );

    await tester.pumpWidget(buildTestApp(services: services));
    await tester.pumpAndSettle();
    expect(find.byKey(insightCardKey), findsNothing);
    await openMoreTab(tester);
    await tester.scrollUntilVisible(
      find.byKey(moreInsightsRowKey),
      200,
      scrollable: find
          .descendant(
            of: find.byType(MoreScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(moreInsightsRowKey), findsOneWidget);
    expect(find.textContaining('ausgeschaltet'), findsOneWidget);
  });
}
