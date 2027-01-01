import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Eine der zwölf Lektionen (D28 Punkt 4).
@immutable
class Lesson {
  const Lesson({
    required this.id,
    required this.day,
    required this.titleDe,
    required this.titleEn,
    required this.bodyDe,
    required this.bodyEn,
    required this.taskDe,
    required this.taskEn,
  });

  factory Lesson.fromJson(Map<String, dynamic> json) {
    String t(String key, String lang) =>
        ((json[key] as Map<String, dynamic>)[lang] as String?) ?? '';
    return Lesson(
      id: json['id'] as String,
      day: json['day'] as int,
      titleDe: t('title', 'de'),
      titleEn: t('title', 'en'),
      bodyDe: t('body', 'de'),
      bodyEn: t('body', 'en'),
      taskDe: t('task', 'de'),
      taskEn: t('task', 'en'),
    );
  }

  final String id;
  final int day;
  final String titleDe;
  final String titleEn;
  final String bodyDe;
  final String bodyEn;
  final String taskDe;
  final String taskEn;

  String title(String lang) => lang == 'en' ? titleEn : titleDe;
  String body(String lang) => lang == 'en' ? bodyEn : bodyDe;
  String task(String lang) => lang == 'en' ? taskEn : taskDe;
}

/// Die gebündelten Lektionen; Tests setzen eine feste Liste.
class LessonLibrary {
  const LessonLibrary({required this.lessons});

  static const LessonLibrary empty = LessonLibrary(lessons: []);
  static const String assetPath = 'assets/manifest/lessons.json';
  static const int courseDays = 12;

  final List<Lesson> lessons;

  bool get isEmpty => lessons.isEmpty;

  static Future<LessonLibrary> load({AssetBundle? bundle}) async {
    final raw = await (bundle ?? rootBundle).loadString(assetPath);
    return LessonLibrary.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  factory LessonLibrary.fromJson(Map<String, dynamic> json) => LessonLibrary(
    lessons: [
      for (final l in (json['lessons'] as List?) ?? const [])
        Lesson.fromJson(l as Map<String, dynamic>),
    ]..sort((a, b) => a.day.compareTo(b.day)),
  );

  /// Lektion für den Kurstag [day] (1 bis 12) oder `null`.
  Lesson? forDay(int day) => lessons.where((l) => l.day == day).firstOrNull;
}
