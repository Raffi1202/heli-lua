-- Heli: Update-Test. Eine ältere Version (Git-Tag, main oder ein fester Stand) schreibt Einstellungen, die aktuelle
-- liest sie, speichert sie selbst (Widget-Speicher + Datei des Modells) und liest sie frisch wieder. Nichts darf
-- verloren gehen. Dazu: Rückweg auf die Vorversion (was dabei passiert, wird geprüft und ausgegeben).
-- Aufruf über test/update_test.py. storage arbeitet wie Ethos nach Reihenfolge (Schlüssel egal), höchstens 51 Werte.
-- Dateien liegen nur im Arbeitsspeicher (FS); os.rename überschreibt wie am Sender kein vorhandenes Ziel.
local werte, pos = {}, 0
local GRENZE = 51                            -- Ethos: rund 256 Byte = 51 Werte, danach «Max size reached»
storage = { write = function(_, v) if #werte >= GRENZE then error("Max size reached") end werte[#werte + 1] = v end,
  read = function() pos = pos + 1 return werte[pos] end }
local function q(n) return { name = function() return n end, value = function() return 0 end } end
-- Kanäle, Schalter(stellungen) und Telemetrie-Sensoren mit category/member/options wie in Ethos; system.getSource findet sie
-- wieder (Tabelle oder Name). Ein Fehlgriff liefert wie Ethos eine Quelle mit Name «---» (nie nil).
CATEGORY_TELEMETRY_SENSOR, CATEGORY_SWITCH_POSITION, CATEGORY_CHANNEL = 16, 5, 3
local REG = {}
local function src(name, kat, member, opt)
  local o = { name = function() return name end, value = function() return 0 end, category = function() return kat end,
    member = function() return member end, options = function() return opt end }
  REG[kat .. "," .. member .. "," .. opt] = o
  REG["n:" .. name] = kat == CATEGORY_TELEMETRY_SENSOR and o or REG["n:" .. name]
  return o
end
local STRICH = { name = function() return "---" end, value = function() return 0 end, category = function() return 0 end,
  member = function() return 0 end, options = function() return 0 end }
system = { getSource = function(a)
  if type(a) == "table" then return REG[tostring(a.category) .. "," .. tostring(a.member) .. "," .. tostring(a.options)] or STRICH end
  return REG["n:" .. tostring(a)] or STRICH
end }
local function SF() return src("SF↑", CATEGORY_SWITCH_POSITION, 15, 0) end    -- Schalterstellung nur über member (SF↑ = 15)
local function CH3() return src("CH3", CATEGORY_CHANNEL, 2, 0) end

-- ---------------------------------------------------------------- Dateien im Arbeitsspeicher
local FS = {}
local schreibenAus = false                   -- true: jedes Öffnen zum Schreiben schlägt fehl (SD-Fehler)
local io_open, os_remove, os_rename = io.open, os.remove, os.rename
local function fsOpen(p, m)
  m = m or "r"
  if m:sub(1, 1) == "r" then
    local t = FS[p]
    if not t then return nil end
    local i = 1
    return { read = function(_, n)
      if i > #t then return nil end
      local x = t:sub(i, i + (tonumber(n) or #t) - 1)
      i = i + #x
      return x
    end, close = function() end }
  end
  if schreibenAus then return nil end
  local teile = {}
  return { write = function(_, s) teile[#teile + 1] = s return true end,
    close = function() FS[p] = table.concat(teile) return true end }
end
local function fsAn() io.open, os.remove, os.rename = fsOpen,
  function(p) FS[p] = nil return true end,
  function(a, b) if FS[b] or not FS[a] then return nil end FS[b], FS[a] = FS[a], nil return true end end
local function fsAus() io.open, os.remove, os.rename = io_open, os_remove, os_rename end
model = { path = function() return "MOTOR/demo.bin" end, name = function() return "demo" end }
local DATEI = "daten/MOTOR_demo.txt"
local GRUND = "fluege=42\nmahnull=0\nf=41,300,2500,2300,150,70,3.60,7.8,25\n"

local neuK = dofile(arg[2])
local fehler = 0
local function urteil(ok) if not ok then fehler = fehler + 1 end return ok and "ok" or "FEHLER" end

-- Alle Zahlen und Quellen eines cfg als vergleichbare Tabelle
local function bild(c)
  local r = {}
  for k, v in pairs(c) do
    if type(v) == "number" then r[k] = v
    elseif type(v) == "table" and v.name then r[k] = "Q:" .. v:name() end
  end
  return r
end
local function gleich(a, b)
  local d = {}
  for k, v in pairs(a) do if b[k] ~= v then d[#d + 1] = k .. " " .. tostring(v) .. "->" .. tostring(b[k]) end end
  for k, v in pairs(b) do if a[k] == nil then d[#d + 1] = k .. " nil->" .. tostring(v) end end
  table.sort(d)
  return #d == 0, table.concat(d, ", ")
end

-- Neue Fassung: Widget wie Ethos anlegen (create liest die Datei, read den Widget-Speicher)
local function neuLesen()
  pos = 0
  local w = neuK.neu()
  neuK.lies(w)
  return w
end
-- Neue Fassung speichert (Ethos ruft write): gibt die Zahl der Werte im Widget-Speicher zurück
local function neuSchreiben(w)
  werte, pos = {}, 0
  neuK.schreibe(w)
  return #werte
end

-- schreibeDaten einer Fassung über die Upvalues finden (lokale Funktion, nur für den Test)
local function finde(K, name)
  local gesehen = {}
  local function suche(f, tiefe)
    for i = 1, 255 do
      local n, v = debug.getupvalue(f, i)
      if not n then return nil end
      if n == name and type(v) == "function" then return v end
      if type(v) == "function" and tiefe > 0 and not gesehen[v] then
        gesehen[v] = true
        local r = suche(v, tiefe - 1)
        if r then return r end
      end
    end
  end
  for _, f in pairs(K) do
    if type(f) == "function" then
      local r = suche(f, 4)
      if r then return r end
    end
  end
end

fsAn()
local REFS = {}
for t in (arg[3] or ""):gmatch("%S+") do REFS[#REFS + 1] = t end

-- ---------------------------------------------------------------- 1. alte Fassung -> neue Fassung -> neu speichern
for _, alt in ipairs(REFS) do
  local quelltext = io_open(arg[1] .. "/kern_" .. alt .. ".lua"):read("a")
  local A = dofile(arg[1] .. "/kern_" .. alt .. ".lua")
  local hat = function(s) return quelltext:find(s, 1, true) ~= nil end
  FS = { [DATEI] = GRUND .. "kopf=2,0,3,6,8,9\n" }
  werte, pos = {}, 0
  local w = { cfg = {} }
  A.lies(w)                                  -- leer: Werkswerte der alten Version
  local c = w.cfg
  c.zellen, c.kapaz, c.warnGrenze, c.warnOrange, c.swAus, c.autoSek, c.aZelleGrenze, c.sprache = 12, 5000, 85, 75, 2, 7, 340, 2
  c.gasGrenze, c.rpmMax, c.aMahGrenze = -40, 3100, 4200
  c.qProz, c.qMotor, c.qRpm, c.qRssi, c.qGas = q("Bat%"), SF(), q("Headspeed"), q("RSSI"), CH3()
  local mitTyp, mitMaus, mitDesign, mitStudio = hat('"akkutyp"'), hat('"mAus"'), hat('"design"'), hat('"studio"')
  if mitTyp then c.akkutyp = 2 end
  if mitMaus then c.mAus = 21 end
  if mitDesign then c.design = 2 end
  if mitStudio then c.studio = 123456 end
  werte, pos = {}, 0
  A.schreibe(w)
  local nAlt = #werte
  local w2 = neuLesen()
  local d = w2.cfg
  local ok = d.zellen == 12 and d.kapaz == 5000 and d.warnGrenze == 85 and d.warnOrange == 75 and d.swAus == 2
    and d.autoSek == 7 and d.aZelleGrenze == 340 and d.sprache == 2 and d.gasGrenze == -40 and d.rpmMax == 3100
    and d.aMahGrenze == 4200 and d.qProz and d.qProz:name() == "Bat%" and d.qMotor and d.qMotor:name() == "SF↑"
    and d.qMotor:member() == 15 and d.qGas and d.qGas:name() == "CH3"
    and d.qRpm and d.qRpm:name() == "Headspeed" and d.qRssi and d.qRssi:name() == "RSSI"
    and d.akkutyp == (mitTyp and 2 or 1) and d.mAus == (mitMaus and 21 or 31) and d.design == (mitDesign and 2 or 0)
    and d.studio == (mitStudio and 123456 or 0) and w2.fluege == 42 and #w2.liste == 1 and w2.kopf.kp1 == 2
  local vorher = bild(d)
  -- neue Fassung speichert: Widget-Speicher Format 10 (16 Werte), Zahlen in der Datei; frisch gelesen = gleich
  local n = neuSchreiben(w2)
  local text = FS[DATEI] or ""
  local w3 = neuLesen()
  local gl, diff = gleich(vorher, bild(w3.cfg))
  gl = gl and w3.cfg.qMotor ~= nil and w3.cfg.qMotor:member() == 15
  local dateiOk = text:find("\nzellen=12\n", 1, true) and text:find("\ngasGrenze=-40\n", 1, true)
    and text:find("\nmAus=" .. (mitMaus and 21 or 31) .. "\n", 1, true)
    and text:find("\nstudio=" .. (mitStudio and 123456 or 0) .. "\n", 1, true)
    and text:find("\nq_qMotor=5,15,0\n", 1, true) and text:find("\nq_qGas=3,2,0\n", 1, true)
    and text:find("^fluege=42\n") and text:find("\nf=41,", 1, true) and text:find("\nkopf=2,0,3,6,8,9\n", 1, true)
  print(string.format("%-14s (%2d Werte) -> neu: %s; neu speichert %d Werte, Datei %s, frisch gelesen %s%s", alt, nAlt,
    urteil(ok), n, dateiOk and "ok" or "FEHLER", urteil(gl and n == 13 and dateiOk), gl and "" or (" [" .. diff .. "]")))
end

-- ---------------------------------------------------------------- 2. neu -> neu mit Randwerten
-- (Li-Ion mit Zellen-Schwellen genau auf den LiPo-Werkswerten 3,60/3,50 V setzt K.lies seit 1.7.0 bei jedem Lesen auf die
-- Li-Ion-Werkswerte; darum hier Li-Ion-Schwellen)
local FAELLE = {
  { swAus = 1, mAus = 31, akkutyp = 1, design = 0, sprache = 0, studio = 0, gasGrenze = -100, zellen = 0 },
  { swAus = 2, mAus = 0, akkutyp = 3, design = 2, sprache = 2, studio = 16777215, gasGrenze = 100, zellen = 14,
    aZelleOrange = 310, aZelleGrenze = 300 },
  { swAus = 3, mAus = 21, akkutyp = 2, design = 1, sprache = 1, studio = 77, gasGrenze = 0, zellen = 6 },
  { swAus = 3, mAus = 0, akkutyp = 3, design = 2, sprache = 2, studio = 5, gasGrenze = -25, zellen = 12, rssiAuto = 1,
    aZelleOrange = 305, aZelleGrenze = 295 },
}
for i, f in ipairs(FAELLE) do
  FS = { [DATEI] = GRUND }
  werte, pos = {}, 0
  local w = neuLesen()
  for k, v in pairs(f) do w.cfg[k] = v end
  w.cfg.qMotor, w.cfg.qRssi = SF(), q("RSSI")
  if i == 3 then w.cfg.qGas = src("Gas%", CATEGORY_TELEMETRY_SENSOR, 7, 0) end   -- Telemetrie-Sensor im Kanalfeld: «n:<Name>»
  local n = neuSchreiben(w)
  local vorher = bild(w.cfg)
  local w2 = neuLesen()
  local gl, diff = gleich(vorher, bild(w2.cfg))
  print(string.format("neu -> neu Fall %d (mAus %d akkutyp %d design %d sprache %d studio %d): %d Werte, %s%s", i, f.mAus,
    f.akkutyp, f.design, f.sprache, f.studio, n, urteil(gl and n == 13), gl and "" or (" [" .. diff .. "]")))
end

-- ---------------------------------------------------------------- 3. Studio-Datei aktiv: eigene Zahlen in die Datei
do
  FS = { [DATEI] = GRUND }
  local w = neuLesen()
  w.cfg.zellen, w.cfg.kapaz = 6, 2200
  local eigen = {}
  for k, v in pairs(w.cfg) do eigen[k] = v end
  w.cfgWidget = eigen                        -- so legt studio.lua die eigenen Zahlen ab
  w.cfg.zellen, w.cfg.kapaz = 12, 5000       -- Zahlen der Studio-Datei
  eigen.studio, w.cfg.studio = 77, 0       -- studio.lua setzt in w.cfg alle Zahlen auf Werk, die Wahl steht in cfgWidget
  neuSchreiben(w)
  local w2 = neuLesen()
  print("Studio-Datei aktiv: Datei bekommt die eigenen Zahlen und die Studio-Wahl des Widgets: "
    .. urteil(w2.cfg.zellen == 6 and w2.cfg.kapaz == 2200 and w2.cfg.studio == 77))
end

-- ---------------------------------------------------------------- 4. Datei nicht schreibbar: Rückfall Format 8
do
  FS = { [DATEI] = GRUND }
  local w = neuLesen()
  w.cfg.zellen, w.cfg.mAus, w.cfg.akkutyp, w.cfg.design, w.cfg.qMotor, w.cfg.studio = 10, 7, 3, 1, SF(), 99
  schreibenAus = true
  local n = neuSchreiben(w)
  schreibenAus = false
  local fmt = werte[1]
  local w2 = neuLesen()
  local d = w2.cfg
  print(string.format("Datei nicht schreibbar: Widget-Speicher Format %s mit %d Werten, gelesen %s", tostring(fmt), n,
    urteil(fmt == 8 and n <= 50 and d.zellen == 10 and d.mAus == 7 and d.akkutyp == 3 and d.design == 1
      and d.studio == 99 and d.qMotor and d.qMotor:member() == 15)))
end

-- ---------------------------------------------------------------- 5. Schreiben vor dem ersten Lesen überschreibt nichts
do
  local sd = finde(neuK, "schreibeDaten")
  if sd then
    FS = { [DATEI] = GRUND .. "zellen=9\nkapaz=3300\nq_qMotor=5,15,0\n" }
    pos = 0
    local w = neuK.neu()                       -- create: Datei gelesen, w.cfg noch Werkswerte, read noch nicht gelaufen
    sd(w)                                      -- z. B. Flugende vor read
    local t = FS[DATEI] or ""
    print("Schreiben vor dem ersten Lesen: Zahlen der Datei bleiben: "
      .. urteil(t:find("\nzellen=9\n", 1, true) ~= nil and t:find("\nkapaz=3300\n", 1, true) ~= nil and t:find("\nq_qMotor=5,15,0\n", 1, true) ~= nil
      and not t:find("\nrpmMax=", 1, true)))
  else
    print("Schreiben vor dem ersten Lesen: schreibeDaten nicht gefunden " .. urteil(false))
  end
end

-- ---------------------------------------------------------------- 6. Rückweg auf die Vorversion
-- Erwartet: Die Vorversion kennt Format 10 nicht und startet mit Werkswerten ohne Quellen (die Suche weist die
-- Telemetriesensoren neu zu, der Motorschalter bleibt leer); Flüge, Kopfleiste und Merker Empfang bleiben. Schreibt sie
-- ihre Datei, fallen die Zahlenzeilen weg; ihr Widget-Speicher (Format 8) gilt beim nächsten Update.
for _, alt in ipairs(REFS) do
  if alt == "v1.20.0" or alt == "main" then
    local A = dofile(arg[1] .. "/kern_" .. alt .. ".lua")
    FS = { [DATEI] = GRUND .. "kopf=2,0,3,6,8,9\nra=1\n" }
    werte, pos = {}, 0
    local w = neuLesen()
    w.cfg.zellen, w.cfg.kapaz, w.cfg.design, w.cfg.qMotor, w.cfg.qProz = 12, 5000, 2, SF(), q("Bat%")
    neuSchreiben(w)
    pos = 0
    local okN, wa = pcall(A.neu)
    if okN then A.lies(wa) end
    local d = okN and wa.cfg or {}
    local werk = d.zellen == 0 and d.kapaz == 0 and d.design == 0 and d.qMotor == nil and d.qProz == nil
    local bleibt = okN and wa.fluege == 42 and #wa.liste == 1 and wa.kopf and wa.kopf.kp1 == 2
    local auto = okN and wa.autoOffen == true
    -- Vorversion: User stellt Zellen 6 ein, Flugende schreibt die Datei, Ethos speichert (Format 8)
    local sdA = finde(A, "schreibeDaten")
    d.zellen, d.qMotor = 6, SF()
    if sdA then sdA(wa) end
    local ohneZahlen = not (FS[DATEI] or ""):find("\nzellen=", 1, true)
    werte, pos = {}, 0
    A.schreibe(wa)
    local w2 = neuLesen()
    local zurueck = w2.cfg.zellen == 6 and w2.cfg.kapaz == 0 and w2.cfg.qMotor and w2.cfg.qMotor:member() == 15
    print(string.format("Rückweg %s: Werkswerte ohne Quellen %s, Suche startet %s, Flüge+Kopfleiste bleiben %s, "
      .. "Datei der Vorversion ohne Zahlen %s, wieder neu: Stand der Vorversion gilt %s", alt, tostring(werk), tostring(auto),
      tostring(bleibt), tostring(ohneZahlen and sdA ~= nil), urteil(werk and auto and bleibt and ohneZahlen and sdA ~= nil and zurueck)))
  end
end

-- ---------------------------------------------------------------- 6b. Kanal/Schalter aus der Datei, die Ethos nicht kennt
do
  FS = { [DATEI] = GRUND .. "q_qMotor=5,99,0\nq_qGas=abc\n" }
  werte, pos = {}, 0
  local okN, w = pcall(neuLesen)
  local ok = okN and w.cfg.qMotor == nil and w.cfg.qGas == nil
  FS = { [DATEI] = GRUND .. "q_qMotor=\nq_qGas=n:gibtsnicht\n" }
  local okN2, w2 = pcall(neuLesen)
  ok = ok and okN2 and w2.cfg.qMotor == nil and w2.cfg.qGas == nil
  print("Kanal/Schalter unbekannt, leer oder kaputt: Feld leer, kein Fehler: " .. urteil(ok))
end

-- ---------------------------------------------------------------- 7. Merker Empfang und Kopfleiste in der Datei
do
  FS = { [DATEI] = GRUND .. "kopf=2,0,3,6,8,9\nra=1\n" }
  local w = neuLesen()
  local ok = w.raDatei == 1 and w.cfg.rssiAuto == 1 and w.kopf.kp1 == 2 and w.kopf.kf3 == 9
  FS = { [DATEI] = GRUND }
  local w5 = neuLesen()
  ok = ok and w5.raDatei == nil and w5.cfg.rssiAuto == 0
  local W = neuK.KOPF_WERK
  for k, x in pairs(W or {}) do if w5.kopf[k] ~= x then ok = false end end
  -- Vorversionen lesen dieselbe Datei mit Zahlenzeilen ohne Verlust der Flüge und der Kopfleiste
  for _, alt in ipairs(REFS) do
    if alt == "v1.20.0" or alt == "main" or alt:find("^linie") then
      FS = { [DATEI] = GRUND .. "kopf=2,0,3,6,8,9\nra=1\nzellen=12\nkapaz=5000\naMahEin=1\ngasGrenze=-40\n" }
      local A = dofile(arg[1] .. "/kern_" .. alt .. ".lua")
      local ok6, w6 = pcall(A.neu)
      ok = ok and ok6 and w6.fluege == 42 and #w6.liste == 1 and w6.kopf and w6.kopf.kp1 == 2 and w6.kopf.kf3 == 9
    end
  end
  print("Merker Empfang und Kopfleiste in der Datei; Vorversionen lesen Datei mit Zahlenzeilen: " .. urteil(ok))
end

-- ---------------------------------------------------------------- 8. Flugdaten von «Heli RF» (scripts/helirf/daten/)
do
  local NAME = "MOTOR_demo.txt"
  FS = { ["SCRIPTS:/helirf/daten/" .. NAME] = GRUND }
  local okN, w = pcall(neuK.neu)
  print("Flugdaten aus scripts/helirf/daten: " .. urteil(okN and w.fluege == 42 and #w.liste == 1))
end

-- ---------------------------------------------------------------- 8b. Flugzeilen: gelesener Text wird wiederverwendet,
-- nach dem Löschen eines Flugs rücken die Nummern auch in der Datei nach (r.txt wird dann neu gebaut)
do
  local fl = finde(neuK, "flugLoeschen")
  FS = { [DATEI] = "fluege=3\nmahnull=0\nf=1,100,1000,2000,100,50,3.60,7.8,80\nf=2,200,1100,2100,110,55,3.70,7.9,70\n"
    .. "f=3,300,1200,2200,120,60,3.80,8.0,60\n" }
  local w = neuLesen()
  local ok = fl ~= nil
  if fl then
    fl(w, 1)
    local t = FS[DATEI] or ""
    ok = t:find("\nf=1,200,1100,", 1, true) ~= nil and t:find("\nf=2,300,1200,", 1, true) ~= nil and not t:find("\nf=3,", 1, true)
      and t:find("^fluege=2\n") ~= nil
  end
  print("Flug löschen: Nummern rücken in der Datei nach: " .. urteil(ok))
end

-- ---------------------------------------------------------------- 9. grösste Datei bleibt unter 4096 Byte
do
  FS = { [DATEI] = GRUND }
  local w = neuLesen()
  w.fluege, w.mahNull, w.liste = 99999, 999999, {}
  for i = 1, 20 do w.liste[i] = { 99000 + i, 99999, 30000, 6000, 500, 150, 4.20, 15.0, 100 } end
  w.akt = { nr = 99999, dauer = 99999, mah = 30000, rpm = 6000, a = 500, t = 150, z = 4.20, bec = 15.0, proz = 100 }
  w.kopf = { kp1 = 4, kp2 = 4, kp3 = 4, kf1 = 10, kf2 = 10, kf3 = 10 }
  for k, v in pairs(w.cfg) do if type(v) == "number" and k ~= "studio" then w.cfg[k] = (k == "gasGrenze") and -100 or 30000 end end
  neuSchreiben(w)
  local n = #(FS[DATEI] or "")
  print(string.format("grösste Datei: %d Byte (Vorversion und neue Fassung lesen 4096): %s", n, urteil(n > 0 and n < 4096)))
end

-- ---------------------------------------------------------------- 10. Update-Absicherung und Vorrang (gemeinsame Vorgabe
-- für alle Luas, Nachtrag 1): main schreibt Format 8 mit Schalter SG↓ (member 20), Studio-Wahl und Zahlen.
-- A1: write direkt nach read (ohne wakeup) schreibt zuerst die Datei, erst dann Format 10.
-- A2: Datei nicht schreibbar: der Widget-Speicher bleibt genau wie von main geschrieben (Format 8, alles wie vorher).
-- B:  Die Datei hat andere Zeilen (Schalter SF↑, Kanal 5, Studio-Wahl, Zahlen): solange Format 8 im Speicher steht, gilt er.
local A8
for _, alt in ipairs(REFS) do if alt == "main" then A8 = dofile(arg[1] .. "/kern_main.lua") end end
if A8 then
  local function SG() return src("SG↓", CATEGORY_SWITCH_POSITION, 20, 0) end
  local function CH5() return src("CH5", CATEGORY_CHANNEL, 4, 0) end
  SF() CH5()                                   -- die Quellen der Datei kennt «Ethos» auch (sonst zählte «---» als Treffer)
  local function mainSchreibt(datei)
    FS = { [DATEI] = datei }
    werte, pos = {}, 0
    local w = { cfg = {} }
    A8.lies(w)
    local c = w.cfg
    c.zellen, c.kapaz, c.studio, c.qMotor, c.qGas, c.qProz = 12, 5000, 123, SG(), CH3(), q("Bat%")
    werte, pos = {}, 0
    A8.schreibe(w)
    local kopie = {}
    for i, v in ipairs(werte) do kopie[i] = v end
    return kopie
  end
  local function istMain(d)
    return d.zellen == 12 and d.kapaz == 5000 and d.studio == 123 and d.qMotor ~= nil and d.qMotor:member() == 20
      and d.qGas ~= nil and d.qGas:name() == "CH3" and d.qProz ~= nil and d.qProz:name() == "Bat%"
  end
  -- A1
  mainSchreibt(GRUND)
  local w = neuLesen()
  local n = neuSchreiben(w)
  local t = FS[DATEI] or ""
  print("Absicherung A1: write ohne wakeup, Datei zuerst, dann Format 10: " .. urteil(n == 13 and werte[1] == 10
    and t:find("\nzellen=12\n", 1, true) ~= nil and t:find("\nstudio=123\n", 1, true) ~= nil
    and t:find("\nq_qMotor=5,20,0\n", 1, true) ~= nil and t:find("\nq_qGas=3,2,0\n", 1, true) ~= nil and istMain(neuLesen().cfg)))
  -- A2
  local alt = mainSchreibt(GRUND)
  w = neuLesen()
  schreibenAus = true
  neuSchreiben(w)
  schreibenAus = false
  local gleichAlt = #werte == #alt
  for i = 1, #alt do if werte[i] ~= alt[i] then gleichAlt = false end end
  print(string.format("Absicherung A2: Datei nicht schreibbar, Widget-Speicher wie von main (%d Werte, Format %s): %s",
    #werte, tostring(werte[1]), urteil(gleichAlt and werte[1] == 8 and istMain(neuLesen().cfg))))
  -- B
  mainSchreibt(GRUND .. "zellen=9\nkapaz=1000\nstudio=5\nq_qMotor=5,15,0\nq_qGas=3,4,0\n")
  local d = neuLesen().cfg
  print("Vorrang B: Format 8 im Speicher gilt vor den Zeilen der Datei (Schalter, Kanal, Studio-Wahl, Zahlen): " .. urteil(istMain(d)))
else
  print("Absicherung/Vorrang: Stand main fehlt " .. urteil(false))
end

-- ---------------------------------------------------------------- 11. Menü «Studio-Layout»: Wahl schreibt nur die Datei
-- (seit Format 10 steht die Studio-Wahl dort); den Widget-Speicher schreibt Ethos danach selbst über write. Schlägt die
-- Datei im Menü fehl, geht nichts verloren (write schreibt sie nach, sonst Rückfall Format 8).
if A8 then
  local rest = form
  local function stub()
    return setmetatable({}, { __index = function() return function() return stub() end end })
  end
  local wahlSetzen
  form = setmetatable({
    addLine = function(t) local l = stub() rawset(l, "titel", t) return l end,
    addChoiceField = function(l, _, _, _, set) if rawget(l, "titel") == "Studio-Layout" or rawget(l, "titel") == "Studio layout" then wahlSetzen = set end return stub() end,
  }, { __index = function() return function() return stub() end end })
  local function fall(dateiAus)
    FS = { [DATEI] = GRUND }
    werte, pos = {}, 0
    local wa = { cfg = {} }
    A8.lies(wa)
    wa.cfg.zellen, wa.cfg.studio, wa.cfg.qMotor = 12, 123, SF()
    werte, pos = {}, 0
    A8.schreibe(wa)
    local w = neuLesen()
    wahlSetzen = nil
    local okM = pcall(neuK.menue, w)
    if not (okM and wahlSetzen) then return false, "Menü/Feld nicht gefunden" end
    local nVor = #werte
    local schreibAlt = storage.write
    local imMenue = 0
    storage.write = function(...) imMenue = imMenue + 1 return schreibAlt(...) end
    schreibenAus = dateiAus
    local okS = pcall(wahlSetzen, 77)
    schreibenAus = false
    storage.write = schreibAlt
    local dateiNeu = (FS[DATEI] or ""):find("\nstudio=77\n", 1, true) ~= nil
    -- Ethos ruft danach write; bei «dateiAus» bleibt die SD auch dann aus (schlimmster Fall)
    schreibenAus = dateiAus
    local n = neuSchreiben(w)
    schreibenAus = false
    local d = neuLesen().cfg
    local ok = okS and imMenue == 0 and #werte == n and (dateiAus or (dateiNeu and n == 13))
      and (not dateiAus or (werte[1] == 8 and not dateiNeu)) and d.studio == 77 and d.zellen == 12
      and d.qMotor ~= nil and d.qMotor:member() == 15
    return ok, string.format("im Menü %d Werte in den Widget-Speicher (vorher %d), Datei %s, danach write %d Werte, studio %s",
      imMenue, nVor, dateiNeu and "neu" or "unverändert", n, tostring(d.studio))
  end
  local ok1, t1 = fall(false)
  print("Menü Studio-Layout: nur Datei, Widget-Speicher erst über write: " .. urteil(ok1) .. " (" .. t1 .. ")")
  local ok2, t2 = fall(true)
  print("Menü Studio-Layout, Datei nicht schreibbar: nichts verloren (Format 8): " .. urteil(ok2) .. " (" .. t2 .. ")")
  form = rest
end

fsAus()
print(fehler == 0 and "UPDATE-TEST BESTANDEN" or ("UPDATE-TEST FEHLER: " .. fehler))
os.exit(fehler == 0 and 0 or 1)
