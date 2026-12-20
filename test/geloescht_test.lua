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

-- 4b. Nachprüfung 11.12.: nur VFR gelöscht (Drehzahl und Temperatur belegt), dann neu angelegt: die automatische Suche
--     füllt das leere Feld Empfang wieder (vorher endete sie sofort, weil qRpm und qTemp belegt waren)
do
  local w, S = aufbau()
  S.qRssi.zustand = "geloescht"
  laufen(w, 30)
  pruef("nur VFR gelöscht: Feld Empfang leer", w.cfg.qRssi == nil)
  local neuVfr = sensor("VFR", 0xF010, 97)
  E.sensoren[#E.sensoren + 1] = neuVfr.q
  laufen(w, 45)
  pruef("neu angelegter VFR: automatische Suche füllt das Feld Empfang wieder", w.cfg.qRssi == neuVfr.q,
    tostring(w.cfg.qRssi and w.cfg.qRssi:name()))
end

-- 4c. Nachprüfung 11.12.: Merker Empfang steht in der Datei des Modells (Zeile «ra=1»), ein neues Widget liest ihn
do
  local w = aufbau()
  w.cfg.rssiAuto, w.raGespeichert = 1, 0
  laufen(w, 5)
  local h = io_open(tmp .. "/heli/daten/" .. (assert(io.popen("ls '" .. tmp .. "/heli/daten/'")):read("l") or ""), "r")
  local t = h and h:read("a") or ""
  if h then h:close() end
  pruef("Merker Empfang: Datei des Modells enthält «ra=1»", t:find("\nra=1") ~= nil)
  local w2 = neu()
  pruef("Merker Empfang: neues Widget liest ihn aus der Datei", w2.cfg.rssiAuto == 1, tostring(w2.cfg.rssiAuto))
  w2.cfg.rssiAuto = 0
  laufen(w2, 5)
  local w3 = neu()
  pruef("Merker Empfang: gelöscht, nach dem Schreiben auch in der Datei weg", w3.cfg.rssiAuto == 0, tostring(w3.cfg.rssiAuto))
end

-- 4d. Nachprüfung 3: Merker nur im alten Platz von sprache (unveröffentlichter Stand 10.12., Format 9: sprache + 3 × design
--     + 9 × Merker), Datei ohne «ra=»: beim ersten Lauf wandert er in die Datei; ein danach gelöschter Merker kommt aus dem
--     alten Platz nicht zurück. 1.21.0: Format 9 wird hier direkt nachgebildet (die neue Fassung schreibt Format 10, ohne
--     Zahlen im Widget-Speicher); nach dem Speichern gelten Sprache und Design aus der Datei des Modells.
do
  local NAMEN = { "zellen", "kapaz", "rpmMax", "aMax", "tMax", "warnEin", "warnGrenze", "warnTakt", "rpmEin", "gasGrenze",
    "rpmTakt", "rpmMin", "sprache", "flugRpm", "flugSek", "aProzEin", "aProzGrenze", "aProzTakt", "aZelleEin", "aZelleGrenze",
    "aZelleTakt", "aBecEin", "aBecGrenze", "aBecTakt", "aMahEin", "aMahGrenze", "aMahTakt", "swAus", "warnOrange", "aProzOrange",
    "aZelleOrange", "aBecOrange", "aMahOrange", "autoSek", "studio" }   -- Plätze z1 … z35 der Formate 7 bis 9
  local w = neu()
  local st = { fmt = 9, ende = 9 }
  for i = 1, 13 do st["q" .. i] = 0 end
  for j, nm in ipairs(NAMEN) do st["z" .. j] = w.cfg[nm] end
  st.z13 = 1 + 3 * 1 + 9                              -- sprache 1 (englisch), design 1 (hell), Merker 1
  E.store = st
  os.execute("rm -f '" .. tmp .. "/heli/daten/'*")
  local w2 = neu()
  pruef("alter Platz: Merker, Sprache und Design gelesen", w2.cfg.rssiAuto == 1 and w2.cfg.sprache == 1 and w2.cfg.design == 1,
    tostring(w2.cfg.rssiAuto) .. "/" .. tostring(w2.cfg.sprache) .. "/" .. tostring(w2.cfg.design))
  laufen(w2, 5)                                         -- erster Lauf: Merker in die Datei (Widget-Speicher bleibt Format 9)
  local w3 = neu()
  pruef("alter Platz: Merker nach Neustart erhalten (über die Datei)", w3.cfg.rssiAuto == 1, tostring(w3.cfg.rssiAuto))
  -- Merker danach gelöscht, Neustart OHNE neues Schreiben des Widget-Speichers (alter Platz hat noch + 9)
  w3.cfg.rssiAuto = 0
  laufen(w3, 5)
  local w4 = neu()
  pruef("alter Platz: gelöschter Merker kommt nach dem Neustart nicht zurück", w4.cfg.rssiAuto == 0, tostring(w4.cfg.rssiAuto))
  -- jetzt speichern: Format 10, Sprache und Design in der Datei, Merker bleibt gelöscht
  def.write(w4)
  local w5 = neu()
  pruef("alter Platz: nach dem Speichern Format 10, Sprache/Design aus der Datei, Merker gelöscht",
    E.store.fmt == 10 and w5.cfg.sprache == 1 and w5.cfg.design == 1 and w5.cfg.rssiAuto == 0,
    tostring(E.store.fmt) .. " " .. tostring(w5.cfg.sprache) .. "/" .. tostring(w5.cfg.design) .. "/" .. tostring(w5.cfg.rssiAuto))
end

-- 4e. Governor «Drehzahl verloren» (Zustand 6, AppID 0x5125): Statusleiste ALARM, solange er anhält; danach wieder OK
do
  local gov = 4
  local rahmen = 0
  G.sport = { getSensor = function() return { popFrame = function()
    if rahmen >= 1 then rahmen = 0 return nil end
    rahmen = rahmen + 1
    return { appId = function() return 0x5125 end, value = function() return gov end }
  end } end }
  local w = aufbau()
  local GUT = { qProz = 80, qVolt = 24, qRpm = 1800, qStrom = 20, qTemp = 40, qBec = 8, qZelle = 4, qMah = 100, qRssi = 97,
    qPid = 0, qRate = 0 }
  E.sensoren = {}
  for f, app in pairs(FELDER) do
    local sn = sensor(f, app, GUT[f])
    w.cfg[f] = sn.q
    E.sensoren[#E.sensoren + 1] = sn.q
  end
  laufen(w, 8)
  local z1 = w.kp and w.kp.zustand
  gov = 6
  laufen(w, 3)
  local z2, s2 = w.kp and w.kp.zustand, w.kp and w.kp.stufe
  local m2, n2 = w.kp and w.kp.meldText, w.kp and w.kp.nAktiv
  gov = 4
  laufen(w, 3)
  local z3 = w.kp and w.kp.zustand
  pruef("Governor AKTIV: Statusleiste nicht ALARM (" .. tostring(z1) .. ")", z1 ~= nil and z1 ~= "alarm")
  pruef("Governor DREHZAHL VERLOREN: Statusleiste ALARM, Stufe 2 (" .. tostring(z2) .. ", " .. tostring(s2) .. ")", z2 == "alarm" and s2 == 2)
  pruef("Governor DREHZAHL VERLOREN: Meldezeile rot mit Grund (" .. tostring(m2) .. ", " .. tostring(n2) .. ")",
    n2 == 1 and type(m2) == "string" and m2:find("ALARM", 1, true) ~= nil and (m2:find("LOST HEADSPEED", 1, true) or m2:find("DREHZAHL VERLOREN", 1, true)) ~= nil)
  pruef("Governor wieder AKTIV: Statusleiste nicht mehr ALARM (" .. tostring(z3) .. ")", z3 ~= nil and z3 ~= "alarm")
  G.sport = nil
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

-- 7. G1: Ein gelöschter Sensor (Wert 0, Name «---») gilt sofort als «kein Wert»: keine Anzeige 0, kein Alarm, keine Ansage,
-- auch nicht, bevor die gedrosselte Löschprüfung das Feld leert. Höchst-/Tiefstwerte des geleerten Feldes werden zurückgesetzt.
do
  local w, S = aufbau()
  w.cfg.aProzEin, w.cfg.aBecEin, w.cfg.mAus = 1, 1, 31
  S.qProz.q.value = function() return S.qProz.zustand == "geloescht" and 0 or 80 end
  S.qTemp.q.value = function() return S.qTemp.zustand == "geloescht" and 0 or 60 end
  S.qBec.q.value = function() return S.qBec.zustand == "geloescht" and 0 or 7.4 end
  laufen(w, 5)
  pruef("G1: vorher Akku % und Tiefstwert BEC gelesen", w.v.proz == 80 and w.v.becTief ~= nil and w.v.tempHoch == 60)
  local t0, z0, v0 = E.toene, E.zahlen, E.vib
  S.qProz.zustand, S.qTemp.zustand, S.qBec.zustand = "geloescht", "geloescht", "geloescht"
  w.tGel = E.T + 100                                   -- Löschprüfung zunächst ausgesetzt: nur der Wert 0 mit Name «---» zählt
  laufen(w, 4)
  pruef("G1: gelöschter Akku-%-Sensor liefert sofort keinen Wert (Feld noch belegt)", w.cfg.qProz ~= nil and w.v.proz == nil and w.v.bec == nil and w.v.temp == nil)
  pruef("G1: kein Alarm, kein Ton, keine Ansage, keine Haptik", E.toene == t0 and E.zahlen == z0 and E.vib == v0 and not w.v.al.proz,
    tostring(E.toene - t0) .. "/" .. tostring(E.zahlen - z0))
  w.tGel = nil
  laufen(w, 8)
  pruef("G1: danach Feld leer, Höchst- und Tiefstwerte zurückgesetzt",
    w.cfg.qProz == nil and w.cfg.qBec == nil and w.v.becTief == nil and w.v.tempHoch == nil, tostring(w.v.tempHoch))
end

-- 8. G4: Empfangssensor mit AppID 0xF010 heisst «VFR» und zeigt % (auch ohne Einheit %); ausserhalb 0 … 100 kein Wert
do
  local w, S = aufbau()
  S.qRssi.q.unit = function() return nil end           -- Sensor ohne Einheit %
  local wert = 97
  S.qRssi.q.value = function() return wert end
  laufen(w, 3)
  pruef("G4: VFR ohne Einheit % zeigt Namen VFR und Einheit %", w.rssiNm == "VFR" and w.rssiEh == "%" and w.v.rssi == 97,
    tostring(w.rssiNm) .. " " .. tostring(w.rssiEh))
  wert = -1
  laufen(w, 2)
  pruef("G4: VFR -1 ist kein Wert (Feld und Kopfleiste Strich)", w.v.rssi == nil and w.kp.v.vfr == nil and w.kp.v.ersatz == nil and w.kp.v.rssi == nil)
  wert = 101
  laufen(w, 2)
  pruef("G4: VFR über 100 ist kein Wert", w.v.rssi == nil and w.kp.v.vfr == nil)
  wert = 0
  laufen(w, 2)
  pruef("G4: VFR 0 % bleibt ein Wert", w.v.rssi == 0 and w.kp.v.vfr == 0)
end
os.execute("rm -rf '" .. tmp .. "'")
print(fehler == 0 and "GELÖSCHT-TEST BESTANDEN" or (fehler .. " FEHLER"))
os.exit(fehler == 0 and 0 or 1)
