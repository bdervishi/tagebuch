import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/kalender/calendar_screen.dart';
import 'package:tagebuch_app/features/mehr/more_screen.dart';
import 'package:tagebuch_app/features/rueckblick/month_review_screen.dart';
import 'package:tagebuch_app/widgets/mood_month.dart';

import 'test_app.dart';

/// Monatsrückblick (D30): Zahlen, Stimmungsraster, Listen, Wege, Blättern.
void main() {
  Future<TestServices> seeded(FixedClock clock) async {
    final services = TestServices(
      clock: clock,
      seed: [
        testEntry(
          id: 'o1',
          day: DateTime(2026, 10, 1),
          notes: {'next_done': '1'},
        ),
        testEntry(
          id: 'o3',
          day: DateTime(2026, 10, 3),
          mood: 2,
          notes: {'good': 'Spaziergang.', 'lesson': 'Früher ins Bett.'},
        ),
        testEntry(
          id: 'o10',
          day: DateTime(2026, 10, 10),
          mood: 4,
          notes: {'next': 'Zahnarzt anrufen.'},
        ),
        testEntry(
          id: 'o11',
          day: DateTime(2026, 10, 11),
          mood: 5,
          notes: {'good': 'Anruf erledigt.', 'next_done': '1'},
        ),
        testEntry(
          id: 's28',
          day: DateTime(2026, 9, 28),
          mood: 1,
          notes: {'good': 'September.'},
        ),
        testEntry(
          id: 's30',
          day: DateTime(2026, 9, 30),
          notes: {'next': 'Vom Vormonat.'},
        ),
      ],
    );
    // Ein Weg mit einer im Oktober erledigten Etappe.
    clock.setTo(DateTime(2026, 10, 5, 9));
    final goals = services.services.goalsUseCase();
    final goal = await goals.createGoal(title: 'Laufen');
    final m = (await goals.addMilestone(goal.id, 'Schuhe kaufen'))!;
    await goals.setMilestoneDone(m.id, true);
    clock.setTo(DateTime(2026, 10, 20, 12));
    return services;
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Über "Mehr": Zahlen, Raster, Listen, Wege und Blättern', (
    tester,
  ) async {
    final clock = FixedClock(DateTime(2026, 10, 20, 12));
    final services = await seeded(clock);
    await tester.pumpWidget(buildTestApp(services: services));
    await tester.pumpAndSettle();
    await openMoreTab(tester);
    await scrollTo(tester, find.byKey(moreMonthRowKey));
    await tester.tap(find.byKey(moreMonthRowKey));
    await tester.pumpAndSettle();

    expect(find.byType(MonthReviewScreen), findsOneWidget);
    expect(find.text('Dein Monat'), findsOneWidget);
    expect(find.text('Oktober 2026'), findsOneWidget);
    // Vier Tage mit Eintrag, vier Aufnahmen zu 90 s.
    expect(
      find.textContaining('4 Tage mit Eintrag · 6 Min. 0 Sek. · '),
      findsOneWidget,
    );
    expect(find.byKey(moodMonthKey), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'Stimmung im Monat.*müde.*gut.*leicht')),
      findsOneWidget,
    );
    await scrollTo(tester, find.byKey(const Key('month-good')));
    expect(find.text('Spaziergang.'), findsOneWidget);
    expect(find.text('Anruf erledigt.'), findsOneWidget);
    expect(find.text('September.'), findsNothing);
    await scrollTo(tester, find.byKey(const Key('month-lesson')));
    expect(find.text('Früher ins Bett.'), findsOneWidget);
    // Erledigte Schritte: die Antwort des Vortags, auch über die Monatsgrenze.
    await scrollTo(tester, find.byKey(const Key('month-steps')));
    expect(find.text('Zahnarzt anrufen.'), findsOneWidget);
    expect(find.text('Vom Vormonat.'), findsOneWidget);
    await scrollTo(tester, find.byKey(const Key('month-goals')));
    expect(find.text('Laufen'), findsOneWidget);
    expect(find.text('Schuhe kaufen'), findsOneWidget);
    // Der laufende Monat ist der letzte: kein Blättern nach vorn.
    expect(
      tester.widget<IconButton>(find.byKey(monthNextKey)).onPressed,
      isNull,
    );

    await tester.tap(find.byKey(monthPreviousKey));
    await tester.pumpAndSettle();
    expect(find.text('September 2026'), findsOneWidget);
    expect(find.textContaining('2 Tage mit Eintrag'), findsOneWidget);
    await scrollTo(tester, find.byKey(const Key('month-good')));
    expect(find.text('September.'), findsOneWidget);
    expect(find.text('Spaziergang.'), findsNothing);
    expect(
      tester.widget<IconButton>(find.byKey(monthNextKey)).onPressed,
      isNotNull,
    );

    await tester.tap(find.byKey(monthPreviousKey));
    await tester.pumpAndSettle();
    expect(find.text('August 2026'), findsOneWidget);
    expect(find.byKey(monthEmptyKey), findsOneWidget);
    expect(
      find.text('In diesem Monat ist nichts eingetragen.'),
      findsOneWidget,
    );
  });

  testWidgets('Kalender: "Monat" öffnet den angezeigten Monat', (tester) async {
    final clock = FixedClock(DateTime(2026, 10, 20, 12));
    final services = await seeded(clock);
    await tester.pumpWidget(
      buildTestScreen(
        CalendarScreen(initialMonth: DateTime(2026, 9, 1)),
        services: services,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(monthButtonKey));
    await tester.pumpAndSettle();
    expect(find.byType(MonthReviewScreen), findsOneWidget);
    expect(find.text('September 2026'), findsOneWidget);
    await scrollTo(tester, find.byKey(const Key('month-good')));
    expect(find.text('September.'), findsOneWidget);
  });
}
