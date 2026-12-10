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

## Telemetrie einspielen: `telemetrie.lua`

Makro-Bibliothek für `simulator.injectSPortFrame`. Nach `/macros/telemetrie.lua` im Simulator kopieren, dann im Makro:

```lua
local T = dofile("/macros/telemetrie.lua")
T.senden({ T.RSSI(80), T.VFR(97), { 0x10, 0x0210, 1260 } }, 5)   -- 5 s lang: RSSI, VFR 97 %, Spannung 12,60 V
```

Wichtig (gemessen mit Ethos 26.2.0):
- Ethos meldet die Telemetrie erst als aktiv, wenn laufend RSSI-Rahmen (AppID 0xF101) kommen: `T.RSSI(...)` immer mitsenden.
- VFR (0xF010) und RX VFR (0xF011) sind Verlustzähler: Ethos zeigt **100 minus Rohwert**. `T.VFR(97)` rechnet das um.
- Neue Sensoren erscheinen erst nach «Sensoren suchen» in Ethos oder durch die Sensorsuche des Luas.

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
