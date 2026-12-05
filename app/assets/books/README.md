# Mitgebrachte Bücher

Gemeinfreie Bücher, die die App als Text mitbringt und auf Tipp als EPUB in den Reader legt (D25, Abschnitt "Mitgebracht" im Lesebuch). `books.json` ist die Liste (Kennung, Titel, Autor, Jahr, Sprache, Datei); je Buch eine JSON-Datei mit `chapters` (Teil, Titel, Blöcke `p` Absatz, `h` Zwischenüberschrift, `v` Vers oder Einrückung mit Zeilenumbrüchen; `_Wort_` ist Hervorhebung). Die App baut daraus mit `EpubWriter` (`packages/diary_epub`) ein EPUB im Speicher und legt es wie ein geladenes EPUB verschlüsselt ab; es gibt keine Binärdatei im Git.

Regeln:

- Nur gemeinfreie Werke (Urheber länger als 70 Jahre tot) aus Quellen, deren Bedingungen die Weitergabe erlauben. `source` im Buch nennt die Textgrundlage; Kopf- und Fußtexte der Quelle werden entfernt, der Text selbst bleibt unverändert (historische Schreibweise eingeschlossen).
- Nicht erlaubt: Texte von Projekt Gutenberg-DE (projekt-gutenberg.org; Nutzungsbedingungen: nur privater Gebrauch, keine Weitergabe), Scans mit unsicherer OCR, geschützte Übersetzungen oder Ausgaben mit eigenem Apparat.
- Jede Datei wird vom Test `bundled_books_test.dart` geprüft: Liste und Dateien lesbar, jedes Kapitel hat Text, das erzeugte EPUB öffnet im Parser mit allen Kapiteln.

Enthalten:

- `zarathustra.json`: Friedrich Nietzsche, *Also sprach Zarathustra. Ein Buch für Alle und Keinen* (1883 bis 1885), 81 Kapitel in vier Teilen. Textgrundlage: Project Gutenberg, eBook #7205 (gemeinfrei; Kopf- und Fußtexte entfernt), Schreibweise der Erstausgaben.

Gesucht, noch nicht enthalten: Arthur Schopenhauer, *Die Kunst, Recht zu behalten* (Eristische Dialektik, aus dem Nachlass, 1864). Wikisource hat keine Abschrift, Project Gutenberg nur die englische Übersetzung (*The Art of Controversy*, #10731), Projekt Gutenberg-DE erlaubt keine Weitergabe. Sobald eine freie deutsche Abschrift vorliegt, kommt das Buch hierher.
