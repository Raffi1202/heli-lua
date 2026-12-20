🇬🇧 [English](../en/Setup.md) · 🇩🇪 [Deutsch](../de/Einrichten.md)

# Einrichten

Die Einstellungen des Widgets öffnest du über Bildschirme › Bildschirm wählen › ins Widget tippen. Alarme, Ansagen und Flugliste brauchen keine Sonderfunktionen im Modell.

![Menü](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2002%20Menue.png)

## Sensoren (einmal je Modell)
1. Heli einschalten, damit Telemetrie läuft.
2. **Sensoren automatisch suchen › Suchen.** Das Widget füllt jedes leere Sensorfeld, das es erkennt (nach Application ID, nicht nach Namen; eigene Sensoren nach Name und Einheit).
3. Gruppe **Sensoren** öffnen und jedes Feld kontrollieren. Leere oder falsche Felder von Hand setzen. Die Suche kann sich irren.
4. **Governor (wahlweise):** Wenn dein Flybarless-System sie sendet, in seiner Telemetrie *Governor State* und *Arming Flags* einschalten. Heli liest sie direkt (AppID 0x5125 / 0x5122).

| Feld | Sensor |
|---|---|
| Akku % | Restladung in %; leer lassen, dann rechnet das Widget selbst |
| Akkuspannung | Gesamtspannung des Flugakkus |
| Drehzahl | Rotordrehzahl, sonst die Drehzahl des Reglers |
| Strom / Reglertemperatur | vom Regler |
| BEC-Spannung | BEC bzw. Empfängerversorgung |
| Zellenspannung | je Zelle; ein Zellensensor (FLVSS) geht auch; leer geht, wenn *Zellen* eingestellt ist |
| Verbrauch mAh | verbrauchte Kapazität |
| Empfang (VFR) | Empfang: VFR in % (die Suche nimmt zuerst VFR 0xF010, dann RX VFR 0xF011, sonst RSSI in dB). Beim Einrichten und bei «Suchen» nimmt Heli VFR statt eines von der Suche gesetzten RSSI; im Betrieb wechselt die Quelle nie; eine von Hand gewählte Quelle bleibt |
| PID-Profil, Raten-Profil | nicht nötig |

## Weitere Gruppen
Reihenfolge im Menü (ab 1.21.0 die gemeinsame Ordnung aller Luas): oben «Sensoren automatisch suchen», Name und Version, Studio-Datei, Studio-Layout; dann Sensoren › Akku › Flug und Motorschalter › Flüge ohne Berührung › Drehzahlansage › Alarm Reglertemperatur › Alarm Akku % › Alarm Zellenspannung › Alarm BEC-Spannung › Alarm Verbrauch › Felder und Skalen › Anzeige und Flugzähler.

- **Akku:** Zellen, Kapazität, Akkutyp (LiPo, LiHV, Li-Ion). Nötig für die %-Anzeige ohne %-Sensor.
- **Alarm …:** Schwellen, siehe [Alarme](Alarme.md).
- **Flug und Motorschalter:** der Schalter, mit dem du den Motor ausschaltest, und seine Stellung «Motor aus». Ohne Schalter erkennt das Widget Flüge an der Drehzahl, und es gibt keine Ansage «Autorotation».
- **Flüge ohne Berührung:** für X14, X10, X12 (Seite, Flug wählen, löschen, beenden).
- **Drehzahlansage › Gaskanal:** ohne ihn keine Drehzahlansage.
- **Felder und Skalen** (bis 1.20.0 «Tachos: Endwert der Skala»): Endwerte der Ringe Drehzahl, Strom und Reglertemperatur.
- **Anzeige und Flugzähler:** zuerst Sprache / Language (wie der Sender, Deutsch oder English), dann Design (Wie Sender, Hell, Dunkel), dann Kopfleiste Pille 1–3 und Kopfleiste Feld 1–3, dann Flugzähler.

Die Telemetrie-Sensoren stehen im Modell (Widget-Speicher), alle anderen Einstellungen samt Gaskanal, Motorschalter und Wahl «Studio-Layout» in der Datei `daten/<Modelldatei>.txt` im Skriptordner (benannt nach der Modelldatei, z. B. `daten/model01.txt`, nicht nach dem Modellnamen; dort stehen auch Flugzähler und Flugliste). Wird ein Modell in Ethos kopiert, kommen die Sensoren mit, Zahlen, Kanäle und Schalter nicht (die Modelldatei gehört zum Original). Mit einer Studio-Datei gelten deren Einstellungen, siehe [Lua-Studio](Lua-Studio.md).

---
[← Start](../Home.md) | [Zurück](Installation.md) | [Weiter →](Anzeige.md)
