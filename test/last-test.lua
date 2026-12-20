-- Heli: Lasttest (Pflicht, Auftrag «Rechenlast und Prüfbefunde» 30.11.2026), Ausgabe wie Glider test/last-test.lua.
-- Misst die Befehle (debug.sethook, Zählung 1) jedes Widget-Aufrufs im schlimmsten Fall, nur über die Schnittstelle
-- von main.lua: create, wakeup, paint, event, read, write, configure. Die Ethos-Nachbildung stammt wörtlich aus
-- test/format2_test.lua (Quelle «=ethos», zählt nicht mit; am Sender sind das C-Funktionen).
-- Schlimmster Fall: volle Flugliste (so viele Flüge, wie Heli höchstens speichert) mit offenem Flug, alle bekannten
-- Sensoren (höchstens 100 wie Ethos) mit Alarmwerten, ohne Studio und mit dem grössten Studio-Layout (p12_voll),
-- Design 1 (hell) und 2 (dunkel), Fenster 800x480, 784x316, 630x258 und 480x272 (kleinstes).
-- event: Tippen auf alle registrierten Touch-Ziele (w.ziele/w.nZiele, sonst ein Raster über das ganze Fenster), je Ziel
-- mit frischem Widget, danach auf alle Ziele der neuen Ansicht (Rückfragen); dazu Wischen und Drehgeber.
-- Rundlauf: Datendatei wird gespeichert und wieder gelesen (gleiche Liste), keine «.neu»-Datei bleibt liegen.
-- Ziel: jeder Aufruf < 10 000 Befehle (Entscheid 30.11.2026); Exit-Code 1 ab 10 000 oder bei einem Fehler im Widget.
-- Aufruf im Skriptordner:  cd src/heli && /opt/homebrew/opt/lua@5.4/bin/lua ../../test/last-test.lua
-- (auch aus dem Repo-Ordner: lua test/last-test.lua). Referenzen: test/referenz/, Symbole: test/format2-testdateien/.
local GRENZE = 10000
local repo = arg[0]:gsub("test/last%-test%.lua$", "")
if repo == "" then repo = "./" end
local function lies(p)
  local f = io.open(p, "rb")
  if not f then return nil end
  local t = f:read("a")
  f:close()
  return t
end
-- Skriptordner: aktueller Ordner, wenn dort main.lua und kern.lua liegen, sonst src/heli im Repo
local SRC = (lies("main.lua") and lies("kern.lua")) and "." or (repo .. "src/heli")
local KOORD = repo .. "test/referenz"
local SYMBOLE = repo .. "test/format2-testdateien/symbole"
local P12 = repo .. "test/format2/p12_voll.heli.lua"
local f2text = lies(repo .. "test/format2_test.lua")
local ETHOS = f2text and f2text:match("local ETHOS = %[==%[\n(.-)%]==%]")
if not ETHOS then print("FEHLER  Ethos-Nachbildung in test/format2_test.lua nicht gefunden") os.exit(1) end
if not lies(SYMBOLE .. "/akku_48.png") or not lies(P12) then
  print("ÜBERSPRUNGEN last-test: Studio-Dateien fehlen (" .. SYMBOLE .. ", " .. P12 .. "; zuerst lua test/format2_dateien.lua)")
  os.exit(0)
end
local kernText = lies(SRC .. "/kern.lua") or ""
local MAXF = tonumber(kernText:match("MAX_FLUEGE%s*=%s*(%d+)")) or 20     -- so viele Flüge speichert Heli höchstens
local VERSION = (lies(SRC .. "/main.lua") or ""):match('VERSION = "([^"]+)"') or "?"

-- ---------------------------------------------------------------- Temp-Ordner (schreibt nichts ins Repo)
local tmp = os.tmpname()
os.remove(tmp)
assert(os.execute("mkdir -p '" .. tmp .. "/heli/daten' '" .. tmp .. "/SCRIPTS/studio' && cp -R '" .. SRC .. "/.' '" ..
  tmp .. "/heli/' && cp -R '" .. SYMBOLE .. "' '" .. tmp .. "/SCRIPTS/studio/symbole'"))
local io_open, os_rename, os_remove = io.open, os.rename, os.remove
local function schreibe(p, t) local f = assert(io_open(p, "wb")) f:write(t) f:close() end

-- Ergänzung der Nachbildung (ebenfalls «=ethos»): Speicher für read/write als Tabelle
local SPEICHER = [==[
local G, E = ...
G.storage = { read = function(k) return E.store[k] end, write = function(k, v) E.store[k] = v end }
]==]

local getinfo = debug.getinfo
local function messe(f, ...)
  local n = 0
  debug.sethook(function() if getinfo(2, "S").source ~= "=ethos" then n = n + 1 end end, "", 1)
  local r = table.pack(pcall(f, ...))
  debug.sethook()
  return n, r[1], r[2]
end

-- Höchstwerte je Aufruf
local AUFRUFE = { "create", "read", "wakeup", "paint Seite 1", "paint Elektrik", "paint Flugliste", "paint kompakt", "event", "write",
  "configure" }
local hoch = {}
for _, a in ipairs(AUFRUFE) do hoch[a] = { n = 0, fall = "-" } end
local fehler, meldungen = 0, {}
local function melde(text) print("FEHLER  " .. text) fehler = fehler + 1 end
local fallName = ""
local function zaehle(aufruf, f, ...)
  local n, ok, e = messe(f, ...)
  if not ok then melde(fallName .. " " .. aufruf .. ": " .. tostring(e)) end
  if n > hoch[aufruf].n then hoch[aufruf] = { n = n, fall = fallName } end
  return e
end

-- ---------------------------------------------------------------- Umgebung je Fall
local E, G, def
local function umgebung(W, H)
  E = { T = 0, B = 800, W = W, H = H, modell = "Heli Studio", log = {}, geoeffnet = {}, masken = {},
    lebend = setmetatable({}, { __mode = "k" }), gezeichnet = setmetatable({}, { __mode = "k" }), sensoren = {}, tele = false,
    toene = 0, vib = 0, zahlen = 0, dateien = 0, invalidate = 0, trace = {}, texte = {}, dk = {}, dkY = {}, platzRet = {},
    startN = 0, schrittImPaint = 0, bildAnfangN = 0, dekoN = 0, freigebenN = 0, loadImPaint = 0, erstImBild = 0,
    platzMasken = 0, bild = 0, store = {} }
  G = assert(load(ETHOS, "=ethos", "t", _ENV))(E, io_open, os_rename, os_remove, loadfile, tmp, tmp .. "/heli")
  assert(load(SPEICHER, "=ethos", "t", _ENV))(G, E)
  local main = assert(G.loadfile("main.lua"))()
  main.init()
  def = assert(E.widget, "registerWidget nicht aufgerufen")
end

-- alle Sensoren aus kennung.lua (je Eintrag einer, höchstens 100 wie Ethos), Werte so, dass Alarme kommen
local KEN = assert(loadfile(tmp .. "/heli/kennung.lua"))()
local WICHTIG = { esc_u = 18.0, esc_i = 180, zellen = 3.1, esc_temp = 125, bec_u = 4.2, rpm = 2600, kraftstoff = 8,
  esc_mah = 4900, rssi = 25 }
local SENSOR = {}                      -- Schlüssel -> Quelle (für die Zuweisung in den Einstellungen)
local AN = { true }                    -- Telemetrie da? gilt auch für schon gespeicherte Quellen
local function quelle(an, wert, app, sub)
  local o = E.quelle(4, wert, app, sub)
  o.value = function() if AN[1] then return wert end end
  o.state = function() return AN[1] and wert ~= nil end
  o.stringValue = function() return AN[1] and wert and tostring(wert) or "" end
  return o
end
local function sensoren(an)
  AN[1] = an
  local l, n = {}, 0
  for _, k in ipairs(KEN) do
    if WICHTIG[k[4]] then l[#l + 1] = quelle(an, WICHTIG[k[4]], k[1], k[3] or 0) SENSOR[k[4]] = l[#l] end
  end
  for _, k in ipairs(KEN) do
    if #l >= 100 then break end
    if not WICHTIG[k[4]] then n = n + 1 l[#l + 1] = quelle(an, n % 50 + 1, k[1], k[3] or 0) end
  end
  return l
end

-- volle Flugliste mit offenem Flug (Format der Datendatei: fluege=, mahnull=, f=…, a=…)
local DATEI = tmp .. "/heli/daten/" .. ("models/Heli Studio"):gsub("[^%w%-]", "_") .. ".txt"
-- 1.20.0: vier Einstellungen der Kopfleiste (kp1,kp2,kp3,kf1,kf2,kf3), jede misst alle Fälle
local KOPFE = { { "Werk", "1,4,3,1,5,0" }, { "Texte", "1,2,3,9,7,10" }, { "Zeichen", "1,4,3,6,5,4" },
  { "Voll", "2,4,3,1,2,8" } }
local KOPF = KOPFE[1]
local function volleListe()
  local z = { "fluege=99999", "mahnull=999999" }
  for i = 1, MAXF do z[#z + 1] = string.format("f=%d,%d,%d,%d,%d,%d,%.2f,%.1f,%d", 99000 + i, 5999, 9999, 3999, 299, 149, 3.15, 4.9, 99) end
  z[#z + 1] = "a=99999,1234,5678,2600,180,125,3.10,4.2,8"
  z[#z + 1] = "kopf=" .. KOPF[2]                   -- 1.20.0: Kopfleiste dieses Durchgangs
  -- 1.21.0 (Format 10): Einstellungen stehen in derselben Datei (Zahlen «name=wert», Gaskanal/Motorschalter «q_…»):
  -- die gespeicherten Zeilen bleiben, nur Flüge und Kopfleiste werden auf den vollen Stand gesetzt
  local f0 = io_open(DATEI, "rb")
  if f0 then
    local alt = f0:read("a") f0:close()
    for zeile in alt:gmatch("[^\r\n]+") do
      local k = zeile:match("^([%a_][%w_]*)=")
      if k and k ~= "fluege" and k ~= "mahnull" and k ~= "f" and k ~= "a" and k ~= "kopf" then z[#z + 1] = zeile end
    end
  end
  schreibe(DATEI, table.concat(z, "\n") .. "\n")
  os_remove(DATEI .. ".neu")
end

local function bild(w)                 -- ein Bild: wakeup und paint, beide gemessen
  E.bild = E.bild + 1
  E.T = E.T + 0.1
  zaehle("wakeup", def.wakeup, w)
  E.inPaint = true
  -- 1.21.0: drei Seiten (2 Elektrik, 3 Flüge)
  zaehle(w.seite == 3 and "paint Flugliste" or (w.seite == 2 and "paint Elektrik")
    or (E.H < E.W * 0.5 and "paint kompakt" or "paint Seite 1"), def.paint, w)
  E.inPaint = false
end
local function warm(w, n)              -- ungemessen weiterlaufen (Studio laden, Sensorsuche)
  for k = 1, n do
    if k > 30 and w.studioFertig ~= false then break end      -- Studio fertig (oder kein Studio): genug gewärmt
    E.T = E.T + 0.1
    pcall(def.wakeup, w)
    E.inPaint = true pcall(def.paint, w) E.inPaint = false
  end
end
local function ziele(w)                -- Touch-Ziele des Widgets, sonst Raster über das ganze Fenster
  local l = {}
  if type(w.ziele) == "table" and (w.nZiele or 0) > 0 then
    for i = 1, w.nZiele do
      local z = w.ziele[i]                     -- 1.21.0: benannte Felder (Z.ziel aus linie.lua)
      if z and z.x then l[#l + 1] = { math.floor(z.x + z.b / 2), math.floor(z.y + z.h / 2) } end
    end
  end
  if #l == 0 then
    for gx = 1, 8 do for gy = 1, 6 do l[#l + 1] = { math.floor(E.W * (gx - 0.5) / 8), math.floor(E.H * (gy - 0.5) / 6) } end end
  end
  return l
end
local function tippe(w, x, y)
  zaehle("event", def.event, w, G.EVT_TOUCH, G.TOUCH_START, x, y)
  E.T = E.T + 0.05
  zaehle("event", def.event, w, G.EVT_TOUCH, G.TOUCH_END, x, y)
  bild(w)
end
local function wische(w, x0, x1)
  local y = math.floor(E.H / 2)
  zaehle("event", def.event, w, G.EVT_TOUCH, G.TOUCH_START, x0, y)
  for k = 1, 4 do E.T = E.T + 0.03 zaehle("event", def.event, w, G.EVT_TOUCH, G.TOUCH_MOVE, x0 + (x1 - x0) * k // 4, y) end
  zaehle("event", def.event, w, G.EVT_TOUCH, G.TOUCH_END, x1, y)
  bild(w)
end

-- alle Einstellungen wie im Menü gesetzt: jeder Sensor zugewiesen (Quellen zeigen auf die Sensoren dieses Falls), alle
-- Alarme und Ansagen ein, auch bei «Motor aus» (mAus = alle Bits), Akku 6S 5000 mAh, Schwellen so, dass Alarme kommen
local ZUWEISUNG = { qProz = "kraftstoff", qVolt = "esc_u", qRpm = "rpm", qStrom = "esc_i", qTemp = "esc_temp", qBec = "bec_u",
  qZelle = "zellen", qMah = "esc_mah", qRssi = "rssi" }
local function alles(c, design)
  for q, k in pairs(ZUWEISUNG) do c[q] = SENSOR[k] end
  c.qGas, c.qPid, c.qRate = E.quelle(4, 0, 0x5100, 0), E.quelle(4, 2, 0x5101, 0), E.quelle(4, 3, 0x5102, 0)
  c.zellen, c.kapaz, c.mAus, c.design = 6, 5000, 31, design
  c.warnEin, c.rpmEin, c.aProzEin, c.aZelleEin, c.aBecEin, c.aMahEin = 1, 1, 1, 1, 1, 1
  c.aMahGrenze, c.aMahOrange = 4000, 3500
end

-- Widget anlegen wie Ethos: create, read (Speicher mit Design), dann laufen bis Studio fertig
local function neu(design, studio, messen)
  volleListe()
  local ziel = tmp .. "/SCRIPTS/studio/Heli_Studio.heli.lua"
  if studio then schreibe(ziel, lies(P12)) else os_remove(ziel) end
  E.sensoren, E.tele = sensoren(true), true
  -- Einstellung design über write in den Speicher (wie im Menü gewählt und von Ethos gespeichert)
  if next(E.store) == nil then
    local w0 = def.create()
    def.read(w0)
    if type(w0.cfg) == "table" then alles(w0.cfg, design) end
    zaehle("write", def.write, w0)
  end
  local w = messen and zaehle("create", def.create) or def.create()
  if messen then zaehle("read", def.read, w) else def.read(w) end
  if type(w) == "table" and type(w.cfg) == "table" and w.cfg.design ~= design then
    melde(fallName .. ": Design " .. design .. " nach read nicht gesetzt (" .. tostring(w.cfg.design) .. ")")
  end
  return w
end

local function liste(w) return type(w) == "table" and type(w.liste) == "table" and w.liste or nil end

local function fall(W, H, design, studio)
  fallName = string.format("%dx%d %s %s Kopf %s", W, H, design == 1 and "hell" or "dunkel", studio and "p12_voll" or "ohne Studio",
    KOPF[1])
  umgebung(W, H)
  local w = neu(design, studio, true)
  local l0 = liste(w)
  if l0 and #l0 ~= MAXF then melde(fallName .. ": Flugliste nach create " .. #l0 .. " statt " .. MAXF) end
  -- 60 s Flug mit Telemetrie und Alarmen, dann 30 s ohne Telemetrie (Flugende, Datei schreiben)
  for _ = 1, 600 do bild(w) end
  if E.toene + E.vib + E.dateien + E.zahlen == 0 then melde(fallName .. ": kein Alarm (Ton/Vibration/Ansage) ausgelöst") end
  E.sensoren, E.tele = sensoren(false), false
  for _ = 1, 300 do bild(w) end
  zaehle("configure", def.configure, w)
  zaehle("write", def.write, w)
  -- Drehgeber und Wischen (Seitenwechsel hin und zurück)
  for _, k in ipairs({ "KEY_ROTARY_RIGHT", "KEY_ROTARY_RIGHT", "KEY_ROTARY_LEFT", "KEY_ENTER_FIRST", "KEY_RTN_FIRST" }) do
    zaehle("event", def.event, w, G.EVT_KEY, G[k]) bild(w)
  end
  wische(w, math.floor(E.W * 0.8), math.floor(E.W * 0.2))
  for _ = 1, 5 do bild(w) end
  wische(w, math.floor(E.W * 0.2), math.floor(E.W * 0.8))
  -- Tippen: jedes Ziel der Anzeige und der zweiten Seite mit frischem Widget, danach alle Ziele der neuen Ansicht
  for seite = 1, 3 do
    w = neu(design, studio, false) E.sensoren, E.tele = sensoren(true), true
    warm(w, 400)
    for _ = 2, seite do wische(w, math.floor(E.W * 0.8), math.floor(E.W * 0.2)) warm(w, 5) end
    local l1 = ziele(w)
    for _, p in ipairs(l1) do
      w = neu(design, studio, false) warm(w, 400)
      for _ = 2, seite do wische(w, math.floor(E.W * 0.8), math.floor(E.W * 0.2)) warm(w, 5) end
      tippe(w, p[1], p[2])
      for _, q in ipairs(ziele(w)) do tippe(w, q[1], q[2]) end
      for _ = 1, 3 do bild(w) end
    end
  end
  -- Rundlauf: Daten speichern (Flugende schreibt), wieder lesen, gleiche Liste, keine .neu-Datei
  w = neu(design, studio, false) warm(w, 50)
  E.sensoren, E.tele = sensoren(false), false
  warm(w, 300)
  local la = liste(w)
  local f = io_open(DATEI, "rb")
  if not f then melde(fallName .. ": Rundlauf: Datendatei fehlt " .. DATEI) else f:close() end
  if io_open(DATEI .. ".neu", "rb") then melde(fallName .. ": Rundlauf: .neu-Datei bleibt liegen") end
  local w2 = def.create() def.read(w2)
  local lb = liste(w2)
  if la and lb then
    local gleich = #la == #lb
    for i = 1, math.min(#la, #lb) do
      for k = 1, 9 do
        local a, b = la[i][k], lb[i][k]
        if (a == nil) ~= (b == nil) or (a and math.abs(a - b) > 0.051) then gleich = false end
      end
    end
    if not gleich then melde(fallName .. ": Rundlauf: Liste nach Wiederlesen anders (" .. #la .. " / " .. #lb .. ")") end
  end
  -- Fehler im Widget (main.lua fängt sie ab und meldet sie im Log bzw. in w.fehler)
  for _, z in ipairs(E.log) do if z:find("Fehler in", 1, true) then melde(fallName .. ": " .. z) break end end
end

print("Heli " .. VERSION .. " Lasttest (" .. SRC .. "), volle Flugliste " .. MAXF .. " Flüge, Ziel < " .. GRENZE)
for _, kopf in ipairs(KOPFE) do
  KOPF = kopf
  for _, fe in ipairs({ { 800, 480 }, { 784, 316 }, { 630, 258 }, { 480, 272 } }) do
    for _, design in ipairs({ 1, 2 }) do
      for _, studio in ipairs({ false, true }) do fall(fe[1], fe[2], design, studio) end
    end
  end
end
os.execute("rm -rf '" .. tmp .. "'")

print("")
for _, a in ipairs(AUFRUFE) do
  local h = hoch[a]
  local ok = h.n < GRENZE
  if not ok then fehler = fehler + 1 end
  print(string.format("%-7s %-16s %6d Befehle (Ziel < %d)  Fall: %s", ok and "ok" or "FEHLER", a, h.n, GRENZE, h.fall))
end
for _, m in ipairs(meldungen) do print("HINWEIS " .. m) end
print(fehler == 0 and "ERGEBNIS: kein Fehler" or ("ERGEBNIS: " .. fehler .. " Fehler"))
print(fehler == 0 and "LASTTEST BESTANDEN" or "LASTTEST NICHT BESTANDEN")
os.exit(fehler == 0 and 0 or 1)
