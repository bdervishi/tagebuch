import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/features/heute/update_card.dart';

import 'test_app.dart';

/// Karte "Neue Version bereit" (D16).
void main() {
  testWidgets('keine Karte ohne Meldung; Meldung zeigt sie; Neu laden lädt', (
    tester,
  ) async {
    final features = FakePlatformFeatures();
    await tester.pumpWidget(
      buildTestApp(services: TestServices(features: features)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(updateCardKey), findsNothing);

    features.updateEvents.add(true);
    await tester.pumpAndSettle();
    expect(find.byKey(updateCardKey), findsOneWidget);
    expect(find.text('Neue Version bereit'), findsOneWidget);
    await tester.ensureVisible(find.byKey(updateReloadKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(updateReloadKey));
    await tester.pump();
    expect(features.reloads, 1);
  });

  testWidgets('liegt die Version schon beim Start bereit, steht die Karte', (
    tester,
  ) async {
    final features = FakePlatformFeatures()..updateReady = true;
    await tester.pumpWidget(
      buildTestApp(services: TestServices(features: features)),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(updateCardKey), findsOneWidget);
  });
}
