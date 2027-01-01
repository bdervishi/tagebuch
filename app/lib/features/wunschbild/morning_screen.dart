import 'dart:async';

import 'package:diary_audio/diary_audio.dart';
import 'package:diary_core/diary_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/motion.dart';
import '../../l10n/app_localizations.dart';
import 'manifest_providers.dart';

/// Widget-Keys für Tests.
const Key morningNextKey = Key('morning-next');
const Key morningEndKey = Key('morning-end');
const Key morningActFieldKey = Key('morning-act');
const Key morningSaveKey = Key('morning-save');
const Key morningSkipActKey = Key('morning-skip-act');

/// Die vier Schritte der Morgen-Minute (D28 Punkt 8): denken, sagen, fühlen,
/// handeln.
enum MorningStep { think, speak, feel, act }

/// Morgen-Minute (Route `/manifest/morning`): vier kurze Schritte mit
/// eigenem Takt und "Weiter". Denken zeigt das Wunschbild, Sagen spielt die
/// eigene Stimme oder bittet, es laut zu sagen, Fühlen ist der Anker, Handeln
/// fragt nach dem einen Als-ob-Schritt für heute und legt ihn als Notiz an.
/// Kein Zähler, kein Zwang: "Ohne Schritt beenden" legt nichts an.
class MorningScreen extends ConsumerStatefulWidget {
  const MorningScreen({super.key, required this.vision});

  final Vision vision;

  /// Sekunden je Schritt, bevor "Weiter" von selbst greift (Sagen richtet
  /// sich nach der Aufnahme).
  static const int thinkSeconds = 20;
  static const int speakSeconds = 20;
  static const int feelSeconds = 15;

  @override
  ConsumerState<MorningScreen> createState() => _MorningScreenState();
}

class _MorningScreenState extends ConsumerState<MorningScreen> {
  MorningStep _step = MorningStep.think;
  int _second = 0;
  Timer? _timer;
  DiaryPlayer? _player;
  final _act = TextEditingController();
  bool _saving = false;

  int get _length => switch (_step) {
    MorningStep.think => MorningScreen.thinkSeconds,
    MorningStep.speak =>
      (widget.vision.audioDuration?.inSeconds ?? 0) + 3 >
              MorningScreen.speakSeconds
          ? (widget.vision.audioDuration?.inSeconds ?? 0) + 3
          : MorningScreen.speakSeconds,
    MorningStep.feel => MorningScreen.feelSeconds,
    MorningStep.act => 0,
  };

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_player?.dispose());
    _act.dispose();
    super.dispose();
  }

  void _tick() {
    if (!mounted || _step == MorningStep.act) return;
    setState(() => _second++);
    if (_second >= _length) _next();
  }

  Future<void> _startVoice() async {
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

  void _next() {
    if (_step == MorningStep.act) return;
    final next = MorningStep.values[_step.index + 1];
    setState(() {
      _step = next;
      _second = 0;
    });
    if (next == MorningStep.speak && widget.vision.hasAudio) {
      unawaited(_startVoice());
    }
    if (next == MorningStep.feel) {
      unawaited(_player?.pause().catchError((Object _) {}));
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    await ref.read(manifestActionsProvider).logAct(_act.text);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final reduced = Motion.reduced(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final isAct = _step == MorningStep.act;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.morningTitle),
        actions: [
          TextButton(
            key: morningEndKey,
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.sessionEnd),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            LinearProgressIndicator(
              value: isAct ? 1 : (_step.index + _second / _length) / 4,
              minHeight: 2,
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: AnimatedSwitcher(
                  duration: reduced ? Duration.zero : Motion.page,
                  switchInCurve: Motion.easeOut,
                  switchOutCurve: Motion.easeOut,
                  child: Column(
                    key: ValueKey(_step),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.morningStepLabel(_step.index + 1, _stepName(l10n)),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._body(l10n, theme, muted),
                    ],
                  ),
                ),
              ),
            ),
            if (!isAct)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.morningAutoNext(_length - _second),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    FilledButton.tonal(
                      key: morningNextKey,
                      onPressed: _next,
                      child: Text(l10n.promptAdvance),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _stepName(AppLocalizations l10n) => switch (_step) {
    MorningStep.think => l10n.morningThink,
    MorningStep.speak => l10n.morningSpeak,
    MorningStep.feel => l10n.morningFeel,
    MorningStep.act => l10n.morningAct,
  };

  List<Widget> _body(AppLocalizations l10n, ThemeData theme, TextStyle? muted) {
    final big = theme.textTheme.headlineSmall?.copyWith(height: 1.4);
    switch (_step) {
      case MorningStep.think:
        return [
          Text(widget.vision.title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(widget.vision.text, style: big),
          const SizedBox(height: 16),
          Text(l10n.morningThinkHint, style: muted),
        ];
      case MorningStep.speak:
        return [
          Text(
            widget.vision.hasAudio
                ? l10n.morningSpeakVoice
                : l10n.morningSpeakAloud,
            style: big,
          ),
          const SizedBox(height: 16),
          Text(widget.vision.text, style: theme.textTheme.bodyLarge),
        ];
      case MorningStep.feel:
        return [
          Icon(
            Icons.favorite_border,
            size: 36,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(l10n.sessionAnchorText, style: big),
          const SizedBox(height: 16),
          Text(l10n.morningFeelHint, style: muted),
        ];
      case MorningStep.act:
        return [
          Text(l10n.morningActQuestion, style: big),
          const SizedBox(height: 8),
          Text(l10n.morningActHint, style: muted),
          const SizedBox(height: 16),
          TextField(
            key: morningActFieldKey,
            controller: _act,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.morningActLabel),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              TextButton(
                key: morningSkipActKey,
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.morningSkipAct),
              ),
              const Spacer(),
              FilledButton.icon(
                key: morningSaveKey,
                onPressed: _act.text.trim().isEmpty || _saving ? null : _save,
                icon: const Icon(Icons.check),
                label: Text(l10n.morningSave),
              ),
            ],
          ),
        ];
    }
  }
}
