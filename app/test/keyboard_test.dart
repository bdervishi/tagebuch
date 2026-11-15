import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/aufnahme/recording_screen.dart';
import 'package:tagebuch_app/features/heute/today_screen.dart';
import 'package:tagebuch_app/features/mehr/more_screen.dart';
import 'package:tagebuch_app/features/wege/goals_screen.dart';

import 'test_app.dart';

/// Tastaturbedienung (Trifti-Standard F02/F03): Tab erreicht die Hauptaktion
/// und die Karten, Enter löst sie aus.
void main() {
  testWidgets('Tab erreicht die Aufnahmetaste, Enter öffnet die Aufnahme', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    var found = false;
    for (var i = 0; i < 12 && !found; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focus = FocusManager.instance.primaryFocus;
      final record = find.byKey(recordButtonKey);
      found =
          focus != null &&
          tester
              .widgetList(
                find.descendant(of: record, matching: find.byType(Focus)),
              )
              .isNotEmpty &&
          (tester.getRect(record).contains(focus.rect.center));
    }
    expect(found, isTrue, reason: 'Aufnahmetaste per Tab erreichbar');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await pumpTransition(tester);
    expect(find.byType(RecordingScreen), findsOneWidget);
    // Aufnahme regulär beenden, sonst bleiben ihre Timer offen.
    await tester.tap(find.byKey(stopButtonKey));
    await tester.pumpAndSettle();
  });

  testWidgets('Tab erreicht eine Karte auf "Mehr", Enter öffnet sie', (
    tester,
  ) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    await openMoreTab(tester);
    var found = false;
    for (var i = 0; i < 12 && !found; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focus = FocusManager.instance.primaryFocus;
      found =
          focus != null &&
          tester
              .getRect(find.byKey(moreGoalsRowKey))
              .contains(focus.rect.center);
    }
    expect(found, isTrue, reason: 'Karte per Tab erreichbar');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(GoalsScreen), findsOneWidget);
  });
}
