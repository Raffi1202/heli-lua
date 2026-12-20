🇬🇧 [English](../en/Setup.md) · 🇩🇪 [Deutsch](../de/Einrichten.md)

# Setup

Open the widget's settings via Screens › choose the screen › tap into the widget. Alarms, announcements and the flight list need no special functions in the model.

![Menu](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2002%20Menue.png)

## Sensors (once per model)
1. Switch on the heli so that telemetry is running.
2. **Find sensors automatically › Search.** The widget fills every empty sensor field it recognises (by Application ID, not by name; custom sensors by name and unit).
3. Open the group **Sensors** and check every field. Set empty or wrong fields by hand. The search can be wrong.
4. **Governor (optional):** if your flybarless system sends them, enable *Governor State* and *Arming Flags* in its telemetry. Heli reads them directly (AppID 0x5125 / 0x5122).

| Field | Sensor |
|---|---|
| Battery % | remaining charge in %; leave empty and the widget calculates it |
| Battery voltage | total voltage of the flight battery |
| Head speed | rotor speed, otherwise the ESC RPM |
| Current / ESC temperature | from the ESC |
| BEC voltage | BEC or receiver supply |
| Cell voltage | per cell; a cell sensor (FLVSS) works too; empty works if *Cells* is set |
| Used capacity mAh | capacity used |
| Signal (VFR) | reception: VFR in % (search takes VFR 0xF010, then RX VFR 0xF011, otherwise RSSI in dB). When setting up and on «Search», Heli takes VFR instead of an RSSI set by the search; during operation the source never changes; a source chosen by hand stays |
| PID profile, Rate profile | optional |

## Other groups
Order in the menu (from 1.21.0 the shared order of all Luas): at the top «Find sensors automatically», name and version, Studio file, Studio layout; then Sensors › Battery › Flight and motor switch › Flights without touch › RPM callout › Alarm ESC temperature › Alarm battery % › Alarm cell voltage › Alarm BEC voltage › Alarm used capacity › Fields and scales › Display and flight count.

- **Battery:** Cells, Capacity, Battery type (LiPo, LiHV, Li-Ion). Needed for the % display without a % sensor.
- **Alarm …:** thresholds, see [Alarms](Alarms.md).
- **Flight and motor switch:** the switch that turns off the motor and its «motor off» position. Without a switch, flights are detected by head speed and there is no «Autorotation» announcement.
- **Flights without touch:** for X14, X10, X12 (page, select / delete / finish flight).
- **RPM callout › Throttle channel:** without it there is no RPM callout.
- **Fields and scales** (until 1.20.0 «Gauges: full scale»): full-scale values of the rings head speed, current and ESC temperature.
- **Display and flight count:** first Sprache / Language (same as radio, Deutsch or English), then Theme (Like radio, Light, Dark), then Header pill 1–3 and Header field 1–3, then flight count.

The telemetry sensors are stored in the model (widget storage), all other settings including throttle channel, motor switch and «Studio layout» choice in the file `daten/<model file>.txt` in the script folder (named after the model file, e.g. `daten/model01.txt`, not after the model name; flight count and flight list are there too). When a model is copied in Ethos, the sensors come along; numbers, channels and switches do not (the model's data file belongs to the original). With a Studio file its settings apply, see [Lua-Studio](Lua-Studio.md).

---
[← Home](../Home.md) | [Previous](Installation.md) | [Next →](Display.md)
