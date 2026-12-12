🇬🇧 [English](../en/Display.md) · 🇩🇪 [Deutsch](../de/Anzeige.md)

# Anzeige

![Vollbild](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2004%20Normal.png)

Vollbild: oben die Statusleiste mit wählbaren Pillen und Feldern (ab Werk Zustand, Governor, SCHARF/SICHER, rechts VFR, Senderakku) und dem Seitenzähler, darunter bei Warnung oder Alarm die Meldezeile mit dem Grund; Tachos für Akku %, Drehzahl, Strom und Reglertemperatur (jeweils MAX = höchster Wert mit diesem Akku); Felder für Governor mit SCHARF/SICHER und Flugzähler (antippen = Flugliste), Flugmodus, BEC-Spannung und Zellenspannung (MIN = tiefster Wert) und Verbrauch mit **AUF 0**. `--` heisst: keine Telemetrie oder kein Sensor zugewiesen.

**Governor (wenn das Flybarless-System ihn als Telemetrie sendet):** AUS, LEERLAUF, HOCHLAUF, WIEDERANLAUF, BAILOUT, BYPASS, AKTIV, HOLD, AUTOROTATION, DREHZAHL VERLOREN (rot, Ton, Vibration, Ansage; die Statusleiste zeigt ALARM und darunter die rote Zeile «ALARM  DREHZAHL VERLOREN», solange der Zustand anhält). Ohne Governor-Telemetrie steht «--» und «--». SCHARF/SICHER kommt aus den Arming Flags, sonst vom Motorschalter.

## Kompaktansicht
Im Layout mit Leisten zeichnet das Widget oben eine schmale Leiste (Flugzeit, Zustand, SCHARF/SICHER, Flugmodus, Empfang), vier Tachos und acht Felder: Governor, Zelle, Verbraucht (antippen = auf 0), BEC, Flugmodus, Empfang, Leistung und Flüge. Die Grösse erkennt es selbst.

![Design hell](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2040%20Design%20Hell.png)

![Kompaktansicht](../../docs/bilder-simulator/Heli%20-%20Sim%20784x316%2030%20Kompakt.png)

## Flugliste (Seite 2)
Nach links wischen, den Flugzähler antippen oder das Drehrad nach rechts drehen. Die letzten 20 Flüge, der neueste oben. Einen Flug antippen zeigt seine Werte; **FLUG … LÖSCHEN** entfernt einen, **LISTE LÖSCHEN** alle (der Flugzähler bleibt). Gespeichert je Modell in `scripts/heli/daten/`.

![Flugliste](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2020%20Flugliste.png)

**Flüge:** Mit Motorschalter beginnt «Motor ein» einen Flug, «Motor aus» hält ihn an und fragt «Flug beendet?» (**JA, BEENDET** / **NEIN, NUR PAUSE**). Ohne Schalter beginnt ein Flug über 500 U/min und endet 5 s darunter. Ein Flug zählt erst ab 30 s.

**Sprache:** Anzeige und Flugzähler › Sprache / Language.

---
[← Start](../Home.md) | [Zurück](Einrichten.md) | [Weiter →](Alarme.md)

## Design (ab 1.17.0)

Design hell/dunkel: neue Einstellung «Design» (Menü «Anzeige und Flugzähler»): «Wie Sender» (ab Werk) / «Hell» / «Dunkel». «Wie Sender» folgt System › Allgemein › Design der Funke innert etwa 1 s. Dunkel sieht aus wie bisher, hell nutzt die gemeinsame helle Farbtabelle aller Widgets. Gespeichert im Platz der Sprache (Speicherformat 8), Einstellungen älterer Versionen bleiben, Design steht danach auf «Wie Sender».

Ab 1.17.1: Helles Design: Farben aus Studio-Dateien werden angepasst (gemeinsame Regel aller Widgets): fast Weiss oder Grau wird Textfarbe, andere helle Farben (Helligkeit ≥ 0,6) im gleichen Farbton abgedunkelt, dunklere bleiben. Behebt unsichtbare weisse Werte (z. B. BEC, Verbraucht, Flüge in der Lua-Studio-Vorlage «Original») auf weisser Kachel. Dunkles Design unverändert.

Ab 1.17.2: Helles Design, Plätze mit eigener Hintergrundfarbe aus der Studio-Datei: ihre Schriftfarben bleiben wie in der Datei; auf dunklem eigenem Hintergrund (Helligkeit < 0,5) nutzen Titel und Nebentext die dunklen Farben. Gemeinsame Regel aller Widgets.
