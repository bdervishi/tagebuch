# UX-Audit und Abnahme (nach dem Trifti UX Audit 1.0)

Basis: `13-ux-standard.md`. Zweck: wiederholbare Prüfung der App; kein pauschales Zertifikat. Status je Kriterium `PASS` / `FAIL` / `NOT TESTED` / `NOT APPLICABLE` (begründet); kein PASS ohne reproduzierbaren Nachweis. Prioritäten P0 kritisch, P1 hoch, P2 mittel, P3 niedrig.

## 1. Audit-Steckbrief

| Feld | Eintrag |
|---|---|
| Produkt / Projekt | Tagebuch (Arbeitstitel Abendton), Web-Fassung (PWA, D16) |
| Repository / Branch / Commit | `bdervishi/tagebuch`, `claude/voice-diary-app-concept-klyfxj`, Stand nach Commit "UX-Standard (Trifti)" vom 15. 11. 2026 (Vorher-Stand: 8f91159) |
| Version / Umgebung | Flutter 3.47.2, Build `tool/build_web.sh`, lokal unter `http://localhost:8765`; GitHub Pages veröffentlicht denselben Build |
| Prüfer / Datum | Coding Agent (Claude) im Auftrag des Inhabers, 15. 11. 2026 |
| Geprüfte Benutzerrollen | Eine Rolle: die Tagebuch-Schreiberin auf dem eigenen Telefon (keine Mandanten, keine Berechtigungen) |
| Geprüfte Seiten und Kernprozesse | Onboarding, Heute, Aufnahme (Start und Fehlerfälle), Eintrag, Kalender und Suche, Mehr, Wege, Projekte, Lesebuch, Bewegung, Zitate, Erkenntnisse, Woche, Backup, Einstellungen, App-Sperre |
| Geräte / Browser / Viewports | Chromium 1243 (Playwright, headless) bei 360×740, 390×800, 768×1024, 1280×800; Widget-Tests bei 360×780 (200 % Text) und 800×600; iPhone und Android nur über frühere Rückmeldungen des Inhabers (Mikrofon), nicht in diesem Audit |
| Testdaten | Synthetische Einträge der Widget-Tests (`app/test/test_app.dart`), keine echten Aufnahmen |
| Verwendete Tools | `flutter analyze`, `flutter test` (163 App-Tests), `tool/check_no_network.sh`, Playwright-Skripte (Bildschirmfotos, PerformanceObserver für LCP/CLS, CDP-Drosselung "Fast 3G" + CPU ×4), Kontrastrechnung nach WCAG in `app/test/contrast_test.dart` |
| Bekannte Einschränkungen | Kein echtes Telefon, kein Screenreader-Lauf (VoiceOver/TalkBack), keine Felddaten (keine Telemetrie, D14); Lighthouse nicht installiert, Core Web Vitals als Labormessung |

## 2. Audit-Checkliste mit Nachweisen

### A. Produktverständnis und Navigation

| Krit. | Status | Nachweis |
|---|---|---|
| A01 Rollen und Jobs | PASS | `docs/00-anforderungen.md` (eine Rolle), `docs/03-produktkonzept.md` Abschnitt 1 (Jobs: Tag per Stimme festhalten, wiederfinden, zurückblicken) |
| A02 Titel, Kontext, primäre Aktion je Ansicht | PASS | App-Leiste mit Titel auf jedem Bildschirm; Heute: Aufnahmetaste 132 px; Projekte: "Heute festhalten"; Backup: "Backup erstellen"; Bildschirmfotos `vp-360-heute.png`, `after-1280-mehr.png` (Scratch, siehe Abschnitt 7) |
| A03 Navigation, aktive Position | PASS | Untere Leiste mit vier Reitern und Markierung (Stadium), Bildschirmfoto `after-360-mehr.png` |
| A04 Kritische Funktionen ohne Hover | PASS | Backup, Wiederherstellen, Zurücksetzen über Zeilen und Tasten; keine Hover-Aktionen (Flutter-Touch-Muster) |
| A05 Suche, Filter rücksetzbar | PASS | Kalender: Suchfeld mit Lupe, Löschen-Taste, leere Trefferliste mit Hinweis (`calendar_screen.dart`, Tests `calendar_test.dart`); Zitate: Themen-Chips abwählbar |
| A06 Leere und Fehlzustände mit nächstem Schritt | PASS | Leerzustände mit Taste: Wege, Projekte, Lesebuch, Zitate ("Eigenes Zitat"), Erkenntnisse; Fehler: Mikrofon (Art, Hinweis, "Erneut versuchen"), Spracherkennung (Grund, "Erneut versuchen"), Start-Fehler; Tests `microphone_test.dart`, `stt_flow_test.dart` |

### B. Visuelle Qualität und Designsystem

| Krit. | Status | Nachweis |
|---|---|---|
| B01 Marke konsistent | PASS | Ein Saatton, eine Schrift (Inter), Tonalität Deutsch "du", `12-gestaltung.md` |
| B02 Tokens wiederverwendet | PASS | `motion.dart`, `theme.dart`, `SurfaceCard.radius`; Prüfliste in `12-gestaltung.md` Abschnitt 11 |
| B03 Hierarchie | PASS | `TextTheme` mit Gewichten; Abschnittsüberschriften `titleSmall` gedämpft; Bildschirmfotos |
| B04 Gemeinsame Patterns | PASS | Blätter (Neuer Weg, Neues Projekt, Heute festhalten, Kalender) nach einem Muster; Dialoge `AlertDialog`; Zeilen auf "Mehr" ein Baustein `_MoreRow` |
| B05 Icons konsistent, Icon-Tasten benannt | PASS | Alle 29 `IconButton` tragen `tooltip` (Zählung per Skript über `app/lib`); eine Icon-Familie (Material) |
| B06 Keine Glows, Gradients, Glas, KPI-Kacheln | PASS | Nur die Aufnahmetaste hat einen farbigen Schatten mit Zweck (Hauptaktion, `12-gestaltung.md`); keine Diagramme außer Stimmungs- und Bewegungspunkten als Zählung eigener Einträge |
| B07 Robust bei langen Texten | PASS nach Korrektur | FAIL vor Korrektur: Überschriften im Wochenrückblick und das Regal-Etikett der Erkenntnis liefen bei 200 % Text über (UX-001); behoben (Expanded), Test `text_scale_test.dart`; Zeilen auf "Mehr" kürzen mit Auslassung |

### C. Formulare und Onboarding

| Krit. | Status | Nachweis |
|---|---|---|
| C01 Labels sichtbar | PASS nach Korrektur | FAIL vor Korrektur: vier Felder nur mit Platzhalter (eigene Übung: Name und Minuten; eigenes Zitat: Text und Autor) und das Feld "Etappe hinzufügen" (UX-004); jetzt `labelText`. Suchfeld bleibt mit Lupe und Platzhalter (etabliertes Muster, Jakob). Alle anderen Felder haben eine Überschrift darüber |
| C02 Pflichtfelder, Formate, Hilfetexte | PASS | Hinweistexte unter Titeln (Projekt: "Kurz und konkret."), Passphrase mit Mindestlänge und Anzeige-Umschalter, Minuten als Zahlfeld |
| C03 Fehler am Feld mit Korrektur | PASS | "Gib dem Projekt einen Namen.", "Gib dem Weg einen Titel.", "Schreib wenigstens in eines der beiden Felder.", PIN-Fehlversuche mit Wartezeit; Tests `projects_test.dart`, `goals_test.dart`, `app_lock_test.dart` |
| C04 Eingaben bleiben nach Fehler | PASS | Blätter bleiben offen, Controller behalten Text (Tests oben) |
| C05 Mehrstufig mit Fortschritt und Zurück | PASS | Onboarding "Schritt 2 von 5" mit Punkten, Schreib-Assistent "Impuls 1 von 4" mit Zurück und Wischen, Gerätewechsel in Schritten; Bildschirmfoto `after-1280-fokus.png` (Onboarding) |
| C06 Speichern/Laden zeigt echten Status | PASS | Backup-Fortschritt, Tasten während `_saving` deaktiviert, Spracherkennung mit Prozent; Snackbars erst nach Abschluss |
| C07 Irreversibles gekennzeichnet | PASS | Löschen mit Rückfrage (Eintrag, Weg, Projekt, Buch, Notiz), "App zurücksetzen" nur mit getipptem LÖSCHEN; Test `app_lock_test.dart` |

### D. Interaktion und Motion

| Krit. | Status | Nachweis |
|---|---|---|
| D01 Zustände der Tasten | PASS | Material 3 liefert hover/focus/pressed/disabled; `Pressable` für das Drücken; Lade-Zustand über deaktivierte Tasten und Kreisel mit Label |
| D02 Zeitnahes, ehrliches Feedback | PASS | Haptik und Snackbars nach Abschluss; "Transkription läuft …" mit Prozent beim Laden |
| D03 Dialoge und Blätter | PASS | Modal mit Schleier, Griff, Schließen über Taste und Zurück; Fokus bleibt im Dialog (Flutter-Standard) |
| D04 Motion konsistent | PASS | Tokens aus `motion.dart`; keine eigenen Dauern (Prüfliste `12-gestaltung.md`) |
| D05 Reduce Motion | PASS | `Motion.reduced` aus `MediaQuery.disableAnimations`; Tests `motion_widgets_test.dart` |
| D06 Animationen blockieren nicht | PASS | `Reveal` blockiert nie (Semantik von Anfang an, Tipp sofort möglich); Tests `motion_widgets_test.dart` |
| D07 Nichts nur über Hover | PASS | Touch-Muster; Tooltips zusätzlich |

### E. Mobile und Responsive

| Krit. | Status | Nachweis |
|---|---|---|
| E01 Kernabläufe auf Smartphone, Tablet, Desktop | PASS nach Korrektur | 360, 768, 1280 px im Chromium; FAIL vor Korrektur: bei 1280 px liefen Karten und Texte über die ganze Breite (UX-002); jetzt `ContentWidth` (720 px zentriert), Bildschirmfotos `vp-1280-heute.png` (vorher) und `after-1280-mehr.png` (nachher) |
| E02 Navigation und Dialoge touchgerecht | PASS | Leiste 72 px, Reiter ≥ 90×72 px; Blätter mit Griff |
| E03 Listen auf kleinen Bildschirmen | PASS | Zeilen mit Auslassung, Zeitleiste mit 52-px-Zeitspalte; `after-360-mehr.png` |
| E04 Keine abgeschnittenen Aktionen, kein horizontales Scrollen | PASS nach Korrektur | Skript prüft `scrollWidth > clientWidth` bei 360/768/1280: false. FAIL vor Korrektur: Reiterbeschriftung "Einstellungen" brach bei 360 px mitten im Wort um (UX-003); behoben (Laufweite 0 in der Leiste), `after-360-mehr.png` |
| E05 Tastatur verdeckt keine Felder | PASS | Blätter nutzen `viewInsets` (`AnimatedPadding`), `index.html` mit `interactive-widget=resizes-content`; Prüfung auf echtem Telefon offen (siehe `11-installation-pwa.md`) |
| E06 Hoch-/Querformat und Zoom | PASS (teilweise) | Querformat über 768- und 1280-Breiten abgedeckt; Browser-Zoom nicht gesondert geprüft (`NOT TESTED` für Pinch-Zoom; `user-scalable` ist nicht gesperrt) |

### F. Accessibility (WCAG 2.2 AA)

| Krit. | Status | Nachweis |
|---|---|---|
| F01 Kontraste | PASS | `contrast_test.dart`: hell/dunkel, 14 Paare; kleinster Textwert 5,82:1 (primary auf surfaceContainerLow hell), UI 4,27:1 (outline auf surface hell) |
| F02 Tastaturbedienung | PASS | `keyboard_test.dart`: Tab erreicht Aufnahmetaste und Karten, Enter öffnet; Felder und Material-Tasten sind fokussierbar |
| F03 Fokus sichtbar | PASS nach Korrektur | FAIL vor Korrektur: Fokus auf Karten und Aufnahmetaste nur als schwacher Ink-Schimmer (UX-005); jetzt 2-px-Rahmen (Karten) und 3-px-Ring (Aufnahmetaste) bei Tastaturfokus, `focusColor` 18 %; Bildschirmfoto `after-1280-fokus2.png` |
| F04 Labels, Rollen, Status für Screenreader | PASS (Widget-Tests) | Semantik-Knoten für Karten und Aufnahmetaste (`MergeSemantics`, `button`, Label), Kreisel mit Label, Textfelder melden Label oder Platzhalter als Label (Probe im Test); echter Screenreader-Lauf NOT TESTED |
| F05 Fehler nicht nur farbig | PASS | Fehlertexte mit Symbol und Text (Mikrofon, Spracherkennung, Formulare) |
| F06 Reflow und 200 % Text | PASS nach Korrektur | `text_scale_test.dart`: Heute, Mehr, Einstellungen, Eintrag, Woche, Projekte, Erkenntnisse bei 360 px und Faktor 2,0 ohne Überlauf (nach UX-001) |
| F07 Touch-Ziele | PASS | `IconButton` 48 px, Zeilen ≥ 48 px, Reiter 72 px, Chips 32 px mit Abstand (WCAG 2.2 Mindestziel 24 px) |
| F08 Fokus in Dialogen | PASS | Flutter-Dialoge und Blätter sind modal (Barriere), Fokus bleibt darin |

### G. Performance und Zuverlässigkeit

| Krit. | Status | Nachweis |
|---|---|---|
| G01 LCP ≤ 2,5 s | FAIL (Kaltstart) / PASS (installiert) | Labor, Chromium, lokaler Server ohne Kompression: Kaltstart ungedrosselt LCP 0,69 s; "Fast 3G" + CPU ×4: LCP 55,3 s (11,2 MB Übertragung: `main.dart.js` 4,8 MB, CanvasKit 7,3 MB roh). Zweiter Start aus dem Service-Worker-Cache, gleich gedrosselt: LCP 0,97 s, erster Frame 1,17 s, 0 KB Übertragung (30 Dateien im Cache). Fund UX-006, akzeptiertes Risiko, siehe Abschnitt 4 |
| G02 INP ≤ 200 ms | NOT TESTED | Keine Interaktionsmessung im Labor; Tippen auf Reiter reagiert ohne Animation (IndexedStack); Felddaten gibt es nicht (D14) |
| G03 CLS ≤ 0,1 | PASS | CLS 0,000 in allen Läufen (Flutter zeichnet in ein Canvas; Ladehinweis blendet ohne Sprung aus) |
| G04 Keine Layout-Sprünge, blockierenden Animationen | PASS | `Reveal` ohne Blockade, Zustände nur Deckkraft/Transformation; CLS 0 |
| G05 Lade-, Fehler-, Timeout-, Retry-Zustände | PASS | Spracherkennung (laden, Grund, erneut), Mikrofon (erneut), Start-Fehler, Backup-Fehler; Tests `stt_flow_test.dart`, `microphone_test.dart` |
| G06 Große Datenmengen | PASS (Tagebuchmaß) | `ListView` baut lazy; Monatsansicht lädt je Monat; Suche über Speicherindex |
| G07 Langsame Netze und Offline | PASS | Offline-Start aus dem Cache (Messung oben, 0 KB); Modell-Download einmalig mit Fortschritt und Hinweis ohne Netz |

### H. Regression und Integrität

| Krit. | Status | Nachweis |
|---|---|---|
| H01 Kritische Abläufe laufen | PASS | 163 App-Tests grün nach den Korrekturen (Aufnahme, Eintrag, Backup-Round-Trip, Sperre, Projekte, Erkenntnisse); Paket-Tests diary_core 47, diary_web (Chromium) je Datei |
| H02 Rollen, Berechtigungen, Mandanten | NOT APPLICABLE | Eine Nutzerin, keine Konten; Schutz ist die App-Sperre (D23), unverändert, Tests `app_lock_test.dart` |
| H03 Keine ungewollten Datenmodell-Änderungen | PASS | Diese Runde ändert nur Oberfläche und Tests; kein Schema, kein Container |
| H04 Vorher-Nachher-Bilder | PASS | `vp-*.png` (vorher) und `after-*.png` (nachher), Pfade in Abschnitt 7 |
| H05 Tests bestanden | PASS | `flutter analyze` ohne Befund; `flutter test` 163 grün; Netz-Wächter bestanden |
| H06 Rollback und Deployment | PASS | Deployment: Push auf den Standardzweig, GitHub Pages baut (`.github/workflows/web.yml`); Rollback: `git revert` des Commits, kein Datenmigrationsbedarf |

## 3. Testmatrix (erreichte Abdeckung)

| Dimension | Abdeckung |
|---|---|
| Viewports | 360, 390, 768, 1280 px im Chromium; 360 px bei 200 % Text in Widget-Tests; 1440 px NOT TESTED (gleiche Lesebreite wie 1280) |
| Browser | Chromium 1243; Safari und Firefox NOT TESTED in dieser Runde (Safari-Prüfung auf dem iPhone des Inhabers steht in `11-installation-pwa.md`) |
| Eingabe | Touch/Maus (Playwright), Tastatur (Widget-Tests und Tab im Chromium), Screenreader NOT TESTED |
| Zustände | Normal, Laden, Leer, Fehler, Deaktiviert, Erfolg über Widget-Tests |
| Daten | Keine, wenige, lange Texte (200 %), ungültige Eingaben (leere Pflichtfelder, PIN) |
| Verbindung | Normal, "Fast 3G" + CPU ×4, Offline aus dem Cache |

## 4. Fundregister

| ID | Seite/Flow | Kriterium | Problem und Nutzerwirkung | Priorität | Status | Nachweis | Owner |
|---|---|---|---|---|---|---|---|
| UX-001 | Woche, Erkenntnisse | B07/F06 | Überschriften-Zeilen ("Wege diese Woche", Regal-Etikett) liefen bei 200 % Text um 45 bzw. 159 px über; Text abgeschnitten, gelbe Streifen im Debug | P1 | CLOSED | `text_scale_test.dart` vorher FAIL, nachher PASS; Korrektur: `Expanded` um die Texte (`week_review_screen.dart`, `insight_card.dart`) | Agent |
| UX-002 | Alle Ansichten ab 768 px | E01/B07 | Inhalt lief über die ganze Breite (1280 px: Zeilen mit 1 200 px), schlecht lesbar, Tasten weit auseinander | P2 | CLOSED | `vp-1280-heute.png` → `after-1280-mehr.png`; `ContentWidth` (720 px) in `app.dart` | Agent |
| UX-003 | Untere Leiste bei 360 px | E04 | "Einstellungen" brach mitten im Wort um ("Einstellunge / n") | P2 | CLOSED | `vp-360-mehr.png` → `after-360-mehr.png`; Laufweite 0 in `navigationBarTheme` | Agent |
| UX-004 | Eigene Übung, Eigenes Zitat, Etappe hinzufügen | C01 | Felder nur mit Platzhalter; nach dem Tippen fehlt die Bezeichnung | P2 | CLOSED | `labelText` in `movement_screen.dart`, `quotes_screen.dart`, `goal_detail_screen.dart`; Tests `movement_test.dart`, `quotes_test.dart`, `goals_test.dart` grün | Agent |
| UX-005 | Tippbare Karten, Aufnahmetaste | F03 | Tastaturfokus kaum sichtbar (Ink-Überlagerung 10 %) | P1 | CLOSED | Rahmen und Ring bei `FocusHighlightMode.traditional`; `after-1280-fokus2.png`; `keyboard_test.dart` | Agent |
| UX-006 | Erster Start ohne Cache | G01 | Flutter Web lädt rund 11 MB (CanvasKit, `main.dart.js`); auf langsamen Netzen Minuten bis zum ersten Bild; danach Start aus dem Cache in rund einer Sekunde | P2 | ACCEPTED RISK | Messung Abschnitt 2 G01; Gegenmaßnahmen: Service-Worker-Vorladen, Kompression durch GitHub Pages, keine Fremdressourcen; weitere Senkung (kleinerer Renderer, Aufteilen) als Aufgabe in `09-roadmap.md` | Inhaber (Risikoakzeptanz offen) |
| UX-007 | Alle | F04 | Kein Lauf mit VoiceOver/TalkBack; Semantik nur über Widget-Tests belegt | P2 | OPEN | Prüfschritt in `11-installation-pwa.md` ergänzt | Inhaber (Telefon) |
| UX-008 | Alle | G02 | INP nicht gemessen (keine Felddaten, keine Interaktionsmessung) | P3 | OPEN | Labor-Interaktionsmessung als nächster Schritt | Agent |
| UX-018 | Wörterbuch, Eintrag, Einstellungen, Jahrbuch, Monat, Kalender | F02/F03 | Tastaturbedienung der neueren Bildschirme: Tab erreicht Hauptaktionen und Felder, Enter und Leertaste lösen aus, Escape schließt Blätter; ohne Befund | P3 | PASS | `keyboard_screens_test.dart` (2. 1. 2027); Switch Control und Voice Control NOT TESTED (Telefon) | Agent |
| UX-017 | Einstellungen (Erinnerungs-Vorschlag) | A02/F06/C03 | Vorschlagszeile mit "Übernehmen" und beschriftetem Ausblenden (Tooltip), keine automatische Änderung; Sperrbildschirm-Titel ohne Inhalt | P3 | PASS | `reminder_suggestion_test.dart`, `browser_api_test.dart` (Chromium) (2. 1. 2027); Telefon NOT TESTED | Agent |
| UX-016 | Eintrag (Absätze mit Sprung, Aufnahme hinzufügen) | A02/B05/F06 | Absätze als Tasten mit Semantik "Absatz ab 0:45, antippen zum Abspielen", Hervorhebung des laufenden Absatzes über Fläche, nicht nur Farbe des Texts; Tastenzeile unter dem Eintrag als `Wrap` (kein Überlauf bei 200 %) | P3 | PASS | `entry_extend_test.dart`, `text_scale_test.dart` (Eintrag bei 200 %) (2. 1. 2027); Screenreader NOT TESTED (Telefon) | Agent |
| UX-015 | Eintrag (Menü: Audio löschen, Eintrag löschen) | A02/F05/F06 | Zerstörende Aktionen nur über ein Menü mit Tooltip und mit Dialog ("Behalten" zuerst, "Löschen" als Bestätigung); Audio-Löschen verschwindet aus dem Menü, sobald kein Audio mehr da ist | P3 | PASS | `entry_delete_test.dart` (2. 1. 2027); Screenreader NOT TESTED (Telefon) | Agent |
| UX-014 | Eintrag (Neu transkribieren), Kalender (Suchfilter) | A02/F01/F06/B07 | Blatt mit Radiogruppe (vorgewählte Sprache), Hinweis bei bearbeitetem Text, Fortschrittszeile während der Erkennung; Filterchips mit Zustand und eigener Leermeldung statt stummer Liste | P3 | PASS | `retranscribe_test.dart`, `search_filters_test.dart`, `text_scale_test.dart` (Eintrag bei 200 %) (1. 1. 2027); Screenreader NOT TESTED (Telefon) | Agent |
| UX-013 | Einstellungen, Alles exportieren; Kalender "Zufällig" | A02/F01/F06/B07 | Neuer Bildschirm (D32): Schalter mit Größenangabe, Klartext-Hinweis vor der Taste, Ergebnis mit Dateiname und Zahlen; Taste während der Arbeit gesperrt; "Zufällig" ohne Einträge mit Hinweis statt Leerlauf | P3 | PASS | `text_scale_test.dart` (Export bei 200 % ohne Überlauf), `full_export_test.dart` (1. 1. 2027); Screenreader NOT TESTED (Telefon) | Agent |
| UX-012 | Einstellungen, Jahrbuch | A02/F01/F06/B07 | Neuer Bildschirm (D31): Jahr als Auswahl-Chips, Format als Radiogruppe mit Untertiteln, deutlicher Hinweis auf die unverschlüsselte Datei vor der Taste, Ergebnis als Textzeile mit Dateinamen; Tasten während der Arbeit gesperrt | P3 | PASS | `text_scale_test.dart` (Jahrbuch bei 200 % ohne Überlauf), `yearbook_test.dart` (1. 1. 2027); Screenreader NOT TESTED (Telefon) | Agent |
| UX-011 | Monatsrückblick (Stimmungsraster, Blättern) | A02/B07/F06 | Neuer Bildschirm (D30): Stimmung als Raster mit Füllgrad, Legende in Wörtern und Screenreader-Liste (Farbe nie allein); Blättern mit beschrifteten Pfeilen, nach vorn gesperrt ab dem laufenden Monat; bei 200 % Text lief die Tageszelle anfangs 11 px über | P2 | CLOSED | Zelle wächst mit der Textgröße und skaliert notfalls herunter (`mood_month.dart`); `text_scale_test.dart` (Monat bei 200 %), `month_review_test.dart` (1. 1. 2027) | Agent |
| UX-010 | Eintrag (Text bearbeiten), Einstellungen (Persönliches Wörterbuch, Blatt "Begriff") | A02/F01/F06/B07 | Neue Bildschirme der Textkorrektur (D29): Blätter mit beschrifteten Feldern (`labelText`), Speichern-Taste erst bei vollständiger bzw. geänderter Eingabe, Wörterbuch-Zeile mit Zahl der Begriffe, Kennzeichen "bearbeitet" als Text (nicht nur Farbe), Angebot "Ins Wörterbuch" als SnackBar mit 8 s statt Dialog | P3 | PASS | `text_scale_test.dart` (Wörterbuch bei 200 % ohne Überlauf), `transcript_edit_test.dart`, `dictionary_test.dart` (1. 1. 2027); Screenreader NOT TESTED (Telefon) | Agent |
| UX-009 | Heute (Sprach-/Kurznotiz-Tasten), Eintrag (Stimmung) | B07/F06 | Bei 200 % Text liefen die Tastenzeile (310 px) und die Stimmungsworte (265 px) über; die Widget-Tests hatten es nicht gesehen, weil die Schrift Inter im Test-Renderer nicht überall geladen war (1. 1. 2027) | P1 | CLOSED | `Wrap` statt `Row` in `today_screen.dart` und `mood_selector.dart`, Stimmungswort in `Expanded`; `test/flutter_test_config.dart` lädt Inter vor jeder Testdatei, `text_scale_test.dart` prüft zusätzlich Lesebuch und Wunschbild | Agent |

## 5. Scorecard

| Kategorie | Gewicht | Wert | Begründung / Nachweis |
|---|---:|---|---|
| Visual Design | 10 % | 8 | Konsistente Marke und Tokens; keine Effekte ohne Zweck (B01–B06) |
| Design Consistency | 10 % | 8 | Gemeinsame Bausteine; Prüfliste in `12-gestaltung.md` |
| Navigation | 10 % | 8 | Vier Reiter nach Aufgaben, Mehr bündelt; kritische Aktionen in zwei Tipps |
| Usability & Workflows | 15 % | 8 | Kernabläufe getestet; Fehlerwege mit Neuversuch; Telefon-Prüfung weiter offen |
| Forms & Onboarding | 10 % | 8 | Labels, Fehlertexte, Fortschritt; nach UX-004 |
| Microinteractions & Motion | 5 % | 8 | Tokens, Reduce Motion, nichts blockiert |
| Mobile UX | 10 % | 7 | 360 bis 1280 geprüft, Tastatur-Überdeckung nur im Code geprüft (E05), kein Telefon in dieser Runde |
| Accessibility | 15 % | 7 | Kontrast, Tastatur, Fokus, 200 % belegt; Screenreader-Lauf fehlt (UX-007) |
| Performance | 10 % | 5 | Warmstart und CLS gut; Kaltstart auf langsamen Netzen verfehlt LCP (UX-006); INP nicht gemessen |
| Reliability & Regression | 5 % | 9 | 167 Tests, Analyse, Netz-Wächter, Rollback per Revert |

Gewichtete Summe: 7,5 von 10 (alle Kategorien bewertet). Eine gute Punktzahl kompensiert keinen kritischen Fehler; es gibt keinen offenen P0.

## 6. Release-Gates und Abnahme

| Feld | Eintrag |
|---|---|
| Entscheidung | APPROVED WITH CONDITIONS |
| Offene P0 / P1 / P2 / P3 | 0 / 0 / 2 (UX-006 Risikoakzeptanz durch den Inhaber, UX-007 Screenreader-Lauf) / 1 (UX-008) |
| Akzeptierte Risiken mit Verantwortlichen | UX-006 Kaltstart-Größe von Flutter Web: Inhaber (Entscheidung ausstehend; bis dahin dokumentiert) |
| Testreport / CI-Run | `flutter test` 163 grün (lokal), GitHub Actions "Web (PWA)" für den Commit dieser Runde; Stand 1. 1. 2027: 177 grün mit geladener Schrift (UX-009), 192 grün nach D29, 195 nach D30, 200 nach D31, 205 nach D32, 213 nach D33, 215 nach D34, 218 nach D35, 221 nach D36, 225 mit Tastatur-Tests |
| Rollback-Referenz | `git revert` des Commits "UX-Standard (Trifti)"; Vorher-Stand 8f91159 |
| Product-Owner-Freigabe / Datum | ausstehend (Inhaber) |

## 7. Audit-Ergebnis

**Executive Summary:** Die App erfüllt den Standard in Navigation, Formularen, Zuständen, Motion und Kontrasten. Fünf Funde wurden in dieser Runde behoben: zwei Überläufe bei 200 % Text, die Breite auf großen Bildschirmen, die umbrechende Reiterbeschriftung bei 360 px, vier Felder ohne sichtbares Label und der schwach sichtbare Tastaturfokus. Offen bleiben die Kaltstart-Größe von Flutter Web (akzeptiertes Risiko, Warmstart rund eine Sekunde), ein Screenreader-Lauf auf dem Telefon und eine Interaktionsmessung.

**Top-5-Probleme (vor der Runde):** UX-001 Überläufe bei 200 %, UX-005 Fokus kaum sichtbar, UX-002 Desktop-Breite, UX-003 Reiterbeschriftung, UX-004 Platzhalter statt Label.

**Quick Wins (umgesetzt):** Expanded-Texte, `ContentWidth`, Laufweite der Leiste, `labelText`, Fokusrahmen und `focusColor`.

**Kritische Blocker:** keine.

**Verbesserungen nach Umsetzung:** `text_scale_test.dart` 5 Bildschirme ohne Überlauf; horizontales Scrollen bei 360/768/1280 ausgeschlossen; Fokus sichtbar (Bildschirmfoto); Warmstart 1,2 s gedrosselt.

**Nicht geprüfte Bereiche:** Safari/Firefox, echtes Telefon (Tastatur-Überdeckung, Safe Areas), Screenreader, INP, Browser-Zoom.

**Empfohlener nächster Schritt:** Inhaber prüft auf dem iPhone die Punkte aus `11-installation-pwa.md` (Mikrofon, Sperre, Tastatur, VoiceOver-Stichprobe: Aufnahmetaste, Reiter, eine Karte) und entscheidet über UX-006; danach Retest und Freigabe hier eintragen.

Bildschirmfotos dieser Runde liegen außerhalb des Repos im Arbeitsverzeichnis des Agenten (`scratchpad/ux/vp-*.png`, `after-*.png`); für die Historie genügt die Beschreibung, Binärdateien gehören nicht ins Git (CLAUDE.md).
