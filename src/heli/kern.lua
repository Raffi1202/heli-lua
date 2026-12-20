-- Heli: Anzeige (Seite 1), Überwachung in zwei Stufen mit Alarm, Drehzahl- und Autorotation-Ansage,
-- Flug-Erfassung mit Motorschalter, Rückfragen, Einstellungen. Seite 2 (Flugliste) steht in fluege.lua.
local K = {}
local floor, max, min = math.floor, math.max, math.min

local FORMAT = 10                -- Kennung des Speicherformats (bei geänderter Reihenfolge erhöhen). 1.21.0: Format 10 =
                                 -- fmt + 11 Sensorfelder + ende (13 Werte) im Widget-Speicher; Zahlen, Wahl
                                 -- «Studio-Layout», Gaskanal und Motorschalter als Zeilen in der Datei des Modells
                                 -- (gemeinsamer Speicher-Aufbau aller Luas, 20.12.2026).
                                 -- 9 war ein unveröffentlichter Stand (10.12.2026) und wird nur noch gelesen.
local HELL, farben, CD, SF = false, nil, nil, {}   -- Design (1.17.0): hell an? / Farbtabelle bauen (unten definiert)
local DT_BILD = 0.2              -- Bild höchstens alle 0,2 s neu zeichnen
local MAX_FLUEGE = 20            -- so viele Flüge bleiben in der Liste

-- Sensoren und Quellen (Reihenfolge = Reihenfolge im Speicher, Neues nur ans Ende)
local QUELLEN = {
  { "qProz", "Akku %", "Battery %" }, { "qVolt", "Akkuspannung", "Battery voltage" }, { "qRpm", "Drehzahl", "Head speed" },
  { "qStrom", "Strom", "Current" }, { "qTemp", "Reglertemperatur", "ESC temperature" }, { "qBec", "BEC-Spannung", "BEC voltage" },
  { "qZelle", "Zellenspannung", "Cell voltage" }, { "qMah", "Verbrauch mAh", "Used capacity mAh" }, { "qRssi", "Empfang (VFR)", "Signal (VFR)" },
  { "qGas", "Gaskanal", "Throttle channel" }, { "qPid", "PID-Profil", "PID profile" }, { "qRate", "Raten-Profil", "Rate profile" },
  { "qAkkuProfil", "Akku-Profil", "Battery profile" },   -- nicht mehr benutzt (seit 1.4.1); nur noch zum Lesen der Formate 1–4, ab Format 5 nicht gespeichert
  { "qMotor", "Motorschalter", "Motor switch" },     -- ab Format 3
}

-- Zahlen: Name, ab Werk, kleinster, grösster Wert. Ab Format 10 stehen sie in der Datei des Modells (Zeile «name=wert»,
-- nach Namen, ungepackt; auch «studio»; «rssiAuto» ist die Zeile «ra=»). Die Reihenfolge und
-- OHNE_PLATZ gelten nur noch zum Lesen der Formate 1 bis 9 (Reihenfolge im storage): nichts umsortieren.
local OHNE_PLATZ = { mAus = true, akkutyp = true, design = true, rssiAuto = true }   -- Format 7/8/9: ohne eigenen Platz im storage
local ZAHLEN = {
  { "zellen", 0, 0, 14 }, { "kapaz", 0, 0, 30000 },
  { "rpmMax", 2400, 500, 6000 }, { "aMax", 250, 10, 500 }, { "tMax", 100, 50, 150 },
  { "warnEin", 1, 0, 1 }, { "warnGrenze", 80, 30, 150 }, { "warnTakt", 5, 2, 60 },
  { "rpmEin", 1, 0, 1 }, { "gasGrenze", -25, -100, 100 }, { "rpmTakt", 1, 1, 30 }, { "rpmMin", 300, 0, 6000 },
  { "sprache", 0, 0, 2 }, { "flugRpm", 500, 100, 6000 }, { "flugSek", 30, 5, 300 },
  -- ab Format 2: weitere Alarme (Zellenspannung in 1/100 V, BEC in 1/10 V)
  { "aProzEin", 1, 0, 1 }, { "aProzGrenze", 25, 5, 90 }, { "aProzTakt", 10, 5, 120 },
  { "aZelleEin", 1, 0, 1 }, { "aZelleGrenze", 350, 250, 420 }, { "aZelleTakt", 10, 5, 120 },
  { "aBecEin", 0, 0, 1 }, { "aBecGrenze", 70, 30, 150 }, { "aBecTakt", 10, 5, 120 },
  { "aMahEin", 0, 0, 1 }, { "aMahGrenze", 4000, 100, 30000 }, { "aMahTakt", 20, 5, 120 },
  -- ab Format 3: Stellung «Motor aus» des Motorschalters (1 oben, 2 Mitte, 3 unten)
  { "swAus", 1, 1, 3 },
  -- ab Format 4: erste Schwelle je Überwachung (Anzeige orange, noch kein Ton), gleiche Einheiten wie die Alarmschwelle
  { "warnOrange", 70, 30, 150 }, { "aProzOrange", 35, 5, 95 }, { "aZelleOrange", 360, 250, 420 },
  { "aBecOrange", 72, 30, 150 }, { "aMahOrange", 3500, 100, 30000 },
  -- Ansage «Autorotation» nach Motor aus: alle so viele Sekunden, bis der Rotor steht (0 = aus)
  { "autoSek", 3, 0, 30 },
  -- ab Format 5: Akkutyp für die %-Schätzung aus der Spannung (1 LiPo, 2 LiHV, 3 Li-Ion)
  { "akkutyp", 1, 1, 3 },
  -- ab Format 6: «auch bei Motor aus» je Alarm als Bitmaske (1 Reglertemp., 2 Akku %, 4 Zelle, 8 BEC, 16 Verbrauch),
  -- gesetztes Bit = Alarm kommt auch bei Motorschalter aus (ab Werk alle). Im storage kein eigener Platz (fasst nur ~51
  -- Werte): steckt im Platz von swAus, gespeichert als swAus + 4 × (31 − mAus).
  { "mAus", 31, 0, 31 },
  -- ab Format 7: gewählte Studio-Datei als Kennzahl des Pfads (0 = automatisch nach Modellname). Dafür steckt akkutyp
  -- im Platz von autoSek (autoSek + 32 × (akkutyp − 1)); akkutyp und mAus haben keinen eigenen Platz.
  { "studio", 0, 0, 16777215 },
  -- ab Format 8: Design 0 wie Funke, 1 hell, 2 dunkel; steckt im Platz von sprache (sprache + 3 × design), kein eigener Platz
  { "design", 0, 0, 2 },
  -- Merker «Empfang vom Suchlauf auf RSSI gesetzt» (Format 8, keine neue Kennung) (1 = ja: erscheint später VFR, ersetzt es das RSSI;
  -- eine Wahl von Hand im Menü löscht den Merker). Als letztes Feld, aber ohne eigenen Platz (die Reserve von einem Wert
  -- bleibt): gespeichert in der Datei des Modells als Zeile «ra=1» (eine Vorversion überliest sie; der Widget-Speicher
  -- ist mit 50 von 51 Werten voll, und im Platz von sprache zeigte 1.20.0 das falsche Design).
  { "rssiAuto", 0, 0, 1 },
}
-- Zahlen in der Datei des Modells (ab Format 10): alle ausser rssiAuto (Zeile «ra=»)
local ZDATEI, ZLISTE = {}, {}                -- ZLISTE: dieselben als Liste (Schreiben ohne Suche, Befehlsgrenze)
for _, z in ipairs(ZAHLEN) do
  if z[1] ~= "rssiAuto" then ZDATEI[z[1]] = z ZLISTE[#ZLISTE + 1] = z end
end
-- Zahl für die Datei: ganze Zahl (Lua-Ganzzahl, ohne «.0»), Unbrauchbares = Werkswert
local function zGanz(x, werk)
  if type(x) ~= "number" or x ~= x or x > 1e9 or x < -1e9 then x = werk end
  return floor(x + 0.5)
end
-- Kanal- und Schalterfelder (keine Telemetrie-Sensoren): ab Format 10 in der Datei des Modells als Zeile
-- «q_<Feld>=<category>,<member>,<options>» (ein gewählter Telemetrie-Sensor als «q_<Feld>=n:<Name>», leer = nicht gewählt).
-- Sensoren bleiben im Widget-Speicher: sie lassen sich über eine Kennung in einer Datei nicht sicher wiederfinden.
local QDATEI = { qGas = true, qMotor = true }
local QDATEI_FOLGE = { "qGas", "qMotor" }
-- Ältere Speicherformate werden weiter gelesen: Zahl der Quellen und Zahlen je Format
-- Zellen-Alarm ab Werk je Akkutyp in 1/100 V: { orange, rot }. LiPo und LiHV 3,60 / 3,50 V, Li-Ion 3,10 / 3,00 V.
local ZELLE_WERK = { { 360, 350 }, { 360, 350 }, { 310, 300 } }

local ALT = { [1] = { 13, 15 }, [2] = { 13, 27 }, [3] = { 14, 28 }, [4] = { 14, 34 }, [5] = { 13, 35 }, [6] = { 13, 35 } }
-- Ab Format 5 belegt das alte, unbenutzte Feld «Akku-Profil» keinen Speicherplatz mehr (dafür der Akkutyp): Ethos
-- speichert nur rund 51 Werte je Widget (gemessen 26.1.2). Format 5: fmt + 13 Quellen + 35 Zahlen + ende = 50.
-- Format 6: «mAus» teilt sich den Platz mit swAus, weiter 50 Werte (1 Reserve; für mehr Einstellungen eine eigene Datei).
-- Format 10 (1.21.0): nur noch fmt + 11 Sensorfelder + ende = 13 Werte (ohne Gaskanal und Motorschalter, Reihenfolge
-- sonst wie bisher); Zahlen, Studio-Wahl, Gaskanal und Motorschalter stehen in der Datei des Modells.
local function quellenSpeicher(fmt)
  if fmt < 5 then return QUELLEN end
  local l = {}
  for _, f in ipairs(QUELLEN) do
    if f[1] ~= "qAkkuProfil" and not (fmt >= 10 and QDATEI[f[1]]) then l[#l + 1] = f end
  end
  return l
end

-- Alarme: Wert in v, Vorsilbe der Einstellungen (…Ein, …Orange, …Grenze, …Takt), tief = Alarm bei zu kleinem Wert,
-- Teiler der Schwelle, Abstand zum Entwarnen, Einheit und Kommastellen der Ansage, kleinster gültiger Wert, Sprachdatei
local AK = { temp = "temp", proz = "akku", zelle = "zelle", bec = "bec", mah = "mah" }   -- 1.18.0: Alarmgrund -> Text
local ALARME = {
  { "temp", "warn", false, 1, 2, UNIT_CELSIUS, 0, nil, "alarm_reglertemperatur" },
  { "proz", "aProz", true, 1, 2, UNIT_PERCENT, 0, nil, "alarm_akku" },
  { "zelle", "aZelle", true, 100, 0.05, UNIT_VOLT, 2, 0.5, "alarm_zellenspannung" },
  { "bec", "aBec", true, 10, 0.2, UNIT_VOLT, 1, 0.5, "alarm_bec" },
  { "mah", "aMah", false, 1, 50, UNIT_MILLIAMPERE_HOUR, 0, nil, "alarm_verbrauch" },
}

-- Texte der Anzeige: 1 = englisch, 2 = deutsch (Einstellung «Sprache»: 0 = wie der Sender)
local TEXT = {
  { akku = "BATTERY", rpm = "HEAD RPM", strom = "CURRENT", temp = "ESC TEMP", uRpm = "rpm", uA = "AMPS",
    max = "MAX", alarm = "ALARM", modus = "FLIGHT MODE", bec = "BEC OUTPUT", zelle = "CELL VOLT", mah = "USED CAPACITY",
    tief = "MIN", nullen = "RESET", zEin = "SET CELLS", zEin2 = "in menu", fluege = "Flights", flug = "Flight", profil = "Profile", rate = "Rate",
    gov = "GOVERNOR", kopfRpm = "Head", scharf = "ARMED", sicher = "SAFE", empfang = "SIGNAL", zeit = "FLIGHT TIME",
    fluegeK = "FLIGHTS", laeuft = "running", pause = "paused", nurRf = "no governor", klein = "zone too small",
    studioKaputt = "Studio file broken - default", sKaputt = "Studio: file faulty (%s)", sSyntax = "syntax",
    sZuNeu = "too new, update the Lua", sKeine = "Studio: no matching view", sAngepasst = "Studio: view %s adapted",
    sWeg = ", %d left out", studioZuNeu = "Studio file too new - update the Lua",
    studioFehler = "Studio file: %s errors", funkeVerworfen = "Changes on the radio discarded", funkeNicht = "Change not saved",
    leistung = "POWER", becK = "BEC", dieserFlug = "This flight: ",
    flugN = "FLIGHT %s", flugNL = "FLIGHT %s - RUNNING", flugNP = "FLIGHT %s - PAUSED", nr = "No", dauer = "Duration",
    dVerbrauch = "Used", dRpm = "Max. RPM", dStrom = "Max. current", dTemp = "Max. ESC temp", dZelle = "Min. cell",
    dBec = "Min. BEC", dAkku = "Battery at end", dKurz = "Time|Used|RPM|Amps|Temp|Cell|BEC|Batt",
    kVerbrauch = "mAh", kTemp = "Max °C", gesamt = "%s total", antippen = "Tap a flight in the list",
    keineFluege = "No flights yet", zurueck = "< BACK", flugLoeschen = "DELETE FLIGHT %s", listeLoeschen = "CLEAR LIST",
    tipp = "Tap a flight for its values, swipe up/down",
    tippK = "Tap a flight", mahK = "USED",
    govN = { [0] = "OFF", "IDLE", "SPOOLUP", "RECOVERY", "ACTIVE", "HOLD", "LOST HEADSPEED", "AUTOROTATION", "BAILOUT", "BYPASS" } },
  { akku = "AKKU", rpm = "DREHZAHL", strom = "STROM", temp = "REGLERTEMP.", uRpm = "U/min", uA = "AMPERE",
    max = "MAX", alarm = "ALARM", modus = "FLUGMODUS", bec = "BEC-SPANNUNG", zelle = "ZELLE", mah = "VERBRAUCHT",
    tief = "MIN", nullen = "AUF 0", zEin = "ZELLEN?", zEin2 = "im Menü", fluege = "Flüge", flug = "Flug", profil = "Profil", rate = "Rate",
    gov = "GOVERNOR", kopfRpm = "Kopf", scharf = "SCHARF", sicher = "SICHER", empfang = "EMPFANG", zeit = "FLUGZEIT",
    fluegeK = "FLÜGE", laeuft = "läuft", pause = "Pause", nurRf = "kein Governor", klein = "Feld zu klein",
    studioKaputt = "Studio-Datei kaputt - Standard", sKaputt = "Studio: Datei fehlerhaft (%s)", sSyntax = "Syntax",
    sZuNeu = "zu neu, Lua aktualisieren", sKeine = "Studio: keine passende Ansicht", sAngepasst = "Studio: Ansicht %s angepasst",
    sWeg = ", %d weggelassen", studioZuNeu = "Studio-Datei zu neu - Lua aktualisieren",
    studioFehler = "Studio-Datei: %s Fehler", funkeVerworfen = "Änderungen an der Funke verworfen", funkeNicht = "Änderung nicht gespeichert",
    leistung = "LEISTUNG", becK = "BEC", dieserFlug = "Dieser Flug: ",
    flugN = "FLUG %s", flugNL = "FLUG %s - LÄUFT", flugNP = "FLUG %s - PAUSE", nr = "Nr", dauer = "Dauer",
    dVerbrauch = "Verbrauch", dRpm = "Max. Drehzahl", dStrom = "Max. Strom", dTemp = "Max. Reglertemp.", dZelle = "Min. Zelle",
    dBec = "Min. BEC", dAkku = "Akku am Ende", dKurz = "Dauer|Verbr.|Drehz.|Strom|Temp.|Zelle|BEC|Akku",
    kVerbrauch = "mAh", kTemp = "Max °C", gesamt = "%s gesamt", antippen = "Flug in der Liste antippen",
    keineFluege = "Noch keine Flüge", zurueck = "< ZURÜCK", flugLoeschen = "FLUG %s LÖSCHEN", listeLoeschen = "LISTE LÖSCHEN",
    tipp = "Flug antippen = Werte, auf/ab wischen",
    tippK = "Flug antippen", mahK = "VERBR.",
    govN = { [0] = "AUS", "LEERLAUF", "HOCHLAUF", "WIEDERANLAUF", "AKTIV", "HOLD", "DREHZAHL VERLOREN", "AUTOROTATION", "BAILOUT", "BYPASS" } },
}

local C = nil                    -- Farben, beim ersten Zeichnen angelegt
local SCHRIFT = nil              -- Schriften mit Höhe (nur für ansicht.lua), beim ersten Zeichnen einer Studio-Ansicht gemessen
local STUDIO = nil               -- studio.lua (Lua-Studio-Format v1): nur geladen beim Laden der Datei, für .funke.lua und Info-Datei
local LAUF = nil                 -- studiolauf.lua: Betrieb mit Studio-Datei, nur geladen, solange eine gilt
local ZS = nil                   -- Farben, Texte, Schriften für ansicht.lua (in paint gesetzt)
local ANSICHT = nil              -- ansicht.lua: zeichnet die Plätze einer Studio-Ansicht, nur geladen, solange eine passt
-- studio_symbole.lua (Referenz Lua-Studio-Format 2): je Widget in w.sym, nur geladen, solange eine Format-2-Datei gilt
local VFRF = nil                 -- vfr.lua (1.20.0): sucht die VFR-Quelle, Ergebnis w.qVfr
local STUDIO_HINWEIS_S = 8       -- s: so lange steht ein Studio-Hinweis unten, danach bleibt oben rechts ein «!»

-- ---------------------------------------------------------------- Hilfen

-- Ganze Zahl als Text; verträgt auch krumme oder fehlende Werte
local function ganz(x)
  x = tonumber(x)
  if x == nil or x ~= x or x > 1e9 or x < -1e9 then return "0" end
  return string.format("%.0f", x)
end

local function gut(v)
  if type(v) == "number" and v == v and v > -1e9 and v < 1e9 then return v end
  return nil
end

local function zahl(q, opt)
  if q == nil then return nil end
  local ok, v
  -- Optionen (Zellenzahl, einzelne Zelle) nur als Tabelle: q:value(OPTION_…) liefert die Gesamtspannung
  -- (gemessen, Simulator 26.1.2), q:value({ options = OPTION_… }) den gewünschten Wert.
  if opt ~= nil then ok, v = pcall(q.value, q, { options = opt }) else ok, v = pcall(q.value, q) end
  if not ok then return nil end
  v = gut(v)
  -- Gelöschter Sensor (Ethos 26.2): value() 0 und name() "---". Gilt sofort als «kein Wert», auch bevor die gedrosselte
  -- Löschprüfung das Feld leert (sonst «Akku 0 %» und Falschalarm). Die Namensprüfung kostet nur bei Wert 0 einen Befehl.
  if v == 0 and q.name then
    local okN, n = pcall(q.name, q)
    if okN and n == "---" then return nil end
  end
  return v
end

-- Zellenspannung: ein Zellensensor (FLVSS, in Ethos «LiPo») liefert mit q:value() die Summe seiner Zellen. Dann
-- gilt die tiefste Zelle. Echter Zellensensor = ganze Zellenzahl 1 bis 8 und jede Zelle bis 5 V (wie liesAkku in
-- motoren-lua). Ein anderer Sensor über 5 V ist eine Gesamtspannung: geteilt durch die eingestellte Zellenzahl,
-- ohne Zellenzahl kein Wert (nichts raten).
local function zelleWert(q, zellen, liste)
  if liste then liste.n = 0 end                         -- 1.21.0: einzelne Zellen für Seite 2 (nur echter Zellensensor)
  if q == nil then return nil end
  if OPTION_CELL_COUNT and OPTION_CELL_INDEX then
    local n = zahl(q, OPTION_CELL_COUNT)
    if n and n >= 1 and n <= 8 and n == floor(n) then
      local tief, echt = nil, true
      for i = 1, n do
        local ok, opt = pcall(OPTION_CELL_INDEX, i)
        local z = ok and zahl(q, opt) or nil
        if z and z > 5 then
          echt = false
          break
        end
        if z and z > 0 and (tief == nil or z < tief) then tief = z end
        if liste then liste[i] = z or 0 end
      end
      if echt and tief then
        if liste then liste.n = n end
        return tief
      end
    end
  end
  local roh = zahl(q)
  if roh and roh > 5 then
    if zellen and zellen > 0 then return roh / zellen end
    return nil
  end
  return roh
end

-- Sprache: 1 = englisch, 2 = deutsch. Einstellung 0 heisst «wie der Sender» (deutsch nur bei deutschem Sender).
local SPRACHE_SENDER = nil
local function sprache(c)
  if c.sprache == 1 or c.sprache == 2 then return c.sprache end
  if SPRACHE_SENDER == nil then
    SPRACHE_SENDER = 1
    if system.getLocale then
      local ok, l = pcall(system.getLocale)
      if ok and type(l) == "string" and l:sub(1, 2):lower() == "de" then SPRACHE_SENDER = 2 end
    end
  end
  return SPRACHE_SENDER
end

-- Sprachdatei abspielen: audio/de/<name>.wav oder audio/en/<name>.wav. Gibt false zurück, wenn die Datei fehlt.
local AUDIO_DA = {}
local function sage(w, name)
  if not system.playFile then return false end
  local pfad = "audio/" .. (sprache(w.cfg) == 2 and "de" or "en") .. "/" .. name .. ".wav"
  local da = AUDIO_DA[pfad]
  if da == nil then
    local ok, f = pcall(io.open, pfad, "r")
    da = (ok and f ~= nil) or false
    if da then pcall(f.close, f) end
    AUDIO_DA[pfad] = da
  end
  if da then pcall(system.playFile, pfad) end
  return da
end

-- Bit je Alarm in der Einstellung «mAus» (Reihenfolge wie ALARME)
local MAUS_BIT = { temp = 1, proz = 2, zelle = 4, bec = 8, mah = 16 }
K.MAUS_BIT = MAUS_BIT

-- Stellung eines Schalters: 1 oben, 2 Mitte, 3 unten (nil, wenn nicht lesbar)
local function stellung(q)
  local x = zahl(q)
  if x == nil then return nil end
  local ok1, lo = pcall(q.minimum, q)
  local ok2, hi = pcall(q.maximum, q)
  lo, hi = ok1 and gut(lo) or nil, ok2 and gut(hi) or nil
  if not (lo and hi and hi > lo) then lo, hi = -100, 100 end
  local d = (hi - lo) / 3
  if x < lo + d then return 1 end
  if x > hi - d then return 3 end
  return 2
end

local function istQuelle(v)
  local t = type(v)
  if not (t == "userdata" or (t == "table" and type(v.value) == "function")) then return false end
  if CATEGORY_NONE then
    local ok, k = pcall(v.category, v)
    if ok and k == CATEGORY_NONE then return false end
  end
  return true
end

-- Kanal- oder Schalterfeld als Text für die Datei des Modells: «category,member,options»; ein gewählter Telemetrie-Sensor
-- als «n:<Name>»; nicht gewählt oder nicht lesbar = "". Schalterstellungen gehen nur über member (SF oben = 15).
local function quelleText(v)
  if not istQuelle(v) then return "" end
  local okK, k = pcall(v.category, v)
  if not okK or type(k) ~= "number" then return "" end
  if CATEGORY_TELEMETRY_SENSOR and k == CATEGORY_TELEMETRY_SENSOR then
    local okN, n = pcall(v.name, v)
    if okN and type(n) == "string" and n ~= "" and n ~= "---" and not n:find("[\r\n]") then return "n:" .. n end
    return ""
  end
  local okM, m = pcall(v.member, v)
  if not okM or type(m) ~= "number" then return "" end
  local okO, o = pcall(function() return v:options() end)
  if not okO or type(o) ~= "number" then o = 0 end
  return ganz(k) .. "," .. ganz(m) .. "," .. ganz(o)
end

-- Text aus der Datei wieder zur Quelle. Ein Fehlgriff liefert in Ethos kein nil, sondern eine Quelle mit Name «---»
-- (Sensoren, Schalter) oder leerem Namen (Kanäle): dann bleibt das Feld leer, ohne Fehler.
local function quelleAus(t)
  if type(t) ~= "string" or t == "" or not (system and system.getSource) then return nil end
  local okG, q
  local n = t:match("^n:(.+)$")
  if n then
    okG, q = pcall(system.getSource, n)
  else
    local k, m, o = t:match("^(%-?%d+),(%-?%d+),(%-?%d+)$")
    if not k then return nil end
    okG, q = pcall(system.getSource, { category = tonumber(k), member = tonumber(m), options = tonumber(o) })
  end
  if not okG or not istQuelle(q) then return nil end
  local okN, nm = pcall(q.name, q)
  if not okN or type(nm) ~= "string" or nm == "" or nm == "---" then return nil end
  return q
end

-- Liste aller Telemetriesensoren. Am Sender (X18RS, Ethos 26.2.0, 20.11.2026) liefert getSources mit einer Tabelle
-- { category = … } eine LEERE Liste; mit der Kategorie als Zahl geht es (wie die Sensorsuche). Tabelle nur als Rückfall.
local function sensorListe()
  if not (system.getSources and CATEGORY_TELEMETRY_SENSOR) then return {} end
  local ok, l = pcall(system.getSources, CATEGORY_TELEMETRY_SENSOR)
  if ok and type(l) == "table" and #l > 0 then return l end
  ok, l = pcall(system.getSources, { category = CATEGORY_TELEMETRY_SENSOR })
  if ok and type(l) == "table" then return l end
  return {}
end

local function standard()
  local c = {}
  for _, z in ipairs(ZAHLEN) do c[z[1]] = z[2] end
  return c
end

local function begrenze(c)
  for _, z in ipairs(ZAHLEN) do
    local v = gut(c[z[1]])
    if v == nil then v = z[2] end
    c[z[1]] = max(z[3], min(z[4], floor(v + 0.5)))
  end
end

-- Datei mit dem Flugzähler des aktuellen Modells
local function datei()
  local ok, p = pcall(model.path)
  if not ok or type(p) ~= "string" or p == "" then
    local ok2, n = pcall(model.name)
    p = (ok2 and type(n) == "string" and n ~= "") and n or "modell"
  end
  p = p:gsub("%.bin$", ""):gsub("[^%w%-]", "_")
  return "daten/" .. p .. ".txt"
end

-- Dauerwerte dieses Modells aus der Datei: Flugzähler, Nullpunkt des Verbrauchs und die Liste der letzten Flüge.
-- Ein Flug ist eine Liste: 1 Nr, 2 Dauer s, 3 mAh, 4 max. Drehzahl, 5 max. Strom, 6 max. Reglertemp.,
-- 7 tiefste Zelle, 8 tiefste BEC-Spannung, 9 Akku % am Ende (fehlende Werte nil).
local function liesDaten()
  local liste = {}
  local ok, f = pcall(io.open, datei(), "r")
  if not (ok and f) then ok, f = pcall(io.open, datei() .. ".neu", "r") end   -- 1.19.0: Abbruch zwischen remove und rename
  if not ok or not f then
    -- Übergang 1.13.0: Daten von «Heli RF» aus dem alten Ordner lesen (nur lesen, nie löschen). Beim nächsten Speichern
    -- landen sie im neuen Ordner scripts/heli/daten/.
    ok, f = pcall(io.open, "SCRIPTS:/helirf/" .. datei(), "r")
    if not ok or not f then return 0, 0, liste end
    print("Heli: flight data taken over from scripts/helirf/" .. datei())
  end
  local teile, len = {}, 0
  while len < 4096 do                                   -- Ethos liest nur in Stücken
    local ok2, s = pcall(f.read, f, 512)
    if not ok2 or type(s) ~= "string" or s == "" then break end
    teile[#teile + 1] = s
    len = len + #s
  end
  pcall(f.close, f)
  local text = table.concat(teile)
  local n, m = tonumber(text:match("fluege=(%d+)")), tonumber(text:match("mahnull=(%d+)"))
  if not (n and n >= 0 and n < 100000) then n = 0 end
  if not (m and m >= 0 and m < 1000000) then m = 0 end
  local zd, qd = nil, nil                               -- 1.21.0: Zahlen «name=wert» und Kanal/Schalter «q_…» (Format 10)
  for zeile in text:gmatch("[^\r\n]+") do
    local d = zeile:match("^f=(.*)$")
    if d then
      if #liste < MAX_FLUEGE then
        local r, i = {}, 0
        for teil in (d .. ","):gmatch("([^,]*),") do
          i = i + 1
          if i <= 9 then r[i] = gut(tonumber(teil)) end
        end
        -- r.txt: Zeile wie gelesen, beim Schreiben unverändert (1.21.0, Befehlsgrenze; wie Electric)
        if r[1] then r.txt = d liste[#liste + 1] = r end
      end
    else
      local k, x = zeile:match("^(%a%w*)=(%-?%d+)$")
      if k then
        if ZDATEI[k] then
          zd = zd or {}
          zd[k] = tonumber(x)
        end
      else
        local qk, qt = zeile:match("^q_(%a%w*)=(.*)$")  -- Kanal-/Schalterfeld (Format 10), Text erst in K.lies auflösen
        if qk and QDATEI[qk] then
          qd = qd or {}
          qd[qk] = qt
        end
      end
    end
  end
  -- offener (pausierter) Flug vom letzten Mal
  local offen = nil
  local d = text:match("\na=([^\r\n]*)")
  if d then
    local r, i = {}, 0
    for teil in (d .. ","):gmatch("([^,]*),") do
      i = i + 1
      if i <= 9 then r[i] = gut(tonumber(teil)) end
    end
    if r[1] then
      offen = { nr = r[1], dauer = r[2] or 0, mah = r[3], rpm = r[4], a = r[5], t = r[6], z = r[7], bec = r[8], proz = r[9], pause = true }
    end
  end
  -- 1.20.0: Kopfleiste «kopf=kp1,kp2,kp3,kf1,kf2,kf3»; fehlt sie oder ist sie kaputt, gilt die Werkseinstellung
  local kopf = nil
  local kd = text:match("\nkopf=([%d,]+)")
  if kd then
    local kw, i = {}, 0
    for teil in kd:gmatch("%d+") do
      i = i + 1
      local nm, x = K.KOPF_NAMEN[i], tonumber(teil)
      if nm and x then kw[nm] = (i <= 3 and x <= 4 or i > 3 and x <= 10) and x or K.KOPF_WERK[nm] end
    end
    if i == 6 then kopf = kw end
  end
  local ra = text:match("\nra=([01])")                  -- Merker Empfang (Nachprüfung 11.12.); fehlt: nil
  return floor(n), floor(m), liste, offen, kopf, ra and tonumber(ra) or nil, zd, qd   -- «symbole=» von 1.14.4 wird still überlesen
end

local FORM = { "%.0f", "%.0f", "%.0f", "%.0f", "%.0f", "%.0f", "%.2f", "%.1f", "%.0f" }

local function schreibeDaten(w)
  if os and os.mkdir then pcall(os.mkdir, "daten") end
  local z = { "fluege=" .. ganz(w.fluege), "mahnull=" .. ganz(w.mahNull) }
  -- Fertige Flüge ändern sich nur beim Löschen (Nummer rückt nach, flugLoeschen leert r.txt): Text einmal bauen und am
  -- Flug merken (1.21.0, Befehlsgrenze; wie Electric)
  for _, r in ipairs(w.liste) do
    local t = r.txt
    if not t then
      local e = {}
      for i = 1, 9 do e[i] = gut(r[i]) and string.format(FORM[i], r[i]) or "" end
      t = table.concat(e, ",")
      r.txt = t
    end
    z[#z + 1] = "f=" .. t
  end
  local a = w.akt
  if a and a.nr then                                   -- offener Flug: geht beim Ausschalten des Senders nicht verloren
    local r, e = { a.nr, a.dauer, a.mah, a.rpm, a.a, a.t, a.z, a.bec, a.proz }, {}
    for i = 1, 9 do e[i] = gut(r[i]) and string.format(FORM[i], r[i]) or "" end
    z[#z + 1] = "a=" .. table.concat(e, ",")
  end
  local kp = w.kopf
  if kp then                                           -- 1.20.0: Kopfleiste (eine Vorversion überliest die Zeile)
    local e = {}
    for i, nm in ipairs(K.KOPF_NAMEN) do e[i] = ganz(kp[nm] or K.KOPF_WERK[nm]) end
    z[#z + 1] = "kopf=" .. table.concat(e, ",")
  end
  -- Merker Empfang immer schreiben, auch 0 (sonst käme ein gelöschter Merker aus dem alten Platz von sprache zurück);
  -- eine Vorversion überliest die Zeile
  z[#z + 1] = "ra=" .. ((w.cfg and w.cfg.rssiAuto == 1) and 1 or 0)
  w.raDatei = (w.cfg and w.cfg.rssiAuto == 1) and 1 or 0
  -- 1.21.0: Zahlen als «name=wert» (Format 10; eine Vorversion überliest die Zeilen). Mit Studio-Datei die eigenen Zahlen
  -- des Widgets (w.cfgWidget), nicht die der Studio-Datei. Vor dem ersten K.lies gilt in w.cfg nur der Werksstand: dann
  -- die gelesenen Zeilen unverändert zurückschreiben, damit ein frühes Schreiben (Flugende) nichts überschreibt.
  local zd, e = {}, nil
  if w.zahlenGelesen or (w.zDatei == nil and w.qDatei == nil) then e = w.cfgWidget or w.cfg or {} end
  -- Unverändert seit dem letzten Schreiben (der häufige Fall, z. B. Flugende): fertigen Block wiederverwenden
  -- (spart Befehle, Ethos begrenzt sie je Aufruf)
  local alt, block = w.zDatei, nil
  if e and alt and w.zBlock then
    block = w.zBlock
    for i = 1, #ZLISTE do
      local f = ZLISTE[i]
      if alt[f[1]] ~= zGanz(e[f[1]], f[2]) then block = nil break end
    end
  end
  if block then
    zd = alt
  else
    local zz = {}
    for i = 1, #ZLISTE do
      local f = ZLISTE[i]
      local k, x = f[1], nil
      if e then x = zGanz(e[k], f[2]) else x = alt[k] end
      if x then
        zd[k] = x
        zz[#zz + 1] = k .. "=" .. x
      end
    end
    block = table.concat(zz, "\n")
  end
  if block ~= "" then z[#z + 1] = block end
  -- Gaskanal und Motorschalter (Format 10): aus w.cfg (die Quellen gelten auch mit Studio-Datei aus dem Widget); vor dem
  -- ersten K.lies die gelesenen Zeilen unverändert
  local qd = {}
  for _, k in ipairs(QDATEI_FOLGE) do
    local t
    if e then t = quelleText(w.cfg and w.cfg[k]) else t = w.qDatei and w.qDatei[k] end
    if t then
      qd[k] = t
      z[#z + 1] = "q_" .. k .. "=" .. t
    end
  end
  -- 1.19.0 sicheres Speichern (wie Glider 0.9.2): erst <datei>.neu, dann altes Ziel löschen und umbenennen
  -- (os.rename überschreibt am X18RS nicht). Erfolg = Ziel lässt sich öffnen (Rückgabe von rename ist unsicher).
  local ziel = datei()
  local neu = ziel .. ".neu"
  local ok, f = pcall(io.open, neu, "w")
  if not ok or not f then w.dateiFehler = true return false end
  local okw = pcall(f.write, f, table.concat(z, "\n") .. "\n")
  pcall(f.close, f)
  if not okw then w.dateiFehler = true return false end
  pcall(os.remove, ziel)
  pcall(os.rename, neu, ziel)
  local okz, fz2 = pcall(io.open, ziel, "r")
  if okz and fz2 then pcall(fz2.close, fz2) w.dateiFehler, w.zDatei, w.qDatei, w.zBlock = nil, zd, qd, block return true end
  w.dateiFehler = true
  return false
end

-- ---------------------------------------------------------------- Anlegen, Lesen, Schreiben

function K.neu()
  local w = {
    cfg = standard(), v = {}, tB = 0, tRpm = -1000, seite = 1, liste = {}, ziele = {}, nZiele = 0,
    tStill = nil, tTeleWeg = nil, al = {}, tAlarmFrei = -1000, nSuche = 0, tSuche = -1000, fluege = 0, mahNull = 0, version = K.VERSION, autoOffen = true,
  }
  w.fluege, w.mahNull, w.liste, w.akt, w.kopf, w.raDatei, w.zDatei, w.qDatei = liesDaten()
  if not w.kopf then
    w.kopf = {}
    for k, x in pairs(K.KOPF_WERK) do w.kopf[k] = x end
  end
  if w.mahNull > 0 then w.mahHoch = w.mahNull end
  w.v.al, w.v.st = {}, {}
  for _, a in ipairs(ALARME) do w.al[a[1]] = { an = false, t = -1000 } end
  if CATEGORY_SYSTEM_EVENT and SYSTEM_EVENT_TELEMETRY_ACTIVE then
    local ok, q = pcall(system.getSource, { category = CATEGORY_SYSTEM_EVENT, member = SYSTEM_EVENT_TELEMETRY_ACTIVE })
    if ok then w.qTele = q end
  end
  if CATEGORY_SYSTEM_EVENT and SYSTEM_EVENT_FLIGHT_RESET then
    local ok, q = pcall(system.getSource, { category = CATEGORY_SYSTEM_EVENT, member = SYSTEM_EVENT_FLIGHT_RESET })
    if ok then w.qReset = q end
  end
  if CATEGORY_FLIGHT and FLIGHT_CURRENT_MODE then
    local ok, q = pcall(system.getSource, { category = CATEGORY_FLIGHT, member = FLIGHT_CURRENT_MODE })
    if ok then w.qModus = q end
  end
  if CATEGORY_SYSTEM and MAIN_VOLTAGE then
    local ok, q = pcall(system.getSource, { category = CATEGORY_SYSTEM, member = MAIN_VOLTAGE })
    if ok then w.qSender = q end
  end
  return w
end

local symFrei                    -- unten bei der Studio-Datei

function K.lies(w)
  local c = standard()
  w.cfg = c
  c.rssiAuto = w.raDatei or 0                           -- Merker Empfang aus der Datei des Modells (Zeile «ra=»)
  w.raGespeichert = c.rssiAuto
  w.zahlenGelesen = true                                -- ab jetzt schreibt schreibeDaten die Zahlen aus w.cfg
  -- Die Studio-Datei gilt über den gelesenen Einstellungen: nach jedem Lesen neu anwenden
  w.studio, w.studioFertig, w.studioJob, w.cfgWidget, w.gs, w.funkeOffen = nil, false, nil, nil, nil, false
  symFrei(w)
  local altZahlen = false                               -- Zahlen kamen aus einem alten Format im Widget-Speicher
  if storage and storage.read then
    local function hol(name)
      local ok, v = pcall(storage.read, name)
      if ok then return v end
      return nil
    end
    local fmt = hol("fmt")
    if fmt == FORMAT then
      -- Format 10: nur die Sensorfelder; Zahlen, Studio-Wahl, Gaskanal und Motorschalter kommen aus der Datei (unten)
      local Q = quellenSpeicher(fmt)
      local q = {}
      for i = 1, #Q do q[i] = hol("q" .. i) end
      if hol("ende") == fmt then
        for i, f in ipairs(Q) do c[f[1]] = istQuelle(q[i]) and q[i] or nil end
        w.autoOffen = false
      else
        print("Heli: gespeicherte Sensoren unlesbar, bitte neu zuweisen")
      end
    elseif fmt == 7 or fmt == 8 or fmt == 9 or (fmt ~= nil and ALT[fmt]) then
      -- Formate 1 bis 9 (bis 1.20.0): Zahlen im Widget-Speicher, teils gepackt. Sie gelten (nicht die Datei: nach einem
      -- Rückweg auf eine Vorversion wären deren Zeilen veraltet); beim nächsten Speichern landen sie in der Datei.
      local nq, nz
      if fmt == 7 or fmt == 8 or fmt == 9 then           -- 9: nur unveröffentlichter Entwicklungsstand (10.12.2026)
        nq, nz = #quellenSpeicher(fmt), #ZAHLEN - 4      -- mAus, akkutyp, design und rssiAuto ohne eigenen Platz
      else
        nq, nz = ALT[fmt][1], ALT[fmt][2]
      end
      local q, z = {}, {}
      for i = 1, nq do q[i] = hol("q" .. i) end
      for i = 1, nz do z[i] = hol("z" .. i) end
      if hol("ende") ~= fmt then
        print("Heli: gespeicherte Einstellungen unlesbar, Werte ab Werk")
      else
        altZahlen = true
        for i, f in ipairs(quellenSpeicher(fmt)) do c[f[1]] = istQuelle(q[i]) and q[i] or nil end
        if fmt >= 7 then
          local j = 0
          for _, f in ipairs(ZAHLEN) do
            if not OHNE_PLATZ[f[1]] then j = j + 1 c[f[1]] = gut(z[j]) end
          end
          if c.autoSek then                               -- autoSek + 32 × (akkutyp − 1) zerlegen
            local roh = floor(c.autoSek + 0.5)
            c.autoSek, c.akkutyp = roh % 32, 1 + roh // 32
          end
          if fmt >= 8 and c.sprache then                  -- sprache + 3 × design zerlegen (+ 9 × rssiAuto nur im
            local roh = floor(c.sprache + 0.5)            -- unveröffentlichten Stand vom 10.12.)
            c.sprache, c.design, c.rssiAuto = roh % 3, (roh // 3) % 3, (roh // 9 == 1) and 1 or 0
          end
        else
          for i, f in ipairs(ZAHLEN) do
            if i <= nz then c[f[1]] = gut(z[i]) end     -- neuere Zahlen bleiben auf dem Werkswert
          end
        end
        if fmt >= 6 and c.swAus then                      -- swAus + 4 × (31 − mAus) zerlegen
          local roh = floor(c.swAus + 0.5)
          c.swAus, c.mAus = roh % 4, 31 - roh // 4
        end
        if fmt < 4 then
          -- Einstellungen von vor Version 1.4: die neue Schwelle Orange passend zur bestehenden roten setzen
          if c.warnGrenze then c.warnOrange = c.warnGrenze - 10 end
          if c.aProzGrenze then c.aProzOrange = c.aProzGrenze + 10 end
          if c.aZelleGrenze then c.aZelleOrange = c.aZelleGrenze + 10 end
          if c.aBecGrenze then c.aBecOrange = c.aBecGrenze + 2 end
          if c.aMahGrenze then c.aMahOrange = c.aMahGrenze - 500 end
          -- früher war «englisch» der Werkswert; jetzt gilt ab Werk die Sprache des Senders
          if c.sprache == 1 then c.sprache = 0 end
        end
        w.autoOffen = false
      end
    end
  end
  -- Format 10 (oder noch nichts im Widget-Speicher, z. B. Widget neu eingesetzt): Zahlen, Studio-Wahl, Gaskanal und
  -- Motorschalter aus der Datei des Modells. Fehlt eine Zahl, gilt der Werkswert; ein Feld, das Ethos nicht (mehr)
  -- kennt, bleibt leer.
  if not altZahlen then
    for k, x in pairs(w.zDatei or {}) do
      if ZDATEI[k] then c[k] = x end
    end
    for _, k in ipairs(QDATEI_FOLGE) do
      local t = w.qDatei and w.qDatei[k]
      if t ~= nil then c[k] = quelleAus(t) end
    end
  end
  -- 1.7.0 kannte noch keine Li-Ion-Werkswerte: steht ein Li-Ion-Modell noch auf den LiPo-Werkswerten, die Li-Ion-Werte
  -- nehmen (selbst eingestellte Schwellen bleiben)
  if c.akkutyp == 3 and c.aZelleOrange == ZELLE_WERK[1][1] and c.aZelleGrenze == ZELLE_WERK[1][2] then
    c.aZelleOrange, c.aZelleGrenze = ZELLE_WERK[3][1], ZELLE_WERK[3][2]
  end
  if w.raDatei ~= nil then c.rssiAuto = w.raDatei end   -- Merker Empfang aus der Datei des Modells (Zeile «ra=»)
  w.raGespeichert = w.raDatei or 0                   -- Merker nur im alten Platz (Stand 10.12.): beim ersten Lauf in die Datei
  begrenze(c)
end

-- Widget-Speicher im Format 8 (bis 1.20.0: Zahlen teils gepackt, 50 Werte). Nur noch Rückfall, wenn die Datei des
-- Modells nicht geschrieben werden konnte: sonst stünde Format 10 ohne Zahlen da und die Einstellungen wären weg.
local function schreibeFormat8(w)
  local c = w.cfg
  local e = w.cfgWidget or c
  pcall(storage.write, "fmt", 8)
  for i, f in ipairs(quellenSpeicher(8)) do
    local v = c[f[1]]
    pcall(storage.write, "q" .. i, istQuelle(v) and v or 0)
  end
  for i, f in ipairs(ZAHLEN) do
    local x = e[f[1]] or f[2]
    if f[1] == "swAus" then x = x + 4 * (31 - (e.mAus or 31)) end   -- mAus im selben Platz
    if f[1] == "autoSek" then x = x + 32 * ((e.akkutyp or 1) - 1) end   -- akkutyp im selben Platz
    if f[1] == "sprache" then x = x + 3 * (e.design or 0) end           -- design im selben Platz
    if not OHNE_PLATZ[f[1]] then pcall(storage.write, "z" .. i, x) end
  end
  pcall(storage.write, "ende", 8)
end

-- Ethos speichert das Modell (Menü zu, Modellwechsel, Ausschalten), auch nach der Wahl «Studio-Layout»: zuerst Zahlen,
-- Studio-Wahl, Gaskanal und Motorschalter in die Datei des Modells (nur wenn etwas anders ist als dort), dann die
-- Sensorfelder in den Widget-Speicher (Format 10, 13 Werte).
function K.schreibe(w)
  local c = w.cfg
  local e = w.cfgWidget or c       -- mit Studio-Datei: die eigenen Zahlen des Widgets, nicht die der Studio-Datei
  w.zahlenGelesen = true           -- was jetzt in w.cfg steht, hat der User gesehen und gespeichert
  local zd, qd = w.zDatei, w.qDatei
  local inDatei = zd ~= nil and qd ~= nil
  if w.tSchreib then                -- ausstehende Schreibung (Flugzähler, Kopfleiste, Empfang aus dem Menü) jetzt erledigen
    w.tSchreib = nil
    inDatei = false
  end
  if inDatei then
    for i = 1, #ZLISTE do
      local f = ZLISTE[i]
      if zd[f[1]] ~= zGanz(e[f[1]], f[2]) then inDatei = false break end
    end
    for _, k in ipairs(QDATEI_FOLGE) do
      if qd[k] ~= quelleText(c[k]) then inDatei = false break end
    end
  end
  if not inDatei then
    local okS, r = pcall(schreibeDaten, w)
    inDatei = okS and r == true
  end
  if not (storage and storage.write) then return end
  if not inDatei then
    print("Heli: Datei des Modells nicht geschrieben, Einstellungen im alten Format gespeichert")
    schreibeFormat8(w)
    return
  end
  pcall(storage.write, "fmt", FORMAT)
  for i, f in ipairs(quellenSpeicher(FORMAT)) do
    local v = c[f[1]]
    pcall(storage.write, "q" .. i, istQuelle(v) and v or 0)
  end
  pcall(storage.write, "ende", FORMAT)
end

-- ---------------------------------------------------------------- Sensoren automatisch zuweisen

-- Füllt nur leere Felder. Kennung (AppID + Teilwert) zuerst, Namen und Einheit nur als Rückfall; alles bleibt von
-- Hand änderbar. suche.lua und die gemeinsame kennung.lua werden nur für die Suche geladen und danach freigegeben
-- (Lua-Speicher am Sender ist knapp).
-- Die Suche läuft über mehrere Weckrufe (Ethos bricht zu lange Aufrufe ab): sucheStart lädt sie, sucheSchritt
-- führt einen Schritt aus und gibt am Ende die Zahl der neu zugewiesenen Felder zurück (sonst nil) und den Speicher frei.
-- 1.11.0: Start in zwei Weckrufen (erst kennung.lua, dann suche.lua mit dem Index), zusammen waren es bis 4 800
-- Befehle in einem Aufruf.
local function sucheStart(w)
  if w.lauf then return end
  if not w.sucheKen then
    local f1, e1 = loadfile("kennung.lua")
    if not f1 then error(tostring(e1), 0) end
    w.sucheKen = f1()
    return
  end
  local ken = w.sucheKen
  w.sucheKen = nil
  local f2, e2 = loadfile("suche.lua")
  if not f2 then error(tostring(e2), 0) end
  w.lauf = f2()(w, ken, gut)
end

-- alle Sensorfelder belegt: die Suche hat nichts mehr zu tun
local function alleBelegt(c)
  for _, f in ipairs(QUELLEN) do
    local n = f[1]
    if n ~= "qGas" and n ~= "qMotor" and n ~= "qAkkuProfil" and c[n] == nil then return false end
  end
  return true
end

-- Gelöschter Telemetriesensor (Ethos 26.2, gemessen mit model.createSensor und sensor:drop()): die gemerkte Quelle meldet
-- name() == "---" (appId() nil, value() 0), auch wenn später ein gleichnamiger Sensor neu angelegt wird. Dann wird das
-- Feld leer (die Anzeige zeigt «--», das Menü «---»). Fehlt nur das Signal, bleibt name() erhalten: Telemetrieverlust
-- leert nie ein Feld. Gedrosselt: alle 0,5 s ein Feld (alle Felder in rund 6 s). Schalter, Geber und Kanäle (qGas, qMotor) bleiben unberührt.
local TELE_FELDER = { "qProz", "qVolt", "qRpm", "qStrom", "qTemp", "qBec", "qZelle", "qMah", "qRssi", "qPid", "qRate" }
local function geloeschtPruefen(w, now)
  if w.tGel and now - w.tGel < 0.5 then return end
  w.tGel = now
  local i = ((w.iGel or 0) % #TELE_FELDER) + 1
  w.iGel = i
  local f = TELE_FELDER[i]
  local c = w.cfg
  local q = c[f]
  if q == nil then return end
  local ok, n = pcall(q.name, q)
  if ok and n == "---" then
    c[f] = nil
    if f == "qRssi" then c.rssiAuto = 0 end
    if w.hinweise then w.hinweise[f] = nil end
    -- Höchst-/Tiefstwerte und Zählerstände des geleerten Feldes zurücksetzen
    local v = w.v
    if f == "qRpm" then v.rpmHoch = nil elseif f == "qStrom" then v.stromHoch = nil elseif f == "qTemp" then v.tempHoch = nil
    elseif f == "qBec" then v.becTief = nil elseif f == "qZelle" then v.zelleTief = nil
    elseif f == "qMah" then w.mahHoch, w.tFall, w.mahNull = nil, nil, 0
    elseif f == "qProz" then w.anker, w.tRuhe, w.prozRuhe = nil, nil, nil end
    if model and model.dirty then pcall(model.dirty) end
    w.tSchreib = now + 2
    w.autoOffen, w.nSuche, w.nLeer = true, 0, 0       -- die automatische Suche darf das leere Feld wieder füllen
    w.nachLoeschen = true                              -- dann endet sie erst, wenn alle Felder belegt sind (nicht schon bei Drehzahl+Temperatur)
    print("Heli: Sensor gelöscht, Feld leer: " .. f)
  end
end

local function sucheSchritt(w)
  if not w.lauf then return nil end
  local ok, fertig, n = pcall(w.lauf)
  if ok and not fertig then return nil end
  w.lauf, w.sucheErsetzen = nil, nil
  collectgarbage()
  if not ok then error(fertig, 0) end
  if (n or 0) > 0 and model and model.dirty then pcall(model.dirty) end
  return n or 0
end

-- ---------------------------------------------------------------- Werte lesen, Töne, Flugzähler

-- Ruhespannung einer Zelle -> Ladung in % (Stützpunkte Spannung, Prozent), je Akkutyp. Richtwerte: LiPo 4,20 V,
-- LiHV 4,35 V, Li-Ion 4,20 V voll; Li-Ion verläuft flacher und tiefer (leer um 3,0 V).
local KENNLINIE = {
  { 3.27, 0, 3.61, 5, 3.69, 10, 3.71, 15, 3.73, 20, 3.75, 25, 3.77, 30, 3.79, 35, 3.80, 40, 3.82, 45, 3.84, 50,
    3.85, 55, 3.87, 60, 3.91, 65, 3.95, 70, 3.98, 75, 4.02, 80, 4.08, 85, 4.11, 90, 4.15, 95, 4.20, 100 },
  { 3.30, 0, 3.65, 5, 3.73, 10, 3.76, 15, 3.78, 20, 3.80, 25, 3.82, 30, 3.84, 35, 3.86, 40, 3.88, 45, 3.90, 50,
    3.93, 55, 3.96, 60, 4.00, 65, 4.04, 70, 4.08, 75, 4.13, 80, 4.18, 85, 4.23, 90, 4.29, 95, 4.35, 100 },
  { 3.00, 0, 3.30, 5, 3.40, 10, 3.47, 15, 3.52, 20, 3.56, 25, 3.60, 30, 3.63, 35, 3.66, 40, 3.69, 45, 3.72, 50,
    3.76, 55, 3.80, 60, 3.84, 65, 3.88, 70, 3.92, 75, 3.96, 80, 4.01, 85, 4.06, 90, 4.13, 95, 4.20, 100 },
}

-- Akkutyp wechseln: stehen die Zellen-Schwellen noch auf dem Werkswert des alten Typs, gelten die Werkswerte des
-- neuen. Selbst eingestellte Schwellen bleiben, wie sie sind.
local function akkutypSetzen(c, typ)
  local alt, neu = ZELLE_WERK[c.akkutyp] or ZELLE_WERK[1], ZELLE_WERK[typ] or ZELLE_WERK[1]
  if c.aZelleOrange == alt[1] and c.aZelleGrenze == alt[2] then
    c.aZelleOrange, c.aZelleGrenze = neu[1], neu[2]
  end
  c.akkutyp = typ
end

local function zelleProzent(u, typ)
  local k = KENNLINIE[typ] or KENNLINIE[1]
  if u <= k[1] then return 0 end
  for i = 3, #k, 2 do
    if u <= k[i] then
      return k[i - 1] + (k[i + 1] - k[i - 1]) * (u - k[i - 2]) / (k[i] - k[i - 2])
    end
  end
  return 100
end

-- Akku ohne Last: Zellenspannung da, kaum Strom, Rotor steht (soweit die Sensoren vorhanden sind)
local function istRuhe(v)
  return v.zelle ~= nil and v.zelle > 2.5 and (v.strom == nil or v.strom < 5) and (v.rpm == nil or v.rpm < 100)
end

local function telemetrie(w)
  local q = w.qTele
  if q == nil then return true end
  local ok, v = pcall(q.value, q)
  if not ok then return true end
  if type(v) == "number" then return v > 0 end
  if type(v) == "boolean" then return v end
  return true
end

-- Gasstellung in Prozent (−100 … +100)
local function gasProzent(q)
  local v = zahl(q)
  if v == nil then return nil end
  local ok, hi = pcall(q.maximum, q)
  hi = ok and gut(hi) or nil
  if hi and hi > 0 then return v / hi * 100 end
  return v / 10.24
end

-- Flybarless-System: Governor-Zustand (AppID 0x5125, 0 aus … 9 Bypass) und Arming-Flags (0x5122, Bit 0 = scharf).
-- Ethos legt für diese AppIDs keine Sensoren an, und per Lua angelegte DIY-Sensoren bekamen am Sender keine Werte
-- (X18RS, 20.11.2026). Darum liest das Widget die S.Port-Rahmen direkt (wie das Flybarless-System selbst): ein Leser für
-- 0x5120–0x512F, je Weckruf höchstens 16 Rahmen. Ein Wert gilt 5 s. Hat der Benutzer selbst Sensoren mit diesen
-- AppIDs angelegt, gelten deren Werte, wenn keine Rahmen kommen.
local RF_GOV, RF_ARM = 0x5125, 0x5122
local function rfLesen(w, now)
  if w.sp == nil and now - (w.tSp or -100) >= 5 then
    w.tSp = now
    if sport and sport.getSensor then
      local ok, se = pcall(sport.getSensor, { appIdStart = 0x5120, appIdEnd = 0x512F })
      if ok and se then w.sp = se end
    end
  end
  local se = w.sp
  if se and se.popFrame then
    for _ = 1, 16 do
      local ok, f = pcall(se.popFrame, se)
      if not ok or not f then break end
      local okA, a = pcall(f.appId, f)
      local okV, x = pcall(f.value, f)
      if okA and okV and type(x) == "number" then
        if a == RF_GOV then w.govRoh, w.tGovRoh = x, now
        elseif a == RF_ARM then w.armRoh, w.tArmRoh = x, now end
      end
    end
  end
  -- Eigene Sensoren mit diesen AppIDs: in der Sensorliste suchen (je Aufruf 20, dann 30 s Pause). Nicht über
  -- getSource mit appId: am Sender lieferte das ein Objekt ohne Wert, für fehlende Sensoren eines der Kategorie «keine»
  -- (X18RS, 20.11.2026, 1.10.1).
  if (w.qGov == nil or w.qArm == nil) and (w.rfListe or now - (w.tRf or -100) >= 30) then
    local R = w.rfListe
    if R == nil then
      w.tRf, w.rfListe = now, { l = sensorListe(), i = 0 }
    else
      local bis = min(#R.l, R.i + 20)
      for i = R.i + 1, bis do
        local q = R.l[i]
        local ok, a = pcall(q.appId, q)
        if ok and istQuelle(q) then
          if a == RF_GOV and w.qGov == nil then w.qGov = q elseif a == RF_ARM and w.qArm == nil then w.qArm = q end
        end
      end
      R.i = bis
      if bis >= #R.l then w.rfListe = nil end
    end
  end
  local g = (w.tGovRoh and now - w.tGovRoh <= 5) and w.govRoh or (w.qGov and zahl(w.qGov)) or nil
  local a = (w.tArmRoh and now - w.tArmRoh <= 5) and w.armRoh or (w.qArm and zahl(w.qArm)) or nil
  return g, a
end

-- Text der Menüzeile «Akku % kommt von»: was gerade gilt (Sensor mit Wert, Sensor ohne Wert, eigene Schätzung)
local function herkunftText(w)
  local c, v = w.cfg, w.v
  local de = sprache(c) == 2
  if not istQuelle(c.qProz) then return de and "eigene Schätzung (Akkutyp)" or "own estimate (battery type)" end
  local ok, n = pcall(c.qProz.name, c.qProz)
  n = (ok and type(n) == "string" and n ~= "") and n or "?"
  if v.prozSensor then return "Sensor " .. n end
  return n .. (de and ": kein Wert, Schätzung" or ": no value, estimate")
end

local function lesen(w, now)
  local c, v = w.cfg, w.v
  local tele = telemetrie(w)
  if tele then
    -- neuer Akku (Telemetrie war über 30 s weg): Tiefstwerte von vorn; kurze Aussetzer im Flug ändern nichts
    if w.tTeleWeg and now - w.tTeleWeg > 30 then
      v.becTief, v.zelleTief, w.anker, w.tRuhe, w.prozRuhe = nil, nil, nil, nil, nil
      v.rpmHoch, v.stromHoch, v.tempHoch = nil, nil, nil
    end
    w.tTeleWeg = nil
  elseif w.tTeleWeg == nil then
    w.tTeleWeg = now
  end
  v.tele = tele
  local function s(q) if tele then return zahl(q) end return nil end
  v.volt, v.rpm, v.strom, v.temp = s(c.qVolt), s(c.qRpm), s(c.qStrom), s(c.qTemp)
  v.bec, v.mahRoh, v.rssi = s(c.qBec), s(c.qMah), s(c.qRssi)
  if c.qRssi ~= w.rssiQ then                       -- 1.20.1: Einheit des Empfangssensors (VFR in %, RSSI in dB), nur bei Wechsel
    w.rssiQ = c.qRssi
    -- Name vor dem Wert: «VFR» bei VFR (AppID 0xF010 / 0xF011), sonst «RSSI»
    local okI, id = pcall(function() return c.qRssi:appId() end)
    w.rssiNm = (okI and (id == 0xF010 or id == 0xF011)) and "VFR" or "RSSI"
    -- Einheit: VFR ist immer ein Prozentwert (auch wenn der Sensor keine Einheit % trägt, sonst «VFR 3 dB»)
    local okU, u = pcall(function() return c.qRssi:unit() end)
    w.rssiEh = ((okU and UNIT_PERCENT ~= nil and u == UNIT_PERCENT) or w.rssiNm == "VFR") and "%" or "dB"
  end
  -- VFR liegt in 0 … 100 %; Werte ausserhalb (z. B. -1 bei fehlender Verbindung) sind kein Wert (Strich)
  if v.rssi and w.rssiNm == "VFR" and (v.rssi < 0 or v.rssi > 100) then v.rssi = nil end
  -- Verbrauch ab dem Nullpunkt. Zählt der Sensor selbst wieder von vorn (neuer Akku, erst nach 2 s am Stück
  -- geglaubt), gilt wieder sein Wert, und Akku % und Tiefstwerte beginnen neu.
  local roh = v.mahRoh
  if roh then
    if w.mahHoch and roh < w.mahHoch - 5 then
      w.tFall = w.tFall or now
      if now - w.tFall >= 2 then
        w.mahHoch, w.tFall = roh, nil
        if w.mahNull > 0 then
          w.mahNull = 0
          w.tSchreib = now + 2
        end
        w.anker, w.tRuhe, w.prozRuhe, v.becTief, v.zelleTief = nil, nil, nil, nil, nil
        v.rpmHoch, v.stromHoch, v.tempHoch = nil, nil, nil
      end
    else
      w.mahHoch, w.tFall = roh, nil
    end
  end
  v.mah = roh and max(0, roh - w.mahNull) or nil
  v.pid, v.rate = s(c.qPid), s(c.qRate)
  v.gas = gasProzent(c.qGas)
  local g, a = rfLesen(w, now)
  if not tele then g, a = nil, nil end
  v.gov = g and floor(g + 0.5) or nil
  if a then v.scharf = floor(a + 0.5) % 2 == 1 else v.scharf = w.swAn end   -- ohne Governor-Telemetrie: Motorschalter

  -- Zellenzahl: eingestellt, sonst aus Akkuspannung und Zellensensor gerechnet. Aus der Gesamtspannung allein
  -- wird nicht geschätzt (46,4 V können 11 volle oder 12 halbleere Zellen sein).
  w.zn = w.zn or { n = 0 }
  if tele then v.zelle = zelleWert(c.qZelle, c.zellen, w.zn) else v.zelle, w.zn.n = nil, 0 end
  if c.zellen > 0 then
    v.zellen = c.zellen
  elseif v.zelle and v.zelle > 2.5 and v.volt and v.volt > 2.5 then
    v.zellen = max(1, floor(v.volt / v.zelle + 0.5))
  else
    v.zellen = nil
  end
  if v.zelle == nil and v.volt and c.zellen > 0 then v.zelle = v.volt / c.zellen end
  -- Nur eine Gesamtspannung, kein Zellensensor und Zellenzahl «automatisch»: nicht schätzen, sondern zum Einstellen
  -- auffordern (Entscheid des Users 19.11.2026, gleich wie Motoren Lua)
  local rohZelle = tele and zahl(c.qZelle) or nil
  v.zellenFehlt = tele and c.zellen == 0 and v.zelle == nil
    and ((v.volt ~= nil and v.volt > 2.5) or (rohZelle ~= nil and rohZelle > 5)) or false

  -- Akku in %: 1. eigener Sensor. 2. Startwert aus der Ruhespannung (beim Anstecken oder nach dem Zurücksetzen),
  -- danach mit den verbrauchten mAh herunterzählen. 3. Ohne Kapazität oder Verbrauch: nur aus der Zellenspannung.
  v.proz = s(c.qProz)
  v.prozSensor = v.proz ~= nil
  if w.fHerkunft then                                   -- Menü offen: Zeile «Akku % kommt von» nachführen
    local text = herkunftText(w)
    if text ~= w.tHerkunft then
      w.tHerkunft = text
      if not pcall(w.fHerkunft.value, w.fHerkunft, text) then w.fHerkunft = nil end
    end
  end
  if v.proz == nil then
    local ruhe = istRuhe(v)
    if not ruhe then
      w.tRuhe = nil
    elseif w.anker == nil then
      w.tRuhe = w.tRuhe or now
      if now - w.tRuhe >= 2 then w.anker = { zelleProzent(v.zelle, c.akkutyp), v.mah or 0 } end   -- 2 s ruhig: Startwert merken
    end
    if c.kapaz > 0 and v.mah then
      if w.anker then
        v.proz = w.anker[1] - (v.mah - w.anker[2]) / c.kapaz * 100
      elseif v.zelle and not ruhe then
        v.proz = 100 - v.mah / c.kapaz * 100            -- noch nie in Ruhe gemessen (Sender im Flug eingeschaltet)
      end                                               -- sonst «--», bis der Startwert nach 2 s steht
    elseif v.zelle and v.zelle > 2.5 then
      -- ohne Kapazität: nur aus der Spannung. Unter Last wäre das zu tief, darum gilt der letzte Wert in Ruhe.
      if ruhe or w.prozRuhe == nil then w.prozRuhe = zelleProzent(v.zelle, c.akkutyp) end
      v.proz = w.prozRuhe
    end
  end
  -- kein Flugakku dran (Spannung bekannt und fast 0): keine %-Anzeige und kein Alarm
  if (v.zelle and v.zelle < 0.5) or (v.volt and v.volt < 1) then v.proz = nil end
  if v.proz then v.proz = max(0, min(100, v.proz)) end

  -- Höchst- und Tiefstwerte mit diesem Akku
  if v.rpm and (v.rpmHoch == nil or v.rpm > v.rpmHoch) then v.rpmHoch = v.rpm end
  if v.strom and (v.stromHoch == nil or v.strom > v.stromHoch) then v.stromHoch = v.strom end
  if v.temp and (v.tempHoch == nil or v.temp > v.tempHoch) then v.tempHoch = v.temp end
  if v.bec and v.bec > 0.5 and (v.becTief == nil or v.bec < v.becTief) then v.becTief = v.bec end
  if v.zelle and v.zelle > 0.5 and (v.zelleTief == nil or v.zelle < v.zelleTief) then v.zelleTief = v.zelle end

  local ok, m = false, nil
  if w.qModus then ok, m = pcall(w.qModus.stringValue, w.qModus) end
  v.modus = (ok and type(m) == "string" and m ~= "") and m or nil
  v.sender = zahl(w.qSender)
  -- Überwachung in zwei Stufen. Orange (erste Schwelle): nur die Anzeige wird orange. Rot (zweite Schwelle): Alarm mit
  -- Ton, wenn der Wert 1 s am Stück jenseits der Schwelle liegt. Zurück geht es erst mit etwas Abstand (kein Flattern).
  -- v.st: nil = nicht überwacht, 0 = gut (grün), 1 = orange, 2 = rot.
  local irgend, grund = false, nil
  for _, a in ipairs(ALARME) do
    local z, x = w.al[a[1]], v[a[1]]
    local G = w.gs and w.gs[a[1]]                     -- mit Studio-Datei: Grenzen aus studio.lua (eine Stufe kann aus sein)
    if (G and not G.ein) or (not G and c[a[2] .. "Ein"] ~= 1) or x == nil or (a[8] and x < a[8]) then
      z.an, z.seit, z.orange = false, nil, false
      v.st[a[1]] = nil
      if a[1] == "zelle" then w.zO, w.zG = nil, nil end
    else
      local g, o
      if G then g, o = G.g, G.o else g, o = c[a[2] .. "Grenze"] / a[4], c[a[2] .. "Orange"] / a[4] end
      if a[1] == "zelle" then w.zO, w.zG = o, g end     -- 1.21.0: Farbe der Zellenbalken auf Seite 2
      local drin, raus, drinO, rausO
      if G and (g == nil or o == nil) then
        drin, raus, drinO, rausO = false, true, false, true
        if a[3] then
          if g then drin, raus = x < g, x > g + a[5] end
          if o then drinO, rausO = x < o, x > o + a[5] end
        else
          if g then drin, raus = x >= g, x < g - a[5] end
          if o then drinO, rausO = x >= o, x < o - a[5] end
        end
      elseif a[3] then
        drin, raus, drinO, rausO = x < g, x > g + a[5], x < o, x > o + a[5]
      else
        drin, raus, drinO, rausO = x >= g, x < g - a[5], x >= o, x < o - a[5]
      end
      if drin then
        z.seit = z.seit or now
        if now - z.seit >= 1 then z.an = true end
      else
        z.seit = nil
        if raus then z.an = false end
      end
      if drinO then z.orange = true elseif rausO then z.orange = false end
      v.st[a[1]] = (z.an and 2) or ((z.orange or drin) and 1) or 0
    end
    v.al[a[1]] = z.an
    irgend = irgend or z.an
    if z.an and not grund then grund = a[1] end
  end
  v.warn, v.warnK = irgend, grund
end

-- Verbrauch auf 0 setzen (Nullpunkt = jetziger Sensorwert), Tiefstwerte von vorn
local function nullen(w)
  local v = w.v
  w.mahNull = max(0, floor((v.mahRoh or w.mahHoch or 0) + 0.5))     -- ohne Telemetrie: letzter bekannter Stand
  v.becTief, v.zelleTief = nil, nil
  v.rpmHoch, v.stromHoch, v.tempHoch = nil, nil, nil
  -- Akku %: in Ruhe neu aus der Spannung bestimmen, unter Last beim jetzigen Stand weiterzählen
  if istRuhe(v) or v.proz == nil then w.anker = nil else w.anker = { v.proz, 0 } end
  w.prozRuhe = nil
  w.tRuhe = nil
  w.tSchreib = os.clock() + 1
  w.tB = 0
end

-- «Flug zurücksetzen» von Ethos setzt auch den Verbrauch im Widget zurück
local function flugReset(w)
  local q = w.qReset
  if q == nil then return end
  local ok, st = pcall(q.state, q)
  if not ok then return end
  st = st == true or (type(st) == "number" and st ~= 0)
  if w.resetAlt == false and st then nullen(w) end
  w.resetAlt = st
end

-- Motorschalter steht auf «Motor aus» (ohne zugewiesenen Schalter nie)
local function motorAus(c)
  local st = stellung(c.qMotor)
  return st ~= nil and st == c.swAus
end

local function toene(w, now)
  local c, v = w.cfg, w.v
  -- «auch bei Motor aus» (21.11.2026): ein Alarm ohne Haken schweigt (Ton, Vibration, Ansage), solange der Motorschalter
  -- auf aus steht. Die Anzeige bleibt orange/rot. Governor «Drehzahl verloren» kommt immer.
  local aus = nil
  -- Alarme: Ton, Vibration, Wort und Wert, je Alarm im eigenen Takt, nie zwei innerhalb von 3 s.
  -- Sind mehrere fällig, kommt der dran, der am längsten nicht angesagt wurde (keiner verhungert).
  if now >= w.tAlarmFrei then
    local wahl, zw = nil, nil
    for _, a in ipairs(ALARME) do
      local z = w.al[a[1]]
      if z.an and v[a[1]] and now - z.t >= c[a[2] .. "Takt"] and (zw == nil or z.t < zw.t) then
        local still = false
        if (c.mAus // MAUS_BIT[a[1]]) % 2 == 0 then
          if aus == nil then aus = motorAus(c) end
          still = aus
        end
        if not still then wahl, zw = a, z end
      end
    end
    if wahl then
      local x = v[wahl[1]]
      zw.t = now
      -- laufen Drehzahlansage oder «Autorotation», haben die Alarme Nachrang: höchstens alle 10 s einer
      w.tAlarmFrei = now + ((v.ansage or w.autoAn) and 10 or 3)
      if system.playTone then
        pcall(system.playTone, 2200, 180, 60)
        pcall(system.playTone, 2200, 180, 60)
      end
      local G = w.gs and w.gs[wahl[1]]                 -- Studio-Datei: Ansage und Vibration je Wert
      if system.playHaptic and not (G and G.vib == false) then pcall(system.playHaptic, ". .") end
      if not (G and G.ans == false) then
        sage(w, wahl[9])                               -- z. B. «Reglertemperatur», danach der Wert
        local dez = wahl[7]
        local a = w.studio and w.studio.werte["lua:" .. w.studio.UEB[wahl[1]][1]]
        if a then x, dez = x * a.faktor + a.versatz, a.stellen or dez end   -- angepasster Wert (Format 6.4)
        if system.playNumber then
          if dez == 0 then x = floor(x + 0.5) end
          pcall(system.playNumber, x, wahl[6], dez)
        end
      end
      -- dem Alarm kurz Platz lassen, dann wieder Drehzahl (eine fällige Ansage nur verschieben, nie vorziehen)
      w.tRpm = max(w.tRpm, now + min(2, c[wahl[2] .. "Takt"] / 2) - c.rpmTakt)
    elseif w.studio and LAUF then
      -- weitere Grenzen der Studio-Datei (Sensoren, Kanäle): Ton und Vibration, ohne Ansage (keine Sprachdatei)
      local e = LAUF.extraFaellig(w, now, motorAus(c))
      if e then
        w.tAlarmFrei = now + ((v.ansage or w.autoAn) and 10 or 3)
        if system.playTone then
          pcall(system.playTone, 2200, 180, 60)
          pcall(system.playTone, 2200, 180, 60)
        end
        if e.vib and system.playHaptic then pcall(system.playHaptic, ". .") end
      end
    end
  end
  -- Governor «Drehzahl verloren» (Governor-Fallback): einmal beim Wechsel Ton, Vibration und Ansage
  -- (ein kurzer Telemetrie-Ausfall zählt nicht als Wechsel; höchstens alle 10 s)
  if v.gov ~= nil and v.gov ~= w.govAlt then
    if v.gov == 6 and now - (w.tGov or -100) >= 10 then
      w.tGov = now
      if not sage(w, "drehzahl_verloren") and system.playTone then pcall(system.playTone, 2200, 300, 0) end
      if system.playHaptic then pcall(system.playHaptic, ". . .") end
    end
    w.govAlt = v.gov
  end
  -- «Autorotation»: nach Motor aus (Schalter) wiederholt, bis der Rotor steht oder der Motor wieder läuft
  if w.autoAn then
    local rpm = v.rpm
    if c.autoSek <= 0 or (rpm and rpm < 30) or (rpm == nil and now - (w.tAutoRpm or now) > 5) then
      w.autoAn = false
    else
      if rpm then w.tAutoRpm = now end
      if now - (w.tAuto or -1000) >= c.autoSek then
        w.tAuto = now
        if not sage(w, "autorotation") and system.playTone then      -- ohne Sprachdatei: drei kurze Töne
          pcall(system.playTone, 1500, 120, 60)
          pcall(system.playTone, 1500, 120, 60)
          pcall(system.playTone, 1500, 120, 60)
        end
        w.tRpm = max(w.tRpm, now + 1.3 - c.rpmTakt)                  -- danach wieder die Drehzahl
      end
    end
  end
  -- Drehzahlansage: Gas auf oder unter der Schwelle und der Rotor dreht noch
  if c.rpmEin == 1 and v.gas and v.gas <= c.gasGrenze + 0.5 and v.rpm and v.rpm >= c.rpmMin and v.rpm > 0 then
    v.ansage = true
    if now - w.tRpm >= c.rpmTakt then
      w.tRpm = now
      local x = v.rpm
      local a = w.studio and w.studio.werte["lua:drehzahl"]
      if a then x = x * a.faktor + a.versatz end       -- Studio-Datei: angepasste Drehzahl ansagen (Format 6.4)
      if system.playNumber then pcall(system.playNumber, floor(x + 0.5), 0, 0) end
    end
  else
    v.ansage = false
  end
end

-- Flug in die Liste übernehmen (nur wenn er gezählt hat) und abschliessen
local function flugEnde(w)
  local a = w.akt
  w.akt, w.tStill = nil, nil
  if w.dialog == "flug" then w.dialog = nil end
  w.tB = 0
  if a == nil or a.nr == nil then return end
  local l = w.liste
  l[#l + 1] = { a.nr, a.dauer, a.mah, a.rpm, a.a, a.t, a.z, a.bec, a.proz }
  while #l > MAX_FLUEGE do table.remove(l, 1) end
  w.wahl, w.oben = a.nr, 0                              -- 1.21.0 (Entscheid 7 A): der beendete Flug ist gewählt
  schreibeDaten(w)
end

-- Flug erfassen.
-- Mit Motorschalter: Aus → Ein beginnt einen Flug (oder setzt einen pausierten fort); Ein → Aus hält ihn an und
-- fragt «Flug beendet?». «Nein» lässt ihn pausiert; ist der Akku danach über 30 s weg, gilt er als beendet.
-- Ohne Motorschalter: Beginn, sobald die Drehzahl über der Schwelle liegt, Ende nach 5 s darunter.
-- Ein Flug zählt (Nummer, Liste) erst, wenn er lange genug gedauert hat.
local function flug(w, now)
  local c, v = w.cfg, w.v
  local dt = now - (w.tFlugAlt or now)
  w.tFlugAlt = now
  if dt < 0 or dt > 5 then dt = 0 end
  local a = w.akt
  local aktiv = false
  local st = stellung(c.qMotor)
  if st then
    local an, war = st ~= c.swAus, w.swAn
    w.swAn = an
    if war == nil then
      -- erster Durchlauf mit diesem Schalter (Sender eingeschaltet oder Schalter eben zugewiesen)
      if an and a == nil and v.rpm and v.rpm >= c.flugRpm then
        a = { dauer = 0 }                                         -- Motor läuft schon: Flug beginnt jetzt
        w.akt = a
      elseif not an and a and not a.pause then
        if a.nr then
          a.pause = true                                          -- lief nach Drehzahl, Schalter steht auf Aus
          schreibeDaten(w)
        else
          w.akt, a = nil, nil
        end
      end
    else
      if an and not war then
        w.autoAn = false
        if a and a.pause then
          a.pause = false
          a.mahLetzt = nil                                        -- Verbrauch während der Pause zählt nicht zum Flug
          if w.dialog == "flug" then w.dialog = nil end          -- unbeantwortet wieder ein: war nur eine Pause
          w.tB = 0
        elseif a == nil then
          a = { dauer = 0 }
          w.akt = a
        end
      elseif war and not an then
        -- Motor aus bei drehendem Rotor: Ansage «Autorotation»
        if v.rpm and v.rpm >= 100 then w.autoAn, w.tAuto, w.tAutoRpm = true, nil, now end
      end
      if war and not an and a and not a.pause then
        if a.nr then
          a.pause = true
          w.dialog = "flug"
          w.tB = 0
          schreibeDaten(w)                                        -- offenen Flug sichern
        else
          w.akt, a = nil, nil                                     -- zu kurz für einen Flug: verwerfen
        end
      end
    end
    if a and a.pause and w.tTeleWeg and now - w.tTeleWeg > 30 then
      flugEnde(w)
      return
    end
    aktiv = a ~= nil and not a.pause
  else
    w.swAn, w.autoAn = nil, false
    local rpm = v.rpm
    if rpm and rpm < c.flugRpm then w.flugSperre = nil end
    if w.flugSperre then
      -- der laufende Flug wurde eben gelöscht: bis der Rotor steht, beginnt kein neuer
    elseif rpm and rpm >= c.flugRpm then
      w.tStill = nil
      if a == nil then
        a = { dauer = 0 }
        w.akt = a
      end
      if a.pause then
        a.pause, a.mahLetzt = nil, nil
      end
      aktiv = true
    elseif a then
      if rpm then
        w.tStill = w.tStill or now
        if now - w.tStill >= 5 then
          flugEnde(w)
          return
        end
      elseif w.tTeleWeg and now - w.tTeleWeg > 30 then
        flugEnde(w)
        return
      end
    end
  end
  if not aktiv then return end

  -- Zeit und Werte dieses Flugs
  a.dauer = a.dauer + dt
  if a.nr == nil and a.dauer >= c.flugSek then
    w.fluege = w.fluege + 1
    a.nr = w.fluege
    schreibeDaten(w)
  end
  local rpm = v.rpm
  if rpm and (a.rpm == nil or rpm > a.rpm) then a.rpm = rpm end
  if v.strom and (a.a == nil or v.strom > a.a) then a.a = v.strom end
  if v.temp and (a.t == nil or v.temp > a.t) then a.t = v.temp end
  if v.zelle and v.zelle > 0.5 and (a.z == nil or v.zelle < a.z) then a.z = v.zelle end
  if v.bec and v.bec > 0.5 and (a.bec == nil or v.bec < a.bec) then a.bec = v.bec end
  if v.proz then a.proz = v.proz end
  if v.mah then
    a.mah = a.mah or 0
    if a.mahLetzt and v.mah > a.mahLetzt then a.mah = a.mah + (v.mah - a.mahLetzt) end   -- verträgt ein Zurücksetzen
    a.mahLetzt = v.mah
  end
end

-- ---------------------------------------------------------------- Studio-Datei (Lua-Studio-Format v1)

-- Was studio.lua vom Kern braucht
local STUDIO_H = { ZAHLEN = ZAHLEN, ZELLE_WERK = ZELLE_WERK, standard = standard, istQuelle = istQuelle,
  sensorListe = sensorListe, MAUS_BIT = MAUS_BIT }

-- Format 2: Symbole der Studio-Datei (Referenz studio_symbole.lua, nur geladen bei format = 2) freigeben
function symFrei(w)
  if w.sym then pcall(w.sym.freigeben) end
  w.sym, w.symOffen = nil, false
end

-- Format 2: Referenz laden (je Widget eigene Kopie, eigener Zustand) und mit den Original-Tabellen starten.
-- Prüfen und Laden der Symbole laufen danach in eigenen wakeup (S.schritt), nie in paint.
local function symStart(w, roh)
  local f, e = loadfile("studio_symbole.lua")
  local ok, SY = false, e
  if f then ok, SY = pcall(f) end
  if not (ok and type(SY) == "table") then
    print("Heli: studio_symbole.lua nicht ladbar: " .. tostring(SY))
    return
  end
  w.sym = SY
  local okA, eA = pcall(SY.start, roh)
  w.symOffen = okA
  if not okA then
    print("Heli: Symbole: " .. tostring(eA))
    symFrei(w)
  end
end

-- Hinweis: Band unten (8 s), danach «!» oben rechts bis zum nächsten Modellwechsel; Text auch ins Log
-- ===== Fenstergrösse ohne genau passende Ansicht: ähnlichstes Seitenverhältnis, proportional umrechnen (einmal je Grösse) =====
local DARST_MIN = { zahl = { 90, 50 }, ring = { 110, 110 }, balken_w = { 140, 40 }, balken_s = { 50, 110 },
  kurve = { 180, 90 }, status = { 120, 40 } }   -- wie studio.lua M.DARST (Bezug Breite 800)

local function kopfHoehe(B, H)                  -- eigene Kopfzeile, die über den Plätzen liegt (wie in zeichnen)
  if H < B * 0.5 then return 36 * min(B / 784, H / 316) end   -- 1.21.0: Leiste der Linie 36 hoch
  return 58 * min(B / 800, H / 480)
end

local function ansichtFuer(w, wh)
  local S = w.studio
  if not S or not wh then return nil end
  return S.ansichten[wh] or (S.skaliert and S.skaliert[wh]) or nil
end

local function skaliere(Q, B, H)
  local ks0, kt0 = kopfHoehe(Q.breite, Q.hoehe), kopfHoehe(B, H)
  local kx, ky = B / Q.breite, (H - kt0) / (Q.hoehe - ks0)
  local A = { breite = B, hoehe = H, plaetze = {}, roh = Q.roh, weg = 0,
    deko = { kx = kx, ky = ky, ks0 = ks0, kt0 = kt0, B = B, H = H } }
  for _, q in ipairs(Q.plaetze) do
    local y0 = math.max(q.y, ks0)
    local n = {}
    for k, v in pairs(q) do if k ~= "r" then n[k] = v end end
    n.x, n.y = floor(q.x * kx + 0.5), floor(kt0 + (y0 - ks0) * ky + 0.5)
    n.b, n.h = floor(q.b * kx), floor((q.y + q.h - y0) * ky)
    if n.x + n.b > B then n.b = B - n.x end
    if n.y + n.h > H then n.h = H - n.y end
    local function passt(d) local m = DARST_MIN[d] return n.b >= floor(m[1] * B / 800 + 0.5) and n.h >= floor(m[2] * B / 800 + 0.5) end
    if not passt(n.darst) and n.darst ~= "status" and passt("zahl") then n.darst = "zahl" end
    if passt(n.darst) and n.h > 0 then A.plaetze[#A.plaetze + 1] = n else A.weg = A.weg + 1 end
  end
  return A
end

-- im wakeup: für die aktuelle Fenstergrösse die genutzte Ansicht bestimmen, bei Bedarf umrechnen, Hinweise setzen
local function studioUmrechnen(w, now)
  local S, wh = w.studio, w.fensterJetzt
  S.skaliert, S.keine = S.skaliert or {}, S.keine or {}
  if S.ansichten[wh] then
    if w.ansichtGenutzt ~= wh or w.angepasst then w.ansichtGenutzt, w.angepasst, w.sInfo, w.infoOffen = wh, false, nil, true end
    return
  end
  if S.skaliert[wh] or S.keine[wh] then return end
  local B, H = wh:match("^(%d+)x(%d+)$")
  B, H = tonumber(B), tonumber(H)
  local T = TEXT[sprache(w.cfg)]
  local best, bd, bf = nil, nil, nil
  for _, Q in pairs(S.ansichten) do
    local d = math.abs(math.log((Q.breite / Q.hoehe) / (B / H)))
    local fl = Q.breite * Q.hoehe
    if best == nil or d < bd - 1e-9 or (math.abs(d - bd) <= 1e-9 and fl > bf) then best, bd, bf = Q, d, fl end
  end
  if best == nil or not B then
    S.keine[wh] = true
    w.sFest, w.sAusruf, w.ansichtGenutzt, w.angepasst, w.infoOffen = T.sKeine, true, "", false, true
    print("Heli: " .. T.sKeine)
    return
  end
  local A = skaliere(best, B, H)
  S.skaliert[wh] = A
  local quelle = best.breite .. "x" .. best.hoehe
  w.ansichtGenutzt, w.angepasst, w.infoOffen = quelle, true, true
  local t = string.format(T.sAngepasst, best.breite .. "x" .. best.hoehe) .. (A.weg > 0 and string.format(T.sWeg, A.weg) or "")
  w.sHinweis, w.sHinweisBis, w.sAusruf, w.sNurKurz, w.sInfo = t, now + 5, true, true, t
  print("Heli: " .. t .. " -> " .. wh)
end

local function studioHinweis(w, text, now)
  w.sHinweis, w.sHinweisBis, w.sAusruf = text, now + STUDIO_HINWEIS_S, true
  print("Heli: " .. text)
end

local function studioLaden()
  if STUDIO == nil then
    local f, e = loadfile("studio.lua")
    if not f then error(e, 0) end
    STUDIO = f()
  end
  return STUDIO
end

local function lauf()
  if LAUF == nil then
    local f, e = loadfile("studiolauf.lua")
    if not f then error(e, 0) end
    LAUF = f()
  end
  return LAUF
end

-- Ohne (gültige) Studio-Datei: wieder die eigenen Zahlen des Widgets (Datei des Modells), Sensoren wie zuletzt eingestellt
local function studioWeg(w)
  local e = w.cfgWidget
  if e then
    for k, v in pairs(e) do w.cfg[k] = v end
  end
  w.cfgWidget, w.gs, w.studio = nil, nil, nil
  symFrei(w)
  LAUF, ANSICHT = nil, nil
end

-- Einmal nach dem Laden des Modells in Schritten lesen, danach laufend Quellen suchen, Min/Max/Kurven führen,
-- Änderungen aus dem Menü in .funke.lua schreiben und die Info-Datei. studio.lua bleibt nur dafür geladen.
local function studioWecke(w, now)
  local T = TEXT[sprache(w.cfg)]
  if not w.studioFertig then
    local ok, m = pcall(studioLaden)
    if not ok then
      print("Heli: studio.lua nicht ladbar: " .. tostring(m))
      w.studioFertig, w.infoOffen = true, false
      return
    end
    local J = STUDIO.schritt(w, STUDIO_H)
    if J == nil then return true end
    w.studioFertig, w.infoOffen, w.studioZustand, w.studioFehler = true, true, J.zustand, nil
    w.sHinweis, w.sAusruf, w.sFest, w.sNurKurz, w.sInfo = nil, nil, nil, nil, nil
    w.studioQuelle, w.studioWahl, w.ansichtGenutzt, w.angepasst = J.quelle, J.wahl, nil, false
    symFrei(w)
    local okL, eL = true, nil
    if J.zustand == "geladen" then okL, eL = pcall(lauf) end
    if J.zustand == "geladen" and okL then
      STUDIO.anwenden(w, J, STUDIO_H)
      w.anker, w.prozRuhe = nil, nil                   -- Akkutyp kann anders sein: Startwert neu bestimmen
      w.studioFehler = J.fehler
      if J.fehler > 0 then studioHinweis(w, string.format(T.studioFehler, tostring(J.fehler)), now) end
      if J.funkeVerworfen then studioHinweis(w, T.funkeVerworfen, now) end
      if J.roh then symStart(w, J.roh) end             -- Format 2: Symbole ab dem nächsten wakeup prüfen und laden
    else
      if not okL then print("Heli: studiolauf.lua nicht ladbar: " .. tostring(eL)) end
      studioWeg(w)
      if J.zustand == "kaputt" or J.zustand == "zuNeu" then          -- Datei gefunden, aber Standardanzeige: fester Hinweis
        w.sFest, w.sAusruf = string.format(T.sKaputt, J.zustand == "zuNeu" and T.sZuNeu or T.sSyntax), true
        print("Heli: " .. w.sFest)
      end
    end
    return true
  end
  if w.studio then lauf().wecke(w, now, STUDIO_H) end
  if w.symOffen and w.sym then                          -- Format 2: Schmuck prüfen in Stücken (nie in paint; Symbole seit 1.15.0 entfernt)
    local ok, fertig = pcall(w.sym.schritt)
    if not ok or fertig then
      w.symOffen = false
    end
    -- kein «schwer»: die Plätze werden daneben schon vorbereitet (zusammen gemessen unter 3500 Befehle je Aufruf)
  end
  if w.funkeOffen and w.studio and now - (w.tFunke or -100) >= 2 then
    w.funkeOffen, w.tFunke = false, now
    local ok, gut = pcall(function()
      local M = studioLaden()
      return M.funkeSchreiben(M.kennung(), M.funkeAusCfg(w, STUDIO_H))
    end)
    if not (ok and gut) then studioHinweis(w, T.funkeNicht, now) end
    return true
  end
  if w.infoOffen then
    local ok, fertig = pcall(function() return studioLaden().infoSchritt(w, w.version, STUDIO.FORMATE, STUDIO_H) end)
    if not ok then print("Heli: Info-Datei: " .. tostring(fertig)) end
    if not ok or fertig then w.infoOffen = false end
    return true
  end
  if STUDIO and not w.studioJob then                   -- nichts mehr zu tun: studio.lua freigeben
    STUDIO = nil
    collectgarbage()
  end
end

function K.wecke(w)
  local now = os.clock()
  lesen(w, now)
  toene(w, now)
  flug(w, now)
  flugReset(w)
  -- Studio-Datei: Laden, Anwenden, .funke.lua und Info-Datei sind «schwere» Aufrufe; dann bleibt die Vorbereitung der
  -- Plätze für den nächsten Aufruf (Befehlsgrenze). Alarme und Töne oben laufen in jedem Aufruf.
  local schwer = false
  if not w.studioFertig or w.studio or w.infoOffen or STUDIO then schwer = studioWecke(w, now) end
  -- 1.20.0: VFR-Quelle selbst suchen (vfr.lua wörtlich aus Jet), nur mit Telemetrie und nicht neben schweren Schritten.
  -- Unveröffentlicht: auch mit gefundener Quelle aufrufen (kostet dann nur name()), damit ein gelöschter Sensor erkannt wird.
  if not schwer and w.v.tele then
    if VFRF == nil then
      local f = loadfile("vfr.lua")
      VFRF = f and f() or false
    end
    if VFRF and VFRF(w, now) then schwer = true end
  end
  -- Empfang: Im Betrieb wechselt die Quelle nie. VFR ersetzt ein von der Suche gesetztes RSSI nur beim Druck auf «Suchen»
  -- (w.sucheErsetzen, siehe suche.lua); die automatische Suche füllt nur leere Felder.
  -- Gelöschter Telemetriesensor (Ethos liefert name() == «---»): Feld leeren (geloeschtPruefen).
  if not schwer then geloeschtPruefen(w, now) end
  -- Plätze der sichtbaren Studio-Ansicht vorbereiten (paint zeichnet nur), je Aufruf höchstens 4
  if not schwer and w.studio and ANSICHT and ZS and w.seite == 1 then
    local a = ansichtFuer(w, w.fensterJetzt)
    if a then ANSICHT.vorbereiten(w, ZS, a, lauf(), 4) end
  end
  if w.tDesign == nil or now - w.tDesign >= 1 then      -- 1.17.0: Design wie Funke / hell / dunkel, höchstens 1× je Sekunde
    w.tDesign = now
    local d, hell = w.cfg.design or 0, false
    if d == 1 then hell = true
    elseif d == 0 then
      local ok, dunkel = pcall(lcd.darkMode)
      hell = ok and dunkel == false
    end
    if hell ~= HELL or C == nil then
      HELL = hell
      farben()
      if ZS then ZS.C, ZS.hell, ZS.CD, ZS.SF = C, HELL, CD, SF end           -- 1.17.1: Studio-Farben im hellen Design umrechnen
      local S = w.studio                                 -- zwischengespeicherte Farben der Studio-Plätze verwerfen
      if S then
        for _, l in ipairs({ S.ansichten or {}, S.skaliert or {} }) do
          for _, a in pairs(l) do for _, q in ipairs(a.plaetze or {}) do q.r = nil end end
        end
      end
      pcall(lcd.invalidate)
    end
  end
  if w.sHinweis and now >= w.sHinweisBis then
    w.sHinweis = nil
    if w.sNurKurz then w.sAusruf, w.sNurKurz = w.sFest ~= nil, nil end   -- «angepasst»: danach nichts mehr
  end
  if not schwer and w.studio and w.fensterJetzt then studioUmrechnen(w, now) end
  if (w.cfg.rssiAuto or 0) ~= (w.raGespeichert or 0) then   -- Merker Empfang geändert: 2 s später in die Datei
    w.raGespeichert = w.cfg.rssiAuto or 0
    w.tSchreib = w.tSchreib or (now + 2)
  end
  if w.tSchreib and now >= w.tSchreib then
    w.tSchreib = nil
    schreibeDaten(w)
  end
  -- beim ersten Mal mit Telemetrie die Sensoren selbst zuweisen; wiederholen, bis die wichtigsten da sind
  if w.lauf then
    schwer = true                                        -- 1.21.0: Suchschritt ist schwer, Seite erst im nächsten wakeup
    local okS, nS = pcall(sucheSchritt, w)
    if not okS or nS then
      w.tSuche = now
      if nS ~= 0 then print("Heli: Suche: " .. (okS and (tostring(nS) .. " neu zugewiesen") or ("Fehler " .. tostring(nS)))) end
      w.nLeer = (okS and nS == 0) and (w.nLeer or 0) + 1 or 0
    end
  elseif w.sucheKen then                                 -- zweiter Teil des Starts (sucheStart)
    schwer = true
    if not pcall(sucheStart, w) then w.sucheKen = nil end
  elseif w.autoOffen and w.v.tele and now - w.tSuche >= ((w.nLeer or 0) < 2 and 3 or ((w.nLeer or 0) < 4 and 10 or 30)) then
    -- Je Fund 3 s, nach 2 Läufen ohne neue Zuweisung 10 s, nach 4 Läufen 30 s Pause; Ende bei 10 Läufen oder wenn alle Felder belegt sind
    w.tSuche = now
    w.nSuche = w.nSuche + 1
    if w.nSuche > 10 or (not w.nachLoeschen and w.cfg.qRpm and w.cfg.qTemp) or alleBelegt(w.cfg) then
      w.autoOffen, w.nachLoeschen = false, nil
    else
      schwer = true
      pcall(sucheStart, w)
    end
  end
  if lcd.isVisible and not lcd.isVisible() then return end
  -- 1.21.0: Nach einem schweren Schritt (Studio, VFR-Suche, Sensorsuche) wartet die Vorbereitung der Seite auf den
  -- nächsten wakeup, höchstens 1 s (Befehlsgrenze je Aufruf)
  if now - w.tB >= DT_BILD and (not schwer or now - w.tB >= 1) then
    w.tB = now
    K.kopfWerte(w, now)                                  -- 1.20.0: Werte der Kopfleiste (paint rechnet nichts)
    K.seiteVorbereiten(w)                                -- 1.21.0: Inhalt der sichtbaren Seite (paint zeichnet nur)
    lcd.invalidate()
  end
end

-- ---------------------------------------------------------------- Zeichnen

-- 1.21.0 (einheitliche Linie): gezeichnet wird mit den Bausteinen aus linie.lua (über zeichnen.lua: Raster,
-- Farbtabelle hell/dunkel nach Ethos 26.2, Schrift = Grösse × 1,25 × Faktor). Drei Seiten: 1 Anzeige, 2 Elektrik,
-- 3 Flüge (seite1.lua … seite3.lua, nur die sichtbare ist geladen). Die Seiten bereiten ihren Inhalt im wakeup vor,
-- paint zeichnet nur. Die Kopfleiste im Vollbild zeichnet kopf.lua, die Leiste im Kompaktfenster zeichnen.lua.
local Z = nil                    -- zeichnen.lua (lädt linie.lua)
local KOPF = nil                 -- kopf.lua
local SEITEN = 3
local SEITE = {}                 -- geladene Seite, nur die sichtbare

local function lade(n)
  local f, e = loadfile(n)
  if not f then error(e, 0) end
  return f()
end

-- Farben: Tabelle der Linie (Z.C, gleiche Tabelle bleibt bei jedem Wechsel). C, CD und SF für ansicht.lua
-- (SF: Fläche -> Schriftfarbe im hellen Design).
function farben()                                 -- local, oben vorab deklariert (wakeup ruft sie früher auf)
  if Z == nil then Z = lade("zeichnen.lua") end
  Z.design(HELL)
  C, CD = Z.C, Z.CD
  SF = HELL and { [C.gruen] = C.sGruen, [C.orange] = C.sOrange, [C.rot] = C.sRot } or {}
end

-- Schriften mit Höhe, nur für die Plätze der Studio-Datei (ansicht.lua)
local function schriften()
  SCHRIFT = {}
  for i, f in ipairs({ FONT_XXS, FONT_XS, FONT_S, FONT_STD, FONT_L, FONT_XL, FONT_XXL }) do
    lcd.font(f)
    local _, h = lcd.getTextSize("0")
    SCHRIFT[i] = { f, h }
  end
end

-- Governor-Zustand als Text und Farbe: aktiv grün, Übergänge orange, «Drehzahl verloren» rot, aus/Leerlauf grau.
-- Ohne Governor: leerer Text (ansicht.lua zeichnet dann den Strich «kein Wert»).
local GOV_FARBE = { [0] = "grau", "grau", "orange", "orange", "gruen", "neben", "rot", "neben", "orange", "orange" }
local function govText(gov, T)
  if gov == nil then return "", C.grau end
  local n = T.govN[gov]
  if n == nil then return tostring(gov), C.weiss end
  return n, C[GOV_FARBE[gov]] or C.weiss
end

-- Texte der Kopfleiste (kopf.lua) und der Kompaktleiste
local KT = {
  { ok = "OK", warnung = "WARNING", alarm = "ALARM", keine = "NO DATA", empfang = "Signal", seite1 = "Page", seite2 = "Page",
    motorLaeuft = "ARMED", motorAus = "SAFE", motorEin = "ON", motorLaeuftK = "ARMED", motorAusK = "SAFE", motorEinK = "ON" },
  { ok = "OK", warnung = "WARNUNG", alarm = "ALARM", keine = "KEINE DATEN", empfang = "Empfang", seite1 = "Seite", seite2 = "Seite",
    motorLaeuft = "SCHARF", motorAus = "SICHER", motorEin = "EIN", motorLaeuftK = "SCHARF", motorAusK = "SICHER", motorEinK = "EIN" },
}
-- 1.20.0: Kopfleiste wählbar (kopf.lua wörtlich aus Glider). Werkseinstellung Heli: Zustand · Governor · Motor | VFR ·
-- Senderakku. Codes wie in kopf.lua, nie umnummerieren. Gespeichert in der Datei des Modells (Zeile «kopf=»), nicht im
-- Widget-Speicher: nichts davon steht dort, eine Vorversion überliest die Zeile.
K.KOPF_WERK = { kp1 = 1, kp2 = 4, kp3 = 3, kf1 = 1, kf2 = 5, kf3 = 0 }
K.KOPF_NAMEN = { "kp1", "kp2", "kp3", "kf1", "kf2", "kf3" }
local GOV_KF = { grau = "grau", orange = "orange", gruen = "gruen", rot = "rot", neben = "dim" }

-- Werte der Kopfleiste im wakeup (Bild-Takt) ablegen, die Leiste rechnet nichts (Datenvertrag oben in kopf.lua)
function K.kopfWerte(w, now)
  if Z == nil or C == nil then farben() end
  if KOPF == nil then
    local f = loadfile("kopf.lua")
    KOPF = f and f() or false
    if KOPF then
      -- Governor-Status (Code 4): Text und Farbe wie die Governor-Kachel auf Seite 1; ohne Governor keine Pille
      KOPF.status = function(p, T, C, L)
        if p.gov == nil then return nil end
        return p.govName, C[GOV_KF[p.govFarbe] or "grau"] or C.text, p.gov == 6
      end
    end
  end
  local v = w.v
  local st = 0
  for _, x in pairs(v.st) do if x and x > st then st = x end end
  local p = w.kp or { v = {}, flug = {} }
  w.kp = p
  p.cfg = w.kopf or K.KOPF_WERK
  local sp = sprache(w.cfg) == 2 and 2 or 1
  local T = TEXT[sp]
  w.T = T
  p.T = KT[sp]
  p.punkt = sp == 1
  Z.punkt = sp == 1                                    -- Englisch: Dezimalpunkt
  local govAlarm = v.gov == 6                          -- Governor «Drehzahl verloren»: Statusleiste ALARM, solange er anhält
  -- 1.21.0 (Linie): ohne Telemetrie KEINE DATEN (grau); ein Alarm bleibt sichtbar
  p.zustand = ((v.warn or govAlarm) and "alarm") or (st >= 1 and "warnung") or (v.tele and "ok") or "keine"
  p.stufe = (v.warn or govAlarm) and 2 or (st >= 1 and 1 or 0)
  p.blink = floor((now or os.clock()) * 2) % 2 == 0
  p.phaseAnz = v.modus
  p.v.motor = (v.scharf == true and "laeuft") or (v.scharf == false and "aus") or nil
  local r = v.rssi
  if r and r < 0 then r = r + 120 end                  -- dBm auf 0 … 100 (wie die Empfangsbalken bisher)
  p.v.rssi = r
  -- Quelle VFR (gewählt oder selbst gefunden): VFR in %; sonst RSSI mit Einheit als Ersatz (Code 1 zeigt dann «RSSI 80 dB»)
  p.v.rssiEh = w.rssiEh
  if w.rssiNm == "VFR" and r then p.v.vfr = v.rssi
  else
    local x = w.qVfr and v.tele and zahl(w.qVfr) or nil
    p.v.vfr = (x and x >= 0 and x <= 100) and x or nil          -- ausserhalb 0 … 100 % kein Wert (Strich)
  end
  p.v.ersatz = (not p.v.vfr and v.rssi) and string.format("%.0f %s", v.rssi, w.rssiEh or "dB") or nil
  -- Empfang in der Form «Art Wert Einheit» (Kompaktleiste, Kachel EMPFANG): VFR vor RSSI
  if p.v.vfr then p.empArt, p.empWert = "VFR", string.format("%.0f %%", p.v.vfr)
  elseif v.rssi then p.empArt, p.empWert = "RSSI", string.format("%.0f %s", v.rssi, w.rssiEh or "dB")
  else p.empArt, p.empWert = nil, nil end
  p.empT = p.empWert and (p.empArt .. " " .. p.empWert) or nil
  p.v.rx = v.bec                                        -- Empfängerakku = BEC-Spannung
  p.v.sender = v.sender
  p.gov = v.gov
  if v.gov ~= nil then
    p.govName = T.govN[v.gov] or tostring(v.gov)
    p.govFarbe = GOV_FARBE[v.gov]
  end
  w.govName, w.govFarbe = p.govName, p.govFarbe
  local ok, name = pcall(model.name)
  p.modell = (ok and type(name) == "string") and name or ""
  p.seite, p.seiten = w.seite, SEITEN
  -- Meldezeile: Alarm rot mit Grund, sonst Warnung (erste Schwelle) orange mit Grund
  local wk = nil
  if not v.warn and st >= 1 then
    for _, a in ipairs(ALARME) do if v.st[a[1]] == 1 then wk = a[1] break end end
  end
  p.nAktiv = (v.warn or govAlarm or wk) and 1 or 0
  p.meldText = (v.warn and v.warnK) and (T.alarm .. "  " .. T[AK[v.warnK]])
    or (govAlarm and (T.alarm .. "  " .. T.govN[6]))   -- Governor «Drehzahl verloren»: rote Zeile mit Grund
    or (wk and (p.T.warnung .. "  " .. T[AK[wk]])) or nil
  p.hinweis = w.sHinweis or w.sFest
  p.flug.t = w.akt and w.akt.dauer or 0
  p.kopfZeit = p.flug.t
  p.kopfNr = (w.akt and w.akt.nr) or nil
  -- Zeile der Rückfrage «Flug beendet?»
  if w.dialog == "flug" and w.akt then
    local a = w.akt
    w.dlgZeile = T.dieserFlug .. Z.zeit(a.dauer or 0) .. (a.mah and (", " .. ganz(a.mah) .. " mAh") or "")
  end
end

-- Inhalt der sichtbaren Seite im wakeup vorbereiten (paint zeichnet nur). Lädt die Seite beim Wechsel, die andere
-- wird freigegeben. Seite 1 mit Studio-Ansicht: deren Plätze bereitet ANSICHT.vorbereiten vor.
function K.seiteVorbereiten(w)
  local L = w.L
  if L == nil or Z == nil then return end
  local n = w.seite
  if SEITE[n] == nil then
    for i = 1, SEITEN do SEITE[i] = nil end
    w.kz, w.e2, w.e3 = nil, nil, nil
    collectgarbage()
    SEITE[n] = lade("seite" .. n .. ".lua")
  end
  if n == 1 and w.studio and ansichtFuer(w, w.fensterJetzt) then return end
  SEITE[n].vorbereiten(w, Z, L)
end

-- Plätze der Studio-Ansicht zeichnen (ansicht.lua nur laden, solange eine Ansicht passt)
local function studioAnsicht(w, A, T, L)
  if ANSICHT == nil then ANSICHT = lade("ansicht.lua") end
  if SCHRIFT == nil then schriften() end
  ZS = ZS or { govText = govText }
  ZS.C, ZS.T, ZS.sp, ZS.SCHRIFT, ZS.WERTE, ZS.hell, ZS.CD, ZS.SF = C, T, sprache(w.cfg), SCHRIFT, w.studio.WERTE, HELL, CD, SF
  if w.zielF == nil then w.zielF = function(x, y, b, h, id, arg) Z.ziel(w, id, x, y, b, h, arg) end end
  ANSICHT.zeichne(w, ZS, A, L.s, w.zielF)
end

-- Kopfleiste (Vollbild, kopf.lua) bzw. Kompaktleiste; Seitenzähler antippbar (Entscheid 5 A, nur Vollbild,
-- nie niedriger als 32 px, nicht bei offener Rückfrage)
local function kopf(w, L)
  local p = w.kp
  if not (p and KOPF) then return end
  if L.kompakt then Z.leiste(p, L)
  else
    KOPF.zeichne(p, L, Z)
    if not w.dialog then Z.ziel(w, "weiter", L.W - 64 * L.s, 0, 64 * L.s, max(L.sb, L.tipp)) end
    KOPF.meldung(p, L, Z)
  end
  Z.ausruf(w, p, L)
end

local function zeichnen(w)
  if Z == nil or C == nil then farben() end
  local W, H = lcd.getWindowSize()
  local L = w.L
  if L == nil or L.W ~= W or L.H ~= H then
    L = Z.layout(W, H)
    w.L = L
  end
  local c = w.cfg
  local T = TEXT[sprache(c)]
  w.T = w.T or T
  local fe = w.fenster or {}                            -- Fenstergrössen für die Info-Datei (Lua-Studio-Format v1)
  w.fenster = fe
  local wh = W .. "x" .. H
  if wh ~= w.fensterJetzt then
    w.fensterJetzt = wh
    local neu = true
    for _, x in ipairs(fe) do if x[1] == W and x[2] == H then neu = false end end
    if neu and #fe < 8 then fe[#fe + 1] = { W, H } w.infoOffen = true end
  end
  w.nZiele = 0
  Z.grund(L)
  -- Zu kleines Feld (z. B. Zone im Layout 2×2): nur ein Hinweis, kein abgeschnittenes Bild, keine Tippziele.
  -- Vollbild hat Höhe/Breite ≥ 0,56, das Layout mit Leisten ≤ 0,44 (gemessen 20.11.2026): darunter das Kompaktfenster.
  if W < 440 or H < ((H < W * 0.5) and 190 or 250) then
    Z.text(L, W / 2, H / 2, T.klein, 16, C.weiss, CENTERED, W - 8)
    return
  end
  -- Ansicht der Studio-Datei für genau diese Fenstergrösse (ersetzt Seite 1 unter der Kopfleiste)
  local A = w.studio and w.seite == 1 and ansichtFuer(w, wh)
  if A then
    studioAnsicht(w, A, T, L)
    Z.rechteck(0, 0, W, floor(kopfHoehe(W, H)), C.bg)  -- eigene Kopfzeile liegt über den Plätzen (reserviert)
  else
    local S = SEITE[w.seite]
    if S then S.zeichne(w, L, Z) end
  end
  kopf(w, L)
  if w.dialog then Z.dialog(w, L, sprache(c) == 2) end
end

-- Tippziele gehören zum Widget (w.ziele, benannte Felder aus Z.ziel). Fehler im Zeichnen weitergeben.
function K.zeichne(w)
  zeichnen(w)
end

-- ---------------------------------------------------------------- Antippen und Wischen

local function treffer(w, x, y)
  for i = w.nZiele or 0, 1, -1 do                      -- zuletzt gezeichnet liegt oben
    local z = w.ziele[i]
    if z and z.x and x >= z.x and x <= z.x + z.b and y >= z.y and y <= z.y + z.h then return z.id, z.arg end
  end
  return nil
end

local function seite(w, n)
  w.seite = max(1, min(SEITEN, n))
  w.tB = 0
  lcd.invalidate()
end

-- Einen einzelnen Flug löschen (z. B. ein kurzes Ein und Aus, das nicht zählen soll). Der Flugzähler geht um eins
-- zurück und die späteren Flüge rücken nach, damit die Nummern lückenlos bleiben.
local function flugLoeschen(w, nr)
  nr = gut(nr)
  if nr == nil then return end
  local weg = false
  if w.akt and w.akt.nr == nr then
    w.akt, w.tStill, weg = nil, nil, true
    w.flugSperre = true                                -- ohne Motorschalter: erst nach Rotorstillstand wieder zählen
  else
    for i, r in ipairs(w.liste) do
      if r[1] == nr then
        table.remove(w.liste, i)
        weg = true
        break
      end
    end
  end
  w.wahl = nil
  if not weg then return end
  w.fluege = max(0, w.fluege - 1)
  for _, r in ipairs(w.liste) do
    if r[1] and r[1] > nr then r[1], r.txt = r[1] - 1, nil end
  end
  if w.akt and w.akt.nr and w.akt.nr > nr then w.akt.nr = w.akt.nr - 1 end
  schreibeDaten(w)
end

local function aktion(w, id, arg)
  if w.dialog then
    -- offene Rückfrage: nur ihre zwei Knöpfe wirken
    if id == "dlgJa" then
      local d = w.dialog
      w.dialog = nil
      if d == "flug" then
        flugEnde(w)
      elseif d == "mah" then
        nullen(w)
      elseif d == "loeschen" then
        flugLoeschen(w, w.wahl)
      elseif d == "liste" then
        w.liste, w.wahl = {}, nil
        schreibeDaten(w)
      end
    elseif id == "dlgNein" then
      w.dialog = nil                                   -- beim Flug: bleibt pausiert
    end
  elseif id == "mah" then
    w.dialog = "mah"
  elseif id == "loeschen" then
    if w.wahl then w.dialog = "loeschen" end
  elseif id == "liste" then
    w.dialog = "liste"
  elseif id == "fluege" then                           -- Zählertaste bzw. Feld FLÜGE: Seite 3 Flüge
    seite(w, 3)
  elseif id == "weiter" then                           -- Entscheid 5 A: Seitenzähler antippen = nächste Seite
    seite(w, w.seite % SEITEN + 1)
  elseif id == "seite1" then
    seite(w, 1)
  elseif id == "flug" then
    w.wahl = arg
    if w.akt and w.akt.pause and w.akt.nr == arg then w.dialog = "flug" end   -- pausierten Flug antippen: nochmals fragen
  elseif id == "abwahl" then
    w.wahl = nil
  end
  w.tB = 0
  lcd.invalidate()
  return true
end

-- Einträge der Flugliste in der Reihenfolge der Seite (laufender Flug zuerst, dann neueste oben): Nummern
local function nummern(w)
  local nr = {}
  if w.akt and w.akt.nr then nr[#nr + 1] = w.akt.nr end
  for i = #w.liste, 1, -1 do nr[#nr + 1] = w.liste[i][1] end
  return nr
end

-- Drehrad (Linie, Entscheid 5 A): blättert 1 -> 2 -> 3; auf Seite 3 wählt es den Flug (rechts = weiter nach unten,
-- links = nach oben), links über den obersten Flug hinaus geht es zurück zu Seite 2. Links auf Seite 1 tut nichts.
-- Das Widget übernimmt jede Drehung: Gibt es sie an Ethos weiter, kommt keine weitere Drehung mehr an (Simulator
-- 26.1.2, 18.11.2026). Alle anderen Tasten bleiben bei Ethos. Einen pausierten Flug fragt das Drehrad nicht nach.
local function drehen(w, rechts)
  if w.dialog then return true end                       -- offene Rückfrage: Drehen ändert nichts
  if w.seite < 3 then
    if rechts then seite(w, w.seite + 1) elseif w.seite > 1 then seite(w, w.seite - 1) end
    return true
  end
  local nr = nummern(w)
  local i = 0
  for k = 1, #nr do
    if w.wahl and nr[k] == w.wahl then i = k end
  end
  if rechts then
    i = min(#nr, i + 1)
  elseif i <= 1 then
    w.wahl = nil
    seite(w, 2)
    return true
  else
    i = i - 1
  end
  w.wahl = nr[i]
  local sicht = w.sicht or 1                              -- gewählte Zeile sichtbar halten
  local ob = w.oben or 0
  if i <= ob then ob = i - 1 elseif i > ob + sicht then ob = i - sicht end
  w.oben = max(0, ob)
  w.tB = 0
  lcd.invalidate()
  return true
end

-- Kurzes Tippen wirkt auf das Feld darunter. Wischen nach links/rechts blättert durch die drei Seiten, auf Seite 3
-- rollt auf/ab die Liste; jedes andere Wischen und langes Drücken bleiben bei Ethos.
function K.ereignis(w, kat, wert, x, y)
  if EVT_KEY and kat == EVT_KEY then
    if KEY_ROTARY_RIGHT and wert == KEY_ROTARY_RIGHT then return drehen(w, true) end
    if KEY_ROTARY_LEFT and wert == KEY_ROTARY_LEFT then return drehen(w, false) end
    return false
  end
  if not (EVT_TOUCH and kat == EVT_TOUCH) then return false end
  x, y = gut(x), gut(y)
  local t = w.tipp
  -- Am echten Sender kann ein Ereignis ohne Fingerposition kommen (v. a. beim Loslassen). Dann gilt die letzte
  -- bekannte Position; ohne sie würde ein angefangener Wisch nie fertig und die Anzeige wirkte eingefroren.
  if (x == nil or y == nil) and t then x, y = t.lx or t.x, t.ly or t.y end
  if x == nil or y == nil then
    if wert == TOUCH_END then w.tipp = nil end
    return false
  end
  if wert == TOUCH_START then
    w.tipp = { x = x, y = y, lx = x, ly = y, t0 = os.clock(), fest = true }
    return false
  elseif wert == TOUCH_MOVE and t then
    t.lx, t.ly = x, y
    local dx, dy = x - t.x, y - t.y
    if math.abs(dx) > 20 or math.abs(dy) > 20 then t.fest = false end
    if w.dialog then return true end                    -- offene Rückfrage: kein Wischen
    if w.seite == 3 and not t.mein and not t.ethos and math.abs(dy) > 20 and math.abs(dy) > math.abs(dx) then
      t.mein, t.rollen = true, true                     -- auf und ab in der Flugliste
    end
    t.dy = dy
    if not t.mein and not t.ethos and math.abs(dx) > 20 and math.abs(dx) > math.abs(dy) then
      if (dx < 0 and w.seite < SEITEN) or (dx > 0 and w.seite > 1) then t.mein = true else t.ethos = true end
    end
    t.dx = dx
    -- Seite schon während des Wischens wechseln, nicht erst beim Loslassen: wirkt auch, wenn das Loslassen
    -- am Sender nicht ankommt, und man sieht sofort, dass der Wisch erkannt ist.
    if t.mein and not t.rollen and not t.gewechselt and math.abs(dx) >= 50 then
      t.gewechselt = true
      seite(w, w.seite + (dx < 0 and 1 or -1))
    end
    return t.mein == true
  elseif wert == TOUCH_END and t then
    w.tipp = nil
    if t.rollen then
      local zh = w.zeilenH or 32
      local n = #w.liste + ((w.akt and w.akt.nr) and 1 or 0)
      w.oben = max(0, min(max(0, n - (w.sicht or 1)), (w.oben or 0) + floor(-(t.dy or 0) / zh + 0.5)))
      w.tB = 0
      lcd.invalidate()
      return true
    end
    if t.mein then
      if not t.gewechselt and math.abs(t.dx or 0) >= 50 then seite(w, w.seite + ((t.dx or 0) < 0 and 1 or -1)) end
      return true
    end
    if t.fest and os.clock() - t.t0 < 0.7 then
      local id, arg = treffer(w, x, y)
      if id and id == treffer(w, t.x, t.y) then return aktion(w, id, arg) end
    end
  end
  return false
end

-- ---------------------------------------------------------------- Einstellungen (Widget konfigurieren)

function K.menue(w)
  local c = w.cfg
  local de = sprache(c) == 2
  local function tr(deutsch, englisch) return de and deutsch or englisch end
  local UMIN = tr(" U/min", " rpm")
  local function fertig()
    begrenze(c)
    if w.studio then                                  -- mit Studio-Datei gehen Änderungen nach .funke.lua
      lauf().menueSync(w)
      w.funkeOffen = true
    end
    if model and model.dirty then pcall(model.dirty) end
  end
  -- Sensorfeld. Bei einem FrSky-Sensor stehen AppID und Physical ID im Titel, damit gleichnamige Sensoren
  -- unterscheidbar sind. Passten bei der Suche mehrere Sensoren, folgt eine Hinweiszeile.
  local function quelle(panel, name, titel)
    local q, zusatz = c[name], ""
    if q ~= nil then
      local okA, a = pcall(q.appId, q)
      local okP, ph = pcall(q.physId, q)
      if okA and type(a) == "number" and a > 0 and a < 0x10000 then
        a = floor(a)
        zusatz = string.format(" [%04X", a) .. ((okP and type(ph) == "number" and ph >= 0 and ph < 0x100)
          and string.format("/%02X]", floor(ph)) or "]")
      end
    end
    form.addSourceField(form.addLine(titel .. zusatz, panel), nil, function() return c[name] end, function(x)
      c[name] = istQuelle(x) and x or nil
      if name == "qRssi" then c.rssiAuto = 0 end        -- Wahl von Hand bleibt, der Suchlauf tauscht sie nie aus
      if w.hinweise then w.hinweise[name] = nil end
      fertig()
    end)
    local h = w.hinweise and w.hinweise[name]
    if h and q ~= nil then
      form.addStaticText(form.addLine(tr("  Hinweis", "  Note"), panel), nil,
        string.format(tr("%d Sensoren passen, gewählt: %s – bitte prüfen", "%d sensors match, chosen: %s – please check"), h[1], h[2]))
    end
  end
  local function nummer(panel, name, titel, einheit, schritt, dez)
    local z
    for _, e in ipairs(ZAHLEN) do if e[1] == name then z = e end end
    local fe = form.addNumberField(form.addLine(titel, panel), nil, z[3], z[4], function() return c[name] end, function(x)
      c[name] = x
      fertig()
    end)
    if fe then
      if einheit then pcall(fe.suffix, fe, einheit) end
      if schritt then pcall(fe.step, fe, schritt) end
      if dez then pcall(fe.decimals, fe, dez) end
      local werk = z[2]                                -- Zellen-Alarm: Werkswert des eingestellten Akkutyps
      if name == "aZelleOrange" then werk = (ZELLE_WERK[c.akkutyp] or ZELLE_WERK[1])[1] end
      if name == "aZelleGrenze" then werk = (ZELLE_WERK[c.akkutyp] or ZELLE_WERK[1])[2] end
      pcall(fe.default, fe, werk)
    end
  end
  local function schalter(panel, name, titel)
    form.addBooleanField(form.addLine(titel, panel), nil, function() return c[name] == 1 end, function(x)
      c[name] = x and 1 or 0
      fertig()
    end)
  end
  local function gruppe(titel)
    local p = form.addExpansionPanel(titel)
    pcall(p.open, p, false)
    return p
  end
  -- Rückfrage im Menü (für Sender ohne Berührung). Ethos wählt den letzten Knopf vor: ABBRECHEN steht zuletzt.
  local function frage(titel, text, ja, tun)
    if not form.openDialog then return end           -- ohne Rückfrage wird nichts gelöscht oder beendet
    pcall(form.openDialog, {
      title = titel, message = text,
      buttons = {
        { label = ja, action = function() pcall(tun) w.tB = 0 return true end },
        { label = tr("ABBRECHEN", "CANCEL"), action = function() return true end },
      },
      wakeup = function() end, paint = function() end, options = TEXT_LEFT,
    })
  end
  local function quellenName(name)
    for _, f in ipairs(QUELLEN) do
      if f[1] == name then return tr(f[2], f[3]) end
    end
    return name
  end

  local kopfzeile = form.addLine(tr("Sensoren automatisch suchen", "Find sensors automatically"))
  form.addButton(kopfzeile, nil, { text = tr("Suchen", "Search"), press = function()
    w.sucheErsetzen = true                              -- nur «Suchen» darf ein von der Suche gesetztes RSSI durch VFR ersetzen
    local ok, e = pcall(sucheStart, w)
    if not ok then print("Heli: Suche: Fehler " .. tostring(e)) return end
    -- Die Suche läuft in Schritten; der Dialog treibt sie an (auch der Weckruf des Widgets) und schliesst sich am Ende.
    if form.openDialog then
      local d
      local okD, dd = pcall(form.openDialog, {
        title = tr("Sensoren", "Sensors"), message = tr("Suche läuft …", "Searching …"),
        buttons = { { label = "OK", action = function() return true end } },
        wakeup = function()
          if w.sucheKen and not w.lauf then                -- zweiter Teil des Starts (1.11.0)
            if not pcall(sucheStart, w) then w.sucheKen = nil end
          elseif w.lauf then
            local okS, nS = pcall(sucheSchritt, w)
            if not okS or (nS and nS ~= 0) then print("Heli: Suche: " .. (okS and (tostring(nS) .. " neu zugewiesen") or ("Fehler " .. tostring(nS)))) end
          end
          if not w.lauf and d then pcall(d.close, d) d = nil end
        end,
        paint = function() end, options = TEXT_LEFT,
      })
      if okD then d = dd end
    end
  end })

  -- 1.21.0 (Linie): Name und Version oben (bisher am Ende von «Anzeige und Flugzähler»)
  form.addStaticText(form.addLine("Heli"), nil, "Version " .. tostring(w.version or ""))

  -- Studio-Datei (Lua-Studio-Format v1): Zustand und «Zurück auf Studio-Stand» (mit Datei) bzw. «Zurück auf Standard»
  local zs = w.studioZustand
  local zt = (zs == "geladen" and tr("geladen", "loaded")) or (zs == "kaputt" and tr("kaputt", "broken"))
    or (zs == "zuNeu" and tr("zu neu", "too new")) or tr("keine", "none")
  if zs == "geladen" and (w.studioFehler or 0) > 0 then zt = zt .. ", " .. string.format(tr("%s Fehler", "%s errors"), tostring(w.studioFehler)) end
  form.addButton(form.addLine(tr("Studio-Datei: ", "Studio file: ") .. zt), nil, { text = tr("Zurück", "Reset"), press = function()
    if w.studio then
      frage(tr("Zurück auf Studio-Stand?", "Back to Studio settings?"),
        tr("Deine Änderungen an der Funke werden gelöscht.", "Your changes on the radio are deleted."),
        tr("JA, ZURÜCK", "YES, RESET"), function()
          local M = studioLaden()
          M.funkeSchreiben(M.kennung(), nil)                                -- .funke.lua löschen, Studio-Datei neu lesen
          w.studio, w.studioFertig, w.studioJob, w.funkeOffen = nil, false, nil, false
          symFrei(w)
        end)
    else
      frage(tr("Zurück auf Standard?", "Back to defaults?"),
        tr("Einstellungen und Grenzwerte ab Werk; Sensoren und Flüge bleiben.", "Factory settings and limits; sensors and flights stay."),
        tr("JA, ZURÜCK", "YES, RESET"), function()
          for k, x in pairs(standard()) do c[k] = x end
          w.anker, w.prozRuhe = nil, nil
          fertig()
        end)
    end
  end })

  -- Studio-Layout: Liste nur hier beim Öffnen des Menüs bauen (alle *.heli.lua der Suchorte), 0 = automatisch
  local okM, MS = pcall(studioLaden)
  local std = w.studioWahl == "standard"                -- 1.16.0: «automatisch» zeigt, was gerade gilt
  local wahl = { { std and tr("automatisch (Standard)", "automatic (default)") or tr("automatisch", "automatic"), 0 } }
  local da = (c.studio or 0) == 0
  if okM then
    local okD, l = pcall(MS.dateien)
    for _, e in ipairs(okD and l or {}) do
      local n = e.name:sub(1, -(#MS.LUA + 6))
      if n == "Standard" then n = tr("Standard (alle Modelle)", "Default (all models)") end
      wahl[#wahl + 1] = { n .. " (" .. tostring(e.ort) .. ")", e.z }
      if e.z == c.studio then da = true end
    end
  end
  if not da then wahl[#wahl + 1] = { tr("(Datei fehlt)", "(file missing)"), c.studio } end
  form.addChoiceField(form.addLine(tr("Studio-Layout", "Studio layout")), nil, wahl,
    function() return c.studio or 0 end, function(x)
      c.studio = x
      if w.cfgWidget then w.cfgWidget.studio = x end
      -- 1.21.0: nur die Datei des Modells (Studio-Wahl steht seit Format 10 dort), nicht den Widget-Speicher: den schreibt
      -- Ethos danach selbst über write. Schlägt die Datei hier fehl, holt write das nach (sonst Rückfall Format 8).
      w.zahlenGelesen = true
      pcall(schreibeDaten, w)
      if w.studio then studioWeg(w) end                 -- eigene Werte zurück, dann neu laden
      w.studioFertig, w.studioJob, w.funkeOffen, w.sFest, w.sAusruf = false, nil, false, nil, nil
    end)

  local p = gruppe(tr("Sensoren", "Sensors"))
  for _, f in ipairs(QUELLEN) do
    if f[1] ~= "qGas" and f[1] ~= "qMotor" and f[1] ~= "qAkkuProfil" then quelle(p, f[1], tr(f[2], f[3])) end
  end

  p = gruppe(tr("Akku", "Battery"))
  nummer(p, "zellen", tr("Zellen (0 = automatisch)", "Cells (0 = automatic)"), " S")
  nummer(p, "kapaz", tr("Kapazität für %-Anzeige", "Capacity for % display"), " mAh", 50)
  form.addChoiceField(form.addLine(tr("Akkutyp", "Battery type"), p), nil,
    { { "LiPo", 1 }, { "LiHV", 2 }, { "Li-Ion", 3 } },
    function() return c.akkutyp end, function(x)
      akkutypSetzen(c, x)                                -- Werkswerte des Zellen-Alarms folgen dem Typ
      w.anker, w.prozRuhe = nil, nil                   -- Startwert mit der neuen Kennlinie neu bestimmen
      fertig()
    end)
  -- Woher die %-Anzeige kommt: ein Akku-%-Sensor mit Wert (z. B. vom Flybarless oder Regler) gilt immer zuerst, nur
  -- ohne ihn schätzt das Widget selbst (Ruhespannung nach Akkutyp, dann mAh). lesen() führt die Zeile laufend nach.
  w.tHerkunft = herkunftText(w)
  w.fHerkunft = form.addStaticText(form.addLine(tr("Akku % kommt von", "Battery % from"), p), nil, w.tHerkunft)
  form.addButton(form.addLine(tr("Verbrauch zurücksetzen", "Reset used capacity"), p), nil,
    { text = tr("Auf 0 mAh", "Set to 0 mAh"), press = function()
      frage(tr("Verbrauch", "Used capacity"), tr("Verbrauch auf 0 mAh setzen?", "Reset used capacity to 0 mAh?"),
        tr("JA, AUF 0", "YES, RESET"), function() nullen(w) end)
    end })

  -- 1.21.0 (Linie): die eigenen Gruppen stehen nach Akku, danach die fünf Alarm-Gruppen (Entscheid 6 A)
  p = gruppe(tr("Flug und Motorschalter", "Flight and motor switch"))
  quelle(p, "qMotor", quellenName("qMotor"))
  form.addChoiceField(form.addLine(tr("Stellung Motor aus", "Motor off position"), p), nil,
    { { tr("oben", "up"), 1 }, { tr("Mitte", "middle"), 2 }, { tr("unten", "down"), 3 } },
    function() return c.swAus end, function(x)
      c.swAus = x
      fertig()
    end)
  nummer(p, "autoSek", tr("Autorotation alle (0=aus)", "Autorotation every (0=off)"), " s")
  nummer(p, "flugSek", tr("Flug zählt ab Dauer", "Flight counts after"), " s")
  nummer(p, "flugRpm", tr("Ohne Schalter: ab", "Without switch: from"), UMIN, 50)

  -- Alles, was auf den Seiten nur per Berührung geht, gibt es hier als Knopf (X14, X10, X12 haben keine Berührung)
  p = gruppe(tr("Flüge ohne Berührung", "Flights without touch"))
  form.addChoiceField(form.addLine(tr("Seite", "Page"), p), nil,
    { { tr("Anzeige", "Display"), 1 }, { tr("Elektrik", "Electrics"), 2 }, { tr("Flüge", "Flights"), 3 } },
    function() return w.seite end, function(x) seite(w, gut(x) or 1) end)
  form.addNumberField(form.addLine(tr("Flug wählen (0=neuester)", "Select flight (0=latest)"), p), nil, 0, 99999,
    function() return gut(w.wahl) or 0 end, function(x)
      x = gut(x) or 0
      w.wahl = x > 0 and floor(x + 0.5) or nil
      w.tB = 0
    end)
  form.addButton(form.addLine(tr("Gewählten Flug löschen", "Delete selected flight"), p), nil, { text = tr("Löschen", "Delete"), press = function()
    -- 0 = oberste Zeile der Liste (laufender oder neuester Flug); eine Nummer, die es nicht gibt, löscht nichts
    local nr = w.wahl
    if nr == nil then
      nr = (w.akt and w.akt.nr) or (w.liste[#w.liste] and w.liste[#w.liste][1])
    end
    local da = w.akt and w.akt.nr == nr
    for _, r in ipairs(w.liste) do if r[1] == nr then da = true end end
    if not da then
      if form.openDialog then
        pcall(form.openDialog, { title = tr("Flugliste", "Flight list"),
          message = string.format(tr("Flug %s gibt es nicht.", "There is no flight %s."), ganz(nr or 0)),
          buttons = { { label = "OK", action = function() return true end } },
          wakeup = function() end, paint = function() end, options = TEXT_LEFT })
      end
      return
    end
    frage(tr("Flugliste", "Flight list"), string.format(tr("Flug %s löschen?", "Delete flight %s?"), ganz(nr)),
      tr("JA, LÖSCHEN", "YES, DELETE"), function() flugLoeschen(w, nr) end)
  end })
  form.addButton(form.addLine(tr("Laufenden Flug beenden", "Finish current flight"), p), nil, { text = tr("Beenden", "Finish"), press = function()
    if not (w.akt and w.akt.nr) then return end
    frage(tr("Flug", "Flight"), tr("Flug beendet?", "Flight finished?"), tr("JA, BEENDET", "YES, FINISHED"), function()
      flugEnde(w)
      w.flugSperre = true                             -- ohne Motorschalter: neuer Flug erst nach Rotorstillstand
    end)
  end })
  -- «Flug beendet?» auf der Seite ohne Berührung schliessen: der Flug bleibt pausiert (wie «NEIN, NUR PAUSE»)
  form.addButton(form.addLine(tr("Rückfrage: nur Pause", "Question: just pause"), p), nil, { text = tr("Nur Pause", "Just pause"), press = function()
    if w.dialog then
      w.dialog = nil
      w.tB = 0
    end
  end })
  form.addButton(form.addLine(tr("Flugliste löschen", "Clear flight list"), p), nil, { text = tr("Löschen", "Clear"), press = function()
    frage(tr("Flugliste", "Flight list"), tr("Alle Flüge aus der Liste löschen?", "Clear all flights from the list?"),
      tr("JA, LÖSCHEN", "YES, CLEAR"), function()
        w.liste, w.wahl = {}, nil
        schreibeDaten(w)
      end)
  end })

  p = gruppe(tr("Drehzahlansage", "RPM callout"))
  schalter(p, "rpmEin", tr("Ein", "On"))
  quelle(p, "qGas", quellenName("qGas"))
  nummer(p, "gasGrenze", tr("Ansagen bei Gas bis", "Throttle at or below"), " %")
  nummer(p, "rpmTakt", tr("Ansage alle", "Call out every"), " s")
  nummer(p, "rpmMin", tr("Nur über Drehzahl", "Only above"), UMIN, 50)

  -- Alarme: je Gruppe Ein, erste Schwelle (orange), zweite Schwelle (rot mit Ton) und Wiederholzeit
  local function alarm(n, titel, vor, hoch, einheit, schritt, dez)
    local g = gruppe(titel)
    local richtung = hoch and tr("ab", "from") or tr("unter", "below")
    schalter(g, vor .. "Ein", tr("Ein", "On"))
    nummer(g, vor .. "Orange", "Orange " .. richtung, einheit, schritt, dez)
    nummer(g, vor .. "Grenze", tr("Rot + Ton ", "Red + sound ") .. richtung, einheit, schritt, dez)
    nummer(g, vor .. "Takt", tr("Wiederholen alle", "Repeat every"), " s")
    local bit = MAUS_BIT[n]
    form.addBooleanField(form.addLine(tr("Auch bei Motor aus", "Also with motor off"), g), nil,
      function() return (c.mAus // bit) % 2 == 1 end, function(x)
        local an = (c.mAus // bit) % 2 == 1
        if x and not an then c.mAus = c.mAus + bit elseif an and not x then c.mAus = c.mAus - bit end
        fertig()
      end)
  end
  alarm("temp", tr("Alarm Reglertemperatur", "Alarm ESC temperature"), "warn", true, " °C")
  alarm("proz", tr("Alarm Akku %", "Alarm battery %"), "aProz", false, " %")
  alarm("zelle", tr("Alarm Zellenspannung", "Alarm cell voltage"), "aZelle", false, " V", nil, 2)
  alarm("bec", tr("Alarm BEC-Spannung", "Alarm BEC voltage"), "aBec", false, " V", nil, 1)
  alarm("mah", tr("Alarm Verbrauch", "Alarm used capacity"), "aMah", true, " mAh", 50)

  -- 1.21.0 (Linie): heisst «Felder und Skalen» (bisher «Tachos: Endwert der Skala») und steht vor der Anzeige
  p = gruppe(tr("Felder und Skalen", "Fields and scales"))
  nummer(p, "rpmMax", tr("Drehzahl", "Head speed"), UMIN, 50)
  nummer(p, "aMax", tr("Strom", "Current"), " A", 5)
  nummer(p, "tMax", tr("Reglertemperatur", "ESC temperature"), " °C", 5)

  p = gruppe(tr("Anzeige und Flugzähler", "Display and flight count"))
  form.addChoiceField(form.addLine("Sprache / Language", p), nil,
    { { tr("wie der Sender", "same as radio"), 0 }, { "Deutsch", 2 }, { "English", 1 } },
    function() return c.sprache end, function(x)
      c.sprache = x
      fertig()
    end)
  form.addChoiceField(form.addLine(tr("Design", "Theme"), p), nil,                  -- 1.17.0
    { { tr("Wie Funke", "Like radio"), 0 }, { tr("Hell", "Light"), 1 }, { tr("Dunkel", "Dark"), 2 } },
    function() return c.design or 0 end, function(x)
      c.design = x
      if w.cfgWidget then w.cfgWidget.design = x end
      w.tDesign = nil                                    -- sofort neu bestimmen
      fertig()
    end)
  -- 1.20.0 Kopfleiste: Codes wie kopf.lua (Pillen 0–4, Felder 0–10), Listen nur einmal übersetzt
  local kpL = { { tr("aus", "off"), 0 }, { tr("Zustand", "State"), 1 }, { tr("Flugmodus", "Flight mode"), 2 },
    { tr("Motor (SCHARF/SICHER)", "Motor (ARMED/SAFE)"), 3 }, { "Governor", 4 } }
  local kfL = { { tr("aus", "off"), 0 }, { "VFR", 1 }, { "RSSI", 2 }, { "LQ", 3 },
    { tr("Empfängerakku", "Receiver battery"), 4 }, { tr("Senderakku", "Radio battery"), 5 },
    { tr("Empfangsbalken", "Signal bars"), 6 }, { tr("Flugzeit", "Flight time"), 7 }, { tr("Uhrzeit", "Clock"), 8 },
    { tr("Modellname", "Model name"), 9 }, { tr("Flugnummer", "Flight number"), 10 } }
  for i, nm in ipairs(K.KOPF_NAMEN) do
    local titel = i <= 3 and (tr("Kopfleiste Pille ", "Header pill ") .. i) or (tr("Kopfleiste Feld ", "Header field ") .. (i - 3))
    form.addChoiceField(form.addLine(titel, p), nil, i <= 3 and kpL or kfL,
      function() return (w.kopf or K.KOPF_WERK)[nm] end, function(x)
        w.kopf = w.kopf or {}
        w.kopf[nm] = x
        w.tSchreib = os.clock() + 2                      -- in die Datei des Modells, 2 s nach der letzten Änderung
      end)
  end
  form.addNumberField(form.addLine(tr("Flugzähler", "Flight count"), p), nil, 0, 99999, function() return w.fluege end, function(x)
    w.fluege = max(0, floor((gut(x) or 0) + 0.5))
    w.tSchreib = os.clock() + 2                -- erst 2 s nach der letzten Änderung einmal schreiben
  end)
end

return K
