import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tagebuch_app/app/theme.dart';

/// Relative Leuchtdichte und Kontrast nach WCAG 2.x.
double _luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

double contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final light = max(la, lb);
  final dark = min(la, lb);
  return (light + 0.05) / (dark + 0.05);
}

/// Mischt eine halbtransparente Farbe auf einen Hintergrund.
Color _over(Color fg, Color bg) => Color.alphaBlend(fg, bg);

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    final theme = buildAppTheme(brightness);
    final s = theme.colorScheme;
    final name = brightness.name;
    final pairs = <String, (Color, Color, double)>{
      'onSurface/surface': (s.onSurface, s.surface, 4.5),
      'onSurfaceVariant/surface': (s.onSurfaceVariant, s.surface, 4.5),
      'onSurfaceVariant/surfaceContainerLow': (
        s.onSurfaceVariant,
        s.surfaceContainerLow,
        4.5,
      ),
      'onSurface/surfaceContainerLow': (
        s.onSurface,
        s.surfaceContainerLow,
        4.5,
      ),
      'onSurface/surfaceContainerHigh': (
        s.onSurface,
        s.surfaceContainerHigh,
        4.5,
      ),
      'primary/surface (Text in Akzent)': (s.primary, s.surface, 4.5),
      'primary/surfaceContainerLow': (s.primary, s.surfaceContainerLow, 4.5),
      'onPrimary/primary (Taste)': (s.onPrimary, s.primary, 4.5),
      'onSecondaryContainer/secondaryContainer': (
        s.onSecondaryContainer,
        s.secondaryContainer,
        4.5,
      ),
      'onPrimaryContainer/primaryContainer': (
        s.onPrimaryContainer,
        s.primaryContainer,
        4.5,
      ),
      'error/surface': (s.error, s.surface, 4.5),
      'onError/error': (s.onError, s.error, 4.5),
      'outline/surface (UI 3:1)': (s.outline, s.surface, 3.0),
      'outlineVariant@60%/surface (Trennlinie, informativ)': (
        _over(s.outlineVariant.withValues(alpha: 0.6), s.surface),
        s.surface,
        1.0,
      ),
    };
    test('Kontraste $name (WCAG 2.2 AA)', () {
      final failures = <String>[];
      for (final e in pairs.entries) {
        final (fg, bg, min) = e.value;
        final c = contrast(fg, bg);
        // ignore: avoid_print
        print('$name ${e.key}: ${c.toStringAsFixed(2)}:1 (min $min)');
        if (c < min) failures.add('${e.key} ${c.toStringAsFixed(2)}');
      }
      expect(failures, isEmpty, reason: failures.join(', '));
    });
  }
}
