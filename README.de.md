# Heli – Anzeige für Helis (FrSky Ethos)

🇬🇧 [English](README.md) · Dokumentation: [Wiki (Deutsch)](wiki/de/Installation.md) · [Wiki (English)](wiki/en/Installation.md)

Dieses Projekt ist Open Source und kostenlos. Wenn es dir gefällt, kannst du es mit einer Spende unterstützen:

<a href="https://paypal.me/RaphaelHunziker"><img src=".github/paypal-spenden.png" alt="Spenden mit PayPal" width="200"></a>

> **Archiviert. Der Nachfolger ist [Lua Studio](https://github.com/Raffi1202/lua-studio)**: ein Programm für Windows und Mac und ein Widget für Electric, Heli, Jet, Glider, DLG und Gas Engine. Download: [neuester Release](https://github.com/Raffi1202/lua-studio/releases/latest). Die letzte Version dieses Widgets bleibt zum Herunterladen da und läuft weiter, wird aber nicht mehr weiterentwickelt. Das frühere PC-Programm «Lua-Studio» (bis 0.18), das in dieser Dokumentation vorkommt, gibt es nicht mehr. Seine Layouts laufen mit diesem Widget weiter, das neue Lua Studio kann sie nicht öffnen.

Lua-Widget für FrSky-Sender mit Ethos (ab 26.1) und Farbdisplay, für **jeden Heli mit Telemetrie** (jedes Flybarless-System
oder jeder Regler, der Telemetrie sendet, oder FrSky-Sensoren). Es zeigt die Telemetrie im Vollbild oder kompakt mit den Ethos-Leisten, den Governor mit SCHARF/SICHER (wenn das Flybarless-System ihn als Telemetrie sendet), überwacht fünf Werte in zwei
Stufen, sagt Drehzahl und «Autorotation» an und führt eine Flugliste. Anzeige, Menü und Ansagen deutsch und englisch.

**Neu in 1.21.0:** Einheitliche Linie aller Ethos-Luas: Seite 1 im Raster mit Ringen und Kacheln (Governor-Kachel mit SCHARF/SICHER wie im Kopf), neue Seite 2 «Elektrik» mit allen Zellen, BEC und Empfang, Seite 3 «Flüge» mit den Werten des gewählten Flugs und Knöpfen; nach dem Flug ist der beendete Flug gewählt. Seitenzähler antippen oder Drehrad wechselt die Seite. Menü in der gemeinsamen Ordnung; keine Einstellung fällt weg, Einstellungen und Studio-Dateien bleiben gültig. Gespeichert wird wie in allen anderen Luas (Zahlen, Kanäle und Schalter in der Datei des Modells unter `daten/`, Sensoren im Widget). Wird ein Modell in Ethos kopiert, kommen die Sensoren mit, Zahlen, Kanäle und Schalter nicht (die Modelldatei gehört zum Original). Zurück auf 1.20.0 gelten dort die Werkseinstellungen.

**Neu in 1.20.0:** Kopfleiste wählbar: Menü «Anzeige und Flugzähler» › «Kopfleiste Pille 1–3» und «Kopfleiste Feld 1–3» (ab Werk Zustand · Governor · Motor | VFR · Senderakku). Einstellungen bleiben.

**Neu in 1.19.0:** Bauart 1 wie Glider: oben eine Statusleiste mit Pillen (OK/WARNUNG/ALARM, Flugmodus, SCHARF/SICHER), rechts Modellname, Empfang und Seitenzähler «Seite 1/2» (antippen = andere Seite); bei Warnung oder Alarm darunter eine eigene Meldezeile mit dem Grund (orange bzw. rot). Kompaktansicht mit der Leiste wie Glider. Rundinstrumente, Balken und Kacheln bleiben. Flugliste wird sicher gespeichert (erst in eine neue Datei, dann umbenannt), ein Abbruch beim Speichern verliert nichts mehr. Menü: «Wie Sender» statt «Wie Funke».

**Neu in 1.18.0:** Einheitliches Erscheinungsbild: Farben wie Ethos 26.2 in Hell und Dunkel (kein Blau und Gelb mehr, Akzentfarbe orange-gelb bzw. orange, Max/Min-Texte und Überschriften grau, Schrift auf Grün/Orange schwarz); «TIEF» heisst «MIN», «U/MIN» heisst «U/min»; Werte mit Leerzeichen vor der Einheit, Tausendertrennung mit Apostroph ab 10'000; bei Alarm steht im roten Kopf der Grund (z. B. «ALARM ZELLE»), betroffene Kachel rot umrandet; Menü neu geordnet (Drehzahlansage nach «Flüge ohne Berührung», Sprache vor Design). Gespeicherte Einstellungen bleiben.

**Neu in 1.14.0:** Studio-Layout wird immer gefunden: Suche in `SCRIPTS:/studio/`, `SD:/scripts/studio/` und `RADIO:/scripts/studio/`; passt der Dateiname nicht zum Modell, im Widget-Menü unter «Studio-Layout» die Datei wählen (die Wahl gewinnt). Passt keine Ansicht genau zur Fenstergrösse, wird die mit dem ähnlichsten Seitenverhältnis umgerechnet (5 s Hinweis «Studio: Ansicht 800x480 angepasst»); der Schmuck fällt in einer umgerechneten Ansicht weg, zu kleine Plätze werden Zahl oder entfallen. Kaputte Datei oder fehlende Ansicht: Hinweiszeile unten.

**Neu in 1.13.0:** **Umbenannt von «Heli RF» (`helirf`), nicht rückwärtskompatibel:** In vorhandenen Modellen das Widget neu auswählen (die Einstellungen beginnen mit den Werkswerten); Studio-Dateien in `<Kennung>.heli.lua` umbenennen oder mit Lua-Studio neu übertragen. Eine alte `<Kennung>.helirf.lua` wird noch gelesen, mit dem Hinweis «old studio file found, please re-transfer» im Log. Flugzähler und Flugliste übernimmt Heli automatisch aus `scripts/helirf/daten/` (nur lesen, nie löschen); den alten Ordner darum stehen lassen, bis jedes Modell einmal benutzt wurde. Wird im Modell nur der Widget-Schlüssel von `helirf` auf `heli` umgestellt statt das Widget neu zu wählen, bleiben auch alle Einstellungen.

**Neu in 1.12.0:** Je Alarm die Einstellung **«Auch bei Motor aus»** (ab Werk ein, auch in Lua-Studio wählbar): Ohne
Haken schweigt der Alarm, solange der Motorschalter auf «aus» steht; die Anzeige bleibt orange/rot. Nach einem
Modellwechsel gibt Heli seinen Lua-Speicher fast ganz frei.

**Neu in 1.11.0:** Lua-Studio-Format 2. Studio-Dateien konnten Symbole in den Kästchen, eine fette Einheit und
Schmuck bringen; Lua-Studio bot dazu die Vorlagen «Heutiges Aussehen» und «Mit Symbolen» (Symbole und fette Einheit
ab 1.15.0 entfernt, Schmuck aus Texten, Linien und Rahmen bleibt). Format-1-Dateien gelten weiter. **Ohne Studio-Datei läuft alles wie in 1.10.1.**

**Neu in 1.10.0:** Lua-Studio-Format v1. Mit dem PC-Programm Lua-Studio gestaltest du die Anzeige je Modell frei
(bis 16 Kästchen je Ansicht mit Zahl, Ring, Balken, Verlauf oder Status), passt Werte an und setzt Einstellungen und
Grenzwerte. Dafür liegt je Modell eine Studio-Datei auf dem Sender. **Ohne diese Datei läuft alles wie in 1.9.1.**

**Version 1.21.0** · stabile Version · Lizenz GPL-3.0

![Heli auf 800 × 480, Design dunkel](docs/bilder-simulator/Heli%20-%20Sim%20800x480%2004%20Normal.png)

![Heli, Design hell](docs/bilder-simulator/Heli%20-%20Sim%20800x480%2040%20Design%20Hell.png)

![Heli bei einem Alarm](docs/bilder-simulator/Heli%20-%20Sim%20800x480%2006%20Alarm.png)

## Schnellstart in 5 Schritten

1. Unter **Releases** (rechts auf der Repo-Seite) die Datei `Heli-1.21.0-share.zip` herunterladen und
   entpacken. Das Paket `Heli-1.21.0.zip` darin **nicht** entpacken.
2. Sender einschalten, per USB anschliessen, am Sender **Ethos Suite** wählen, die FrSky Suite öffnen.
3. Suite › **Lua-Bibliothek** › **Von lokaler ZIP installieren** › `Heli-1.21.0.zip` › **Skripte installieren**.
   Danach Sender trennen und neu starten.
4. Am Sender: Bildschirme › **+** › Layout **Vollbild** › ins Feld tippen › Widget **Heli**.
5. Heli einschalten, im Widget-Menü in der Zeile «Sensoren automatisch suchen» auf **Suchen** tippen, die Zuordnung kontrollieren und unter
   **Akku** Zellen, Kapazität und Akkutyp einstellen.

Alles Weitere: **Anleitung** [`docs/Heli - Anleitung.pdf`](docs/Heli%20-%20Anleitung.pdf) (englisch:
[`docs/Heli - Manual.pdf`](docs/Heli%20-%20Manual.pdf)).
Fehler und Wünsche: **Issues › New issue** (Vorlagen «Fehler / Bug» und «Wunsch / Idee»).

**Installation aus dem Quellcode:** Ordner `src/heli` aus diesem Repository auf die SD-Karte der Funke nach `scripts/heli` kopieren, Funke neu starten und das Widget **Heli** wählen.

**Empfang:** Die Suche nimmt zuerst VFR (0xF010), dann RX VFR (0xF011), sonst RSSI. Die Anzeige ist VFR in %, ohne VFR der RSSI in dB (das Menüfeld heisst «Empfang (VFR)»). Beim Einrichten und bei «Suchen» nimmt Heli VFR statt eines von der Suche gesetzten RSSI; im Betrieb wechselt die Quelle nie (die automatische Suche füllt nur leere Felder). Eine von Hand im Menü gewählte Quelle bleibt immer. Wird ein Sensor in Ethos gelöscht, gilt er sofort als «kein Wert» (kein Alarm, keine Ansage) und Heli leert das Feld (Anzeige grauer Strich, Menü «---», MAX/MIN zurückgesetzt); «Suchen» oder die Suche füllt es wieder. Die automatische Suche läuft nur einige Minuten, danach hilft «Suchen». Ein Empfangssensor mit AppID 0xF010/0xF011 zeigt immer «VFR … %»; Werte ausserhalb 0 … 100 % erscheinen als Strich.

## Tests

Tests, Simulator-Treiber und Aufrufe: [test/LIESMICH.md](test/LIESMICH.md).

## Sender

| Display | Sender |
|---|---|
| 800 × 480, Berührung | X20, X20S, X20HD, X20 Pro, X20R, X20RS, X18R, X18RS |
| 640 × 360, ohne Berührung | Twin X14, X14S |
| 480 × 320, Berührung | X18, X18S, X18SE, Twin X Lite, Twin X Lite S |
| 480 × 272, ohne Berührung | X10, X10S, X10 Express, X12S (mit Ethos) |

Ein Paket für alle Sender: Das Widget misst die Fenstergrösse selbst. Ohne Berührung geht alles mit dem Drehrad und
über das Menü des Widgets (Gruppe «Flüge ohne Berührung»).

## Bekannte Grenzen

- Layout **Vollbild** oder ein Feld mit Kopf- und Fussleiste; in kleineren Zonen steht «Feld zu klein».
- Speicher: rund 90 KB Lua-Speicher. Mit sehr vielen anderen Lua-Widgets kann der
  Lua-Speicher knapp werden.
- Mit SD-Karte lädt Ethos die Skripte von dort, wo es am Sender eingestellt ist (z. B. nur `SD:/scripts`).
  Die Suite installiert an den richtigen Ort; von Hand im Zweifel nach `SD:/scripts/heli` kopieren.
- Die Alarme sind eine Hilfe und ersetzen nicht die eigene Kontrolle von Akku und Temperatur.

## Was es kann

- **Anzeige (Seite 1):** vier Tachos (Akku %, Drehzahl, Strom, Reglertemperatur; Bogen 270°, unten offen), darunter
  MAX = höchster gemessener Wert mit diesem Akku. Feld Governor (wenn das Flybarless-System ihn sendet) mit SCHARF/SICHER und Flugzähler. Kompaktansicht im Layout mit Leisten. Flugmodus (aus Ethos), BEC-Spannung,
  Zellenspannung (je mit MIN = tiefster Wert), verbrauchte mAh mit Knopf zum Zurücksetzen.
- **Überwachung in zwei Stufen** für Reglertemperatur, Akku %, Zellenspannung, BEC-Spannung, Verbrauch:
  gut = grün, erste Schwelle = orange (nur Anzeige), zweite Schwelle = rot mit Umrandung, Warnton, Vibration und
  Ansage («Reglertemperatur, 85 Grad Celsius»). Je Überwachung Ein/Aus, zwei Schwellen, Wiederholzeit.
- **Drehzahlansage** bei Gas auf −25 % oder tiefer, **Ansage «Autorotation»** nach Motor aus per Schalter, bis der
  Rotor steht.
- **Akku in %:** eigener Sensor, sonst Startwert aus der Ruhespannung (Kennlinie für LiPo, LiHV oder Li-Ion) und Herunterzählen mit den mAh.
- **Elektrik (Seite 2):** Flugakku mit jeder Zelle (Δ und MIN), BEC mit MIN, Empfang.
- **Flüge (Seite 3):** Liste der letzten 20 Flüge, Werte des gewählten Flugs, einzelne Flüge oder die ganze Liste
  löschen. Flug-Erkennung per Motorschalter (mit Rückfrage «Flug beendet?» und Pause) oder nach Drehzahl.
- **Sprache:** Deutsch oder Englisch, ab Werk wie der Sender.
- **Lua-Studio (neu in 1.10.0):** Liegt auf dem Sender die Datei `scripts/studio/<Kennung>.heli.lua` (Kennung =
  Modellname, nur A–Z, a–z und 0–9, alles andere wird `_`), liest Heli sie beim Laden des Modells. Sie bringt eigene
  Ansichten (Vollbild bzw. Kompaktansicht, je Ansicht genau eine Fenstergrösse, bis 16 Plätze, höchstens 2 Kurven),
  Wert-Anpassungen (Faktor, Versatz, Einheit, Stellen, Name), Einstellungen und Grenzwerte, auch für weitere Sensoren
  und Kanäle (Ton und Vibration, ohne Ansage). Fehlt ein Grenzwert in der Datei, gilt die Werkgrenze. Änderungen im
  Widget-Menü schreibt Heli dann in `….heli.funke.lua`; die Studio-Datei bleibt unverändert. Menüzeile
  «Studio-Datei» mit Zustand und **Zurück** («Zurück auf Studio-Stand», ohne Datei «Zurück auf Standard»). Eine kaputte
  oder zu neue Datei ergibt die eingebaute Anzeige und einen Hinweis. Für Lua-Studio schreibt Heli zusätzlich
  `….heli.info.json` (Sensorliste, Fenstergrössen).
- **Ab 1.15.0 entfernt:** Symbole (Plätze und Schmuck) werden still überlesen, die Einheit steht klein am Wert; der Rest dieses Absatzes beschreibt 1.11.0–1.14.4.
- **Lua-Studio-Format 2 (neu in 1.11.0):** je Ansicht bis 24 Schmuck-Elemente (Text, Linie, Rahmen). Bis 1.14.4 gab
  es zusätzlich Symbole (`symbol`, `symbolPx`, Masken in `scripts/studio/symbole/`) und eine fette Einheit; seit 1.17.4
  werden sie still überlesen. `werte`,
  `grenzen` und `einstellungen` gelten bis je 48 Einträge, weitere werden mit Hinweis verworfen. Symbole und Schmuck
  ändern keine Grenze, keine Ansage und keinen Alarm. Format-1-Dateien gelten weiter.

## Wo liegt was

| Inhalt | Ort |
|---|---|
| Anleitung (PDF deutsch / englisch) | `docs/Heli - Anleitung.pdf`, `docs/Heli - Manual.pdf` |
| Skript, 1:1 so wie es auf den Sender kommt | `src/heli/` |
| Versionen | `CHANGELOG.md` |
| Vorlagen für Fehlermeldungen und Wünsche | `.github/ISSUE_TEMPLATE/` |
| Bilder aus dem Ethos-Simulator | `docs/bilder-simulator/` |
| Quellen der Anleitungen (HTML) | `docs/anleitung/` |
| Texte aller Sprachansagen | `docs/Sprachansagen.md` |
| Beschreibung für Lua-Studio (Werte, Einstellungen, Standard-Ansichten, Werkgrenzen) | `studio/beschreibung.json` |
| Studio-Testdateien (gültig, kaputt, zu neu, Grenzen-Fälle) | `test/studio/` |
| Testdateien Lua-Studio-Format 2 (Symbole, Schmuck, volle Datei) | `test/format2/` |
| Zeichnung des Heli-Bilds (Entwurf) | `docs/konzept/` |
| Demo-Makro für den Simulator der FrSky Suite | `tools/suite-demo/` |
| Pakete (entstehen mit `paket.py`, nicht im Repo, sondern im Release) | `dist/` |

## Lizenz

GPL-3.0, siehe [LICENSE](LICENSE).

## Weitere Projekte

| Projekt | Wozu |
|---|---|
| [Elektro](https://github.com/Raffi1202/elektro-lua) | Ethos-Widget für Elektromodelle |
| [Jet](https://github.com/Raffi1202/jet-lua) | Ethos-Widget für Turbinen (mehrere ECU-Hersteller) |
| [Segler](https://github.com/Raffi1202/segler-lua) | Ethos-Widget für Segler (Vario, Thermik) |
| [Motoren ECU / Vergaser](https://github.com/Raffi1202/motoren-lua) | Ethos-Widgets für Verbrennungsmotoren |
| [Lua Studio](https://github.com/Raffi1202/lua-studio) | Nachfolger dieses Widgets (Windows/Mac) |
