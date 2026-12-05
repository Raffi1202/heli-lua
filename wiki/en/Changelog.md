🇬🇧 [English](../en/Changelog.md) · 🇩🇪 [Deutsch](../de/Versionen.md)

# Changelog

Full details: [CHANGELOG.md](../../CHANGELOG.md) (German).

| Version | Main changes |
|---|---|
| 1.20.0 | Selectable header bar: menu «Display and flight count» › «Header pill 1–3» and «Header field 1–3» (default State · Governor · Motor \| VFR · Radio battery). Settings are kept. |
| 1.19.0 | Layout type 1 like Glider: status bar at the top with pills (OK/WARNING/ALARM, flight mode, ARMED/SAFE), on the right model name, RSSI and page counter «Page 1/2» (tap = other page); on a warning or alarm a separate message line with the reason below it (orange or red). Compact view with the bar like Glider. Round gauges, bars and tiles stay. The flight list is saved safely (first to a new file, then renamed), an interruption while saving no longer loses data. |
| 1.18.0 | Consistent look: colours as in Ethos 26.2, light and dark (no more blue and yellow; accent colour orange-yellow / orange, Max/Min texts and titles grey, black text on green/orange); «LOW» is now «MIN», unit «RPM» is now «rpm»; a space before units; on an alarm the red header shows the reason (e.g. «ALARM CELL VOLT»), the affected tile has a red frame; menu reordered (RPM callout after «Flights without touch», Language before Theme). Saved settings are kept. |
| 1.17.4 | Light theme: small labels and secondary text (flight details, list header, «n total», dialog line) use the new role «secondary» R(84,94,108) instead of grey (better contrast); grey now only means «no value». Accent stripe light R(84,94,108). Dark theme byte-identical. Manual: own section «Theme». |
| 1.17.3 | Light theme: text on coloured areas follows the shared rule – dark on green/orange/yellow/grey (ARMED/SAFE pill, YES button, «!»), white on red/blue (flashing alarm header). Better contrast; dark theme unchanged. |
| 1.17.2 | Light theme, boxes with their own background colour from the Studio file: their text colours stay as in the file; on a dark own background (luminance < 0.5) title and secondary text use the dark colours. Shared rule of all widgets. |
| 1.17.1 | Light theme: colours from Studio files are adapted (shared rule of all widgets): almost white or grey becomes the text colour, other light colours (luminance ≥ 0.6) are darkened in the same hue; darker colours stay. Fixes invisible white values (e.g. BEC, used capacity, flights in the Lua-Studio template «Original») on a white box. Dark theme unchanged. |
| 1.17.0 | Theme light/dark: new setting «Theme» (menu «Display and flight count»): «Like radio» (default) / «Light» / «Dark». «Like radio» follows System › General › Theme of the radio within about 1 s. Dark looks exactly as before; light uses the shared light colour table of all widgets. Stored in the slot of the language (storage format 8), settings from older versions are kept, theme starts at «Like radio». |
| 1.16.0 | One layout for all models: `Standard.heli.lua` (same locations as before) applies to every model without its own file. Order: choice in the widget menu, then `<ID>.heli.lua` of the model, then `Standard.heli.lua`, then the built-in display. Menu entry «Default (all models)»; «automatic» shows in brackets what applies. Changes on the radio stay per model (`<ID>.heli.funke.lua`). Info file: studioWahl "standard". A model named «Standard» uses the file as its own model file. |
| 1.15.1 | Clean-up after the final review: unused «symbols missing» note removed, shared reference studio_symbole.lua as in Electric 0.8.1 (83f4c74), docs: template «With symbols» only until 1.14.4. No functional change. |
| 1.15.0 | Symbols removed completely (decision after the radio test): no symbol masks are loaded or drawn, the menu line «Show symbols» is gone; symbols in older Studio files and «symbole=» in data files are silently ignored. Decoration lines/frames/texts stay. Mac: p12_voll paint 5 994 → 4 463 commands, Lua memory with the file 657 → 617 KB. |
| 1.14.4 | Symbols as large as the text: titles keep the normal size; the symbol in the box header uses the largest mask (12/16/24 px from Lua-Studio 0.10.6) not higher than the title, centred on the title line (shared reference studio_symbole.lua, as Electric 0.7.5). New menu line «Show symbols» (default on), stored in the model's data file. |
| 1.14.3 | «Unit already in the title» now only counts the unit as a word of its own (before it: start, space or opening bracket; after it: end, space, closing bracket or %), so «A» in «Akku» no longer hides the unit. |
| 1.14.2 | Box header (from radio test): no large bold unit any more – «bold» is shown like «unit at value» (small); if the title already contains the unit (e.g. «Battery %»), the unit is left out; next to a symbol the title is as high as the symbol (at most a third of the box). Same rule as Electric 0.7.3. |
| 1.14.1 | Studio notes («view adapted», «file faulty», «no matching view») now appear in the widget's own header (instead of the model name, compact: instead of profile/rate) and no longer cover the bottom row of values. Fix: after returning to a window size with an exact view, «adapted» is reset. Info file: `hinweis` now also carries the «view adapted» text. Remaining system names removed from code comments and test names (`test/governor_makro.lua`). New Mac test: commands for scaled views (640x360, 480x320, 630x258, 472x210). |
| 1.14.0 | The Studio layout is always found: the widget searches `SCRIPTS:/studio/`, `SD:/scripts/studio/` and `RADIO:/scripts/studio/`; if the file name does not match the model, choose the file in the widget menu under «Studio layout» (the choice wins over the model name). If no view matches the window size exactly, the view with the most similar aspect ratio is scaled to fit (5 s note «Studio: view 800x480 adapted»); decoration is left out in a scaled view, places that get too small become a number or are left out. A broken file or a missing view shows a note line at the bottom. New info-file fields studioQuelle, studioWahl, ansichtGenutzt, angepasst, hinweis. Storage format 7 (battery type shares a slot), settings from 1.5.0–1.13.1 are kept. |
| 1.13.1 | Governor field shows «no governor» without governor telemetry; docs for any heli with telemetry. |
| 1.13.0 | Renamed from «Heli RF» to «Heli» (key and folder `heli`, Studio file `<ID>.heli.lua`) – breaking, see [Upgrading](Installation.md#upgrading-from-heli-rf). |
| 1.12.0 | «Also with motor off» per alarm (menu and Lua-Studio), memory freed after a model change, a Studio entry without thresholds no longer switches an alarm off. Pre-release. |
| 1.11.0 | Lua-Studio format 2: symbols, bold unit, decoration. |
| 1.10.1 | Studio file sensors on the radio, large Studio files in parts. |
| 1.10.0 | Studio file from Lua-Studio. |
| 1.9.1 | Governor and arming flags read directly. |
| 1.9.0 | Compact view, Governor field with ARMED/SAFE. |

---
[← Home](../Home.md) | [Previous](Troubleshooting.md) | Next →
