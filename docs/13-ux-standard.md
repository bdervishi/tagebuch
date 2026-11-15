# UX-Standard (nach dem Trifti UX Standard 1.0)

Stand: 15. November 2026 · Status: verbindlich für alle Oberflächenarbeit an der App

Der Inhaber hat den internen "TRIFTI UX STANDARD" (Version 1.0) und das zugehörige "TRIFTI UX AUDIT & ABNAHME" für dieses Projekt vorgegeben. Dieses Dokument übernimmt die Regeln und übersetzt sie auf die Flutter-PWA; die Prüfung dagegen steht in `14-ux-audit.md`. Die Gestaltungsregeln aus `12-gestaltung.md` (Tokens, Bausteine, Bewegung) bleiben gültig und sind hier eingeordnet. Wo der Standard allgemein von Web-Apps spricht, gilt hier die Flutter-Umsetzung (Widgets statt HTML, Semantik-Baum statt ARIA).

## 1. Grundsätze (MUST)

- Vor jeder Oberflächenänderung erfassen: Rolle (es gibt eine: die Tagebuch-Schreiberin, allein auf ihrem Telefon), Kernaufgabe der Ansicht, betroffene Bausteine und Tokens, kritischer Ablauf (Aufnahme → Text → Eintrag; Backup; Sperre).
- Je Ansicht eine Hauptaufgabe und eine primäre Aktion: "Heute" die Aufnahmetaste, Eintrag das Lesen und Hören, Projekte "Heute festhalten", Backup "Backup erstellen". Sekundäres bleibt kleiner (Text- und Tonal-Tasten).
- Marke bleibt: Saatton Lehm, Inter, ruhige Flächen (`12-gestaltung.md` Abschnitt 1 und 5). Kein Wechsel auf Gradients, Glas oder Glow.
- Alle Zustände je Element: default, hover (Web), focus, active, disabled, loading, success, error, empty. Flutter liefert hover/focus/active/disabled über Material; loading, error und empty sind je Bildschirm zu bauen und im Audit zu belegen.
- Jede Funktion per Tastatur und Touch erreichbar; nichts nur über Hover.
- Keine Oberflächenänderung umgeht Sperre (D23), Verschlüsselung, "kein Netz" (D14/D16) oder Entscheidungen in `entscheidungen.md`.
- Änderungen klein, getestet, mit dokumentiertem Rollback (Git-Commit je Änderung; Rückbau = Revert des Commits, keine Datenmigration nötig, solange kein Schema wechselt).

## 2. Tokens und visuelle Sprache

| Standard | Umsetzung hier |
|---|---|
| Semantische Farben | `ColorScheme` aus dem Saatton (`app/lib/app/theme.dart`): `primary`, `surface`, `surfaceContainerLow/High`, `onSurface`, `onSurfaceVariant`, `outline`, `error`; Statusfarben nie allein bedeutungstragend (Kalender: Punkt und Fettdruck) |
| Typografie-Skala | Material-3-`TextTheme` mit eigener Laufweite je Grad (`12-gestaltung.md` Abschnitt 6); Systemschriftgröße wird nie überschrieben; 200 % geprüft (`app/test/text_scale_test.dart`) |
| Spacing 4-px-Basis | Abstände 4, 6, 8, 10, 12, 14, 16, 20, 24, 28, 32; Ausnahmen begründen |
| Radius, Schatten, Linien | Tasten 14, Karten 20, Dialoge und Blätter 24 (`SurfaceCard.radius`); Schatten nur für Karten in hellem Modus, dunkel Haarlinie; Trennlinien 50 bis 60 % |
| Icons | Material Icons (eine Familie); jede Icon-Taste mit `tooltip` (Beschriftung für Screenreader und Hover) |
| Komponenten | `Pressable`, `Reveal`, `SurfaceCard`, `RecordButton`, `LevelMeter`, Material-Buttons, `SwitchListTile`, Bottom Sheets, `AlertDialog`, `ExpansionTile` |
| Responsive | Keine feste Breite; über 720 px zentriert `ContentWidth` den Inhalt in Lesebreite (`app/lib/widgets/content_width.dart`); 360 px ist die kleinste geprüfte Breite |

Anti-AI-Slop: keine Glows, keine überdimensionierten Hero-Texte, keine KPI-Kacheln, keine dekorativen Diagramme. Die Stimmungs- und Bewegungspunkte sind Zählungen eigener Einträge, keine Dashboards.

## 3. Navigation und Informationsarchitektur

- Vier Reiter nach Aufgaben: Heute (sprechen, schreiben), Kalender (finden), Mehr (Wege, Projekte, Lesebuch, Bewegung, Zitate, Erkenntnisse, Woche, Backup), Einstellungen.
- Jede Ansicht hat Titel in der App-Leiste, der aktive Reiter ist markiert; Zurück ist oben links, Schließen bei Blättern ebenfalls links (`12-gestaltung.md` Abschnitt 8).
- Kritische Aktionen (Backup, Wiederherstellen, Zurücksetzen) sind in höchstens zwei Tipps erreichbar und nie nur im Menü versteckt.
- Progressive Offenlegung: Bücher klappen Erkenntnisse auf, Projekte zeigen den Verlauf in Details, Einstellungen gruppieren mit Überschriften.
- Suche: Feld oben im Kalender mit Lupe, Löschen-Taste und leerer Trefferliste mit Hinweis.

## 4. Formulare und Onboarding

- Jedes Feld hat ein sichtbares Label: Überschrift über dem Feld oder `labelText`; ein Platzhalter allein reicht nicht (Ausnahme: das Suchfeld mit Lupe, etabliertes Muster).
- Nur nötige Daten; passende Eingabetypen (Zahl für Minuten, mehrzeilig für Texte, Großschreibung für das Löschwort).
- Fehler am Feld mit Korrekturhinweis (`errorText`), Eingaben bleiben erhalten.
- Mehrstufig mit Fortschritt und Zurück: Onboarding, Schreib-Assistent (Impuls 1 von 4), Gerätewechsel.
- Irreversibles mit Rückfrage und Folgen: Löschen von Eintrag, Weg, Projekt, Buch; "App zurücksetzen" nur mit getipptem Wort LÖSCHEN.
- Ehrliches Feedback: Speichern meldet erst nach dem Schreiben; Backup zeigt Fortschritt; Spracherkennung zeigt Laden, Prozent, Grund und Neuversuch.

## 5. UX-Prinzipien

Hick (wenige Aktionen je Ansicht, "Mehr" bündelt Seltenes), Fitts (Aufnahmetaste 132 px, Mindesthöhe 52 für Hauptaktionen, Touch-Ziele mindestens 48), Jakob (Material-Muster, untere Leiste, Blätter von unten), Figure-Ground (Dialoge und Blätter mit Schleier, Fokus im Dialog), Connectedness (Karten gruppieren, Haarlinien in Zeitleisten), Banner Blindness (keine Werbekarten; die Backup-Erinnerung ist eine ruhige Karte mit "Später"), Parkinson (Kurznotiz in einem Feld, Projekt-Tag in zwei).

## 6. Motion und Microinteractions

Siehe `12-gestaltung.md` Abschnitte 2, 3 und 9: Tokens `Motion.press` 120 ms, `quick` 160, `enter` 220, `page` 280, `sheet` 320 (innerhalb der Orientierungswerte des Standards); nur Deckkraft und Transformation; `prefers-reduced-motion` über `MediaQuery.disableAnimations`; keine Animation blockiert Eingaben; kein Scroll-Jacking, keine Parallaxe im Arbeitsfluss.

## 7. Accessibility (WCAG 2.2 AA)

- Kontraste: Textpaare mindestens 4,5:1, UI-Elemente 3:1; geprüft und belegt in `app/test/contrast_test.dart` (bricht, wenn eine Theme-Änderung darunter fällt).
- Tastatur: Tab erreicht Tasten, Karten und Felder (Material `InkWell`); Enter und Leertaste lösen aus; geprüft in `app/test/keyboard_test.dart`.
- Fokus sichtbar: Tasten über Material-Fokusüberlagerung (`focusColor` 18 % Akzent), tippbare Karten mit 2-px-Rahmen in der Akzentfarbe, die Aufnahmetaste mit 3-px-Ring; nur bei Tastatur- oder Screenreader-Bedienung (`FocusHighlightMode.traditional`), nicht beim Tippen.
- Semantik: Icon-Tasten mit `tooltip`, Karten mit `Semantics(button, label)`, Lade- und Statusanzeigen mit Label, Reveal ohne Semantikverlust.
- Dialoge und Blätter: modal, Fokus bleibt darin, Schließen über Taste oder Zurück.
- Touch-Ziele: `IconButton` 48, Zeilen 48 und mehr, Chips 32 mit Abstand; Mindestziel 24 nach WCAG 2.2 überall erfüllt.
- Fehler nicht nur farbig: Text mit Korrekturhinweis und Symbol.
- 200 % Textgröße ohne Funktionsverlust (Test) und Reflow bei 360 px ohne horizontales Scrollen (Prüfung im Chromium).

## 8. Performance und Zuverlässigkeit

- Ziele des Standards (LCP ≤ 2,5 s, INP ≤ 200 ms, CLS ≤ 0,1 am 75. Perzentil) gelten für die installierte PWA nach dem ersten Laden. Der Kaltstart einer Flutter-Web-App überträgt rund 11 MB (CanvasKit, `main.dart.js`, Schrift) und verfehlt LCP auf langsamen Netzen; das ist ein bekannter, dokumentierter Rest (Audit G01) mit den Gegenmaßnahmen: Vorladen aller Kern-Dateien durch den Service Worker beim ersten Besuch, Start aus dem Cache danach, keine Fremdressourcen, komprimierte Auslieferung durch GitHub Pages.
- Alle Lade-, Leer-, Fehler-, Offline- und Neuversuchs-Zustände sind je Bildschirm vorhanden; Skelette werden nicht benutzt (Inhalte sind klein), stattdessen ein beschrifteter Kreisel.
- Listen bauen lazy (`ListView`); Virtualisierung über den Standard hinaus ist bei Tagebuchmengen nicht nötig.

## 9. Produktbezogene Anpassung

Dieses Produkt ist kein Trifti-SaaS, sondern ein lokales Tagebuch: Ruhe vor Reiz, keine Zähler, keine Streaks (D7), keine KI-Bewertung (D8), nichts verlässt das Gerät (D14). Der Standard wird deshalb an diesen Stellen bewusst strenger ausgelegt: weniger Elemente je Ansicht, keine Dashboards, Erinnerungen nur über Kalenderdateien, bis die Store-Apps lokale Benachrichtigungen bringen.

## 10. Prozess und Quality Gates

1. Discover: bestehenden Bildschirm, Zustände und Ablauf ansehen (Bildschirmfotos im Chromium, `tool/build_web.sh` und lokaler Server).
2. Specify: Akzeptanzkriterien, betroffene Tokens und Bausteine, Zustände; neue Entscheidung in `entscheidungen.md`, wenn Verhalten wechselt.
3. Implement: kleine Commits auf dem Entwicklungszweig, Bausteine wiederverwenden, Texte in den ARB-Dateien.
4. Verify: `flutter analyze`, `flutter test` (inklusive `contrast_test`, `keyboard_test`, `text_scale_test`), Netz-Wächter, Web-Build, Bildschirmfotos bei 360, 768 und 1280 px, Messung im Chromium.
5. Approve: keine offenen P0/P1 ohne dokumentierte Ausnahme; Freigabe durch den Inhaber (Product Owner).
6. Monitor: Rückmeldungen vom Telefon; es gibt bewusst keine Telemetrie (D14), Messungen sind Labormessungen.

Prioritäten P0 bis P3 und Definition of Done wie im Standard; Audit-Vorlage und aktueller Stand in `14-ux-audit.md`.

## 11. Vorgabe für Coding Agents

Vor jeder Oberflächenaufgabe `docs/13-ux-standard.md`, `docs/14-ux-audit.md` und `docs/12-gestaltung.md` lesen. Zuerst bestehenden Code und Bausteine ansehen. Problem, Nutzerwirkung, geplante Änderung, betroffene Dateien und Tests nennen. Minimal-invasiv bauen, Funktionen und Schutz erhalten, Prüfungen ausführen und je Kriterium PASS, FAIL oder NOT TESTED mit Beleg eintragen. Vor destruktiven oder sicherheitsrelevanten Änderungen den Inhaber fragen.
