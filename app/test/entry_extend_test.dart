import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/aufnahme/recording_screen.dart';
import 'package:tagebuch_app/features/eintrag/entry_screen.dart';
import 'package:tagebuch_app/features/eintrag/player_link.dart';

import 'test_app.dart';

/// Ergänzen eines früheren Tags und Tipp-zum-Springen (D35).
void main() {
  testWidgets('Aufnahme hinzufügen landet am Tag des Eintrags', (tester) async {
    final services = TestServices(
      seed: [testEntry(id: 'a', day: DateTime(2026, 9, 6))],
    );
    await tester.pumpWidget(
      buildTestScreen(const EntryScreen(entryId: 'a'), services: services),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(addRecordingKey),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(addRecordingKey));
    await pumpTransition(tester);
    expect(find.byType(RecordingScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.byKey(stopButtonKey));
    await pumpTransition(tester);
    await tester.pumpAndSettle();

    expect(find.byType(RecordingScreen), findsNothing);
    expect(services.entries.items, hasLength(1), reason: 'kein neuer Tag');
    expect(services.recordings.items, hasLength(2));
    expect(services.recordings.items.every((r) => r.entryId == 'a'), isTrue);
  });

  testWidgets('Tipp auf einen Absatz springt und hebt ihn hervor', (
    tester,
  ) async {
    final services = TestServices(
      seed: [
        testEntry(
          id: 'a',
          day: DateTime(2026, 9, 6),
          transcript: 'Erster Absatz. Zweiter Absatz.',
          segments: ['Erster Absatz.', 'Zweiter Absatz.'],
        ),
      ],
    );
    await tester.pumpWidget(
      buildTestScreen(const EntryScreen(entryId: 'a'), services: services),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(transcriptSegmentKey('rec-a', 0)), findsOneWidget);
    expect(find.byKey(transcriptSegmentKey('rec-a', 1)), findsOneWidget);
    expect(find.byType(SelectableText), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'Absatz ab 0:45')), findsOneWidget);

    await tester.tap(find.byKey(transcriptSegmentKey('rec-a', 1)));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('0:45 / 1:30'), findsOneWidget);
    Color? colorOf(int i) =>
        (tester
                    .widget<AnimatedContainer>(
                      find.descendant(
                        of: find.byKey(transcriptSegmentKey('rec-a', i)),
                        matching: find.byType(AnimatedContainer),
                      ),
                    )
                    .decoration
                as BoxDecoration?)
            ?.color;
    expect(colorOf(1), isNot(Colors.transparent));
    expect(colorOf(0), Colors.transparent);

    // Pause beendet die Hervorhebung.
    await tester.tap(find.byKey(playButtonKey));
    await tester.pumpAndSettle();
    expect(colorOf(1), Colors.transparent);
  });

  test('PlayerLink.segmentAt', () {
    const segments = [
      TranscriptSegment(
        index: 0,
        start: Duration.zero,
        end: Duration(seconds: 4),
        text: 'a',
        boundarySource: BoundarySource.vad,
      ),
      TranscriptSegment(
        index: 1,
        start: Duration(seconds: 5),
        end: Duration(seconds: 9),
        text: 'b',
        boundarySource: BoundarySource.vad,
      ),
    ];
    expect(PlayerLink.segmentAt(segments, const Duration(seconds: 1)), 0);
    // Pause zwischen den Segmenten gehört noch zum vorigen Absatz.
    expect(
      PlayerLink.segmentAt(
        segments,
        const Duration(seconds: 4, milliseconds: 500),
      ),
      0,
    );
    expect(PlayerLink.segmentAt(segments, const Duration(seconds: 6)), 1);
    expect(PlayerLink.segmentAt(segments, const Duration(seconds: 20)), isNull);
  });
}
