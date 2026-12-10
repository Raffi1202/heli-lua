#!/usr/bin/env python3
"""Heli: gelöschter Sensor im fensterlosen Ethos-Simulator (test/simulator/sim.cjs).

Aufruf (aus dem Repo-Ordner):  python3 test/loeschen_sim.py
Ablauf (loeschen_makro.lua): Sensor «Spannung» (0x0210) und RSSI anlegen, die Suche weist sie zu, dann sensor:drop().
Geprüft wird mit einem Haken in kern.lua:
  1. Vor dem Löschen steht die Quelle in qVolt, der Name ist «Spannung».
  2. Nach dem Löschen wird qVolt leer (Log «Sensor gelöscht, Feld leer: qVolt»); RSSI bleibt belegt.
  3. Telemetrie läuft weiter, kein anderes Feld wird geleert.
Das Testmodell hat schon gespeicherte Einstellungen; darum schaltet der Haken die automatische Suche wie bei einem
neu angelegten Widget ein (autoOffen). Braucht Node.js und den Ethos-Simulator (test/simulator/LIESMICH.md). Rund 2 Minuten.
"""
import os, sys
from sim_hilfe import HIER, lauf, plan, haken

HOOK = ('if not TESTA then TESTA = true w.autoOffen = true end '
        'if not TESTT or os.clock() - TESTT >= 1 then TESTT = os.clock() local q = c.qVolt local nm = nil '
        'if q then local ok, x = pcall(q.name, q) nm = ok and x or "?" end '
        'print(string.format("LOESCH qVolt=%s qRssi=%s", tostring(nm), tostring(c.qRssi ~= nil))) end')
tele = open(os.path.join(HIER, "simulator", "telemetrie.lua"), encoding="utf-8").read()
makro = open(os.path.join(HIER, "loeschen_makro.lua"), encoding="utf-8").read()
p = plan([haken(HOOK)], [{"t": 6000, "makro": "/macros/loeschen_makro.lua"}, {"t": 85000, "ende": True}])
p["dateien"] = [["macros/telemetrie.lua", tele], ["macros/loeschen_makro.lua", makro]]
aus = lauf(p).splitlines()
zeilen = [z for z in aus if "LOESCH" in z]
for z in zeilen[::10]:
    print(z[:160])
i_loe = next((i for i, z in enumerate(aus) if "TEST Sensor wird geloescht" in z), None)
vor = [z for i, z in enumerate(aus) if "LOESCH" in z and i_loe is not None and i < i_loe]
nach = [z for i, z in enumerate(aus) if "LOESCH" in z and i_loe is not None and i > i_loe]
fehler = [z for z in aus if "Heli: Fehler" in z or "FEHLER" in z or "ERSETZE" in z or "TEST anlegen Fehler" in z]
gut = (bool(vor) and any("qVolt=Spannung" in z for z in vor)
       and any("Sensor gelöscht, Feld leer: qVolt" in z for z in aus)
       and bool(nach) and "qVolt=nil" in nach[len(nach) // 2] and "qRssi=true" in nach[-1]
       and not [z for z in aus if "Sensor gelöscht, Feld leer" in z and "qVolt" not in z] and not fehler)
print("\n".join(fehler[:3]))
print("BESTANDEN" if gut else "NICHT BESTANDEN")
sys.exit(0 if gut else 1)
