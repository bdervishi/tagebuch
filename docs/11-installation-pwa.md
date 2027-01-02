# Installation der Web-App auf dem Smartphone

Stand: 27. Oktober 2026

Die App wird als installierbare Web-App (PWA) ausgeliefert. Nach der Installation läuft sie ohne Internet; alle Daten bleiben im Browser-Speicher des Geräts (Entscheidung D16, Details in `10-pwa.md`).

## Adresse

Nach der Veröffentlichung über GitHub Pages: `https://bdervishi.github.io/tagebuch/` (Projektseite des Repositories). Voraussetzung einmalig im Repository: Settings, Pages, "Source" auf "GitHub Actions"; der Workflow `.github/workflows/web.yml` veröffentlicht den Standardzweig.

## iPhone (Safari, iOS 17 oder neuer)

1. Adresse in Safari öffnen (nicht in einem anderen Browser: nur Safari kann auf iOS installieren).
2. Teilen-Symbol tippen, "Zum Home-Bildschirm", "Hinzufügen".
3. Die App vom Home-Bildschirm starten. Erst die installierte App benutzen: Nur so sind die Daten vor der Sieben-Tage-Löschung des Safari-Speichers geschützt.
4. Beim ersten Aufnehmen die Mikrofonfreigabe erteilen. Die Abfrage erscheint direkt nach dem Tipp auf die Aufnahmetaste (Safari verlangt das innerhalb der Geste; die App fragt deshalb sofort). Wurde sie abgelehnt: Einstellungen, Apps, Tagebuch (oder Safari), Mikrofon erlauben; in der App auf "Erneut versuchen" tippen. Die installierte App fragt bei jedem Start neu.

Bekannte Grenzen auf iOS: Aufnahme nur, solange die App im Vordergrund ist (Bildschirm an); keine Benachrichtigung zur Erinnerungszeit (stattdessen Kalendereintrag aus den Einstellungen: Google Kalender, Outlook oder Kalenderdatei für Apple Kalender); Daten verschwinden, wenn die App vom Home-Bildschirm entfernt oder "Website-Daten löschen" ausgeführt wird. Deshalb regelmäßig ein Backup erstellen.

## Android (Chrome, Android 12 oder neuer)

1. Adresse in Chrome öffnen.
2. Menü (drei Punkte), "App installieren" oder "Zum Startbildschirm hinzufügen".
3. App vom Startbildschirm starten, Mikrofon freigeben.
4. In den Einstellungen der App den Speicherstatus prüfen: "dauerhaft" sollte angezeigt werden; sonst in den Chrome-Einstellungen der Website "Speicher" erlauben.
5. Schnellaktionen: App-Symbol lange drücken, dann "Aufnehmen", "Sprachnotiz", "Kurznotiz" oder "Schreiben" wählen; die App startet direkt dort (Sprachnotiz: Aufnahme ohne Impulse; Kurznotiz: Blatt mit einem Textfeld, D22). Ein echtes Homescreen-Widget gibt es erst mit der Store-App (`09-roadmap.md`, Phase 8).
6. Untere Leiste: vier Reiter Heute, Kalender, Mehr (Wege, Lesebuch, Bewegung, Zitate, Woche, Backup) und Einstellungen; der Wechsel ist ohne Animation.

## Bewegungspausen

Wer über den Tag an kleine Pausen erinnert werden will (Entscheidung D24), schaltet sie in den Einstellungen unter "Bewegung" ein und wählt bis zu drei Zeiten mit Wochentagen. Eine Benachrichtigung gibt es in der Web-App nicht; stattdessen "Bewegungspausen in den Kalender": je Pause ein Termin für Google Kalender (mit Wochentagen) oder Outlook, oder eine Kalenderdatei mit allen Pausen für Apple Kalender. Beim Öffnen der App ab der Pausenzeit zeigt "Heute" die Karte "Zeit für Bewegung" mit drei Übungen; ein Tipp notiert die Übung mit Uhrzeit in deinem Tag. Übungen und eigene Übungen stehen unter "Mehr", Zeile "Bewegung". Bei Schmerzen abbrechen; bei Beschwerden ärztlichen Rat einholen.

## Bücher als EPUB lesen

Im Lesebuch (Reiter "Mehr") lädt "EPUB laden" ein Buch aus den Dateien des Telefons (Entscheidung D25). Die Datei wird verschlüsselt in der App abgelegt und nie im Klartext gespeichert; sie verlässt das Gerät nicht. Kopiergeschützte Bücher (Adobe-DRM, LCP) lassen sich nicht öffnen, die App sagt das und speichert nichts; Dateien über 50 MB ebenso. Im Reader wechselt Wischen das Kapitel, ein Tipp in die Mitte blendet die Leiste ein und aus, "Inhalt" springt zu Kapiteln, "Darstellung" stellt Schriftgröße, Zeilenabstand und Farben (hell, dunkel, sepia). Text lange drücken markiert ihn; "Passage festhalten" legt eine Passage mit Anker an (im Buch hinterlegt), "Als Zitat merken" ein eigenes Zitat. Speicher: Jedes Buch wiegt meist einige Megabyte und wandert mit dem Backup; der Backup-Bildschirm nennt die Summe. PDF folgt in einer späteren Runde.

Unter "Mitgebracht" liegen gemeinfreie Bücher, die die App schon enthält (zum Start Nietzsches "Also sprach Zarathustra"). "In den Reader laden" legt das Buch wie ein geladenes EPUB verschlüsselt im Lesebuch ab, auch ohne Internet; danach steht dort "Lesen". Geschützte Bücher (etwa aus dem Buchhandel) lädst du als eigene EPUB-Datei über "EPUB laden".

## Wunschbild

Unter "Mehr", Zeile "Wunschbild", schaltest du die tägliche Sitzung ein (Entscheidung D28). Schreib bis zu drei Wunschbilder in der Gegenwart, wähle Uhrzeit und Dauer (3, 5 oder 10 Minuten) und lege den Termin über "In den Kalender" an; die Datei enthält nur Titel und Uhrzeit. Zur Uhrzeit erscheint auf "Heute" die Karte "Dein Wunschbild"; ein Tipp auf den Namen startet die Sitzung: ankommen, hinabzählen, das Bild Satz für Satz erleben, verankern, zurück. Am Ende steht die Sitzung mit Uhrzeit in deinem Tag. Dreizehn Tage lang zeigt der Bildschirm je eine Lektion mit einer kleinen Aufgabe. Die Morgen-Minute (eigener Schalter, Standard 7:00) zeigt morgens eine Karte: Wunschbild lesen, sagen, fühlen und ein Schritt, als wäre es schon da; er steht dann in deinem Tag. Mit eingeschaltetem Wunschbild fragt der Abendrückblick als Fünftes, wo du dich heute so verhalten hast, als wäre es schon da. Mit "Stimme aufnehmen" liest du dein Wunschbild einmal selbst vor; in der Sitzung hörst du dann deine eigene Stimme, während die Sätze am Bildschirm stehen. Die Aufnahme bleibt verschlüsselt auf dem Gerät und wandert mit dem Backup. Nicht beim Autofahren; bei psychischen Erkrankungen oder in einer Krise vorher mit einer Fachperson sprechen.

## Gesprochenes als Text

Die App wandelt Aufnahmen auf dem Gerät in Text um (Whisper im Browser, Entscheidung D16 Punkt 4). Dafür lädt sie beim ersten Start mit Internet einmalig das Modell (rund 60 bis 140 MB je Gerät, von derselben Adresse wie die App); "Heute" zeigt dabei die Karte "Spracherkennung wird vorbereitet" mit Fortschritt. Danach läuft alles ohne Internet, auch im Flugmodus. Eine Aufnahme ist sofort gespeichert; ihr Text erscheint im Eintrag und in "Dein Tag", sobald die Erkennung fertig ist (je nach Telefon ein Vielfaches der Aufnahmedauer). Wer die App vorher schließt, verliert nichts: Beim nächsten Start werden Aufnahmen ohne Text nachgeholt. Scheitert das Laden (etwa ohne Netz vor dem ersten Download), steht der Grund auf der Karte und "Erneut versuchen" startet neu; der Eintrag zeigt unter "Kein Text" den Grund und "Erneut transkribieren". Hochdeutsch liefert die besten Ergebnisse (Einstellungen, Transkription, Sprache).

## Woche und Monat

"Woche" (im Kalender und auf "Mehr") zeigt die letzten sieben Tage: Stimmungspunkte, "Gut gelaufen", "Gelernt", erledigte Schritte, Wege, Projekte, Bewegung. "Monat" daneben zeigt einen Kalendermonat zum Blättern: eine Zeile mit Tagen, Minuten und Wörtern, die Stimmung als Raster mit Legende und dieselben Listen. Beides ohne Wertung, Mittelwerte oder Ziele.

## Jahrbuch

Einstellungen, Daten, "Jahrbuch": Ein Kalenderjahr als Buch, nach Monaten und Tagen, mit Stimmung, den Texten der Aufnahmen, Notizen, Projektnotizen und Lesestellen. "Datei speichern" legt `jahrbuch-<Jahr>.html` (im Browser lesen und drucken, auch als PDF) oder `.epub` (E-Reader) in den Download-Ordner; diese Datei ist unverschlüsselt, behandle sie wie ein Papiertagebuch. "Ins Lesebuch legen" erzeugt das Jahrbuch stattdessen verschlüsselt als Buch in der App; nichts verlässt das Gerät.

## Alles exportieren

Einstellungen, Daten, "Alles exportieren": eine ZIP-Datei mit `LIESMICH.txt`, je Tag einer Markdown-Datei, `tagebuch.json` (alle Datensätze ohne Schlüssel) und, wenn gewählt, den Aufnahmen in ihrem Aufnahmeformat (aus dem Browser meist webm). Die Dateien sind unverschlüsselt; zum Wiederherstellen in der App dient das Backup, nicht dieser Export. Im Kalender öffnet "Zufällig" einen beliebigen früheren Eintrag.

## Erinnerungszeit

Liegen deine letzten Aufnahmen deutlich neben der eingestellten Erinnerungszeit, zeigt der Abschnitt Erinnerung einen Vorschlag mit "Übernehmen"; die App ändert die Zeit nie von selbst. Beim Abspielen einer Aufnahme lassen sich Pause und Springen über Sperrbildschirm und Kopfhörer steuern; dort steht nur "Tagebuch", nie ein Inhalt.

## Im Eintrag

"Aufnahme hinzufügen" legt eine weitere Aufnahme zu diesem Tag an, auch für frühere Tage. Hat der Text Absätze, springt ein Tipp auf einen Absatz im Audio dorthin; beim Abspielen ist der laufende Absatz hinterlegt.

## Löschen

Im Eintrag öffnet das Menü oben rechts "Audio dieses Tages löschen" (Text und Notizen bleiben) und "Eintrag löschen" (alles von diesem Tag). Beides fragt nach und ist danach endgültig; ein früheres Backup enthält die Daten weiterhin.

## Text korrigieren

Unter dem Text einer Aufnahme steht "Bearbeiten": Das Blatt zeigt den ganzen Text zum Ändern (die Mikrofontaste der Tastatur diktiert auch hier). Gespeichert wird eine neue Textfassung, gekennzeichnet mit "bearbeitet"; das Audio bleibt unverändert, und "Original wiederherstellen" holt den erkannten Text zurück. Ändert eine Korrektur genau ein Wort, bietet die App an, es ins persönliche Wörterbuch zu übernehmen. "Neu transkribieren" daneben lässt die Erkennung mit einer anderen Sprache noch einmal über die Aufnahme laufen; die alte Fassung bleibt erhalten. In der Suche im Kalender schränken Chips die Treffer ein: mit Audio, bearbeitet, dieses Jahr, Deutsch oder Englisch. Das Wörterbuch (Einstellungen, Spracherkennung, "Persönliches Wörterbuch") ersetzt falsch erkannte Namen und Begriffe in allen neuen Aufnahmen und bei "Erneut transkribieren"; bestehende Texte bleiben, wie sie sind.

## Erkenntnis des Tages auf dem Sperrbildschirm

Unter "Mehr", Zeile "Erkenntnisse", steht jeden Tag ein Gedanke aus einem von achtzehn Büchern (drei Regale: Alltag, Millionär, Milliardär; das Milliardär-Regal am häufigsten; Entscheidung D27), derselbe auch als Karte auf "Heute". Für eine Erinnerung zur festen Uhrzeit tippst du "Täglich erinnern", wählst die Uhrzeit und erzeugst die Kalenderdatei: ein Termin je Tag für ein Jahr, der Titel ist die Erkenntnis des Tages, so steht sie zur Uhrzeit auf dem Sperrbildschirm. iPhone: Datei in der Dateien-App öffnen, "Alle hinzufügen" in Apple Kalender (am besten in einen eigenen Kalender "Erkenntnisse", dann lässt sich alles mit einem Tipp wieder entfernen). Android: Datei mit der Kalender-App des Telefons öffnen oder am Computer in Google Kalender importieren (Einstellungen, Importieren). Die Datei enthält nur die Sätze der Sammlung mit Buch und Autor, nie etwas aus deinem Tagebuch. Eine echte Benachrichtigung ohne Kalender kommt mit den Store-Apps.

## Projekte

Woran du länger arbeitest, bekommt unter "Mehr" eine Zeile "Projekte" (Entscheidung D26). Je Projekt hältst du mit "Heute festhalten" in zwei Sätzen fest, was du gemacht hast und was gut lief; beides landet als Notiz im Eintrag des Tages und erscheint in "Dein Tag", im Wochenrückblick und in der Suche. Das Projekt zeigt seinen Verlauf nach Tagen; ein Tipp auf einen Tag öffnet den Eintrag, wo du die Notizen wie alle anderen bearbeitest. Zur Seite legen lässt sich ein Projekt jederzeit; Löschen entfernt nur die Klammer, die Notizen bleiben im Tagebuch.

## Nach der Installation prüfen

1. Eine kurze Aufnahme machen, App schließen, neu öffnen: Der Eintrag muss da sein.
2. Wiedergabe funktioniert, auch nach einem Neustart des Telefons.
3. Flugmodus einschalten, App öffnen, aufnehmen, abspielen: Alles muss ohne Netz gehen.
   Spracherkennung dabei: Beim ersten Start mit Netz die Karte "Spracherkennung wird vorbereitet" bis zum Ende laden lassen (die Einstellungen zeigen danach "Bereit · WebGPU" oder "Bereit · WebAssembly"); dann im Flugmodus einen Satz aufnehmen: Der Text muss im Eintrag erscheinen, ohne Platzhalter. App während "Transkription läuft …" schließen und neu öffnen: Der Text muss nachgeholt werden.
4. Backup erstellen (Reiter "Mehr", Zeile "Backup und Gerätewechsel", oder Einstellungen, Daten), Datei sicher ablegen (z. B. in der Dateien-App), einmal probeweise wiederherstellen; die Zusammenfassung muss alle Arten nennen (Tage, Aufnahmen, Transkripte, Notizen, Wege, Etappen, Bücher, Passagen, Einstellungen). Die Zeile auf "Mehr" zeigt danach das Datum des Backups. Mit einem geladenen EPUB: Nach dem Wiederherstellen muss das Buch "Lesen" anbieten und sich öffnen lassen.
5. App-Sperre (Einstellungen, Schutz) einschalten, App in den Hintergrund legen, nach der gewählten Zeit zurückkehren: Der Sperrbildschirm muss erscheinen, und beim Wechsel darf der App-Switcher keine Inhalte zeigen. Dabei die Dauer der PIN-Prüfung beobachten (Ziel: höchstens rund eine Sekunde; Messwert in D23 nachtragen).
6. Ein EPUB laden, Kapitel wischen, Text lange drücken und als Passage festhalten, App schließen und neu öffnen: Das Buch muss an derselben Stelle weitergehen ("Weiterlesen"), die Markierung hinterlegt bleiben; Bilder im Buch müssen erscheinen. Mit Systemschrift 200 % prüfen, dass Leiste und Text lesbar bleiben.
7. Barrierefreiheit (UX-Audit, `14-ux-audit.md` Fund UX-007): VoiceOver (iPhone) oder TalkBack (Android) einschalten und drei Dinge prüfen: Die Aufnahmetaste wird als Taste "Aufnahme starten" vorgelesen, die vier Reiter mit Namen, eine Karte auf "Mehr" mit Titel und Zustand; die Bildschirmtastatur darf beim Schreiben kein Feld und keine Taste verdecken. Ergebnis im Audit eintragen.

## App-Sperre: PIN merken

Die App-Sperre schützt davor, dass jemand mit dem entsperrten Telefon mitliest; sie ersetzt keine Biometrie und bindet den Schlüssel nicht (Entscheidung D23). Den PIN gut merken: Es gibt keinen Weg, ihn zurückzusetzen, und absichtlich keine Hintertür. Wer ihn vergisst, kann die App nur zurücksetzen (alle Daten auf dem Gerät werden gelöscht) und danach das Backup mit Passphrase wiederherstellen. Deshalb gehört zur eingeschalteten Sperre ein aktuelles Backup.

## Aktualisierungen

Der Service Worker lädt neue Versionen beim nächsten Start mit Internet im Hintergrund. Sobald sie bereitliegt, zeigt "Heute" oben die Karte "Neue Version bereit"; ein Tipp auf "Neu laden" übernimmt sie sofort, sonst gilt sie ab dem nächsten Start. Daten bleiben bei Updates erhalten.

## Selbst hosten

Wer GitHub Pages nicht nutzen will: `tool/build_web.sh /` und den Inhalt von `app/build/web/` auf einen beliebigen statischen Webserver mit HTTPS legen (HTTPS ist für Mikrofon und Service Worker Pflicht). Der Server braucht keine Konfiguration; er darf keine Protokolle mit personenbezogenen Daten führen, wenn das Datenschutzversprechen gelten soll.
