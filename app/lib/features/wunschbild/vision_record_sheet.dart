import 'dart:async';

import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../services/app_services.dart';
import '../../widgets/level_meter.dart';
import 'manifest_providers.dart';

/// Widget-Keys für Tests.
const Key visionRecordStopKey = Key('vision-record-stop');
const Key visionRecordCancelKey = Key('vision-record-cancel');
const Key visionRecordRetryKey = Key('vision-record-retry');

/// Blatt "In eigener Stimme" (D28 Punkt 7): zeigt den Text des Wunschbilds
/// zum Vorlesen, nimmt sofort auf (Pegel, Zeit), "Fertig" hängt die Aufnahme
/// an das Wunschbild, "Abbrechen" verwirft sie. Höchstens drei Minuten; dann
/// endet die Aufnahme von selbst. Liefert `true` nach dem Anhängen.
Future<bool> showVisionRecordSheet(BuildContext context, Vision vision) async {
  final done = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    useSafeArea: true,
    builder: (context) => _RecordSheet(vision: vision),
  );
  return done ?? false;
}

class _RecordSheet extends ConsumerStatefulWidget {
  const _RecordSheet({required this.vision});

  final Vision vision;

  @override
  ConsumerState<_RecordSheet> createState() => _RecordSheetState();
}

class _RecordSheetState extends ConsumerState<_RecordSheet> {
  static const int _barCount = 24;
  static const Duration _tick = Duration(milliseconds: 250);

  RecordingSession? _session;
  StreamSubscription<double>? _levels;
  Timer? _timer;
  Duration _elapsed = Duration.zero;
  List<double> _bars = List.filled(_barCount, 0.05);
  bool _finishing = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    // Erst nach dem ersten Bild starten: `ref` ist im Aufbau noch nicht
    // nutzbar, und das Blatt soll stehen, bevor das Mikrofon fragt.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_start());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _levels?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final session = await ref
          .read(manifestActionsProvider)
          .startRecording(widget.vision);
      if (!mounted) {
        await session.stop();
        return;
      }
      _session = session;
      // Niemand erkennt hier Sprache; der PCM-Strom wird nur geleert, damit
      // der Recorder beim Stopp nicht auf einen Abnehmer wartet (wie
      // RecordDayUseCase).
      unawaited(session.frames.drain<void>().catchError((Object _) {}));
      _levels = session.levels.listen(_onLevel);
      _timer = Timer.periodic(_tick, (_) => _onTick());
      setState(() => _error = null);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  void _onLevel(double level) {
    if (!mounted || _finishing || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    setState(() => _bars = [..._bars.skip(1), level.clamp(0.0, 1.0)]);
  }

  void _onTick() {
    if (_finishing) return;
    setState(() => _elapsed += _tick);
    if (_elapsed >= ManifestActions.maxRecording) unawaited(_finish(true));
  }

  Future<void> _finish(bool keep) async {
    final session = _session;
    if (_finishing) return;
    setState(() => _finishing = true);
    _timer?.cancel();
    if (!mounted) return;
    final actions = ref.read(manifestActionsProvider);
    if (session != null) {
      final audio = await session.stop();
      // Nicht abwarten: Das Abbestellen eines schon geschlossenen Pegelstroms
      // liefert kein Ergebnis mehr.
      unawaited(_levels?.cancel());
      if (keep && audio.duration > Duration.zero) {
        await actions.attachRecording(widget.vision, audio);
      } else {
        await actions.discardRecording(audio);
        keep = false;
      }
    } else {
      keep = false;
    }
    if (mounted) Navigator.of(context).pop(keep);
  }

  void _retry() {
    ref.read(platformFeaturesProvider).requestMicrophoneEarly();
    setState(() => _error = null);
    unawaited(_start());
  }

  String _time(Duration d) {
    final m = d.inMinutes;
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final error = _error;
    final recording = _session != null && !_finishing;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.visionRecordTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(l10n.visionRecordHint, style: muted),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: SingleChildScrollView(
              child: Text(
                widget.vision.text,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (error != null) ...[
            Text(l10n.visionRecordError, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  key: visionRecordCancelKey,
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    MaterialLocalizations.of(context).cancelButtonLabel,
                  ),
                ),
                const Spacer(),
                FilledButton(
                  key: visionRecordRetryKey,
                  onPressed: _retry,
                  child: Text(l10n.visionRecordRetry),
                ),
              ],
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 36,
                    child: LevelMeter(levels: _bars, active: recording),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _time(_elapsed),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                TextButton(
                  key: visionRecordCancelKey,
                  onPressed: _finishing ? null : () => _finish(false),
                  child: Text(
                    MaterialLocalizations.of(context).cancelButtonLabel,
                  ),
                ),
                const Spacer(),
                FilledButton.icon(
                  key: visionRecordStopKey,
                  onPressed: recording ? () => _finish(true) : null,
                  icon: const Icon(Icons.stop),
                  label: Text(l10n.visionRecordDone),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(l10n.visionRecordPrivacy, style: muted),
          ],
        ],
      ),
    );
  }
}
