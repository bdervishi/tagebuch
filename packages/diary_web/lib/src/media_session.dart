import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Sperrbildschirm- und Kopfhörersteuerung über die Media Session API (D36):
/// Titel ohne Tagebuchinhalt (nur der neutrale Name), Handler für Abspielen,
/// Pause, Stopp und Springen. Fehlt die API (ältere Browser), tut die Klasse
/// nichts. Kein Netz, keine Bilder.
class MediaSessionBridge {
  MediaSessionBridge({this.title = 'Tagebuch'});

  /// Neutraler Titel; nie Datum oder Text eines Eintrags (D5, CLAUDE.md:
  /// keine Inhalte in Benachrichtigungen).
  final String title;

  static const List<String> _actions = [
    'play',
    'pause',
    'stop',
    'seekbackward',
    'seekforward',
    'seekto',
  ];

  final List<JSFunction> _handlers = [];

  /// Ob der Browser die API anbietet.
  static bool get isSupported =>
      (web.window.navigator as JSObject).has('mediaSession');

  web.MediaSession? get _session =>
      isSupported ? web.window.navigator.mediaSession : null;

  /// Meldet die Sitzung an und verbindet die Handler. [seekTo] bekommt die
  /// Zielposition, [seekBy] den Versatz aus den Tasten (±10 s als Vorgabe).
  void attach({
    required void Function() onPlay,
    required void Function() onPause,
    required void Function(Duration) seekTo,
    required void Function(Duration) seekBy,
  }) {
    final session = _session;
    if (session == null) return;
    session.metadata = web.MediaMetadata(web.MediaMetadataInit(title: title));
    void set(String action, void Function(JSObject) fn) {
      final handler = ((JSObject d) => fn(d)).toJS;
      _handlers.add(handler);
      try {
        session.setActionHandler(action, handler);
      } catch (_) {
        // Eine unbekannte Aktion wirft in manchen Browsern; dann ohne sie.
      }
    }

    set('play', (_) => onPlay());
    set('pause', (_) => onPause());
    set('stop', (_) => onPause());
    set('seekbackward', (d) {
      final s = _offsetOf(d) ?? 10;
      seekBy(Duration(milliseconds: -(s * 1000).round()));
    });
    set('seekforward', (d) {
      final s = _offsetOf(d) ?? 10;
      seekBy(Duration(milliseconds: (s * 1000).round()));
    });
    set('seekto', (d) {
      final t = _seekTimeOf(d);
      if (t != null) seekTo(Duration(milliseconds: (t * 1000).round()));
    });
  }

  static double? _offsetOf(JSObject d) => _number(d, 'seekOffset');

  static double? _seekTimeOf(JSObject d) => _number(d, 'seekTime');

  static double? _number(JSObject d, String name) {
    final v = d.getProperty<JSAny?>(name.toJS);
    return v.isUndefinedOrNull ? null : (v as JSNumber).toDartDouble;
  }

  /// Zustand für die Anzeige der Systemsteuerung.
  void setPlaying(bool playing) {
    final session = _session;
    if (session == null) return;
    session.playbackState = playing ? 'playing' : 'paused';
  }

  /// Position und Dauer für den Fortschritt auf dem Sperrbildschirm.
  void setPosition({
    required Duration position,
    required Duration duration,
    required double speed,
  }) {
    final session = _session;
    if (session == null || duration <= Duration.zero) return;
    final pos = position > duration ? duration : position;
    try {
      session.setPositionState(
        web.MediaPositionState(
          duration: duration.inMilliseconds / 1000,
          playbackRate: speed,
          position: pos.inMilliseconds / 1000,
        ),
      );
    } catch (_) {
      // Ungültige Werte (z. B. NaN-Dauer) werfen; dann ohne Fortschritt.
    }
  }

  /// Löst die Handler und den Titel wieder; der Player ruft das in dispose.
  void detach() {
    final session = _session;
    if (session == null) return;
    for (final action in _actions) {
      try {
        session.setActionHandler(action, null);
      } catch (_) {}
    }
    session.metadata = null;
    session.playbackState = 'none';
    _handlers.clear();
  }
}
