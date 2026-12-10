-- VFR-Quelle der Kopfleiste (src/heli/vfr.lua): eine gefundene Quelle bleibt im Betrieb (kein Wechsel, auch wenn später
-- eine andere VFR-Quelle erscheint); nur ein in Ethos gelöschter Sensor (name() == "---") wird verworfen und neu gesucht.
-- Aufruf aus dem Repo-Ordner:  lua test/vfr-leiste-test.lua
local fehler = 0
local function pruefe(b, t) print((b and "ok     " or "FEHLER ") .. t) if not b then fehler = fehler + 1 end end
local function Q(name, id) local q = { n = name, id = id }
  q.name = function(s) return s.n end
  q.appId = function(s) if s.n == "---" then return nil end return s.id end
  return q end
local liste = {}
CATEGORY_TELEMETRY_SENSOR = 4
system = { getSources = function() return liste end }
local VFR = assert(loadfile("src/heli/vfr.lua"))()
local function suche(w, t) for _ = 1, 20 do VFR(w, t) if w.vfrJob == false then break end end end
local a, rx = Q("VFR", 0xF010), Q("RX VFR", 0xF011)
liste = { Q("RSSI", 0xF101), rx, a }
local w = {}
suche(w, 0)
pruefe(w.qVfr == a, "VFR wird vor RX VFR gefunden")
local b = Q("VFR 2", 0xF010)
liste = { b, rx }
for t = 11, 200, 11 do VFR(w, t) end
pruefe(w.qVfr == a, "gefundene Quelle bleibt im Betrieb, auch wenn eine andere VFR-Quelle erscheint")
a.n = "---"
VFR(w, 300)
pruefe(w.qVfr == nil, "gelöschter Sensor: Kopfleiste leer")
suche(w, 300)
pruefe(w.qVfr == b, "danach wird neu gesucht und die vorhandene VFR-Quelle genommen")
print(fehler == 0 and "ERGEBNIS: kein Fehler" or ("ERGEBNIS: " .. fehler .. " Fehler"))
os.exit(fehler == 0 and 0 or 1)
