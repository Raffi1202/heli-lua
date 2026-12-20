🇬🇧 [English](../en/Display.md) · 🇩🇪 [Deutsch](../de/Anzeige.md)

# Anzeige

![Vollbild](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2004%20Normal.png)

Heli hat drei Seiten: 1 Anzeige, 2 Elektrik, 3 Flüge. Seite wechseln: links/rechts wischen, den Seitenzähler oben rechts antippen (nur Vollbild) oder das Drehrad drehen (rechts 1 → 2 → 3, links zurück).

Seite 1 (ab 1.21.0 im gemeinsamen Raster aller Luas): oben die Statusleiste mit wählbaren Pillen und Feldern (ab Werk Zustand, Governor, SCHARF/SICHER, rechts VFR, Senderakku) und dem Seitenzähler, darunter bei Warnung oder Alarm die Meldezeile mit dem Grund. Vier Ringe für Akku %, Drehzahl, Strom und Reglertemperatur (jeweils MAX = höchster Wert mit diesem Akku), darunter die Kacheln im selben 4-Spalten-Raster: Governor über zwei Spalten mit SCHARF (Akzent gefüllt) bzw. SICHER (grüner Rand) wie im Kopf, darunter die Zählertaste «8 Flüge» (antippen = Seite 3); Flugmodus, BEC-Spannung, Zelle (MIN = tiefster Wert) und Verbraucht mit **AUF 0**. Ringe haben oben einen Streifen, Kacheln links einen Balken: bei überwachten Werten in der Zustandsfarbe (grün, orange, rot), sonst in der Akzentfarbe. Ein grauer Strich heisst: keine Telemetrie oder kein Sensor zugewiesen.

**Governor (wenn das Flybarless-System ihn als Telemetrie sendet):** AUS, LEERLAUF, HOCHLAUF, WIEDERANLAUF, BAILOUT, BYPASS, AKTIV, HOLD, AUTOROTATION, DREHZAHL VERLOREN (rot, Ton, Vibration, Ansage; die Statusleiste zeigt ALARM und darunter die rote Zeile «ALARM  DREHZAHL VERLOREN», solange der Zustand anhält). Ohne Governor-Telemetrie steht ein Strich und «kein Governor». SCHARF/SICHER kommt aus den Arming Flags, sonst vom Motorschalter.

## Kompaktansicht
Im Layout mit Leisten zeichnet das Widget oben eine schmale Leiste (Flugzeit, Zustand, SCHARF/SICHER, Flugmodus, Empfang; bei Warnung oder Alarm ersetzt eine breite Pille mit dem Grund die Pillen), vier Tachos und acht Felder: Governor, Zelle, Verbraucht (antippen = auf 0), BEC, Flugmodus, Empfang, Leistung und Flüge. Die Grösse erkennt es selbst.

![Design hell](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2040%20Design%20Hell.png)

![Kompaktansicht](../../docs/bilder-simulator/Heli%20-%20Sim%20784x316%2030%20Kompakt.png)

## Elektrik (Seite 2)
Links der Flugakku mit Gesamtspannung und jeder Zelle (wenn der Zellensensor die Zellen einzeln sendet; die Zelle unter der Grenze orange bzw. rot wie beim Alarm), darunter Δ (Unterschied der Zellen) und MIN; ohne Einzelzellen ein Balken mit Akku %. Rechts BEC mit Balken und MIN. Darunter, über die ganze Breite unter beiden Spalten, der Empfang (VFR oder RSSI).

![Elektrik](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2021%20Elektrik.png)

## Flüge (Seite 3)
Den Flugzähler auf Seite 1 antippen, wischen oder das Drehrad drehen. Rechts die letzten 20 Flüge (laufender Flug zuerst, dann der neueste oben) mit Rollbalken, auf/ab wischen rollt. Einen Flug antippen zeigt links seine Werte: Dauer, Verbrauch, Max. Drehzahl, Max. Strom, Max. Reglertemp., Min. Zelle, Min. BEC, Akku am Ende (ein Wert ohne Sensor entfällt). Nach dem Flug ist der beendete Flug gewählt. Unten **< ZURÜCK** (Seite 1), **FLUG n LÖSCHEN** entfernt den gewählten, **LISTE LÖSCHEN** alle (beides mit Rückfrage, der Flugzähler bleibt). Gespeichert je Modell in `scripts/heli/daten/`.

![Flugliste](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2020%20Flugliste.png)

**Flüge:** Mit Motorschalter beginnt «Motor ein» einen Flug, «Motor aus» hält ihn an und fragt «Flug beendet?» (**JA, BEENDET** / **NEIN, NUR PAUSE**). Ohne Schalter beginnt ein Flug über 500 U/min und endet 5 s darunter. Ein Flug zählt erst ab 30 s.

**Sprache:** Anzeige und Flugzähler › Sprache / Language.

---
[← Start](../Home.md) | [Zurück](Einrichten.md) | [Weiter →](Alarme.md)

## Design (ab 1.17.0)

Design hell/dunkel: neue Einstellung «Design» (Menü «Anzeige und Flugzähler»): «Wie Sender» (ab Werk) / «Hell» / «Dunkel». «Wie Sender» folgt System › Allgemein › Design der Funke innert etwa 1 s. Dunkel sieht aus wie bisher, hell nutzt die gemeinsame helle Farbtabelle aller Widgets. Gespeichert im Platz der Sprache (Speicherformat 8), Einstellungen älterer Versionen bleiben, Design steht danach auf «Wie Sender».

Ab 1.17.1: Helles Design: Farben aus Studio-Dateien werden angepasst (gemeinsame Regel aller Widgets): fast Weiss oder Grau wird Textfarbe, andere helle Farben (Helligkeit ≥ 0,6) im gleichen Farbton abgedunkelt, dunklere bleiben. Behebt unsichtbare weisse Werte (z. B. BEC, Verbraucht, Flüge in der Lua-Studio-Vorlage «Original») auf weisser Kachel. Dunkles Design unverändert.

Ab 1.17.2: Helles Design, Plätze mit eigener Hintergrundfarbe aus der Studio-Datei: ihre Schriftfarben bleiben wie in der Datei; auf dunklem eigenem Hintergrund (Helligkeit < 0,5) nutzen Titel und Nebentext die dunklen Farben. Gemeinsame Regel aller Widgets.
