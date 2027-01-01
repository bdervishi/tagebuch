import 'package:diary_core/diary_core.dart';

import 'dart:async';

import 'package:diary_audio/diary_audio.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/motion.dart';
import '../../l10n/app_localizations.dart';
import 'manifest_providers.dart';
import 'manifest_texts.dart';
import 'session_script.dart';

/// Argument der Route `/manifest/session`.
class SessionArgs {
  const SessionArgs({required this.vision, required this.minutes});
  final Vision vision;
  final int minutes;
}

/// Widget-Keys für Tests.
const Key sessionEndKey = Key('session-end');
const Key sessionCloseKey = Key('session-close');
const Key sessionTextKey = Key('session-text');
const Key sessionProgressKey = Key('session-progress');

/// Die geführte Sitzung (D28 Punkt 3, Route `/manifest/session`): dunkle,
/// ruhige Fläche, ein Satz zur Zeit, dünner Fortschrittsbalken. Ein Timer
/// zählt Sekunden; [SessionScript] sagt, was zu zeigen ist. Am Ende wird die
/// Notiz `manifest` einmal festgehalten; "Beenden" vorher legt nichts an.
class SessionScreen extends ConsumerStatefulWidget {
  const SessionScreen({super.key, required this.vision, required this.minutes});

  final Vision vision;
  final int minutes;

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  late final SessionScript _script = SessionScript(
    minutes: widget.minutes,
    sentences: widget.vision.sentences,
    audioSeconds: widget.vision.audioDuration?.inSeconds ?? 0,
  );
  DiaryPlayer? _player;
  bool _voiceStarted = false;
  bool _voiceStopped = false;
  Timer? _timer;
  int _second = 0;
  bool _logged = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_player?.dispose());
    super.dispose();
  }

  /// Eigene Stimme (D28 Punkt 7): beginnt mit der Phase Erleben, endet
  /// spätestens beim Verankern. Fehler beim Abspielen sind still; die
  /// Textführung läuft weiter.
  Future<void> _startVoice() async {
    _voiceStarted = true;
    try {
      final player = await ref
          .read(manifestActionsProvider)
          .playerFor(widget.vision);
      if (player == null) return;
      if (!mounted) {
        await player.dispose();
        return;
      }
      _player = player;
      await player.open(fileName: widget.vision.audioFileName!);
      await player.play();
    } on Object {
      // Kein Ton, kein Abbruch.
    }
  }

  Future<void> _stopVoice() async {
    _voiceStopped = true;
    try {
      await _player?.pause();
    } on Object {
      // still
    }
  }

  void _tick() {
    if (!mounted) return;
    setState(() => _second++);
    final phase = _script.phaseAt(_second);
    if (widget.vision.hasAudio) {
      if (!_voiceStarted && phase == SessionPhase.experience) {
        unawaited(_startVoice());
      } else if (_voiceStarted &&
          !_voiceStopped &&
          phase.index > SessionPhase.experience.index) {
        unawaited(_stopVoice());
      }
    }
    if (_script.isDone(_second) && !_logged) {
      _logged = true;
      _timer?.cancel();
      final l10n = AppLocalizations.of(context);
      unawaited(
        ref
            .read(manifestActionsProvider)
            .logSession(
              ManifestTexts.noteText(l10n, widget.vision, widget.minutes),
            ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final done = _script.isDone(_second);
    final step = _script.stepAt(_second);
    const bg = Color(0xFF14161A);
    const fg = Color(0xFFE8E6E1);
    final muted = fg.withValues(alpha: 0.62);
    final reduced = Motion.reduced(context);
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            Semantics(
              label: l10n.sessionProgressSemantics,
              child: LinearProgressIndicator(
                key: sessionProgressKey,
                value: _script.progress(_second),
                minHeight: 2,
                backgroundColor: fg.withValues(alpha: 0.12),
                color: fg.withValues(alpha: 0.7),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.vision.title,
                      style: theme.textTheme.labelLarge?.copyWith(color: muted),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    key: done ? sessionCloseKey : sessionEndKey,
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(foregroundColor: fg),
                    child: Text(done ? l10n.sessionClose : l10n.sessionEnd),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: reduced ? Duration.zero : Motion.page,
                    switchInCurve: Motion.easeOut,
                    switchOutCurve: Motion.easeOut,
                    child: done
                        ? _Done(l10n: l10n, fg: fg, muted: muted)
                        : _StepView(
                            key: ValueKey(
                              '${step.phase}-${step.number}-${step.detail}-'
                              '${step.text}-${step.senseIndex}',
                            ),
                            step: step,
                            l10n: l10n,
                            fg: fg,
                            muted: muted,
                            withVoice: widget.vision.hasAudio,
                          ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Text(
                _phaseLabel(l10n, step.phase, done),
                style: theme.textTheme.labelMedium?.copyWith(color: muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _phaseLabel(
    AppLocalizations l10n,
    SessionPhase phase,
    bool done,
  ) {
    if (done) return l10n.sessionPhaseDone;
    return switch (phase) {
      SessionPhase.arrive => l10n.sessionPhaseArrive,
      SessionPhase.descend => l10n.sessionPhaseDescend,
      SessionPhase.experience => l10n.sessionPhaseExperience,
      SessionPhase.anchor => l10n.sessionPhaseAnchor,
      SessionPhase.leave => l10n.sessionPhaseLeave,
    };
  }
}

class _StepView extends StatelessWidget {
  const _StepView({
    super.key,
    required this.step,
    required this.l10n,
    required this.fg,
    required this.muted,
    this.withVoice = false,
  });

  final SessionStep step;
  final bool withVoice;
  final AppLocalizations l10n;
  final Color fg;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final big = theme.textTheme.headlineSmall?.copyWith(color: fg, height: 1.4);
    final small = theme.textTheme.titleMedium?.copyWith(color: muted);
    final number = theme.textTheme.displayLarge?.copyWith(
      color: fg,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final children = switch (step.phase) {
      SessionPhase.arrive => [
        Text(l10n.sessionArriveText, style: big, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        Text(
          step.detail == 'in' ? l10n.sessionBreatheIn : l10n.sessionBreatheOut,
          key: sessionTextKey,
          style: small,
          textAlign: TextAlign.center,
        ),
      ],
      SessionPhase.descend => [
        Text('${step.number}', key: sessionTextKey, style: number),
        const SizedBox(height: 16),
        Text(
          l10n.sessionDescendText,
          style: small,
          textAlign: TextAlign.center,
        ),
      ],
      SessionPhase.experience => [
        if (withVoice) ...[
          Icon(Icons.graphic_eq, color: muted, size: 28),
          const SizedBox(height: 12),
        ],
        Text(
          step.text,
          key: sessionTextKey,
          style: big,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        Text(
          withVoice
              ? l10n.sessionVoiceHint
              : ManifestTexts.sense(l10n, step.senseIndex ?? 0),
          style: small,
          textAlign: TextAlign.center,
        ),
      ],
      SessionPhase.anchor => [
        Icon(Icons.favorite_border, color: muted, size: 36),
        const SizedBox(height: 16),
        Text(
          l10n.sessionAnchorText,
          key: sessionTextKey,
          style: big,
          textAlign: TextAlign.center,
        ),
      ],
      SessionPhase.leave => [
        Text('${step.number}', key: sessionTextKey, style: number),
        const SizedBox(height: 16),
        Text(l10n.sessionLeaveText, style: small, textAlign: TextAlign.center),
      ],
    };
    return Column(mainAxisSize: MainAxisSize.min, children: children);
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.l10n, required this.fg, required this.muted});

  final AppLocalizations l10n;
  final Color fg;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.sessionDoneTitle,
          key: sessionTextKey,
          style: theme.textTheme.headlineSmall?.copyWith(color: fg),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          l10n.sessionDoneBody,
          style: theme.textTheme.bodyLarge?.copyWith(color: muted),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
