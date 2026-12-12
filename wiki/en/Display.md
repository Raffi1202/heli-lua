🇬🇧 [English](../en/Display.md) · 🇩🇪 [Deutsch](../de/Anzeige.md)

# Display

![Full screen, English](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2012%20Englisch.png)

Full screen: at the top the status bar with selectable pills and fields (default state, governor, ARMED/SAFE, on the right VFR, radio battery) and the page counter, below it on a warning or alarm the message line with the reason; gauges for battery %, head speed, current and ESC temperature (each with MAX = highest value with this battery); fields for Governor with ARMED/SAFE and flight count (tap = flight list), flight mode, BEC voltage and cell voltage (MIN = lowest value) and used mAh with **RESET**. `--` means: no telemetry or no sensor assigned.

**Governor (if the flybarless system sends it as telemetry):** OFF, IDLE, SPOOLUP, RECOVERY, BAILOUT, BYPASS, ACTIVE, HOLD, AUTOROTATION, LOST HEADSPEED (red, tone, vibration, announcement; the status bar shows ALARM and below it the red line «ALARM  LOST HEADSPEED» as long as the state lasts). Without governor telemetry it shows «--» and «--». ARMED/SAFE comes from the arming flags, otherwise from the motor switch.

## Compact view
In the layout with bars the widget draws a narrow top bar (flight time, state, ARMED/SAFE, flight mode, signal), four gauges and eight fields: Governor, Cell, Used (tap = reset), BEC, Flight mode, Signal, Power and Flights. The size is detected automatically.

![Light theme](../../docs/bilder-simulator/Heli%20-%20Sim%20800x480%2041%20Design%20Hell%20Englisch.png)

![Compact view, English](../../docs/bilder-simulator/Heli%20-%20Sim%20784x316%2034%20Kompakt%20Englisch.png)

## Flight list (page 2)
Swipe left, tap the flight count or turn the rotary encoder right. The last 20 flights, the newest at the top. Tap a flight to see its values; **DELETE FLIGHT …** removes one, **CLEAR LIST** all (the flight count is kept). Saved per model in `scripts/heli/daten/`.

**Flights:** with a motor switch, «motor on» starts a flight, «motor off» pauses it and asks «Flight finished?». Without a switch a flight starts above 500 rpm and ends 5 s below. A flight only counts after 30 s.

**Language:** Display and flight count › Sprache / Language. Some screenshots in the manual show the German display.

---
[← Home](../Home.md) | [Previous](Setup.md) | [Next →](Alarms.md)

## Theme (1.17.0)

Theme light/dark: new setting «Theme» (menu «Display and flight count»): «Like radio» (default) / «Light» / «Dark». «Like radio» follows System › General › Theme of the radio within about 1 s. Dark looks exactly as before; light uses the shared light colour table of all widgets. Stored in the slot of the language (storage format 8), settings from older versions are kept, theme starts at «Like radio».

From 1.17.1: Light theme: colours from Studio files are adapted (shared rule of all widgets): almost white or grey becomes the text colour, other light colours (luminance ≥ 0.6) are darkened in the same hue; darker colours stay. Fixes invisible white values (e.g. BEC, used capacity, flights in the Lua-Studio template «Original») on a white box. Dark theme unchanged.

From 1.17.2: Light theme, boxes with their own background colour from the Studio file: their text colours stay as in the file; on a dark own background (luminance < 0.5) title and secondary text use the dark colours. Shared rule of all widgets.
