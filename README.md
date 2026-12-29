# Heli – helicopter display for FrSky Ethos

🇩🇪 [Deutsch](README.de.md) · Documentation: [Wiki (English)](wiki/en/Installation.md) · [Wiki (Deutsch)](wiki/de/Installation.md)

This project is open source and free. If you like it, you can support it with a donation:

<a href="https://paypal.me/RaphaelHunziker"><img src=".github/paypal-donate.png" alt="Donate with PayPal" width="200"></a>

> **Archived. The successor is [Lua Studio](https://github.com/Raffi1202/lua-studio)**: one program for Windows and Mac and one widget for Electric, Heli, Jet, Glider, DLG and Gas Engine. Download: [latest release](https://github.com/Raffi1202/lua-studio/releases/latest). The last version of this widget stays available for download and keeps working, but it is no longer developed. The former PC app “Lua-Studio” (up to 0.18) mentioned in this documentation is no longer offered. Its layouts keep working with this widget, the new Lua Studio cannot open them.

**Heli** is a Lua widget (full screen, or compact with the Ethos header and footer) for FrSky radios with Ethos
(26.1 or newer) and a colour display, for **any helicopter with telemetry** (any flybarless system or ESC that sends
telemetry, or FrSky sensors). It shows battery %, head speed, current, ESC temperature, BEC, cell voltage and used capacity, watches five
values with two thresholds each (orange display, red with tone, vibration and voice), announces head speed and
«Autorotation», and keeps a flight list. Display, menu and voice alerts are in English or German.

**Version 1.21.0** · stable release · License GPL-3.0. The alarms are an aid and do not replace your own checks.

![Heli on 800 × 480, dark theme](docs/bilder-simulator/Heli%20-%20Sim%20800x480%2012%20Englisch.png)

![Heli, light theme](docs/bilder-simulator/Heli%20-%20Sim%20800x480%2041%20Design%20Hell%20Englisch.png)

![Heli during an alarm](docs/bilder-simulator/Heli%20-%20Sim%20800x480%2016%20Alarm%20Englisch.png)

## Quick start

1. Download `Heli-1.21.0-share.zip` from **Releases** and unzip it (but not the inner `Heli-1.21.0.zip`).
2. Connect the radio via USB (mode «Ethos Suite»), open the FrSky Suite.
3. Suite › **Lua library** › **Install from local ZIP** › `Heli-1.21.0.zip` › **Install scripts**. Restart the radio.
4. Add a screen with layout **Full screen** (or one field with bars for the compact view) and the widget **Heli**.
5. In the widget menu tap **Search** («Find sensors automatically»), check the sensors, set cells, capacity and battery type.

Manual: `docs/Heli - Manual.pdf` (German: `docs/Heli - Anleitung.pdf`).

**Installing from source:** copy the folder `src/heli` from this repository to the radio's SD card as `scripts/heli`, restart the radio and choose the widget **Heli**.

**Reception:** the search takes VFR (0xF010) first, then RX VFR (0xF011), otherwise RSSI. The display shows VFR in %, without VFR the RSSI in dB (the menu field is called «Signal (VFR)»). When setting up and on «Search», Heli takes VFR instead of an RSSI set by the search; during operation the source never changes (the automatic search only fills empty fields). A source chosen by hand in the menu always stays. If a sensor is deleted in Ethos, it counts as «no value» at once (no alarm, no announcement) and Heli empties the field (display: grey dash, menu «---», MAX/MIN reset); «Search» or the search fills it again. The automatic search runs for a few minutes only, after that press «Search». A receiver sensor with AppID 0xF010/0xF011 always shows «VFR … %»; values outside 0 … 100 % appear as a dash.

## Tests

Tests, the simulator driver and how to run them: [test/LIESMICH.md](test/LIESMICH.md).
Report bugs with the issue template «Fehler / Bug» (English is fine).

## What's new

- **1.21.0:** One look for all Ethos Luas: page 1 in the grid with rings and tiles (governor tile with ARMED/SAFE like in the header), new page 2 «Electrics» with all cells, BEC and reception, page 3 «Flights» with the values of the chosen flight and buttons; after a flight the finished flight is chosen. Tap the page counter or turn the encoder to change pages. Menu in the shared order; no setting is dropped, settings and Studio files stay valid. Settings are stored like in all other Luas (numbers, channels and switches in the model's data file `daten/`, sensors in the widget). If a model is copied in Ethos, the sensors come along, numbers, channels and switches do not (the model file belongs to the original). Going back to 1.20.0 starts from factory settings.
- **1.20.0:** Selectable header bar: menu «Display and flight count» › «Header pill 1–3» and «Header field 1–3» (default State · Governor · Motor | VFR · Radio battery). Settings are kept.
- **1.19.0:** Layout type 1 like Glider: status bar at the top with pills (OK/WARNING/ALARM, flight mode, ARMED/SAFE), on the right model name, RSSI and page counter «Page 1/2» (tap = other page); on a warning or alarm a separate message line with the reason below it (orange or red). Compact view with the bar like Glider. Round gauges, bars and tiles stay. The flight list is saved safely (first to a new file, then renamed), an interruption while saving no longer loses data.
- **1.18.0:** Consistent look: colours as in Ethos 26.2, light and dark (no more blue and yellow; accent colour orange-yellow / orange, Max/Min texts and titles grey, black text on green/orange); «LOW» is now «MIN», unit «RPM» is now «rpm»; a space before units; on an alarm the red header shows the reason (e.g. «ALARM CELL VOLT»), the affected tile has a red frame; menu reordered (RPM callout after «Flights without touch», Language before Theme). Saved settings are kept.
- **1.17.4:** Light theme: small labels and secondary text (flight details, list header, «n total», dialog line) use the new role «secondary» R(84,94,108) instead of grey (better contrast); grey now only means «no value». Accent stripe light R(84,94,108). Dark theme byte-identical. Manual: own section «Theme».
- **1.17.3:** Light theme: text on coloured areas follows the shared rule – dark on green/orange/yellow/grey (ARMED/SAFE pill, YES button, «!»), white on red/blue (flashing alarm header). Better contrast; dark theme unchanged.
- **1.17.2:** Light theme, boxes with their own background colour from the Studio file: their text colours stay as in the file; on a dark own background (luminance < 0.5) title and secondary text use the dark colours. Shared rule of all widgets.
- **1.17.1:** Light theme: colours from Studio files are adapted (shared rule of all widgets): almost white or grey becomes the text colour, other light colours (luminance ≥ 0.6) are darkened in the same hue; darker colours stay. Fixes invisible white values (e.g. BEC, used capacity, flights in the Lua-Studio template «Original») on a white box. Dark theme unchanged.
- **1.17.0:** Theme light/dark: new setting «Theme» (menu «Display and flight count»): «Like radio» (default) / «Light» / «Dark». «Like radio» follows System › General › Theme of the radio within about 1 s. Dark looks exactly as before; light uses the shared light colour table of all widgets. Stored in the slot of the language (storage format 8), settings from older versions are kept, theme starts at «Like radio».
- **1.16.0:** One layout for all models: `Standard.heli.lua` (same locations as before) applies to every model without its own file. Order: choice in the widget menu, then `<ID>.heli.lua` of the model, then `Standard.heli.lua`, then the built-in display. Menu entry «Default (all models)»; «automatic» shows in brackets what applies. Changes on the radio stay per model (`<ID>.heli.funke.lua`). Info file: studioWahl "standard". A model named «Standard» uses the file as its own model file.
- **1.15.1:** Clean-up after the final review: unused «symbols missing» note removed, shared reference studio_symbole.lua as in Electric 0.8.1 (83f4c74), docs: template «With symbols» only until 1.14.4. No functional change.
- **1.15.0:** Symbols removed completely: no symbol masks are loaded or drawn, the menu line «Show symbols» is gone; symbols in older Studio files and «symbole=» in data files are silently ignored. Decoration lines/frames/texts stay.
- **1.14.4:** Symbols as large as the text: titles keep the normal size; the symbol in the box header uses the largest mask (12/16/24 px from Lua-Studio 0.10.6) not higher than the title, centred on the title line (shared reference studio_symbole.lua, as Electric 0.7.5). New menu line «Show symbols» (default on), stored in the model's data file.
- **1.14.3:** «Unit already in the title» now only counts the unit as a word of its own (before it: start, space or opening bracket; after it: end, space, closing bracket or %), so «A» in «Akku» no longer hides the unit.
- **1.14.2:** Box header: no large bold unit any more – «bold» is shown like «unit at value» (small); if the title already contains the unit (e.g. «Battery %»), the unit is left out; next to a symbol the title is as high as the symbol (at most a third of the box). Same rule as Electric 0.7.3.
- **1.14.1:** Studio notes («view adapted», «file faulty», «no matching view») now appear in the widget's own header (instead of the model name, compact: instead of profile/rate) and no longer cover the bottom row of values. Fix: after returning to a window size with an exact view, «adapted» is reset. Info file: `hinweis` now also carries the «view adapted» text. Remaining system names removed from code comments and test names (`test/governor_makro.lua`).
- **1.14.0:** The Studio layout is always found: the widget searches `SCRIPTS:/studio/`, `SD:/scripts/studio/` and `RADIO:/scripts/studio/`; if the file name does not match the model, choose the file in the widget menu under «Studio layout» (the choice wins over the model name). If no view matches the window size exactly, the view with the most similar aspect ratio is scaled to fit (5 s note «Studio: view 800x480 adapted»); decoration is left out in a scaled view, places that get too small become a number or are left out. A broken file or a missing view shows a note line at the bottom. New info-file fields studioQuelle, studioWahl, ansichtGenutzt, angepasst, hinweis. Storage format 7 (battery type shares a slot), settings from 1.5.0–1.13.1 are kept.
- **1.13.1:** Governor field without governor telemetry shows «no governor»; docs neutral for any heli with telemetry.
- **1.13.0:** **Renamed from «Heli RF» (`helirf`) – breaking:** old models must re-add the widget (its settings start from the factory values); Studio files must be renamed to `<ID>.heli.lua` or re-transferred with Lua-Studio. An old `<ID>.helirf.lua` is still read once, with the log note «old studio file found, please re-transfer». Flight count and flight list are taken over automatically from `scripts/helirf/daten/` (read only, never deleted), so keep the old folder until each model has been used once. If the widget key in the model file is switched from `helirf` to `heli` instead of re-adding the widget, all settings are kept as well.
- **1.12.0:** per alarm the setting «Also with motor off» (on by default, also in Lua-Studio): without the tick the
  alarm stays silent while the motor switch is «off»; the display still turns orange/red. After a model change Heli
  frees almost all of its Lua memory. A Studio limit without thresholds no longer switches an
  alarm off.
- **1.11.0:** Lua-Studio format 2 – symbols in the boxes, bold unit, decoration.
- **1.10.0 / 1.10.1:** Studio file from Lua-Studio: own views per model, value adjustment, settings and limits.
- **1.9:** compact view, Governor state of the flybarless system with ARMED/SAFE, voice alert «headspeed lost».

Details: [CHANGELOG.md](CHANGELOG.md).

## Radios

| Display | Radios |
|---|---|
| 800 × 480, touch | X20, X20S, X20HD, X20 Pro, X20R, X20RS, X18R, X18RS |
| 640 × 360, no touch | Twin X14, X14S |
| 480 × 320, touch | X18, X18S, X18SE, Twin X Lite, Twin X Lite S |
| 480 × 272, no touch | X10, X10S, X10 Express, X12S (with Ethos) |

One package for all radios: the widget measures its window size itself. Without touch everything works with the rotary
encoder and the widget menu (group «Flights without touch»).

## Where is what

| Content | Location |
|---|---|
| Manual (PDF English / German) | `docs/Heli - Manual.pdf`, `docs/Heli - Anleitung.pdf` |
| Wiki (English / German) | `wiki/` |
| Script, exactly as it goes on the radio | `src/heli/` |
| Description for Lua-Studio | `studio/beschreibung.json` |
| Simulator screenshots | `docs/bilder-simulator/` |
| Sources of the manuals (HTML) | `docs/anleitung/` |
| Voice alert texts | `docs/Sprachansagen.md` |

## License

GPL-3.0, see [LICENSE](LICENSE).

## Related projects

| Project | What it does |
|---|---|
| [Elektro](https://github.com/Raffi1202/elektro-lua) | Ethos widget for electric models |
| [Jet](https://github.com/Raffi1202/jet-lua) | Ethos widget for turbines (several ECU brands) |
| [Segler](https://github.com/Raffi1202/segler-lua) | Ethos widget for gliders (vario, thermals) |
| [Motoren ECU / Vergaser](https://github.com/Raffi1202/motoren-lua) | Ethos widgets for gas engines |
| [Lua Studio](https://github.com/Raffi1202/lua-studio) | successor of this widget (Windows/Mac) |
