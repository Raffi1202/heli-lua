🇬🇧 [English](../en/Troubleshooting.md) · 🇩🇪 [Deutsch](../de/Fehlerbehebung.md)

# Fehlerbehebung

## Lua-Speicher
Alle Lua-Skripte auf dem Sender teilen sich einen Lua-Speicher, an der **X18RS rund 2048 KB**. Jedes Lua, das seit dem Einschalten angezeigt wurde, belegt einen Teil davon. Meldet Ethos **«too much RAM»** (Zu wenig Lua-Speicher) oder bleibt ein Skript stehen: **Sender aus- und wieder einschalten.** Nicht benutzte Skripte entfernen. Seit 1.12.0 gibt Heli nach einem Modellwechsel seinen Speicher fast ganz frei (rund 4–5 KB bleiben, im Simulator gemessen).

## Sensoren
| Was du siehst | Was hilft |
|---|---|
| überall ein grauer Strich | Heli an, Telemetrie da? Sensoren zuweisen ([Einrichten](Einrichten.md)). |
| Feld mit grauem Strich, im Menü «---», nachdem Sensoren in Ethos gelöscht oder neu gesucht wurden | Heli leert das Feld, wenn sein Sensor gelöscht ist (Telemetrieverlust im Flug leert nie ein Feld). Ein gelöschter Sensor gilt sofort als «kein Wert» (kein Alarm, keine Ansage). Im Menü «Suchen» drücken; die automatische Suche gibt nach einigen Minuten auf, «Suchen» füllt leere Felder wieder, sobald der Sensor da ist. |
| ein Wert als Strich oder unsinnig | Feld unter Sensoren von Hand setzen. |
| «ZELLEN?» / Zellenspannung als Strich | Unter Akku die Zellen einstellen. |
| Akku % als Strich oder falsch | Zellen und Kapazität einstellen; Feld «Akku %» leeren, wenn ein %-Sensor Falsches zeigt. |
| Governor «--», «--» | Im Flybarless-System Governor State und Arming Flags einschalten. Normal, wenn das System sie nicht sendet. |
| Reglertemperatur bleibt bei 100 °C | In Ethos das Maximum des Sensors erhöhen (Bereich −30 bis 100 °C). |

## Alarme und Ansagen
| Was du siehst | Was hilft |
|---|---|
| Alarm zu oft / zu früh | Schwellen anpassen, «Wiederholen alle» verlängern oder die Überwachung ausschalten. |
| Ton und Zahl ohne Worte | `scripts/heli/audio` fehlt: neu installieren. |
| keine Drehzahlansage | Gaskanal, «Ein», über 300 U/min, Gas ≤ −25 %, Lautstärke. |
| keine «Autorotation» | Motorschalter und «Stellung Motor aus» gesetzt, «Autorotation alle» nicht 0, Rotor dreht. |
| Alarm still bei Motor aus | Haken «Auch bei Motor aus» entfernt ([Alarme](Alarme.md)). |

## Weitere Hinweise
- **Hinweise zur Studio-Datei** («kaputt», «zu neu», «n Fehler»): aus Lua-Studio neu übertragen oder Heli aktualisieren; Einzelheiten im Log.
- **Rote Zeile «Heli: …»:** Das Widget hat einen Fehler gemeldet; der Sender läuft weiter. Foto + Meldung.
- **«Feld zu klein»:** Vollbild oder ein Feld mit Leisten nehmen.
- **«Heli» fehlt in der Widget-Liste:** Lua-Bibliothek der Suite prüfen, neu starten; von Hand muss `main.lua` in `scripts/heli/` auf dem Laufwerk liegen, von dem der Sender lädt.

## Update
Die neue Version wie unter [Installation](Installation.md) aufspielen. Einstellungen, Flugzähler und Flugliste bleiben. 1.12.0 speichert in einem neuen Format (Auch bei Motor aus = ein nach dem Update); eine ältere Version nimmt danach Werkseinstellungen. 1.21.0 speichert wie die anderen Luas (Format 10: Zahlen, Gaskanal, Motorschalter und Studio-Wahl in `daten/<Modelldatei>.txt`, im Widget-Speicher nur die Sensoren); zurück auf 1.20.0 gelten dort die Werkseinstellungen (Sensoren werden neu gesucht, Motorschalter, Gaskanal und Zahlen neu einstellen), Flüge und Kopfleiste bleiben.

---
[← Start](../Home.md) | [Zurück](FAQ.md) | [Weiter →](Versionen.md)
