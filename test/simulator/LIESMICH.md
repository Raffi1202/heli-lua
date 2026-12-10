# Simulator-Tests (Ethos 26.2, ohne Funke)

Dieser Ordner enthält alles, um das Lua im offiziellen Ethos-Simulator ohne Fenster zu testen. Die Simulator-Dateien
selbst (WASM) gehören FrSky und liegen nicht im Repo, sie werden einmal heruntergeladen.

## Einmal einrichten

1. Node.js 18 oder neuer installieren.
2. Den Ethos-Simulator holen, eine der beiden Arten:
   - **Mit Claude Code:** Plugin installieren: `/plugin marketplace add FrSkyRC/ethos-tools`, dann `/plugin install ethos@ethos-tools`.
     Der Befehl `startSimulator` (oder `node run_wasm.js --radio X18RS-EU --release 26.2.0`) lädt den Simulator in den
     Cache (`~/Library/Caches/ethos-tools` auf macOS, sonst `~/.cache/ethos-tools`). `sim.cjs` findet ihn dort selbst.
   - **Von Hand:** Im Release 26.2.x auf github.com/FrSkyRC/ETHOS-Feedback-Community das Asset
     `X18RS-WebSimulator.zip` laden, entpacken und `ETHOS_SIM_JS=/pfad/X18RS_EU.js` setzen.

## Treiber `sim.cjs`

```
node test/simulator/sim.cjs ablauf.json
```

`ablauf.json` beschreibt, was passiert (Kopf von `sim.cjs`): Skripte ins Simulator-Dateisystem kopieren,
Grundstand einspielen (`"abbild": "test/simulator/grundstand-X18RS"`), dann zeitgesteuerte Schritte
(`tipp`, `wisch`, `halte`, `taste`, `makro`, `bild`, `sichern`, `ende`). Lua-`print` erscheint auf der Konsole.

`grundstand-X18RS/` ist eine leere Funke (Sprache Englisch, ein leeres Modell «New model»), damit keine Erststart-Fragen
kommen. Nach dem Start erscheint nur die Checkliste «Throttle is not idle»: mit `{"t":3000,"tipp":[705,390]}` bestätigen.

Für die Bedienung von Hand (Bildschirmfotos, Tippen, Schalter) eignet sich auch
`node run_wasm.js --radio X20RS-EU --release 26.2.0 --root-directory <ordner> --serve --port <N>` aus dem Plugin
(Beschreibung in dessen `run_wasm.md`). Mehrere Simulatoren laufen parallel, wenn jeder einen eigenen Port hat.

## Live-Test mit Telemetrie (Widget mit echten Werten)

Erprobt mit Ethos 26.2.0, X18RS. Vier Schritte:

1. Simulator mit eigenem Ordner starten, darin Grundstand, Skript und Makro-Bibliothek:
   ```
   mkdir -p sim/scripts sim/macros sim/documents
   cp -R test/simulator/grundstand-X18RS/* sim/
   cp -R src/<skript> sim/scripts/
   cp test/simulator/telemetrie.lua sim/macros/
   node <plugin>/run_wasm.js --radio X18RS-EU --release 26.2.0 --root-directory sim --serve --port 8861
   ```
2. Modell vorbereiten: HF-Modul ein (ohne Modul keine Telemetrie), Widget im echten Vollbild ohne Ethos-Leisten
   auf Seite 1 (`--layout full_screen` gibt die Ansicht mit Ethos-Leisten, bei vielen Widgets die Kompaktansicht),
   Start-Checkliste aus:
   ```
   python3 test/simulator/modell-vorbereiten.py --port 8861 --widget <KEY> --ohne-checkliste
   ```
   `<KEY>` ist der Widget-Schlüssel in `src/<skript>/main.lua` (`local KEY = ...` oder `key = ...`).
3. Makro schreiben (z. B. `sim/macros/test.lua`): Sensoren anlegen, Telemetrie senden, Bild machen:
   ```lua
   local T = dofile("/macros/telemetrie.lua")
   T.sensor("VFR", 0x1A, 0xF010, UNIT_PERCENT, 100)
   T.sensor("RPM", 0x1B, 0x0500, UNIT_RPM, 300000)
   T.senden({ T.RSSI(80), T.VFR(97), { 0x1B, 0x0500, 95000 } }, 20)
   simulator.screenshot("/documents/test.png")
   ```
4. Makro starten und Bild ansehen (liegt danach in `sim/documents/`):
   ```
   node <plugin>/run_wasm.js startMacro /macros/test.lua 60000 --port 8861
   ```

Hinweise:
- Ein laufendes Makro sperrt die anderen Befehle (Antwort «busy»). Lange Abläufe deshalb in mehrere Makros teilen.
- Signalverlust: einfach keine Rahmen mehr senden (Makro mit `simulator.sleep(...)`); Löschen: `T.alleLoeschen()`.
- Schalter und Knüppel: Befehle `setSwitch I V` und `setAnalog I V`, Tasten mit `press`, Tippen mit `touch X Y`.
- Nachkommastellen: `T.sensor(name, phys, app, einheit, höchst, dezimalen)` setzt `decimals` und `protocolDecimals`
  (Rohwert 1260 mit 2 Dezimalen = 12,60). `protocolDecimals` geht beim Neuladen des Modells verloren.
- `reload SCRIPTS` lässt ein laufendes Widget im Simulator stehen (keine Aktualisierung mehr). Danach das Modell neu
  laden: `loadModel model01.bin`.
- Grundstand gibt es nur für X18RS. Auf X20RS (`--radio X20RS-EU`) kommen beim ersten Start Sprachfrage,
  «Speicherfehler, Standard wiederhergestellt» und die Checkliste: von Hand bestätigen, dann Schritt 2.
- Lua-Tests laufen mit Lua 5.4 und 5.5.
- Sensorsuche des Luas: Das Lua findet die mit `T.sensor` angelegten Sensoren; die Suche läuft in Schritten,
  einzelne Felder können einige Sekunden später erscheinen.

## Telemetrie einspielen: `telemetrie.lua`

Makro-Bibliothek für `simulator.injectSPortFrame`. Nach `/macros/telemetrie.lua` im Simulator kopieren, dann im Makro:

```lua
local T = dofile("/macros/telemetrie.lua")
T.senden({ T.RSSI(80), T.VFR(97), { 0x10, 0x0210, 1260 } }, 5)   -- 5 s lang: RSSI, VFR 97 %, Spannung 1260 (Rohwert)
```

Wichtig (gemessen mit Ethos 26.2.0):
- Ethos meldet die Telemetrie erst als aktiv, wenn laufend RSSI-Rahmen (AppID 0xF101) kommen: `T.RSSI(...)` immer mitsenden.
- Telemetrie läuft nur mit eingeschaltetem HF-Modul (Schritt 2 oben).
- Ethos legt im Simulator keine Sensoren von selbst an: `T.sensor(name, physId, appId, einheit, höchstwert)`.
  Ohne Höchstwert begrenzt Ethos DIY-Sensoren auf 10000.
- Ein DIY-Sensor zeigt den Rohwert unverändert, auch mit der AppID von VFR: `T.VFR(97)` sendet 97.
  (Ein von Ethos selbst erkannter VFR-Sensor ist ein Verlustzähler und zeigt 100 minus Rohwert.)
- Keinen Sensor mit AppID 0xF101 (RSSI) anlegen, sonst meldet Ethos «Telemetrie nicht aktiv».

## Gelöschte Sensoren

Gemessen mit Ethos 26.2.0 (Simulator X18RS), `model.createSensor` und `sensor:drop()` im Makro:
- Ist der Sensor gelöscht, liefert eine vorher gemerkte Quelle `name() == "---"`, `appId() == nil` und `value() == 0`.
- Das bleibt so, auch wenn danach ein gleichnamiger Sensor neu angelegt wird. Die alte Quelle zeigt nicht auf den neuen Sensor.
- Fehlt nur das Signal (Sensor vorhanden, keine Daten), bleibt `name()` erhalten.

Was die Testrunde sonst gefunden hat:
- Im Modell muss das HF-Modul eingeschaltet sein, sonst kommen keine Telemetrierahmen an.
- Sensoren legt man im Makro mit `model.createSensor` an.
- Während ein Makro läuft, sind andere Befehle des Servermodus blockiert (`busy`).
- `sim.cjs` kann nur X18RS.
