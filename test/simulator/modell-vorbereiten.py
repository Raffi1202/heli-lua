#!/usr/bin/env python3
"""Modell im laufenden Ethos-Simulator für einen Live-Test vorbereiten (Ethos 26.2).

Was das Skript macht (über run_wasm.js, das an einem Port mit --serve läuft):
  1. aktuelles Modell als JSON holen (getModelJson)
  2. HF-Modul (intern, ACCESS) einschalten: ohne Modul läuft im Simulator keine Telemetrie
  3. eine Seite mit dem Widget KEY als erste Hauptseite einsetzen (ohne Titel); Standard ist das echte Vollbild
     ohne Ethos-Leisten («full_screen_borderless»); --layout full_screen gibt die Ansicht mit Ethos-Leisten
  4. optional die Start-Checkliste («Throttle is not idle») abschalten
  5. JSON zurückspielen (applyModelJson) und nachlesen, ob alles übernommen wurde

Aufruf:
  python3 test/simulator/modell-vorbereiten.py --port 8861 --widget jet [--ohne-checkliste] [--layout full_screen]

run_wasm.js wird über ETHOS_RUN_WASM gefunden oder im Plugin-Cache von Claude Code
(~/.claude/plugins/cache/ethos-tools/ethos/*/run_wasm.js).
"""
import argparse
import glob
import json
import os
import subprocess
import sys
import tempfile

HF_MODUL = {
    "bands": [{"antenna": 0, "enable": 1, "power": 2}, {"antenna": 0, "enable": 1, "power": 1},
              {"antenna": 0, "enable": 0, "power": 2}],
    "channelsCount": 16, "channelsStart": 0, "enable": True, "failsafeMode": 2, "frequency": 0, "power": 0,
    "protocol": 0, "racingModeActiveCondition": None, "rawFlags": 0, "receivers": ["", "", ""],
    "registrationId": "", "settingsType": "access", "tandemFlexMode": 0, "type": 12,
}


def run_wasm_finden():
    p = os.environ.get("ETHOS_RUN_WASM")
    if p and os.path.isfile(p):
        return p
    treffer = sorted(glob.glob(os.path.expanduser("~/.claude/plugins/cache/ethos-tools/ethos/*/run_wasm.js")))
    if treffer:
        return treffer[-1]
    sys.exit("run_wasm.js nicht gefunden: ETHOS_RUN_WASM setzen (siehe LIESMICH.md)")


def befehl(rw, port, *args):
    r = subprocess.run(["node", rw, *args, "--port", str(port)], capture_output=True, text=True)
    if r.returncode != 0:
        sys.exit("Fehler bei %s: %s %s" % (args[0], r.stdout, r.stderr))
    return r.stdout


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--port", type=int, required=True)
    ap.add_argument("--widget", required=True, help="Schlüssel des Widgets (KEY in main.lua)")
    ap.add_argument("--layout", default="full_screen_borderless",
                    help="full_screen_borderless (Vollbild, Standard) oder full_screen (mit Ethos-Leisten)")
    ap.add_argument("--ohne-checkliste", action="store_true", help="Start-Checkliste abschalten")
    a = ap.parse_args()
    rw = run_wasm_finden()
    with tempfile.TemporaryDirectory() as d:
        quelle, ziel = os.path.join(d, "vorher.json"), os.path.join(d, "nachher.json")
        befehl(rw, a.port, "getModelJson", quelle)
        m = json.load(open(quelle))
        m["rf"]["modules"][0] = dict(HF_MODUL)
        m["screens"] = [s for s in (m.get("screens") or [])
                        if not any((w or {}).get("key") == a.widget for w in (s or {}).get("widgets") or [])]
        m["screens"].insert(0, {"key": a.layout, "widgets": [{"key": a.widget, "title": False}]})
        m["mainScreenIndex"] = 0
        if a.ohne_checkliste and isinstance(m.get("preflightChecks"), dict):
            m["preflightChecks"].update({"analogsChecks": 0, "failsafeCheck": 0, "switches": 0, "throttleValue": 0})
        json.dump(m, open(ziel, "w"))
        print(befehl(rw, a.port, "applyModelJson", ziel).strip())
        befehl(rw, a.port, "getModelJson", quelle)
        n = json.load(open(quelle))
        mods = ((n.get("rf") or {}).get("modules") or [{}])
        seiten = n.get("screens") or [{}]
        ok = (mods[0] or {}).get("enable") is True and \
            any((w or {}).get("key") == a.widget for w in (seiten[0] or {}).get("widgets") or [])
        print("HF-Modul ein und Widget auf Seite 1:", "ja" if ok else "NEIN")
        sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
