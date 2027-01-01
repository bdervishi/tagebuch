import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Neue Version der PWA bereit (D16): `sw_register.js` setzt
/// `window.__tagebuchUpdateReady` und feuert `tagebuch-update-ready`, sobald
/// ein neuer Service Worker die offene Seite übernommen hat. Die Oberfläche
/// bietet dann "Neu laden"; [reload] lädt die Seite neu, und die neuen
/// Dateien kommen aus dem Cache des Service Workers, nicht aus dem Netz.
class WebUpdateWatcher {
  const WebUpdateWatcher();

  static const String flag = '__tagebuchUpdateReady';
  static const String eventName = 'tagebuch-update-ready';

  /// Ob schon eine neue Version bereitliegt.
  bool get isReady {
    try {
      final v = web.window.getProperty<JSAny?>(flag.toJS);
      return v.isA<JSBoolean>() && (v as JSBoolean).toDart;
    } catch (_) {
      return false;
    }
  }

  /// Meldet `true`, wenn während der Sitzung eine neue Version bereit wird.
  Stream<bool> get changes {
    final controller = StreamController<bool>();
    final listener = ((web.Event _) => controller.add(true)).toJS;
    controller.onListen = () =>
        web.window.addEventListener(eventName, listener);
    controller.onCancel = () =>
        web.window.removeEventListener(eventName, listener);
    return controller.stream;
  }

  /// Lädt die Seite neu (keine Netzanfrage durch die App; der Browser holt
  /// die Dateien aus dem Service-Worker-Cache).
  void reload() => web.window.location.reload();
}
