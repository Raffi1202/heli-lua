-- Heli: gelöschte Telemetriesensoren (Korrektur 3). Nachbildung von Ethos 26.2: Ist der Sensor gelöscht (model.createSensor,
-- sensor:drop(), gemessen im Simulator), meldet eine gemerkte Quelle name() == "---", appId() nil, value() 0. Fehlt nur das
-- Signal, bleibt name() erhalten und value() ist nil.
-- Prüft über die Widget-Schnittstelle (main.lua): 1. Telemetrieverlust leert nie ein Feld, 2. ein gelöschter Sensor leert
-- genau sein Feld (und den Merker rssiAuto), 3. Schalter/Geber/Kanäle (qGas, qMotor) bleiben, 4. Prüfung ist gedrosselt.
-- Aufruf im Repo-Ordner:  lua test/geloescht_test.lua   (braucht test/format2_test.lua für die Ethos-Nachbildung)
local repo = arg[0]:gsub("test/geloescht%_test%.lua$", "")
if repo == "" then repo = "./" end
local function lies(p) local f = io.open(p, "rb") if not f then return nil end local t = f:read("a") f:close() return t end
local ETHOS = (lies(repo .. "test/format2_test.lua") or ""):match("local ETHOS = %[==%[\n(.-)%]==%]")
assert(ETHOS, "Ethos-Nachbildung in test/format2_test.lua nicht gefunden")
local SRC = repo .. "src/heli"
local tmp = os.tmpname()
os.remove(tmp)
assert(os.execute("mkdir -p '" .. tmp .. "/heli/daten' && cp -R '" .. SRC .. "/.' '" .. tmp .. "/heli/'"))
local io_open, os_rename, os_remove = io.open, os.rename, os.remove
local E = { T = 0, B = 800, W = 800, H = 480, modell = "Heli Test", log = {}, geoeffnet = {}, masken = {},
  lebend = setmetatable({}, { __mode = "k" }), gezeichnet = setmetatable({}, { __mode = "k" }), sensoren = {}, tele = true,
  toene = 0, vib = 0, zahlen = 0, dateien = 0, invalidate = 0, trace = {}, texte = {}, dk = {}, dkY = {}, platzRet = {},
  startN = 0, schrittImPaint = 0, bildAnfangN = 0, dekoN = 0, freigebenN = 0, loadImPaint = 0, erstImBild = 0,
  platzMasken = 0, bild = 0, store = {} }
local G = assert(load(ETHOS, "=ethos", "t", _ENV))(E, io_open, os_rename, os_remove, loadfile, tmp, tmp .. "/heli")
G.storage = { read = function(k) return E.store[k] end, write = function(k, v) E.store[k] = v end }
local main = assert(G.loadfile("main.lua"))()
main.init()
local def = assert(E.widget, "registerWidget nicht aufgerufen")

local fehler = 0
local function pruef(name, bed, info)
  if bed then print("ok    " .. name) else fehler = fehler + 1 print("FEHLER " .. name .. (info and (": " .. info) or "")) end
end

-- Sensor mit Zustand: "da" (Wert), "ohneSignal" (name bleibt, value nil), "geloescht" (name "---", appId nil, value 0)
local function sensor(name, app, wert)
  local s = { zustand = "da" }
  local o = E.quelle(4, wert, app, 0)
  o.name = function() return s.zustand == "geloescht" and "---" or name end
  o.appId = function() if s.zustand == "geloescht" then return nil end return app end
  o.value = function() if s.zustand == "geloescht" then return 0 end if s.zustand == "da" then return wert end return nil end
  o.state = function() return s.zustand == "da" end
  s.q = o
  return s
end
local function laufen(w, sek)
  for _ = 1, sek * 10 do
    E.T = E.T + 0.1
    pcall(def.wakeup, w)
    E.inPaint = true pcall(def.paint, w) E.inPaint = false
  end
end
local function neu()
  local w = def.create()
  def.read(w)
  return w
end
local FELDER = { qProz = 0x0600, qVolt = 0x0210, qRpm = 0x0500, qStrom = 0x0200, qTemp = 0x0B70, qBec = 0x0900, qZelle = 0x0300,
  qMah = 0x0B60, qRssi = 0xF010, qPid = 0x5101, qRate = 0x5102 }
local function aufbau()
  local w, S = neu(), {}
  for f, app in pairs(FELDER) do S[f] = sensor(f, app, 10) w.cfg[f] = S[f].q end
  S.qGas, S.qMotor = sensor("Gas", nil, 5), sensor("SF", nil, 5)      -- Geber und Schalter: nie anfassen
  S.qGas.q.category = function() return 5 end
  w.cfg.qGas, w.cfg.qMotor = S.qGas.q, S.qMotor.q
  w.cfg.rssiAuto = 1
  w.autoOffen = false
  E.sensoren, E.tele = {}, true
  for f in pairs(FELDER) do E.sensoren[#E.sensoren + 1] = S[f].q end
  return w, S
end
local function leer(w) local l = {} for f in pairs(FELDER) do if w.cfg[f] == nil then l[#l + 1] = f end end table.sort(l) return table.concat(l, ",") end

-- 1. Telemetrieverlust im Flug: Signal weg, Sensoren bleiben (name() bleibt): kein Feld wird geleert
do
  local w, S = aufbau()
  for _, s in pairs(S) do s.zustand = "ohneSignal" end
  E.tele = false
  laufen(w, 90)
  pruef("Telemetrieverlust leert kein Feld", leer(w) == "" and w.cfg.rssiAuto == 1 and w.cfg.qGas == S.qGas.q and w.cfg.qMotor == S.qMotor.q, leer(w))
end

-- 2. ein gelöschter Sensor: nur sein Feld wird leer (qVolt), Merker bleibt, solange es nicht qRssi ist
do
  local w, S = aufbau()
  laufen(w, 5)
  S.qVolt.zustand = "geloescht"
  laufen(w, 10)
  pruef("gelöschter Spannungssensor: Feld qVolt leer, alle anderen belegt", leer(w) == "qVolt", leer(w))
  pruef("gelöschter Sensor: gespeichert (Format lesbar, Feld bleibt leer)", (function()
    G.storage.write = G.storage.write
    local ok = pcall(def.write, w)
    local w2 = neu()
    return ok and w2.cfg.qVolt == nil
  end)())
end

-- 3. gelöschtes RSSI-Feld: leer, Merker gelöscht; Schalter und Gaskanal mit Name «---» bleiben (nur Telemetrie wird geprüft)
do
  local w, S = aufbau()
  S.qRssi.zustand = "geloescht"
  S.qGas.zustand, S.qMotor.zustand = "geloescht", "geloescht"
  laufen(w, 40)
  pruef("gelöschtes RSSI/VFR: Feld leer, Merker rssiAuto gelöscht", leer(w) == "qRssi" and w.cfg.rssiAuto == 0, leer(w))
  pruef("Schalter und Geber werden nicht angefasst", w.cfg.qGas == S.qGas.q and w.cfg.qMotor == S.qMotor.q)
end

-- 4. gleichnamiger neuer Sensor: die alte Quelle bleibt tot (zeigt nicht auf den neuen), das Feld bleibt leer, bis die Suche füllt
do
  local w, S = aufbau()
  S.qTemp.zustand = "geloescht"
  laufen(w, 30)
  pruef("gelöschter Sensor: Feld ist leer, bevor ein neuer Sensor erscheint", w.cfg.qTemp == nil)
  local neuTemp = sensor("qTemp", FELDER.qTemp, 42)
  E.sensoren[#E.sensoren + 1] = neuTemp.q
  laufen(w, 30)
  pruef("gleichnamiger neuer Sensor: nie die alte tote Quelle; die Suche darf das leere Feld mit dem neuen füllen",
    w.cfg.qTemp ~= S.qTemp.q and (w.cfg.qTemp == nil or w.cfg.qTemp == neuTemp.q))
end

-- 5. Drosselung: höchstens ein Feld je 0,5 s
do
  local w, S = aufbau()
  for f in pairs(FELDER) do S[f].zustand = "geloescht" end
  laufen(w, 2)
  local n = 0
  for f in pairs(FELDER) do if w.cfg[f] == nil then n = n + 1 end end
  pruef("Drosselung: nach 2 s höchstens 5 Felder geleert (ein Feld je 0,5 s)", n >= 1 and n <= 5, tostring(n))
  laufen(w, 10)
  pruef("alle gelöschten Telemetriefelder werden leer", leer(w) == "qBec,qMah,qPid,qProz,qRate,qRpm,qRssi,qStrom,qTemp,qVolt,qZelle", leer(w))
end
-- 6. Kopfleiste VFR (vfr.lua über kern.lua): gefundene Quelle bleibt, ein gelöschter VFR-Sensor wird verworfen
do
  local w, S = aufbau()
  local v1 = S.qRssi                                   -- der Empfangssensor (0xF010) ist die erste VFR-Quelle der Liste
  laufen(w, 30)
  pruef("Kopfleiste VFR: Quelle gefunden", w.qVfr == v1.q, tostring(w.qVfr))
  local v2 = sensor("VFR 2", 0xF010, 90)
  E.sensoren[#E.sensoren + 1] = v2.q
  laufen(w, 30)
  pruef("Kopfleiste VFR: im Betrieb kein Wechsel", w.qVfr == v1.q)
  v1.zustand = "geloescht"
  laufen(w, 30)
  pruef("Kopfleiste VFR: gelöschter Sensor verworfen, neu gesucht", w.qVfr ~= v1.q and (w.qVfr == nil or w.qVfr == v2.q), tostring(w.qVfr))
end
os.execute("rm -rf '" .. tmp .. "'")
print(fehler == 0 and "GELÖSCHT-TEST BESTANDEN" or (fehler .. " FEHLER"))
os.exit(fehler == 0 and 0 or 1)
