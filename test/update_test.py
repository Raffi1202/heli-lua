#!/usr/bin/env python3
"""Heli: Update-Test. Holt kern.lua aus jedem Versions-Tag ab v1.5.0, dazu aus «main» (zuletzt veröffentlichte
Linie) und aus dem Stand vor dem Speicherformat 10 (Commit fbb8b75 auf «linie»). Die alte Version schreibt
Einstellungen, die aktuelle (src/heli/kern.lua) liest sie, speichert sie selbst und liest sie frisch wieder. Nichts
darf verloren gehen. Dazu der Rückweg auf v1.20.0 und main und eine Gegenprobe (Absicherungen in einer Kopie
abgeschaltet: der Test muss anschlagen).

Aufruf:  python3 test/update_test.py
"""
import shutil, re, os, subprocess, sys, tempfile

HIER = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HIER)
LUA = os.environ.get("LUA") or shutil.which("lua5.4") or shutil.which("lua") or "/opt/homebrew/opt/lua@5.4/bin/lua"

tags = subprocess.run(["git", "-C", REPO, "tag", "--list", "v*"], capture_output=True, text=True).stdout.split()
def nummer(t):                                   # Zahlenvergleich: als Text wäre "v1.10.0" < "v1.5.0"
    return tuple(int(x) for x in t[1:].split(".") if x.isdigit())
tags = sorted((t for t in tags if re.fullmatch(r"v\d+\.\d+\.\d+", t) and nummer(t) >= (1, 5, 0)), key=nummer)
# Bis 1.12.0 lag der Code unter src/helirf («Heli RF»). Beim Umstellen eines Modells (Widget-Schlüssel helirf -> heli)
# bleibt der Widget-Speicher stehen; Heli muss ihn also aus jeder älteren Version lesen können.
with tempfile.TemporaryDirectory() as tmp:
    gut = []
    for t in tags:
        r0 = subprocess.run(["git", "-C", REPO, "show", t + ":src/heli/kern.lua"], capture_output=True)
        if r0.returncode != 0 or not r0.stdout:
            r0 = subprocess.run(["git", "-C", REPO, "show", t + ":src/helirf/kern.lua"], capture_output=True)
        if r0.returncode != 0 or not r0.stdout:
            continue
        open(os.path.join(tmp, "kern_" + t + ".lua"), "wb").write(r0.stdout)
        gut.append(t)
    # Feste Stände ausser den Tags: main (veröffentlichte Linie, kann nach dem Tag noch Korrekturen haben) und der
    # Stand auf «linie» direkt vor dem Umbau auf Format 10 (fester Hash, weil HEAD weiterwandert)
    for name, ref in (("main", "main"), ("linie-fbb8b75", "fbb8b75")):
        r0 = subprocess.run(["git", "-C", REPO, "show", ref + ":src/heli/kern.lua"], capture_output=True)
        if r0.returncode != 0 or not r0.stdout:
            print("Update-Test: Stand " + ref + " fehlt (voller Git-Clone nötig)")
            sys.exit(1)
        open(os.path.join(tmp, "kern_" + name + ".lua"), "wb").write(r0.stdout)
        gut.append(name)
    tags = gut
    r = subprocess.run([LUA, os.path.join(HIER, "update_test.lua"), tmp, "kern.lua", " ".join(tags)],
                       cwd=os.path.join(REPO, "src", "heli"))
    # Gegenprobe: in einer Kopie von kern.lua je eine Absicherung per Textersatz abschalten. Der Test muss dann genau an
    # der zugehörigen Stelle anschlagen, sonst prüft er nichts.
    quelle = open(os.path.join(REPO, "src", "heli", "kern.lua"), encoding="utf-8").read()
    proben = (
        ("Vorrang (alter Widget-Speicher gilt vor der Datei)", "  if not altZahlen then\n", "  if true then\n",
         "Vorrang B: Format 8 im Speicher gilt vor den Zeilen der Datei"),
        ("Rückfall Format 8 (Datei nicht schreibbar)", "    schreibeFormat8(w)\n    return\n", "    return\n",
         "Absicherung A2: Datei nicht schreibbar"),
        ("Menü «Studio-Layout» schreibt nur die Datei", "      pcall(schreibeDaten, w)\n", "      K.schreibe(w)\n",
         "Menü Studio-Layout: nur Datei"),
    )
    gegen_ok = True
    for i, (name, alt, neu, zeile) in enumerate(proben):
        if quelle.count(alt) != 1:
            print("FEHLER Gegenprobe " + name + ": Stelle in kern.lua nicht gefunden")
            gegen_ok = False
            continue
        p = os.path.join(tmp, "kern_gegenprobe%d.lua" % i)
        open(p, "w", encoding="utf-8").write(quelle.replace(alt, neu))
        g = subprocess.run([LUA, os.path.join(HIER, "update_test.lua"), tmp, p, "main"],
                           cwd=os.path.join(REPO, "src", "heli"), capture_output=True, text=True)
        schlaegt_an = any(l.startswith(zeile) and "FEHLER" in l for l in g.stdout.splitlines())
        print(("ok    " if schlaegt_an else "FEHLER ") + "Gegenprobe ohne " + name + ": Test schlägt an")
        gegen_ok = gegen_ok and schlaegt_an
    print("GEGENPROBE BESTANDEN" if gegen_ok else "GEGENPROBE FEHLER")
sys.exit(r.returncode if r.returncode != 0 else (0 if gegen_ok else 1))
