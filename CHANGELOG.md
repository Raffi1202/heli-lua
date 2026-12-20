# Versionen von Heli

Die Versionsnummer steht in `src/heli/main.lua` (`local VERSION`). Sie ist dieselbe in der Anleitung, im Paket für
die Suite und hier. Der oberste Abschnitt erscheint in der FrSky Suite als Versionshinweis. Die Stände vor 1.5.0
sind nicht einzeln im Repo, nur hier beschrieben. Alle Versionen bis 1.6.0 stammen vom 17.11.2026.

*Older entries (1.12.0 and before) in German.*

## 1.21.0 (20.12.2026)

- One look for all Ethos Luas (same `linie.lua` in every Lua, `zeichnen.lua` keeps only Heli's own parts): page 1 in the shared grid: four ring gauges at the top (battery %, head speed, current, ESC temperature), the tiles below in the same 4-column grid. Governor tile over columns 1–2 with value and «Head 1840 rpm», pill ARMED (accent, filled) or SAFE (green frame) like in the header; below it the counter button «8 Flights» (tap = page 3). Tiles flight mode, BEC, cell and used capacity with the button «RESET».
- Ring gauges get a stripe at the top, tiles a bar on the left: in the state colour (green, orange, red) for the watched values, otherwise in the accent colour. A missing value is a grey dash.
- New page 2 «Electrics»: flight battery with every cell (when the cell sensor sends single cells; the lowest cell in orange or red as for the alarm), difference Δ and MIN; without single cells a bar with battery %. BEC with bar and MIN. Reception below (VFR or RSSI). Page 2 shows one reception value only: no 900 MHz line and no second receiver.
- Page 3 «Flights» (until 1.20.0 page 2): on the left the values of the chosen flight (duration, used, max head speed, max current, max ESC temperature, min cell, min BEC, battery at the end; a value without sensor is dropped and the others move up), on the right the list (running flight first, then newest first) with a scroll bar. Buttons «< BACK», «DELETE FLIGHT n» and «CLEAR LIST» (with confirmation). Without a chosen flight the hint «Tap a flight for its values, swipe up/down» stands in the middle. Titles «FLIGHT n», «FLIGHT n - RUNNING», «FLIGHT n - PAUSED»; «LAST FLIGHT» and «THIS FLIGHT» are gone.
- After a flight the finished flight is chosen on page 3; its values stay until another line is tapped.
- Changing pages: tap the page counter in the header (full screen only, tap area at least 32 px) = next page; rotary encoder right 1 → 2 → 3, left back; on page 3 the encoder chooses the flight. Swiping left/right as before.
- Compact view: bar with flight time, state, motor and flight phase (a warning or alarm replaces the pills), four ring gauges, below 2 × 4 fields: governor, cell, used, BEC; flight mode, reception, power, flights (with «running»).
- Menu in the shared order: «Search», name and version «Heli» at the top, Studio file, Studio layout, Sensors, Battery, Flight and motor switch, Flights without touch, RPM callout, the five alarm groups (unchanged), «Fields and scales» (until now «Gauges: scale end value»), «Display and flight count». Menu «Page»: Display 1, Electrics 2, Flights 3. No setting is dropped (71 settings before and after): settings and Studio files remain valid.
- Studio places drawn like the built-in display: corner radius 8, frame 1 (3 on an alarm), ring only in the two sizes of the line (otherwise the place shows the number), stripe or bar in the state colour, a value without data as grey dash.
- Small windows: short texts where the long ones do not fit, units always visible.
- Header bar VFR: the VFR source found stays in operation. Only if the sensor is deleted in Ethos (name «---») it is dropped and searched again (test `test/vfr-leiste-test.lua`).
- Reception: if the search entered RSSI because VFR was still missing, Heli remembers that (stored as the line `ra=1` or `ra=0` in the model's data file `daten/<model>.txt`; 1.20.0 skips the line; if 1.20.0 saves the file, the line is gone and after updating again an RSSI from the search counts as chosen by hand). When setting up and on «Search» Heli takes VFR (0xF010, else 0xF011) instead of an RSSI set by the search; in operation the source never changes. The automatic background search, also the periodic one, only fills empty fields and never replaces an assigned source. A source chosen by hand stays.
- Display: with VFR «VFR 97 %», otherwise «RSSI 80 dB» in tile, compact bar and header bar (the field VFR shows the RSSI without VFR); the Studio value «rssi» takes the unit of the source.
- Search: the message «Search: 0 newly assigned» no longer appears; after runs without a find the automatic search runs less often (3 s, 10 s, 30 s). It ends when RPM and temperature are assigned or all fields are assigned; after a deleted sensor it ends only when all fields are assigned (or after 10 runs), so it fills the emptied field again (e.g. a re-created VFR sensor).
- Deleted sensors: if the telemetry sensor of a field is deleted in Ethos (the source reports «---»), Heli empties the field (display: grey dash, menu «---») and saves it; for RSSI/VFR the marker is cleared too. Checked throttled, one field every 0.5 s. Switches, sticks and channels are not touched, losing telemetry in flight never empties a field. «Search» or the automatic search fills empty fields again.
- Deleted sensors, immediately: a deleted source (value 0, name «---») counts as «no value» at once, not only after the throttled check. No «0 %» display, no battery/ESC temperature/BEC alarm, no announcement and no haptics when deleting. Emptying a field resets its maximum/minimum (MAX/MIN) and the consumption zero point.
- Reception: a sensor with AppID 0xF010/0xF011 is called «VFR» and shows «%», even without the unit % (not «VFR 3 dB»). VFR outside 0 … 100 % (e.g. -1) shows a dash in field, compact bar and header bar.
- Tests: `test/geloescht_test.lua` checks both; `test/loeschen_sim.py` now checks the time between deleting and re-creating (the middle of all lines was after the re-creation and wrongly reported «NOT PASSED»).
- Tests: simulator driver, base state and test model are now in `test/simulator/`, the format 2 test files in `test/format2-testdateien/`; new `test/empfang_sim.py`, `test/loeschen_sim.py`, `test/geloescht_test.lua`, `test/LIESMICH.md`.
- Docs: installation from source and reception rule in README and wiki.
- Governor «LOST HEADSPEED»: the status bar shows ALARM (red, blinking) and the red message line «ALARM  LOST HEADSPEED» as long as the state lasts; before it stayed «OK».
- Widget menu «Studio layout»: the first entry is now just «automatic» (or «automatic (default)» when `Standard.<lua>.lua` applies), without «(model name)». In Lua-Studio a layout gets any name and is chosen here once per model.
- Settings are stored like in all other Luas: the widget storage keeps only the telemetry sensor fields (storage format 10, 13 of about 51 values instead of 50). All numbers and choices, the «Studio layout» choice, the throttle channel and the motor switch (as `q_<field>=<category>,<member>,<options>`) are lines in the model's data file `daten/<model file>.txt`. Updating keeps all settings (formats 1 to 9 are still read; the next save moves them into the file). If a model is copied in Ethos, the sensors come along, numbers, channels and switches do not (the model file belongs to the original).
- With this, a «Studio layout» chosen in the menu is kept when the model is saved while that Studio file is in use (until now it was saved as «automatic»).
- Going back to 1.20.0: it does not know format 10 and starts with factory settings and empty sensor fields. Telemetry sensors are searched again; motor switch, throttle channel, Studio layout choice and all numbers must be set again. Flights, header bar and the reception marker stay.
- Free Studio places with a bar view (bar wide / bar small) now have the frame like the preset bars: the grey track is the frame, the fill sits 2 px inside (before, the fill was as big as the track, so there was no frame).
- Deutsch: Frei gesetzte Studio-Felder mit Balken (Balken breit / klein) haben jetzt den Rahmen wie die Preset-Balken: die graue Spur ist der Rahmen, die Füllung sitzt 2 px innen (vorher war die Füllung so gross wie die Spur, also ohne Rahmen).
- Saving: a pending write (flight counter, header bar, reception from the menu) is done at once when Ethos saves.
- Deutsch: Speichern: eine ausstehende Schreibung (Flugzähler, Kopfleiste, Empfang aus dem Menü) wird sofort erledigt, wenn Ethos speichert.

## 1.20.0 (30.11.2026)

- Selectable header bar (same `kopf.lua` in all Ethos Luas): up to 3 pills on the left, up to 3 fields on the right, page counter always at the far right; alarm/message line below unchanged. Menu «Display and flight count» › «Header pill 1–3» (off, state, flight mode, motor ARMED/SAFE, governor) and «Header field 1–3» (off, VFR, RSSI, LQ, receiver battery, radio battery, signal bars, flight time, clock, model name, flight number). Default: State · Governor · Motor | VFR · Radio battery.
- Header settings are stored in the model's data file (line `kopf=`), storage format unchanged (8); an older version ignores the line. VFR source is found automatically (`vfr.lua`, AppID 0xF010, else 0xF011).
- Flight list texts are prepared in wakeup, paint only draws; fitted texts on the flight list are measured once per position; font size per scale is calculated once.

## 1.19.0 (30.11.2026)

- Layout type 1 like Glider (common look of all Ethos Luas): status bar with pills (OK/WARNING/ALARM, flight mode, ARMED/SAFE), model name, RSSI and page counter (tap = other page); separate message line below it with the reason on a warning (orange) or alarm (red), instead of the flashing red header. Compact view with the Glider bar. Round gauges, bars and tiles unchanged. Header, pills and message line come verbatim from Glider `zeichnen.lua` (new file).
- Safe saving of flight count and flight list: written to `<file>.neu`, then the old file removed and renamed; reading falls back to `.neu`.
- Docs: manual intro shortened, manual EN «from 1.15.0»; menu text «Wie Sender» (DE).

## 1.18.0 (30.11.2026)

- Unified look of all Ethos Luas: colours like Ethos 26.2 in light and dark (page, tiles, lines, text, accent). No blue or yellow any more: rings and stripes use the accent colour, max/min lines and headings use the secondary text colour. Coloured text in light theme uses darker green/orange/red (≥ 4.9:1); text on green/orange/accent surfaces is black.
- Alarm: the reason is shown in plain text in the red header instead of the model name (e.g. «ALARM CELL VOLT»); in the compact view instead of profile/rate. The affected tile keeps its red frame.
- Texts: «MIN» instead of «LOW»/«TIEF», «U/min» / «rpm», space between value and unit (two spaces for large values), German thousands separator from 10'000 («12'400»).
- Widget menu: new group order (… alarms › flight and motor switch › flights without touch › RPM callout › display); in «Display» language first, then theme. Stored settings unchanged (same storage order).

## 1.17.4 (29.11.2026)

- Light theme: small labels and secondary text (flight details, list header, «n total», dialog line) use the new role «secondary» R(84,94,108) instead of grey (better contrast); grey now only means «no value». Accent stripe light R(84,94,108). Dark theme byte-identical. Manual: own section «Theme».

## 1.17.3 (29.11.2026)

- Light theme: text on coloured areas follows the shared rule – dark on green/orange/yellow/grey (ARMED/SAFE pill, YES button, «!»), white on red/blue (flashing alarm header). Better contrast; dark theme unchanged.

## 1.17.2 (29.11.2026)

- Light theme, boxes with their own background colour from the Studio file: their text colours stay as in the file; on a dark own background (luminance < 0.5) title and secondary text use the dark colours. Shared rule of all widgets.

## 1.17.1 (29.11.2026)

- Light theme: colours from Studio files are adapted (shared rule of all widgets): almost white or grey becomes the text colour, other light colours (luminance ≥ 0.6) are darkened in the same hue; darker colours stay. Fixes invisible white values (e.g. BEC, used capacity, flights in the Lua-Studio template «Original») on a white box. Dark theme unchanged.

## 1.17.0 (29.11.2026)

- Theme light/dark: new setting «Theme» (menu «Display and flight count»): «Like radio» (default) / «Light» / «Dark». «Like radio» follows System › General › Theme of the radio within about 1 s. Dark looks exactly as before; light uses the shared light colour table of all widgets. Stored in the slot of the language (storage format 8), settings from older versions are kept, theme starts at «Like radio».

## 1.16.0 (22.11.2026)

- One layout for all models: `Standard.heli.lua` (same locations as before) applies to every model without its own file. Order: choice in the widget menu, then `<ID>.heli.lua` of the model, then `Standard.heli.lua`, then the built-in display. Menu entry «Default (all models)»; «automatic» shows in brackets what applies. Changes on the radio stay per model (`<ID>.heli.funke.lua`). Info file: studioWahl "standard". A model named «Standard» uses the file as its own model file.

## 1.15.1 (22.11.2026)

- Clean-up after the final review: unused «symbols missing» note removed, shared reference studio_symbole.lua as in Electric 0.8.1 (83f4c74), docs: template «With symbols» only until 1.14.4. No functional change.

## 1.15.0 (22.11.2026)

- Symbols removed completely: no symbol masks are loaded or drawn, the menu line «Show symbols» is gone; symbols in older Studio files and «symbole=» in data files are silently ignored. Decoration lines/frames/texts stay.

## 1.14.4 (22.11.2026)

- Symbols as large as the text: titles keep the normal size; the symbol in the box header uses the largest mask (12/16/24 px from Lua-Studio 0.10.6) not higher than the title, centred on the title line (shared reference studio_symbole.lua, as Electric 0.7.5). New menu line «Show symbols» (default on), stored in the model's data file.

## 1.14.3 (22.11.2026)

- «Unit already in the title» now only counts the unit as a word of its own (before it: start, space or opening bracket; after it: end, space, closing bracket or %), so «A» in «Akku» no longer hides the unit.

## 1.14.2 (22.11.2026)

- Box header: no large bold unit any more – «bold» is shown like «unit at value» (small); if the title already contains the unit (e.g. «Battery %»), the unit is left out; next to a symbol the title is as high as the symbol (at most a third of the box). Same rule as Electric 0.7.3.

## 1.14.1 (22.11.2026)

- Studio notes («view adapted», «file faulty», «no matching view») now appear in the widget's own header (instead of the model name, compact: instead of profile/rate) and no longer cover the bottom row of values. Fix: after returning to a window size with an exact view, «adapted» is reset. Info file: `hinweis` now also carries the «view adapted» text. Remaining system names removed from code comments and test names.

## 1.14.0 (22.11.2026)

- The Studio layout is always found: the widget searches `SCRIPTS:/studio/`, `SD:/scripts/studio/` and `RADIO:/scripts/studio/`; if the file name does not match the model, choose the file in the widget menu under «Studio layout» (the choice wins over the model name). If no view matches the window size exactly, the view with the most similar aspect ratio is scaled to fit (5 s note «Studio: view 800x480 adapted»); decoration is left out in a scaled view, places that get too small become a number or are left out. A broken file or a missing view shows a note line at the bottom. New info-file fields studioQuelle, studioWahl, ansichtGenutzt, angepasst, hinweis. Storage format 7 (battery type shares a slot), settings from 1.5.0–1.13.1 are kept.

## 1.13.1 (21.11.2026)

- Governor field without governor telemetry now shows «no governor» / «kein Governor» (was a system name).
- Docs: Heli is described as a widget for any heli with telemetry (any flybarless system, ESC with telemetry or FrSky
  sensors); no system names any more. Manuals (PDF) and packages `Heli-1.13.1.zip` / `Heli-1.13.1-share.zip` rebuilt.
  No other functional change.

## 1.13.0 (21.11.2026)

- **Renamed from «Heli RF» (`helirf`) to «Heli» (`heli`) – breaking: old models must re-add the widget; Studio files must be renamed or re-transferred.** Widget key and folder on the radio `heli`, Studio files `<ID>.heli.lua`, `.heli.funke.lua`, `.heli.info.json`, `"lua": "heli"` in `beschreibung.json` and the info file.
- Transition: if `<ID>.heli.lua` is missing but an old `<ID>.helirf.lua` exists, Heli reads it and logs «old studio file found, please re-transfer». Flight data (`daten/<model>.txt`) are read from `scripts/helirf/daten/` if `scripts/heli/daten/` has none (read only); the next save writes them to the new folder. Settings stored in the widget are kept when only the widget key in the model is switched from `helirf` to `heli`; `test/update_test.py` checks reading the settings of every version from 1.5.0 to 1.12.0.
- Packages `Heli-1.13.0.zip` and `Heli-1.13.0-share.zip`. Docs, wiki and simulator pictures renamed. No other functional change from 1.12.0.

## 1.12.0 (21.11.2026)

- **«Auch bei Motor aus» je Alarm** (Wunsch des Users, Lua-Studio-Format 2 §3.5): Im Menü hat jede Alarmgruppe den
  Haken «Auch bei Motor aus», ab Werk ein. Ohne Haken schweigt der Alarm (Ton, Vibration, Ansage), solange der
  Motorschalter auf «Stellung Motor aus» steht; die Anzeige wird trotzdem orange bzw. rot. Ohne Motorschalter gilt der
  Haken nicht. «Drehzahl verloren» kommt immer.
- **Studio-Datei:** Je Grenze `beiMotorAus = true/false` (fehlt oder ungültig: `true`, ungültig mit Hinweis). Gilt auch
  für die weiteren Grenzen (Sensoren, Kanäle). Eine Änderung im Menü schreibt `beiMotorAus` in `.funke.lua`, `true` hebt
  ein `false` der Studio-Datei auf. `beschreibung.json` und Info-Datei melden `"beiMotorAus": true`.
- **Speicherformat 6:** Die Einstellung braucht keinen eigenen Platz im Widget-Speicher (dort passen nur rund 51 Werte),
  sie steckt im Platz von «Stellung Motor aus». Weiter 50 Werte. Alle Einstellungen ab 1.5.0 werden übernommen, der
  Haken steht danach überall auf ein. Eine ältere Version liest Format 6 nicht und nimmt Werkswerte.
- **Speicher freigeben beim Modellwechsel:** Der Kern hielt das zuletzt gezeichnete Widget fest, darum blieb nach einem
  Wechsel auf ein Modell ohne Heli RF fast der ganze Speicher belegt. Jetzt lässt der Kern das Widget nach jedem Bild los,
  und ist kein Heli-RF-Widget mehr da, gibt `main.lua` den Kern frei (Finalizer der Widget-Tabelle, Ethos 26.2 kennt kein
  `close`).
- **Korrektur (schon vor 1.12.0):** Ein Grenz-Eintrag der Studio-Datei ohne Stufen (ohne `warnung`, `alarm`, `aus`,
  z. B. nur `ansage = false` oder nur `beiMotorAus = false`) schaltete den überwachten Alarm ganz aus. Jetzt gilt dafür
  die Werkgrenze, nur `ansage`, `vibration` und `beiMotorAus` wirken. Dasselbe gilt für `warnung = false` zusammen mit
  `alarm = false` ohne `aus`: Ganz still wird ein Alarm nur mit `aus = true` (Entscheid des Users 20.11.2026).

## 1.11.0 (21.11.2026)

Lua-Studio-Format 2.
Ohne Studio-Datei und mit Format-1-Dateien zeichnet und rechnet Heli RF wie 1.10.1.
- **Format 2:** Heli RF liest Studio-Dateien mit `format = 1` oder `2`. Neu bei Format 2: Symbole im Platz (`symbol`,
  `symbolPx`), fette Einheit oben links (`einheitZeigen = "fett"`, `false` = keine Einheit) und Schmuck je Ansicht
  (`deko`: Symbol, Text, Linie, Rahmen). Prüfen, Laden und Zeichnen übernimmt die Referenz `studio_symbole.lua`
  wörtlich. Sie wird nur bei einer Format-2-Datei geladen. Die Symbole sind Graustufen-Masken aus
  `SCRIPTS:/studio/symbole/<name>_<px>.png`, die nur das Studio schreibt. Fehlt eine Datei oder ist sie kaputt, gibt es
  kein Symbol und unten den Hinweis «Studio: n Symbole fehlen». Symbole und Schmuck ändern keine Grenze, keine Ansage
  und keinen Alarm.
- **Feldprüfung in Stücken zu höchstens 8 Einträgen** (vorher 15), jetzt auch für Einstellungen und das Zusammenführen
  der Einstellungen. `werte`, `grenzen` und `einstellungen` gelten bis 48 Einträge, ab dem 49. verworfen mit Hinweis.
  **Abweichung von §7.1:** Das Anwenden bleibt ein Aufruf. Es läuft über die festen internen Listen des Luas (nicht
  über die Einträge der Datei), seine Grösse hängt also nicht von der Datei ab.
- **Kanäle der Studio-Datei:** ausser der Kategorie «keine» wird jetzt auch geprüft, ob der Wert vorhanden ist.
- Ansagen und Alarme: Ein Alarm spielt weiterhin immer den Ton, auch bei `ansage = false`, `vibration = false`
  und bei Motorschalter «aus». Ganz still bleibt ein Wert nur mit `aus = true`. Eine fehlende WAV blockiert nichts.
  Gegenüber 1.10.1 unverändert.
- `studio/beschreibung.json`: `formate: [1, 2]`, Vorlagen «Heutiges Aussehen» und «Mit Symbolen» für 800 × 480 und
  784 × 316 (Vorschlag von Lua-Studio).
- **Sensorsuche:** Der Start der automatischen Suche läuft jetzt über zwei Aufrufe (erst die Kennungstabelle, dann
  der Index).

## 1.10.1 (20.11.2026)

Korrekturen am Studio-Teil (dieselben Schwächen wie bei Elektro 0.3.2).
- **Sensoren der Studio-Datei und Info-Datei:** Am Sender liefert `system.getSources` mit
  einer Tabelle als Filter eine leere Liste, und `system.getSource` über die AppID ein Objekt ohne Wert. Heli RF holt
  die Sensorliste jetzt mit der Kategorie als Zahl (wie die Sensorsuche) und sucht Studio-Sensoren darin über AppID,
  Teilwert und Physical ID, in Stücken über mehrere Aufrufe. Vorher hätten Studio-Plätze mit Sensoren am Sender «---»
  gezeigt, Sensor-Grenzen nie ausgelöst und die Info-Datei keine Sensoren enthalten. Kanäle wie bisher.
- **Governor-Rückfall:** Eigene Sensoren mit den AppIDs 0x5125/0x5122 sucht Heli RF ebenfalls in der Sensorliste
  (alle 30 s, solange nicht beide gefunden sind; vorher alle 5 s). Der Hauptweg über die S.Port-Rahmen bleibt unverändert.
- **Befehlsgrenze:** Grosse gültige Studio-Dateien überschritten die Befehlsgrenze in einem Aufruf, beim Laden und
  im Betrieb. Werte, Grenzen und Zusammenführen laufen jetzt in Stücken. Im Betrieb prüft Heli RF die Grenzen für Sensoren und Kanäle im Ring, je
  Aufruf 10; Grenzen, die gerade warnen, alarmieren oder entprellen, zusätzlich in jedem Aufruf (höchstens 6), mit
  derselben Entprellung (1 s) wie bisher. Bis 10 Grenzen ändert sich nichts; bei 160 Grenzen kommt ein neuer Alarm
  nach rund 2 s statt nach 1 s.
- **Alarm nie ganz stumm (Entscheid des Users):** geprüft, war schon so: Bei `ansage = false` und/oder
  `vibration = false` kommt beim Alarm immer der Ton, auch bei Motorschalter «aus»; ganz still nur mit `aus = true`.
  Stille Einträge gibt es darum nicht, sie können keine Ansagen blockieren. Ohne Studio-Datei wie 1.10.0.

## 1.10.0 (20.11.2026)

- Neu: Lua-Studio-Format v1. Liegt auf der Funke `SCRIPTS:/studio/<Kennung>.helirf.lua`, liest Heli RF sie beim
  Modellwechsel in Schritten (Referenz-Ladefunktion, Erlaubtliste, Feldprüfung) und übernimmt Einstellungen,
  Grenzen, Wert-Anpassungen und eigene Ansichten (Vollbild 800 × 480 bzw. Kompaktansicht, je 16 Plätze in sechs
  Darstellungsarten, höchstens 2 Kurven). Fehlt in den Grenzen ein Eintrag, gilt die Werkgrenze (Zelle nach Akkutyp);
  nur `aus = true` schaltet einen Alarm ab. Sensoren und Kanäle der Studio-Datei können eigene Grenzen haben (Ton
  und Vibration).
- Neu: Änderungen im Widget-Menü gehen mit Studio-Datei nach `.funke.lua` (die Studio-Datei bleibt unverändert,
  der Widget-Speicher auch). Menüzeile «Studio-Datei» mit Zustand und «Zurück auf Studio-Stand» bzw. ohne Datei
  «Zurück auf Standard». Kaputte oder zu neue Datei: Standard und Hinweis unten (8 s), danach «!» oben rechts.
- Neu: Info-Datei `<Kennung>.helirf.info.json` (Sensorliste, Fenstergrössen, Modellpfad) für Lua-Studio.
- `studio/beschreibung.json` beschreibt Werte, Einstellungen, Standard-Ansichten und Werkgrenzen für das Studio.
- Ohne Studio-Datei arbeitet Heli RF wie 1.9.1. Speicherformat unverändert (5).

## 1.9.1 (20.11.2026)

- Behoben: Governor und SCHARF/SICHER blieben am Sender leer (per Lua angelegte DIY-Sensoren bekamen dort keine
  Werte, im Simulator schon). Heli RF liest die Governor-Rahmen 0x5125 und 0x5122 jetzt direkt aus der Telemetrie
  (`sport.getSensor` mit `popFrame`), unabhängig von der Physical ID. Es muss kein Sensor
  mehr angelegt werden; der Menüknopf «Governor + Scharf › Anlegen» fällt weg. Von Hand angelegte
  Sensoren mit diesen AppIDs gelten weiter, wenn keine Rahmen kommen.

## 1.9.0 (20.11.2026)

- Neu: Kompaktansicht für das Ethos-Layout mit Kopf- und Fussleiste (784 × 316, 630 × 258, 472 × 210). Das Widget
  erkennt sie am Seitenverhältnis (Höhe unter halber Breite). Oben eine schmale Leiste mit Flugzeit, SCHARF/SICHER,
  Profil/Rate und Empfang, darunter vier Tachos und acht Felder (Governor, Zelle, Verbraucht, BEC, Flugmodus,
  Empfang, Leistung, Flüge). Statt «nur im Vollbild» steht nur noch in sehr kleinen Feldern «Feld zu klein».
- Neu: Feld **Governor** an der Stelle des Heli-Bilds: Zustand des Governors im Flybarless-System (AppID 0x5125, Zustände 0–9
  nach Firmware des Flybarless-Systems) mit Pille SCHARF/SICHER (Arming-Flags 0x5122, Bit 0; ohne diese Werte folgt die Pille
  dem Motorschalter). Bei «Drehzahl verloren» (Fallback) roter Rahmen, Ton, Vibration und die neue Ansage
  `drehzahl_verloren` (höchstens alle 10 s; ein kurzer Telemetrie-Ausfall löst sie nicht erneut aus).
- Neu im Menü (Sensoren): Knopf «Governor + Scharf › Anlegen» legt die beiden Sensoren an, die Ethos
  nicht selbst anlegt (nur auf Knopfdruck, keine doppelten).
- Heli-Bild (heli.png, heli_m.png, heli_k.png) entfernt: kein Bildspeicher mehr nötig.
- Speicherformat unverändert (5): alle Einstellungen bleiben.

## 1.8.1 (20.11.2026)

- Behoben: Die Sensorsuche brach am Sender mit «Max instructions count reached» ab und ordnete
  nichts zu (jeder Sensor wurde mit allen 141 Einträgen der Kennung verglichen). Jetzt wird `kennung.lua` einmal nach
  Bereich (16 AppIDs) in einen Index umgebaut, und die Suche läuft verteilt über mehrere Aufrufe: höchstens 10
  Sensoren je Weckruf, auch der Namens-Rückfall. Nach «Suchen» im Menü erscheint das Fenster «Suche läuft …», bis die Suche fertig ist.
- In einem zu kleinen Feld (unter 400 × 250, z. B. Zone im Layout 2×2) zeigt das Widget nur «nur im Vollbild» /
  «full screen only» statt eines abgeschnittenen Bildes.
- Im Repo: englische
  Anleitung `docs/Heli RF - Manual.pdf`, README deutsch und englisch, Vorlagen für Fehlermeldungen und Wünsche,
  GitHub-Release mit ZIP.

## 1.8.0 (20.11.2026)

- Automatische Sensorsuche nach den gemeinsamen «Vorgaben Sensorzuordnung»: FrSky-Sensoren werden an AppID und
  Teilwert erkannt (gemeinsame Tabelle `kennung.lua`), nicht mehr am Namen. Je Feld gilt eine feste Rangfolge, z. B.
  Akkuspannung ESC → Spannung (0x0210) → RB-35 Bat1 → Bat1 → RB → RB-25 → D-Hub; BEC: BEC-Spannung → Empf.-Batt. →
  RB-Ausgang; Reglertemperatur: ESC Temp. vor Temp. 1; Drehzahl: «Headspeed» → Drehzahl (0x0500) → ESC U/min.
- Abweichende Belegung bei Flybarless-Systemen beachtet: 0x0900 (Spannung der Steuerplatine) nie als Akku, 0x0910 (Ø-Zelle) als Zellenspannung,
  0x0222/0x0229 (BEC-Strom) nie als Akkustrom, 0x0600 als Akku-%. Ein 0x0600-Wert über 100 (Betaflight/INAV: mAh)
  gilt nicht als Akku-%.
- Mehrere passende Sensoren (Instanzen oder gleiche AppID auf mehreren Physical IDs): Wahl nach gültigem Wert, dann
  tiefster Instanz, dann Standard-Physical-ID; im Menü steht «n Sensoren passen, gewählt: … – bitte prüfen».
- Im Menü steht neben jedem Sensorfeld AppID und Physical ID (z. B. «[0B50/0A]»).
- Sensoren ohne Kennung (eigene Sensoren 0x5xxx, berechnete Sensoren, ELRS/CRSF): wie bisher über Name und Einheit.
  Per Lua angelegte Sensoren ohne Teilwert werden bei gepackten AppIDs über die Einheit zugeordnet.
- Speicher: Die Suche (`suche.lua`, `kennung.lua`) wird nur während der Suche geladen und danach freigegeben.
  Speicherformat unverändert (5): gespeicherte Zuordnungen und Einstellungen bleiben.

## 1.7.3 (19.11.2026)

- Nur Gesamtspannung, kein Zellensensor und Zellenzahl auf «automatisch» (0): Die Kachel «Zelle» zeigt jetzt gut
  sichtbar in Orange «ZELLEN? im Menü» (englisch «SET CELLS in menu»). Bisher stand dort nur «--», und der
  Zellenalarm blieb still. Geschätzt wird die Zellenzahl bewusst nicht; mit eingestellter Zellenzahl gilt wie
  bisher Gesamtspannung ÷ Zellenzahl, samt Alarm.

## 1.7.2 (19.11.2026)

- Nach einem Neuladen der Skripte ruft Ethos die Widgets teils ohne Widget-Objekt auf. Heli RF meldete dann laufend
  «attempt to index a nil value (local 'w')», bis der Lua-Speicher voll war. Jetzt prüfen
  alle Aufrufe (wakeup, paint, event, Menü, Lesen, Schreiben) zuerst, ob das Widget-Objekt da ist, und tun sonst nichts.

## 1.7.1 (19.11.2026)

- Zellen-Alarm folgt dem Akkutyp: Beim Wechsel des Akkutyps gelten die Werkswerte des neuen Typs (LiPo und LiHV
  3,60 / 3,50 V, Li-Ion 3,10 / 3,00 V), solange die Schwellen noch auf dem Werkswert stehen. Selbst eingestellte
  Schwellen bleiben. Ein Modell, das mit 1.7.0 schon auf Li-Ion stand und noch die LiPo-Werkswerte hat, bekommt beim
  Laden die Li-Ion-Werte. Der Werkswert im Zahlenfeld (Zurücksetzen) folgt ebenfalls dem Akkutyp.

## 1.7.0 (19.11.2026)

- Neue Einstellung **Akkutyp** (LiPo, LiHV, Li-Ion) unter Akku: Die %-Schätzung aus der Ruhespannung nimmt die passende
  Kennlinie (LiHV voll bei 4,35 V, Li-Ion flacher bis 3,0 V). Ab Werk LiPo wie bisher.
- Menüzeile «Akku % kommt von»: zeigt laufend, ob ein Akku-%-Sensor (z. B. vom Flybarless oder Regler) gilt, ob er
  zugewiesen ist, aber keinen Wert liefert, oder ob die eigene Schätzung gilt. Ein %-Sensor geht immer vor; geschätzt wird nur ohne ihn.
- Speicherformat 5: Das seit 1.4.1 unbenutzte Feld «Akku-Profil» belegt keinen Platz mehr, dafür der Akkutyp (weiter 50
  Werte). Einstellungen aus allen früheren Formaten werden übernommen.

## 1.6.2 (19.11.2026)

- Zellenspannung: Ist ein Zellensensor (FLVSS, in Ethos «LiPo») zugewiesen, gilt die tiefste Zelle. Vorher kam die
  Summe seiner Zellen (z. B. 15,94 V statt 3,98 V), und Zellenanzeige und Zellenalarm stimmten nicht. Ein anderer
  Sensor über 5 V gilt als Gesamtspannung und wird durch die eingestellte Zellenzahl geteilt.
- Automatische Sensorsuche: «LiPo» (FLVSS) wird als Zellenspannung erkannt (nicht mehr als Akkuspannung),
  «Kraftstoff» (deutscher Ethos-Name des Fuel-Sensors, bei Flybarless-Systemen oft die Restladung) als Akku %.
- Anleitung: Hinweis zur Reglertemperatur, die Ethos bei 100 °C begrenzt.

## 1.6.1 (18.11.2026)

- Drehrad: Rechtsdrehen auf der Anzeige öffnet die Flugliste, dort wählt Drehen den Flug (rechts = nach unten, links = nach
  oben, die Liste rollt mit); links über den obersten Flug hinaus geht es zurück zur Anzeige. Vorher blieb das Bild
  beim Drehen scheinbar stehen.
- Wischen zwischen Anzeige und Flugliste: Die Seite wechselt schon während des Wischens; ein Loslassen ohne
  Fingerposition bleibt nicht mehr hängen.
- Suite-Paket: Dateiliste mit Ordner (`helirf/*`, `helirf/audio/**`). Mit 1.6.0 meldete die Suite «Ein
  Wildcard-Selektor in "files" hat keine Datei gefunden».
- Anleitung: Drehrad, Hinweise zur Installation (Sender verbunden, alten Ordner nicht löschen).

## 1.6.0 (17.11.2026)

- Paket für die FrSky Suite: Installation über «Lua-Bibliothek › Von lokaler ZIP installieren».
- Sender ohne Berührung (X14, X10, X12): Menügruppe «Flüge ohne Berührung» (Seite umschalten, Flug wählen, Flug
  löschen, laufenden Flug beenden, Rückfrage «Flug beendet?» als Pause schliessen, Liste löschen), alle Knöpfe mit
  Rückfrage; auch «Verbrauch zurücksetzen» fragt nach. «Flug wählen» 0 = oberste Zeile; eine Nummer, die es nicht
  gibt, löscht nichts.
- Zu langer Text wird mit Punkt gekürzt (z. B. Flugmodus auf kleinen Displays).
- Anleitung nach den festen Kapiteln (1 Was du brauchst … 11 Welche Sender); Bildersatz vollständig.
- Eigenes Heli-Bild für 640 × 360, Felder zum Antippen mindestens
  32 Punkte hoch, Rückfrage auf kleinen Displays breiter.
- Anleitung: Installieren über die Suite, Bedienung ohne Berührung, Abschnitt «Welche Sender».
- Projekt an den festen Aufbau angeglichen (Ordner wie das Repo `heli-lua`, `docs/bilder-simulator`,
  `docs/anleitung`, `docs/konzept`, `dist/`).

## 1.5.2
- Wird der laufende Flug ohne Motorschalter gelöscht, beginnt erst nach dem Stillstand des Rotors ein neuer.
- Anleitung: Hinweise zum Löschen des pausierten und des laufenden Flugs, zur Sprache nach dem Aktualisieren und
  zu den Bildschirmgrössen (X18RS-Simulator 800 × 480; 480 × 320 nachgestellt), sauberere Seitenumbrüche.

## 1.5.1
- Beim Übernehmen älterer Einstellungen gilt als Sprache «wie der Sender» (früher war Englisch der Werkswert, das Menü
  blieb darum nach dem Aktualisieren englisch).
- Anleitung: Bild der Gruppe «Flug und Motorschalter» mit den Werten ab Werk, im Abschnitt 8.

## 1.5.0
- Einzelne Flüge löschen: Flug antippen, «FLUG n LÖSCHEN», Rückfrage. Der Flugzähler geht um eins zurück, spätere
  Nummern rücken nach. Auch der laufende oder pausierte Flug ist löschbar.

## 1.4.1
- Anzeige des Akku-Profils («P3») entfernt; der Platz im Speicher bleibt reserviert.

## 1.4.0
- Zwei Schwellen je Überwachung: grün, orange (nur Anzeige), rot (Umrandung, Ton, Vibration, Ansage).
- Tachos mit 270° statt Vollkreisen; darunter MAX = höchster gemessener Wert mit diesem Akku.
- Sichtbarer Knopf zum Zurücksetzen des Verbrauchs.
- Ansage «Autorotation» nach Motor aus per Schalter, wiederholt, bis der Rotor steht.
- Alles deutsch und englisch (Anzeige, Rückfragen, Menü), Einstellung «wie der Sender».
- Sprachdateien deutsch und englisch für die fünf Alarme und «Autorotation»; der Alarm nennt zuerst das Wort, dann den Wert.
- Offener (pausierter) Flug übersteht das Ausschalten des Senders; Flugliste lässt sich rollen; Zeile «Pause»
  antippen fragt nochmals.
- Speicherformat 4 (50 Werte); ältere Formate werden übernommen, Orange wird aus der roten Schwelle abgeleitet.

## 1.3.0
- Seite 2 «Flüge»: Liste der letzten 20 Flüge, Werte des angetippten Flugs, Liste löschen.
- Flug-Erkennung per Motorschalter mit Rückfrage «Flug beendet?» und Pause; Stellung «Motor aus» einstellbar.
- Rückfragen zeichnet das Widget selbst.
- Alarme: der am längsten nicht gemeldete kommt zuerst; die Drehzahlansage hat Vorrang.

## 1.2.0
- Vier weitere Alarme mit einstellbarer Schwelle: Akku %, Zellenspannung, BEC-Spannung, Verbrauch.
- Schneller Akkuwechsel wird erkannt (Sensor zählt wieder ab 0).

## 1.1.0
- Verbrauch zurücksetzen (Antippen mit Rückfrage, Knopf im Menü, «Flug zurücksetzen» von Ethos).
- Akku % mit Startwert aus der Ruhespannung statt immer 100 %.

## 1.0.0
- Erste Fassung: Vollbild-Anzeige, Warnung Reglertemperatur ab 80 °C, Drehzahlansage bei Gas −25 %,
  Flugzähler, automatische Sensorsuche (Flybarless-Sensoren und übliche FrSky-Namen), Anpassung an 480 × 320.
