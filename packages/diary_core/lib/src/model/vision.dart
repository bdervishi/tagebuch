import 'dart:convert';
import 'dart:typed_data';

import 'package:meta/meta.dart';

/// Ein Wunschbild (D28): Titel und ein Text in der Gegenwart, mit Sinnen
/// und Gefühl, wahlweise in eigener Stimme aufgenommen. Liegt als JSON-Liste
/// verschlüsselt in den Einstellungen ([settingsKey]); die Aufnahme liegt
/// wie Audio und Buchdateien verschlüsselt im Dateispeicher und wandert im
/// Backup unter `visions/<Dateiname>` mit (Schlüssel wird neu gewrappt).
@immutable
class Vision {
  const Vision({
    required this.id,
    required this.title,
    required this.text,
    required this.createdAt,
    required this.updatedAt,
    this.audioFileName,
    this.audioKeyWrapped,
    this.audioSizeBytes,
    this.audioDuration,
    this.audioMimeType,
  });

  /// Höchstens drei Wunschbilder (wie Wege, D19): Fokus statt Liste.
  static const int maxCount = 3;

  /// Schlüssel der Liste im `SettingsRepository`.
  static const String settingsKey = 'visions';

  factory Vision.fromJson(Map<String, Object?> json) {
    final key = json['audioKeyWrapped'] as String?;
    final millis = json['audioMillis'] as int?;
    return Vision(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? '',
      text: (json['text'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      audioFileName: json['audioFileName'] as String?,
      audioKeyWrapped: key == null ? null : base64Decode(key),
      audioSizeBytes: json['audioSizeBytes'] as int?,
      audioDuration: millis == null ? null : Duration(milliseconds: millis),
      audioMimeType: json['audioMimeType'] as String?,
    );
  }

  final String id;
  final String title;
  final String text;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Aufnahme in eigener Stimme (D28 Punkt 7) oder `null`.
  final String? audioFileName;
  final Uint8List? audioKeyWrapped;
  final int? audioSizeBytes;
  final Duration? audioDuration;
  final String? audioMimeType;

  bool get hasAudio => audioFileName != null && audioKeyWrapped != null;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'text': text,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    if (audioFileName != null) 'audioFileName': audioFileName,
    if (audioKeyWrapped != null)
      'audioKeyWrapped': base64Encode(audioKeyWrapped!),
    if (audioSizeBytes != null) 'audioSizeBytes': audioSizeBytes,
    if (audioDuration != null) 'audioMillis': audioDuration!.inMilliseconds,
    if (audioMimeType != null) 'audioMimeType': audioMimeType,
  };

  Vision copyWith({
    String? title,
    String? text,
    DateTime? updatedAt,
    String? audioFileName,
    Uint8List? audioKeyWrapped,
    int? audioSizeBytes,
    Duration? audioDuration,
    String? audioMimeType,
    bool clearAudio = false,
  }) => Vision(
    id: id,
    title: title ?? this.title,
    text: text ?? this.text,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    audioFileName: clearAudio ? null : audioFileName ?? this.audioFileName,
    audioKeyWrapped: clearAudio
        ? null
        : audioKeyWrapped ?? this.audioKeyWrapped,
    audioSizeBytes: clearAudio ? null : audioSizeBytes ?? this.audioSizeBytes,
    audioDuration: clearAudio ? null : audioDuration ?? this.audioDuration,
    audioMimeType: clearAudio ? null : audioMimeType ?? this.audioMimeType,
  );

  /// Die Sätze des Texts für die Phase Erleben: an Satzzeichen getrennt,
  /// leere Stücke weg; ohne Satzzeichen der ganze Text als ein Satz.
  List<String> get sentences {
    final parts = text
        .split(RegExp(r'(?<=[.!?…])\s+|\n+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return parts.isEmpty ? [text.trim()] : parts;
  }

  static List<Vision> decodeList(String? json) {
    if (json == null || json.isEmpty) return const [];
    try {
      return [
        for (final v in jsonDecode(json) as List)
          Vision.fromJson(v as Map<String, Object?>),
      ];
    } on Object {
      return const [];
    }
  }

  static String encodeList(List<Vision> visions) =>
      jsonEncode([for (final v in visions) v.toJson()]);

  @override
  bool operator ==(Object other) =>
      other is Vision &&
      other.id == id &&
      other.title == title &&
      other.text == text &&
      other.createdAt == createdAt &&
      other.updatedAt == updatedAt &&
      other.audioFileName == audioFileName &&
      _sameBytes(other.audioKeyWrapped, audioKeyWrapped) &&
      other.audioSizeBytes == audioSizeBytes &&
      other.audioDuration == audioDuration &&
      other.audioMimeType == audioMimeType;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    text,
    createdAt,
    updatedAt,
    audioFileName,
    audioSizeBytes,
    audioDuration,
    audioMimeType,
  );

  static bool _sameBytes(Uint8List? a, Uint8List? b) {
    if (a == null || b == null) return a == b;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
