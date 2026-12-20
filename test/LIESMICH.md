# Tests von Heli

Alle Aufrufe gelten **aus dem Repo-Ordner** (`heli-lua/`). Mit «Lua» ist Lua 5.4 gemeint (`lua`, `lua5.4` oder über die
Umgebungsvariable `LUA` für die Python-Tests). «Simulator» heisst der Ethos-Simulator ohne Fenster (Node.js 18 oder neuer,
einmal einrichten wie in [simulator/LIESMICH.md](simulator/LIESMICH.md)). Treiber, Grundstand der Funke und Testmodell liegen
im Repo unter `test/simulator/`, das Testmodell enthält keine persönlichen Daten.

## Tests auf dem Mac ohne Simulator (nur Lua 5.4)

| Test | Zweck | Aufruf | Braucht |
|---|---|---|---|
| `suche_test.lua` | Sensorzuordnung (suche.lua + kennung.lua), Empfang VFR vor RSSI, Hintergrundsuche ersetzt nie eine belegte Quelle, «Suchen» ersetzt RSSI durch VFR, Wahl von Hand bleibt, Befehle je Aufruf unter 10 000 | `lua test/suche_test.lua` | nur Lua |
| `vfr-leiste-test.lua` | VFR-Quelle der Kopfleiste: gefundene Quelle bleibt im Betrieb, ein gelöschter Sensor («---») wird verworfen und neu gesucht | `lua test/vfr-leiste-test.lua` | Lua |
| `geloescht_test.lua` | gelöschte Telemetriesensoren (Quelle meldet «---»): Feld wird leer, Merker gelöscht, gedrosselt; Telemetrieverlust, Schalter und Geber leeren nie ein Feld | `lua test/geloescht_test.lua` | nur Lua (Ethos-Nachbildung aus `format2_test.lua`) |
| `update_test.py` mit `update_test.lua` | Update-Test: jede alte Version mit Tag im Repo (zurzeit v1.16.0 bis v1.20.0; ältere Stände haben keinen Tag), dazu `main` und der Stand `fbb8b75` (vor Format 10), schreibt Einstellungen, die aktuelle liest sie, speichert sie (Format 10: 13 Werte im Widget-Speicher; Zahlen, Studio-Wahl, Gaskanal und Motorschalter samt Schalterstellung in der Datei des Modells) und liest sie frisch wieder; Randwerte, Telemetrie-Sensor im Kanalfeld, unbekannte/kaputte Kanal-Zeilen, Studio-Datei aktiv, Rückfall Format 8 bei nicht schreibbarer Datei, Schreiben vor dem ersten Lesen, Rückweg auf v1.20.0 und main, Merker Empfang (`ra=`) und Kopfleiste, Flug löschen (Nummern rücken in der Datei nach), Dateigrösse unter 4096 Byte, Update-Absicherung (write direkt nach read; Datei nicht schreibbar: Widget-Speicher bleibt wie von `main`) und Vorrang (Format 8 im Speicher gilt vor den Zeilen der Datei), Menü «Studio-Layout» schreibt nur die Datei; dazu eine Gegenprobe (Absicherungen in einer Kopie von kern.lua abgeschaltet, der Test muss anschlagen) | `python3 test/update_test.py` | **voller Git-Clone mit allen Tags und `main`** (`git tag` zeigt v1.16.0 …), Python 3 |
| `studio_test.lua` | Lua-Studio-Dateien (test/studio/) laden: geladen / kaputt / zu neu, nie ein Absturz | `lua test/studio_test.lua` | nur Lua |
| `studio_dateien.py` | erzeugt die Studio-Testdateien in `test/studio/` neu | `python3 test/studio_dateien.py` | Python 3, Lua |
| `format2_dateien.lua` | erzeugt die Heli-Fassungen der Format-2-Testdateien in `test/format2/` | `lua test/format2_dateien.lua` | `test/format2-testdateien/` (liegt im Repo) |
| `format2_test.lua` | Format 2 (Symbole, Schmuck) gegen die Referenz in `test/referenz/` | zuerst `format2_dateien.lua`, dann `lua test/format2_test.lua` | nur Lua |
| `last-test.lua` | Lasttest: alle Ansichten, Fenstergrössen, Studio-Dateien, Befehle je Aufruf unter 10 000. **Dauer rund 10 Minuten** | `cd src/heli && lua ../../test/last-test.lua > last-test.log` (am besten im Hintergrund starten) | nur Lua |

## Tests im Simulator

Jeder Lauf startet den Simulator selbst (kein Port nötig), ausser `studio_sim.py`, `format2_sim.py` und `speicher_sim.py`.

| Test | Zweck | Aufruf | Braucht |
|---|---|---|---|
| `empfang_sim.py` | Empfang: erst RSSI (Merker), VFR erscheint, im Betrieb bleibt RSSI; erst «Suchen» setzt VFR; keine Meldung «0 neu zugewiesen». Dauer rund 1,5 Minuten | `python3 test/empfang_sim.py` | Node.js, Simulator |
| `loeschen_sim.py` | gelöschter Sensor im Simulator (`model.createSensor`, `sensor:drop()`): Feld wird leer, RSSI bleibt. Dauer rund 1,5 Minuten | `python3 test/loeschen_sim.py` | Node.js, Simulator |
| `zufallstest.py` | Zufalls- und Extremwerte, zufälliges Tippen und Wischen; Bestanden = kein Fehler. Dauer rund 1 Minute | `python3 test/zufallstest.py [klein] [abbild]` (`abbild` braucht `ETHOS_SIM_ABBILD` = Ordner mit einer ganzen Funke) | Node.js, Simulator |
| `bilder.py` | erzeugt die Bilder der Anleitung (Zustände, Grössen, Menüs) | `python3 test/bilder.py [Nummern]`; Umgebungsvariablen `HELI_ZIEL` (Ordner der Bilder), `HELI_HELL=<Ordner>` (helles Design) | Node.js, Simulator |
| `sim_hilfe.py` | gemeinsame Hilfen der drei Tests oben (kein eigener Aufruf) | – | – |
| `studio_sim.py` | Studio-Prüfungen im Simulator mit Bildern und Lua-Speicher | `python3 test/studio_dateien.py`, dann `python3 test/studio_sim.py --port 8803 [Fälle]`, `--liste` zeigt die Fälle. **Bekannt (schon vor 1.20.0):** 6 von 55 Fällen melden Befund (falsche_typen, falsche_typen_oben, grenzen_richtung, angriff_typisch, modellwechsel: Datei nicht gefunden, update_191: Tag v1.9.1 fehlt) | Node.js, Plugin `ethos-tools` (Umgebungsvariable `ETHOS_PLUGIN` = Plugin-Ordner mit `<Version>/run_wasm.js`), Simulator 26.2.0, freier Port |
| `format2_sim.py` | Pflichttests Format 2 im Simulator. **Seit 1.15.0 veraltet:** Symbole sind entfernt, die Zähler und der Hinweis «Symbole fehlen» treffen nicht mehr zu (Lauf gemeldet: Befund bei t01_05_15) | `lua test/format2_dateien.lua`, dann `python3 test/format2_sim.py --port 8803 [Fälle]` | wie `studio_sim.py` |
| `speicher_sim.py` | Speicherverbrauch bei Modellwechsel mit Format-2-Dateien. **Seit 1.15.0 veraltet**, bricht bei p12 mit «Datei nicht gefunden» ab | `python3 test/speicher_sim.py --port 8803` | wie `studio_sim.py` |

Hilfsdateien: `governor_makro.lua`, `suche_makro.lua`, `empfang_makro.lua`, `loeschen_makro.lua` (Makros im Simulator), `zufallstest-haken.lua`
(Haken für den Zufallstest), `format2_dateien.lua`, `studio/` und `format2/` (erzeugte Testdateien), `format2-testdateien/`
(Originale zum Lua-Studio-Format 2), `referenz/` (Referenzdateien des Formats), `studio-messen/` (Angriffsdateien).

## English summary

All commands run from the repository root. Lua-only tests need Lua 5.4 (`suche_test.lua`, `geloescht_test.lua`, `studio_test.lua`,
`format2_test.lua`, `last-test.lua`, which takes about 10 minutes and should be started in the background). `update_test.py`
needs a full git clone with all version tags. The simulator tests (`empfang_sim.py`, `loeschen_sim.py`, `zufallstest.py`, `bilder.py`) need
Node.js and the Ethos simulator as described in `test/simulator/LIESMICH.md`; the driver, an empty radio and a test model are
in `test/simulator/`. `studio_sim.py`, `format2_sim.py` and `speicher_sim.py` additionally need the `ethos-tools` plugin
(`ETHOS_PLUGIN`) and a free port.
