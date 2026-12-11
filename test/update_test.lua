-- Heli: Update-Test. Eine ältere Version (aus einem Git-Tag) schreibt Einstellungen, die aktuelle liest sie.
-- Aufruf über test/update_test.py. storage arbeitet wie Ethos nach Reihenfolge (Schlüssel egal).
-- Update-Test: alte Version schreibt Einstellungen (storage nach Reihenfolge, Schlüssel egal), neue liest sie.
local werte, pos = {}, 0
local GRENZE = 51                            -- Ethos: rund 256 Byte = 51 Werte, danach «Max size reached»
storage = { write = function(_, v) if #werte >= GRENZE then error("Max size reached") end werte[#werte + 1] = v end, read = function() pos = pos + 1 return werte[pos] end }
local function q(n) return { name = function() return n end, value = function() return 0 end } end
local neuK = dofile(arg[2])
local fehler = 0
for alt in (arg[3] or ""):gmatch("%S+") do
  local A = dofile(arg[1] .. "/kern_" .. alt .. ".lua")
  werte, pos = {}, 0
  local w = { cfg = {} }
  A.lies(w)                                  -- leer: Werkswerte der alten Version
  local c = w.cfg
  c.zellen, c.kapaz, c.warnGrenze, c.warnOrange, c.swAus, c.autoSek, c.aZelleGrenze, c.sprache = 12, 5000, 85, 75, 2, 7, 340, 2
  c.qProz, c.qMotor, c.qRpm = q("Bat%"), q("SF"), q("Headspeed")
  local mitTyp = A.lies and (io.open(arg[1] .. "/kern_" .. alt .. ".lua"):read("a")):find("akkutyp", 1, true) ~= nil
  if mitTyp then c.akkutyp = 2 end
  werte, pos = {}, 0
  A.schreibe(w)
  local n = #werte
  pos = 0
  local w2 = { cfg = {} }
  neuK.lies(w2)
  local d = w2.cfg
  local ok = d.zellen == 12 and d.kapaz == 5000 and d.warnGrenze == 85 and d.warnOrange == 75 and d.swAus == 2
    and d.autoSek == 7 and d.aZelleGrenze == 340 and d.sprache == 2 and d.qProz and d.qProz:name() == "Bat%"
    and d.qMotor and d.qMotor:name() == "SF" and d.qRpm and d.qRpm:name() == "Headspeed"
    and d.akkutyp == (mitTyp and 2 or 1) and d.mAus == 31
  if not ok then fehler = fehler + 1 end
  print(string.format("%s -> neu: %d Werte, %s  (zellen %s kapaz %s warn %s/%s swAus %s auto %s zelle %s akkutyp %s)",
    alt, n, ok and "ALLES ÜBERNOMMEN" or "FEHLER", tostring(d.zellen), tostring(d.kapaz), tostring(d.warnOrange),
    tostring(d.warnGrenze), tostring(d.swAus), tostring(d.autoSek), tostring(d.aZelleGrenze), tostring(d.akkutyp)))
end
-- 1.12.0: neue Fassung schreibt und liest selbst; mAus steckt im Platz von swAus (Format 6), Speicher wie Ethos begrenzt
for _, fall in ipairs({ { 1, 31 }, { 2, 0 }, { 3, 21 }, { 3, 0 }, { 1, 30 } }) do
  werte, pos = {}, 0
  local w = { cfg = {} }
  neuK.lies(w)
  w.cfg.swAus, w.cfg.mAus, w.cfg.qMotor = fall[1], fall[2], q("SF")
  neuK.schreibe(w)
  local n = #werte
  pos = 0
  local w2 = { cfg = {} }
  neuK.lies(w2)
  local ok = w2.cfg.swAus == fall[1] and w2.cfg.mAus == fall[2] and n <= GRENZE - 1
  if not ok then fehler = fehler + 1 end
  print(string.format("neu -> neu: swAus %d mAus %2d: %d Werte (Reserve %d), gelesen swAus %s mAus %s %s", fall[1], fall[2], n,
    GRENZE - n, tostring(w2.cfg.swAus), tostring(w2.cfg.mAus), ok and "ok" or "FEHLER"))
end
-- Format 8 mit Sprache und Design; Merker «Empfang vom Suchlauf auf RSSI gesetzt» aus der Datei des Modells
for _, fall in ipairs({ { 0, 0, 0 }, { 2, 2, 1 }, { 1, 1, 1 }, { 2, 0, 1 }, { 1, 2, 0 } }) do
  werte, pos = {}, 0
  local w = { cfg = {} }
  neuK.lies(w)
  w.cfg.sprache, w.cfg.design, w.cfg.rssiAuto, w.cfg.qRssi = fall[1], fall[2], fall[3], q("RSSI")
  neuK.schreibe(w)
  local n = #werte
  pos = 0
  local w2 = { cfg = {} }
  neuK.lies(w2)
  local d = w2.cfg
  w2.raDatei = fall[3]                       -- Merker kommt aus der Datei des Modells (Zeile «ra=»), nicht aus dem Speicher
  pos = 0
  neuK.lies(w2)
  d = w2.cfg
  local ok = d.sprache == fall[1] and d.design == fall[2] and d.rssiAuto == fall[3] and d.qRssi and d.qRssi:name() == "RSSI"
    and n <= GRENZE - 1
  if not ok then fehler = fehler + 1 end
  print(string.format("neu -> neu: sprache %d design %d rssiAuto %d: %d Werte, gelesen %s/%s/%s %s", fall[1], fall[2], fall[3], n,
    tostring(d.sprache), tostring(d.design), tostring(d.rssiAuto), ok and "ok" or "FEHLER"))
end
-- Rückweg (Nachprüfung 11.12.): die letzte veröffentlichte Version liest die neue Fassung mit Merker 1 unverändert
-- (Sprache und Design wie gespeichert, Quellen da)
do
  local letzte
  for alt in (arg[3] or ""):gmatch("%S+") do letzte = alt end
  if letzte then
    local A = dofile(arg[1] .. "/kern_" .. letzte .. ".lua")
    for _, fall in ipairs({ { 1, 1 }, { 2, 0 }, { 0, 2 } }) do
      werte, pos = {}, 0
      local w = { cfg = {} }
      neuK.lies(w)
      w.cfg.sprache, w.cfg.design, w.cfg.rssiAuto, w.cfg.qRssi = fall[1], fall[2], 1, q("RSSI")
      neuK.schreibe(w)
      pos = 0
      local wa = { cfg = {} }
      A.lies(wa)
      local d = wa.cfg
      local ok = d.sprache == fall[1] and d.design == fall[2] and d.qRssi and d.qRssi:name() == "RSSI"
      if not ok then fehler = fehler + 1 end
      print(string.format("Rückweg %s mit Merker: sprache %d design %d gelesen %s/%s %s", letzte, fall[1], fall[2],
        tostring(d.sprache), tostring(d.design), ok and "ok" or "FEHLER"))
    end
  end
end
-- 1.13.0: Flugdaten von «Heli RF» (scripts/helirf/daten/) werden gelesen, wenn scripts/heli/daten/ nichts hat
do
  local io_open, gelesen = io.open, {}
  local ORD, NAME = "MOTOR", "demo"                 -- neutrales Testmodell; Dateiname folgt aus Ordner und Name
  local DATEI = ORD .. "_" .. NAME .. ".txt"
  local dateien = { ["SCRIPTS:/helirf/daten/" .. DATEI] = "fluege=42\nmahnull=0\nf=41,300,2500,2300,150,70,3.60,7.8,25\n" }
  io.open = function(p, m)
    gelesen[#gelesen + 1] = p
    local t = dateien[p]
    if m == "r" and t then
      local pos = 1
      return { read = function(_, n) if pos > #t then return nil end local x = t:sub(pos, pos + n - 1) pos = pos + n return x end,
        close = function() end }
    end
    return nil
  end
  model = { path = function() return ORD .. "/" .. NAME .. ".bin" end, name = function() return NAME end }
  local okN, w = pcall(neuK.neu)
  io.open = io_open
  local ok = okN and w.fluege == 42 and #w.liste == 1 and gelesen[1] == "daten/" .. DATEI
  if not ok then fehler = fehler + 1 end
  print(string.format("Flugdaten aus scripts/helirf/daten: %s (Flüge %s, Liste %s, zuerst gesucht %s)", ok and "ok" or "FEHLER",
    tostring(okN and w.fluege), tostring(okN and #w.liste), tostring(gelesen[1])))
end
-- 1.20.0: Kopfleiste in der Datei des Modells (Zeile «kopf=»). Ohne Zeile Werkseinstellung, mit Zeile die gespeicherten
-- Codes; eine Vorversion (letzter Tag) liest dieselbe Datei ohne Verlust der Flüge (Rückweg).
do
  local io_open = io.open
  local DATEI = "daten/MOTOR_demo.txt"
  local GRUND = "fluege=42\nmahnull=0\nf=41,300,2500,2300,150,70,3.60,7.8,25\n"
  local inhalt
  io.open = function(p, m)
    if m == "r" and p == DATEI and inhalt then
      local t, pos = inhalt, 1
      return { read = function(_, n) if pos > #t then return nil end local x = t:sub(pos, pos + n - 1) pos = pos + n return x end,
        close = function() end }
    end
    return nil
  end
  model = { path = function() return "MOTOR/demo.bin" end, name = function() return "demo" end }
  local W = neuK.KOPF_WERK
  inhalt = GRUND
  local ok1, w1 = pcall(neuK.neu)
  local werk = ok1 and w1.kopf and true
  for k, x in pairs(W or {}) do if not (ok1 and w1.kopf[k] == x) then werk = false end end
  inhalt = GRUND .. "kopf=2,0,3,6,8,9\n"
  local ok2, w2 = pcall(neuK.neu)
  local k2 = ok2 and w2.kopf or {}
  local gelesen = k2.kp1 == 2 and k2.kp2 == 0 and k2.kp3 == 3 and k2.kf1 == 6 and k2.kf2 == 8 and k2.kf3 == 9
  local letzt = nil
  for t in (arg[3] or ""):gmatch("%S+") do letzt = t end
  local zur = true
  if letzt then
    local A = dofile(arg[1] .. "/kern_" .. letzt .. ".lua")
    local ok3, w3 = pcall(A.neu)
    zur = ok3 and w3.fluege == 42 and #w3.liste == 1
  end
  -- Merker Empfang in derselben Datei (Zeile «ra=1», Nachprüfung 11.12.): gelesen, und die Vorversion liest die Datei weiter
  inhalt = GRUND .. "kopf=2,0,3,6,8,9\nra=1\n"
  local ok4, w4 = pcall(neuK.neu)
  local raGel = ok4 and w4.raDatei == 1
  if raGel then
    pos, werte = 0, {}
    neuK.lies(w4)
    raGel = w4.cfg.rssiAuto == 1
  end
  inhalt = GRUND
  local ok5, w5 = pcall(neuK.neu)
  raGel = raGel and ok5 and w5.raDatei == nil
  if letzt then
    local A = dofile(arg[1] .. "/kern_" .. letzt .. ".lua")
    for _, ra in ipairs({ "1", "0" }) do              -- Vorversion liest Flüge und Kopfleiste auch mit Zeile ra= dahinter
      inhalt = GRUND .. "kopf=2,0,3,6,8,9\nra=" .. ra .. "\n"
      local ok6, w6 = pcall(A.neu)
      local k6 = ok6 and w6.kopf or {}
      raGel = raGel and ok6 and w6.fluege == 42 and #w6.liste == 1 and k6.kp1 == 2 and k6.kf3 == 9
    end
  end
  print("Merker Empfang in der Modelldatei: gelesen, ohne Zeile nil, Vorversion liest die Datei: " .. (raGel and "ok" or "FEHLER"))
  if not raGel then fehler = fehler + 1 end
  io.open = io_open
  local ok = werk and gelesen and zur
  if not ok then fehler = fehler + 1 end
  print(string.format("Kopfleiste in der Modelldatei: ohne Zeile Werk %s, mit Zeile gelesen %s, Rückweg %s: %s",
    tostring(werk), tostring(gelesen), tostring(letzt) .. " " .. tostring(zur), ok and "ok" or "FEHLER"))
end
print(fehler == 0 and "UPDATE-TEST BESTANDEN" or ("UPDATE-TEST FEHLER: " .. fehler))
os.exit(fehler == 0 and 0 or 1)
