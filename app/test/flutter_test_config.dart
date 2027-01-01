import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Läuft vor jeder Testdatei (Konvention von `flutter_test`): lädt die
/// gebündelte Schrift Inter, mit der die App zeichnet. Ohne das Laden nimmt
/// der Test-Renderer je nach Umgebung eine Platzhalterschrift mit breiten
/// Glyphen, und Layout-Prüfungen wie die 200-%-Texttests messen falsch.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final loader = FontLoader('Inter')
    ..addFont(rootBundle.load('assets/fonts/Inter.ttf'));
  await loader.load();
  await testMain();
}
