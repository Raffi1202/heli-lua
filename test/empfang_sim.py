#!/usr/bin/env python3
"""Heli: Empfang im fensterlosen Ethos-Simulator (test/simulator/sim.cjs).

Aufruf (aus dem Repo-Ordner):  python3 test/empfang_sim.py
Ablauf: Telemetrie mit RSSI (0xF101), nach 12 s kommt VFR (0xF010) dazu. Geprüft wird mit einem Haken in kern.lua:
  1. Die Suche trägt zuerst RSSI ein (Merker rssiAuto = 1, Anzeige «RSSI … dB»).
  2. Sobald VFR da ist, steht VFR in der Quelle (Merker 0, Anzeige «VFR … %»).
  3. Kein «Suche: 0 neu zugewiesen» im Log.
Das Testmodell hat schon gespeicherte Einstellungen; darum schaltet der Haken die automatische Suche wie bei einem
neu angelegten Widget ein (autoOffen).
Braucht Node.js und den Ethos-Simulator (test/simulator/LIESMICH.md). Dauer rund 1 Minute.
"""
import os, sys
from sim_hilfe import HIER, lauf, plan, haken

HOOK = ('if not TESTA then TESTA = true w.autoOffen = true end '
        'if not TESTT or os.clock() - TESTT >= 1 then TESTT = os.clock() local q = c.qRssi local id = nil '
        'if q then local ok, x = pcall(q.appId, q) id = ok and x or nil end '
        'print(string.format("EMPFANG id=%s auto=%s nm=%s eh=%s wert=%s vfr=%s", tostring(id), tostring(c.rssiAuto), '
        'tostring(w.rssiNm), tostring(w.rssiEh), tostring(v.rssi), tostring(w.qVfr ~= nil))) end')
tele = open(os.path.join(HIER, "simulator", "telemetrie.lua"), encoding="utf-8").read()
makro = open(os.path.join(HIER, "empfang_makro.lua"), encoding="utf-8").read()
p = plan([haken(HOOK)], [{"t": 6000, "makro": "/macros/empfang_makro.lua"}, {"t": 45000, "ende": True}])
p["dateien"] = [["macros/telemetrie.lua", tele], ["macros/empfang_makro.lua", makro]]
aus = lauf(p).splitlines()
zeilen = [z for z in aus if "EMPFANG" in z]
for z in zeilen[::8]:
    print(z[:160])
fehler = [z for z in aus if "Heli: Fehler" in z or "FEHLER" in z or "ERSETZE" in z or "TEST anlegen Fehler" in z]
erst = [z for z in zeilen if "id=61952" in z]     # 0xF200 (RSSI)
spaet = [z for z in zeilen if "id=61456" in z]    # 0xF010
gut = (bool(erst) and "auto=1" in erst[0] and "nm=RSSI" in erst[0] and "eh=dB" in erst[0]
       and bool(spaet) and "auto=0" in spaet[-1] and "nm=VFR" in spaet[-1] and "eh=%" in spaet[-1]
       and not any("0 neu zugewiesen" in z for z in aus) and not fehler)
print("\n".join(fehler[:3]))
print("BESTANDEN" if gut else "NICHT BESTANDEN")
sys.exit(0 if gut else 1)
