import 'package:flutter/material.dart';

/// Begrenzt die Inhaltsbreite auf großen Bildschirmen (Tablet quer,
/// Desktop-Browser): Die App ist für die Hand gebaut; bei 1280 Pixeln
/// liefen Zeilen sonst über die ganze Breite (docs/13, E01/B07). Bis
/// [maxWidth] ändert sich nichts; darüber liegt die App zentriert auf einer
/// ruhigen Fläche mit Haarlinien links und rechts, und die
/// [MediaQuery]-Breite innerhalb entspricht der sichtbaren Breite.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});

  /// Breite, ab der zentriert wird (Lesebreite für Fließtext bei 16 px).
  static const double maxWidth = 720;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= maxWidth) return child;
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerLow,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border.symmetric(
                vertical: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
            ),
            child: MediaQuery(
              data: media.copyWith(size: Size(maxWidth, media.size.height)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
