🇬🇧 [English](../en/Display.md) · 🇩🇪 [Deutsch](../de/Anzeige.md)

# Display

![Full screen, English](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2012%20Englisch.png)

Heli has three pages: 1 Display, 2 Electrics, 3 Flights. Change pages: swipe left/right, tap the page counter at the top right (full screen only) or turn the rotary encoder (right 1 → 2 → 3, left back).

Page 1 (from 1.21.0 in the shared grid of all Luas): at the top the status bar with selectable pills and fields (default state, governor, ARMED/SAFE, on the right VFR, radio battery) and the page counter, below it on a warning or alarm the message line with the reason. Four rings for battery %, head speed, current and ESC temperature (each with MAX = highest value with this battery), below them the tiles in the same 4-column grid: Governor over two columns with ARMED (accent, filled) or SAFE (green frame) like in the header, below it the counter button «8 Flights» (tap = page 3); flight mode, BEC voltage, cell (MIN = lowest value) and used mAh with **RESET**. Rings have a stripe at the top, tiles a bar on the left: in the state colour (green, orange, red) for watched values, otherwise in the accent colour. A grey dash means: no telemetry or no sensor assigned.

**Governor (if the flybarless system sends it as telemetry):** OFF, IDLE, SPOOLUP, RECOVERY, BAILOUT, BYPASS, ACTIVE, HOLD, AUTOROTATION, LOST HEADSPEED (red, tone, vibration, announcement; the status bar shows ALARM and below it the red line «ALARM  LOST HEADSPEED» as long as the state lasts). Without governor telemetry it shows a dash and «no governor». ARMED/SAFE comes from the arming flags, otherwise from the motor switch.

## Compact view
In the layout with bars the widget draws a narrow top bar (flight time, state, ARMED/SAFE, flight mode, signal; on a warning or alarm a wide pill with the reason replaces the pills), four gauges and eight fields: Governor, Cell, Used (tap = reset), BEC, Flight mode, Signal, Power and Flights. The size is detected automatically.

![Light theme](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2041%20Design%20Hell%20Englisch.png)

![Compact view, English](../../docs/bilder-simulator/Heli%20-%20Sim%20784x316%2034%20Kompakt%20Englisch.png)

## Electrics (page 2)
On the left the flight battery with total voltage and every cell (when the cell sensor sends single cells; a cell below the limit in orange or red as for the alarm), below Δ (cell difference) and MIN; without single cells a bar with battery %. On the right BEC with bar and MIN. Below both columns, across the full width, the reception (VFR or RSSI).

![Electrics, English](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2017%20Elektrik%20Englisch.png)

## Flights (page 3)
Tap the flight count on page 1, swipe or turn the encoder. On the right the last 20 flights (running flight first, then newest at the top) with a scroll bar; swipe up/down to scroll. Tap a flight to see its values on the left: duration, used, max. RPM, max. current, max. ESC temp, min. cell, min. BEC, battery at end (a value without sensor is dropped). After a flight the finished flight is chosen. At the bottom **< BACK** (page 1), **DELETE FLIGHT n** removes the chosen one, **CLEAR LIST** all (both with confirmation, the flight count is kept). Saved per model in `scripts/heli/daten/`.

![Flights, English](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2018%20Flugliste%20Englisch.png)

**Flights:** with a motor switch, «motor on» starts a flight, «motor off» pauses it and asks «Flight finished?». Without a switch a flight starts above 500 rpm and ends 5 s below. A flight only counts after 30 s.

**Language:** Display and flight count › Sprache / Language. Some screenshots in the manual show the German display.

---
[← Home](../Home.md) | [Previous](Setup.md) | [Next →](Alarms.md)

## Theme (1.17.0)

Theme light/dark: new setting «Theme» (menu «Display and flight count»): «Like radio» (default) / «Light» / «Dark». «Like radio» follows System › General › Theme of the radio within about 1 s. Dark looks exactly as before; light uses the shared light colour table of all widgets. Stored in the slot of the language (storage format 8), settings from older versions are kept, theme starts at «Like radio».

From 1.17.1: Light theme: colours from Studio files are adapted (shared rule of all widgets): almost white or grey becomes the text colour, other light colours (luminance ≥ 0.6) are darkened in the same hue; darker colours stay. Fixes invisible white values (e.g. BEC, used capacity, flights in the Lua-Studio template «Original») on a white box. Dark theme unchanged.

From 1.17.2: Light theme, boxes with their own background colour from the Studio file: their text colours stay as in the file; on a dark own background (luminance < 0.5) title and secondary text use the dark colours. Shared rule of all widgets.
