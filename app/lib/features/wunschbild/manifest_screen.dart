import 'package:diary_core/diary_core.dart';

import 'dart:async';

import 'package:diary_audio/diary_audio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/routes.dart';
import '../../data/settings_notifier.dart';
import '../../l10n/app_localizations.dart';
import '../../services/app_services.dart';
import '../../widgets/reveal.dart';
import '../../widgets/surface_card.dart';
import 'lesson_library.dart';
import 'manifest_calendar_sheet.dart';
import 'manifest_providers.dart';
import 'manifest_texts.dart';
import 'vision_editor_sheet.dart';
import 'vision_record_sheet.dart';

/// Widget-Keys für Tests.
const Key manifestSwitchKey = Key('manifest-switch');
const Key manifestTimeKey = Key('manifest-time');
const Key manifestMinutesKey = Key('manifest-minutes');
const Key manifestCalendarKey = Key('manifest-calendar');
const Key manifestMorningSwitchKey = Key('manifest-morning-switch');
const Key manifestMorningTimeKey = Key('manifest-morning-time');
const Key manifestLessonCardKey = Key('manifest-lesson');
const Key manifestAllLessonsKey = Key('manifest-all-lessons');
const Key visionAddKey = Key('vision-add');
Key visionCardKey(String id) => Key('vision-card-$id');
Key visionStartKey(String id) => Key('vision-start-$id');
Key visionMenuKey(String id) => Key('vision-menu-$id');
Key visionEditKey(String id) => Key('vision-edit-$id');
Key visionDeleteKey(String id) => Key('vision-delete-$id');
Key visionRecordKey(String id) => Key('vision-record-$id');
Key visionPreviewKey(String id) => Key('vision-preview-$id');
Key visionVoiceDeleteKey(String id) => Key('vision-voice-delete-$id');
Key lessonTileKey(int day) => Key('lesson-$day');

/// Bildschirm "Wunschbild" (D28, Route `/manifest`): Einführung und
/// Hinweis, Schalter, Uhrzeit, Dauer, Kalender, Lektion des Tages mit allen
/// bisherigen Lektionen, die Wunschbilder mit "Sitzung beginnen". Keine
/// Zähler, keine Versprechen.
class ManifestScreen extends ConsumerWidget {
  const ManifestScreen({super.key});

  Future<void> _pickTime(
    BuildContext context,
    WidgetRef ref,
    TimeOfDay t,
  ) async {
    final picked = await showTimePicker(context: context, initialTime: t);
    if (picked != null) {
      await ref.read(settingsProvider.notifier).setManifestTime(picked);
    }
  }

  Future<void> _pickMorningTime(
    BuildContext context,
    WidgetRef ref,
    TimeOfDay t,
  ) async {
    final picked = await showTimePicker(context: context, initialTime: t);
    if (picked != null) {
      await ref.read(settingsProvider.notifier).setManifestMorningTime(picked);
    }
  }

  Future<void> _calendar(
    BuildContext context,
    WidgetRef ref,
    TimeOfDay t,
    TimeOfDay? morning,
  ) async {
    final services = await ref.read(appServicesProvider.future);
    if (!context.mounted) return;
    await showManifestCalendarSheet(
      context,
      features: services.features,
      time: t,
      morningTime: morning,
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Vision v) async {
    final l10n = AppLocalizations.of(context);
    final materialL10n = MaterialLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.visionDeleteTitle),
        content: Text(l10n.visionDeleteBody(v.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(materialL10n.cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.visionDelete),
          ),
        ],
      ),
    );
    if (ok == true) await ref.read(manifestActionsProvider).deleteVision(v.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lang = Localizations.localeOf(context).languageCode;
    final settings = ref.watch(settingsProvider).value;
    final today = ref.watch(manifestTodayProvider).value;
    final library = ref.watch(lessonLibraryProvider).value;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final heading = theme.textTheme.titleSmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    if (settings == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.manifestTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final enabled = settings.manifestEnabled;
    final visions = settings.visions;
    final lessonDay = today?.lessonDay;
    final lesson = today?.lesson;
    var index = 0;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.manifestTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Reveal(
              index: index++,
              child: Text(l10n.manifestIntro, style: muted),
            ),
            const SizedBox(height: 12),
            Reveal(
              index: index++,
              child: SurfaceCard(
                color: scheme.surfaceContainerLow,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 20, color: scheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.manifestSafety,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Reveal(
              index: index++,
              child: SwitchListTile(
                key: manifestSwitchKey,
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.manifestEnabled),
                subtitle: Text(l10n.manifestEnabledSubtitle),
                value: enabled,
                onChanged: (v) =>
                    ref.read(manifestActionsProvider).setEnabled(v),
              ),
            ),
            if (enabled) ...[
              Reveal(
                index: index++,
                child: ListTile(
                  key: manifestTimeKey,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: Text(l10n.manifestTimeLabel),
                  subtitle: Text(
                    ManifestTexts.time(context, settings.manifestTime),
                  ),
                  onTap: () => _pickTime(context, ref, settings.manifestTime),
                ),
              ),
              Reveal(
                index: index++,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Expanded(child: Text(l10n.manifestMinutesLabel)),
                      SegmentedButton<int>(
                        key: manifestMinutesKey,
                        showSelectedIcon: false,
                        segments: [
                          for (final m in AppSettings.manifestMinuteOptions)
                            ButtonSegment(
                              value: m,
                              label: Text(l10n.manifestMinutesOption(m)),
                            ),
                        ],
                        selected: {settings.manifestMinutes},
                        onSelectionChanged: (s) => ref
                            .read(settingsProvider.notifier)
                            .setManifestMinutes(s.first),
                      ),
                    ],
                  ),
                ),
              ),
              Reveal(
                index: index++,
                child: SwitchListTile(
                  key: manifestMorningSwitchKey,
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.morningTitle),
                  subtitle: Text(l10n.morningEnabledSubtitle),
                  value: settings.manifestMorningEnabled,
                  onChanged: (v) => ref
                      .read(settingsProvider.notifier)
                      .setManifestMorningEnabled(v),
                ),
              ),
              if (settings.manifestMorningEnabled)
                Reveal(
                  index: index++,
                  child: ListTile(
                    key: manifestMorningTimeKey,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.wb_twilight),
                    title: Text(l10n.morningTimeLabel),
                    subtitle: Text(
                      ManifestTexts.time(context, settings.manifestMorningTime),
                    ),
                    onTap: () => _pickMorningTime(
                      context,
                      ref,
                      settings.manifestMorningTime,
                    ),
                  ),
                ),
              Reveal(
                index: index++,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: manifestCalendarKey,
                    onPressed: () => _calendar(
                      context,
                      ref,
                      settings.manifestTime,
                      settings.manifestMorningEnabled
                          ? settings.manifestMorningTime
                          : null,
                    ),
                    icon: const Icon(Icons.event_repeat),
                    label: Text(l10n.movementCalendarButton),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (lessonDay != null && lesson != null) ...[
                Reveal(
                  index: index++,
                  child: Text(
                    l10n.manifestLessonHeading(
                      lessonDay,
                      LessonLibrary.courseDays,
                    ),
                    style: heading,
                  ),
                ),
                const SizedBox(height: 10),
                Reveal(
                  index: index++,
                  child: _LessonCard(
                    key: manifestLessonCardKey,
                    lesson: lesson,
                    lang: lang,
                  ),
                ),
                if (library != null && lessonDay > 1)
                  Reveal(
                    index: index++,
                    child: ExpansionTile(
                      key: manifestAllLessonsKey,
                      tilePadding: EdgeInsets.zero,
                      title: Text(l10n.manifestEarlierLessons),
                      children: [
                        for (final l in library.lessons)
                          if (l.day < lessonDay)
                            ListTile(
                              key: lessonTileKey(l.day),
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                l10n.manifestLessonTitle(l.day, l.title(lang)),
                              ),
                              subtitle: Text(l.body(lang), style: muted),
                            ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
              ],
            ],
            Reveal(
              index: index++,
              child: Row(
                children: [
                  Expanded(child: Text(l10n.visionsHeading, style: heading)),
                  if (visions.length < Vision.maxCount)
                    TextButton.icon(
                      key: visionAddKey,
                      onPressed: () => showVisionEditorSheet(context),
                      icon: const Icon(Icons.add),
                      label: Text(l10n.visionNew),
                    ),
                ],
              ),
            ),
            if (visions.isEmpty)
              Reveal(
                index: index++,
                child: Text(l10n.visionsEmpty, style: muted),
              ),
            for (final v in visions)
              Reveal(
                index: index++,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _VisionCard(
                    vision: v,
                    minutes: settings.manifestMinutes,
                    onDelete: () => _delete(context, ref, v),
                  ),
                ),
              ),
            if (visions.length >= Vision.maxCount)
              Reveal(
                index: index++,
                child: Text(l10n.visionLimit, style: muted),
              ),
          ],
        ),
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({super.key, required this.lesson, required this.lang});

  final Lesson lesson;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(lesson.title(lang), style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(lesson.body(lang), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.check_circle_outline, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.manifestLessonTask(lesson.task(lang)),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Karte eines Wunschbilds: Titel, Text, "Sitzung beginnen", dazu die
/// eigene Stimme (D28 Punkt 7): aufnehmen oder neu aufnehmen, kurz anhören,
/// im Menü entfernen.
class _VisionCard extends ConsumerStatefulWidget {
  const _VisionCard({
    required this.vision,
    required this.minutes,
    required this.onDelete,
  });

  final Vision vision;
  final int minutes;
  final VoidCallback onDelete;

  @override
  ConsumerState<_VisionCard> createState() => _VisionCardState();
}

class _VisionCardState extends ConsumerState<_VisionCard> {
  DiaryPlayer? _player;
  StreamSubscription<bool>? _playing;
  bool _isPlaying = false;

  @override
  void dispose() {
    unawaited(_playing?.cancel());
    unawaited(_player?.dispose());
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _VisionCard old) {
    super.didUpdateWidget(old);
    if (old.vision.audioFileName != widget.vision.audioFileName) {
      unawaited(_disposePlayer());
    }
  }

  Future<void> _disposePlayer() async {
    // Nicht abwarten: Das Ende eines Players braucht die Oberfläche nicht.
    unawaited(_playing?.cancel());
    unawaited(_player?.dispose());
    _playing = null;
    _player = null;
    if (mounted) setState(() => _isPlaying = false);
  }

  Future<void> _togglePreview() async {
    if (_isPlaying) {
      await _player?.pause();
      return;
    }
    var player = _player;
    if (player == null) {
      player = await ref.read(manifestActionsProvider).playerFor(widget.vision);
      if (player == null || !mounted) return;
      _player = player;
      await player.open(fileName: widget.vision.audioFileName!);
      _playing = player.playing.listen((p) {
        if (mounted) setState(() => _isPlaying = p);
      });
    }
    await player.play();
  }

  Future<void> _record() async {
    await _disposePlayer();
    if (!mounted) return;
    final saved = await showVisionRecordSheet(context, widget.vision);
    if (saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).visionVoiceSaved)),
      );
    }
  }

  Future<void> _removeVoice() async {
    await _disposePlayer();
    await ref.read(manifestActionsProvider).deleteAudio(widget.vision);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final vision = widget.vision;
    final hasAudio = vision.hasAudio;
    final seconds = vision.audioDuration?.inSeconds ?? 0;
    return SurfaceCard(
      key: visionCardKey(vision.id),
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(vision.title, style: theme.textTheme.titleMedium),
              ),
              PopupMenuButton<String>(
                key: visionMenuKey(vision.id),
                tooltip: l10n.visionMenu,
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      showVisionEditorSheet(context, vision: vision);
                    case 'voice':
                      _removeVoice();
                    default:
                      widget.onDelete();
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    key: visionEditKey(vision.id),
                    value: 'edit',
                    child: Text(l10n.visionEdit),
                  ),
                  if (hasAudio)
                    PopupMenuItem(
                      key: visionVoiceDeleteKey(vision.id),
                      value: 'voice',
                      child: Text(l10n.visionVoiceDelete),
                    ),
                  PopupMenuItem(
                    key: visionDeleteKey(vision.id),
                    value: 'delete',
                    child: Text(l10n.visionDelete),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Text(
              vision.text,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.tonalIcon(
                key: visionStartKey(vision.id),
                onPressed: () => AppRoutes.openManifestSession(
                  context,
                  vision: vision,
                  minutes: widget.minutes,
                ),
                icon: const Icon(Icons.play_arrow),
                label: Text(l10n.sessionStart(widget.minutes)),
              ),
              if (hasAudio)
                OutlinedButton.icon(
                  key: visionPreviewKey(vision.id),
                  onPressed: _togglePreview,
                  icon: Icon(
                    _isPlaying ? Icons.pause : Icons.volume_up_outlined,
                  ),
                  label: Text(
                    _isPlaying
                        ? l10n.visionVoicePause
                        : l10n.visionVoiceListen(seconds),
                  ),
                ),
              TextButton.icon(
                key: visionRecordKey(vision.id),
                onPressed: _record,
                icon: const Icon(Icons.mic_none),
                label: Text(
                  hasAudio ? l10n.visionVoiceAgain : l10n.visionVoiceRecord,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
