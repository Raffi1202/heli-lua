"""Heli: gemeinsame Hilfen für die Läufe im fensterlosen Ethos-Simulator (zufallstest.py, bilder.py).

Braucht Node.js und den Ethos-Simulator (siehe test/simulator/LIESMICH.md). Treiber, Grundstand der Funke und
Testmodell liegen im Repo unter test/simulator/: sim.cjs, grundstand-X18RS/ und heli-testmodell.json (JSON, Eintrag
«modell», base64: leeres Modell mit Heli im Vollbild auf Bildschirm 2, ohne persönliche Daten, im Simulator erzeugt).
In den Bildern zeigt das Widget statt des echten Modellnamens «HELI DEMO».
"""
import json, os, re, subprocess, sys, tempfile

HIER = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HIER)
SIMULATOR = os.path.join(HIER, "simulator")
SIM = os.path.join(SIMULATOR, "sim.cjs")
GRUNDSTAND = os.path.join(SIMULATOR, "grundstand-X18RS")
SKRIPT = os.path.join(REPO, "src", "heli")
STELLE = "  v.sender = zahl(w.qSender)\n"                 # Zeile in kern.lua (Funktion lesen), an der Testwerte einhaken
TESTMODELL = os.path.join(SIMULATOR, "heli-testmodell.json")   # JSON mit Eintrag «modell» (base64)
# Name oben im Widget: in Bildern neutral statt des Modellnamens von der Funke
NAME_ALT = "  local ok, name = pcall(model.name)\n"
NAME_NEU = "  local ok, name = true, \"HELI DEMO\"\n"
FENSTER = "  local W, H = lcd.getWindowSize()\n  local L = w.L"   # 1.21.0: zeichnen() nach der Linie


def lauf(plan):
    """Startet den Simulator mit einer Ablaufliste und gibt sein Protokoll zurück."""
    with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
        json.dump(plan, f)
    r = subprocess.run(["node", SIM, f.name], capture_output=True, text=True)
    os.unlink(f.name)
    return r.stdout + r.stderr


_modell = None


def modell():
    """Legt das Testmodell dorthin, wo der Simulator sein aktuelles Modell erwartet, und gibt die Datei zurück.

    Welches Modell der Simulator lädt, steht in der radio.bin der FrSky Suite und ändert sich, wenn dort ein anderes
    Modell gewählt wird. Darum kurz starten und den Pfad aus dem Protokoll lesen.
    """
    global _modell
    if _modell:
        return _modell
    probe = lauf({"skripte": [], "abbild": GRUNDSTAND, "schritte": [{"t": 2500, "ende": True}]})
    treffer = re.search(r"ModelData::read\('USER:/(models/[^']+)'\)", probe)
    if not treffer:
        sys.exit("Modellpfad des Simulators nicht gefunden")
    daten = json.load(open(TESTMODELL))
    f = tempfile.NamedTemporaryFile("w", suffix=".json", delete=False)
    json.dump({"/persist/X18RS/" + treffer.group(1): daten["modell"]}, f)
    f.close()
    _modell = f.name
    return _modell


def fenster(b, h):
    """Textersatz, der eine kleinere Fenstergrösse nachstellt (das Widget zeichnet in die linke obere Ecke)."""
    return ["scripts/heli/kern.lua", FENSTER, "  local W, H = %d, %d\n  local L = w.L" % (b, h)]


def haken(lua):
    """Textersatz, der Lua-Zeilen an der Stelle STELLE einfügt (Testwerte)."""
    return ["scripts/heli/kern.lua", STELLE, STELLE + lua + "\n"]


def plan(ersetze, schritte, abbild=None):
    """Ablauf mit Start (Checkliste bestätigen) und Wechsel auf Bildschirm 2, wo Heli liegt.
    abbild: Ordner mit dem Inhalt einer ganzen Funke (sonst der leere Grundstand im Repo)."""
    start = [{"t": 4000, "tipp": [705, 390]}]
    ersetze = [["scripts/heli/kern.lua", NAME_ALT, NAME_NEU]] + list(ersetze)
    return {"skripte": [[SKRIPT, "heli"]], "abbild": abbild if isinstance(abbild, str) else GRUNDSTAND, "modell": modell(), "ersetze": ersetze,
            "schritte": start + schritte}
