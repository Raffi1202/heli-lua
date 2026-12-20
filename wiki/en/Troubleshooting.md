🇬🇧 [English](../en/Troubleshooting.md) · 🇩🇪 [Deutsch](../de/Fehlerbehebung.md)

# Troubleshooting

## Lua memory
All Lua scripts on the radio share one Lua memory, about **2048 KB on the X18RS**. Every Lua that has been shown since switching on keeps part of it. If Ethos reports **«too much RAM»** (Lua has used too much RAM) or a script stops: **switch the radio off and on again.** Remove scripts you do not use. Since 1.12.0 Heli frees almost all of its memory after a model change (about 4–5 KB stay, measured in the simulator).

## Sensors
| Symptom | Help |
|---|---|
| grey dash everywhere | Heli on, telemetry present? Assign the sensors ([Setup](Setup.md)). |
| Field shows a dash, menu «---», after sensors were deleted or rediscovered in Ethos | Heli empties a field when its sensor is deleted (losing telemetry in flight never empties a field). A deleted sensor counts as «no value» at once (no alarm, no announcement). Press «Search» in the menu; the automatic search gives up after a few minutes, «Search» fills empty fields again as soon as the sensor exists. |
| One value a dash or nonsense | Set the field under Sensors by hand. |
| «SET CELLS» / cell voltage a dash | Set Cells under Battery. |
| Battery % a dash or wrong | Set Cells and Capacity; clear «Battery %» if a % sensor shows wrong values. |
| Governor «--», «--» | Enable Governor State and Arming Flags in the flybarless system. Normal if the system does not send them. |
| ESC temperature stops at 100 °C | Increase the sensor maximum in Ethos (range −30 to 100 °C). |

## Alarms and announcements
| Symptom | Help |
|---|---|
| Alarm too often / too early | Adjust thresholds, lengthen «Repeat every», or switch the monitor off. |
| Tone and number without words | `scripts/heli/audio` missing: install again. |
| No RPM callout | Throttle channel, «On», above 300 rpm, throttle ≤ −25 %, volume. |
| No «Autorotation» | Motor switch and «Motor off position» set, «Autorotation every» not 0, rotor turning. |
| Alarm silent with motor off | Tick «Also with motor off» removed ([Alarms](Alarms.md)). |

## Other notes
- **Studio file notes** («broken», «too new», «n errors»): transfer again from Lua-Studio or update Heli; details in the log.
- **Red line «Heli: …»:** the widget reported an error; the radio keeps running. Photo + report.
- **«zone too small»:** use Full screen or one field with bars.
- **«Heli» missing from the widget list:** check the Suite's Lua library, restart; by hand `main.lua` must be in `scripts/heli/` on the drive the radio loads from.

## Update
Install the new version like [Installation](Installation.md). Settings, flight count and flight list are kept. 1.12.0 saves in a new format (Also with motor off = on after the update); an older version then uses factory settings. 1.21.0 saves like the other Luas (format 10: numbers, throttle channel, motor switch and Studio choice in `daten/<model file>.txt`, widget storage only the sensors); back on 1.20.0 the factory settings apply (sensors are searched again, motor switch, throttle channel and numbers set again), flights and header bar stay.

---
[← Home](../Home.md) | [Previous](FAQ.md) | [Next →](Changelog.md)
