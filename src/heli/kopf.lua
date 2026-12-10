-- Gemeinsame Kopfleiste aller Luas (Vorlage Glider, 30.11.2026). Andere Luas übernehmen diese Datei WÖRTLICH und
-- melden nur ihre eigenen Pillen an (M.eigen). Aufbau: links bis 3 Pillen, rechts bis 3 Felder, ganz rechts immer der
-- Seitenzähler; darunter die Alarm-/Hinweiszeile. Farben aus der Tabelle in zeichnen.lua (Z.C), Schrift über Z.text.
-- Pillentexte immer in gleicher Schrift, nie kleiner: passt ein Text nicht, erst das erste Wort («STANDARD» statt
-- «STANDARD-FLUGPHASE»), sonst abgeschnitten mit Punkt (0.10.1, Entscheid User). Siehe kuerze().
--
-- Einstellungen (Widget-Menü › Anzeige › Kopfleiste, Lua-Studio): kp1..kp3 = Pillen-Code, kf1..kf3 = Feld-Code.
-- Die Codes sind in allen Luas gleich und werden nie umnummeriert (Speicher und Lua-Studio hängen daran).
--
-- Datenvertrag: das Lua legt die Werte im wakeup ab, die Leiste rechnet nichts aus (Befehlsgrenze im paint):
--   w.zustand ("ok"/"warnung"/"alarm"), w.stufe (2 = Alarm), w.blink   Pille Zustand (Alarm blinkt)
--   w.phaseAnz (Text)                                                Pille Flugphase / Modus
--   w.v.motor ("aus"/"ein"/"laeuft")                                 Pille Motor
--   w.v.vfr, w.v.rssi (+ w.v.rssiEh), w.v.ersatz (Text «80 dB», wenn kein VFR da ist), w.v.lq (%), w.v.rx (V), w.v.sender (V)   Felder
--   w.kopfZeit (s), w.kopfNr (Zahl), w.modell                        Felder Flugzeit, Flugnummer, Modellname
--   w.seite, w.seiten                                                Seitenzähler
local M = {}
local floor, max, min = math.floor, math.max, math.min

-- Pillen-Codes: 0 aus, 1 Zustand, 2 Flugphase/Modus, 3 Motor, 4 Turbinen-/Governor-Status; ab 10 Lua-eigene
-- Feld-Codes: 0 aus, 1 VFR, 2 RSSI, 3 LQ, 4 Empfängerakku, 5 Senderakku (Zeichen), 6 Empfangsbalken (Zeichen),
--             7 Flugzeit, 8 Uhrzeit, 9 Modellname, 10 Flugnummer
-- Die Auswahllisten fürs Menü (Texte DE/EN zu den Codes oben) stehen in felder.lua des Luas, nicht hier: kopf.lua bleibt
-- im Speicher klein. Texte: Pillen aus/off, Zustand/State, Flugphase/Flight mode, Motor/Motor, Status/Status;
-- Felder aus/off, VFR, RSSI, LQ, Empfängerakku/Receiver battery, Senderakku/Radio battery, Empfangsbalken/Signal bars,
-- Flugzeit/Flight time, Uhrzeit/Clock, Modellname/Model name, Flugnummer/Flight number.
-- Lua-eigene Pillen: M.eigen[code] = function(w, T, C, L) return text, farbe, voll, schrift end (nil = weglassen)
M.eigen = {}
-- Status-Pille (Code 4) liefert das Lua gleich: M.status = function(w, T, C, L) return text, farbe, voll, schrift end
M.status = nil

local ZUSTAND_FARBE = { ok = "gruen", warnung = "orange", alarm = "rot" }
local KURZ = { [1] = "VFR", [2] = "RSSI", [3] = "LQ", [4] = "RX", [7] = "", [10] = "#" }

-- Feldtext ohne Zeichen: Beschriftung (klein, Nebentext) und Wert; nil-Wert = Strich
local function feldText(w, code, punkt)
  local v = w.v
  if code == 1 then return v.vfr and string.format("%.0f %%", v.vfr) or v.ersatz   -- ohne VFR: RSSI mit Einheit (v.ersatz)
  elseif code == 2 then return v.rssi and string.format("%.0f %s", v.rssi, v.rssiEh or "%")
  elseif code == 3 then return v.lq and string.format("%.0f %%", v.lq)
  elseif code == 4 then return v.rx and (string.format("%.1f", v.rx):gsub("%.", punkt and "." or ",") .. " V")
  elseif code == 7 then
    local t = w.kopfZeit or 0
    return string.format("%d:%02d", floor(t / 60), floor(t % 60))
  elseif code == 8 then
    local ok, d = pcall(os.date, "*t")
    return ok and type(d) == "table" and string.format("%d:%02d", d.hour or 0, d.min or 0) or nil
  elseif code == 9 then return tostring(w.modell or w.name or "")
  elseif code == 10 then return w.kopfNr and tostring(w.kopfNr)
  end
end

-- Senderakku als Zeichen (wie Jet/Heli): Rahmen, Kappe, Füllung nach Spannung
local function senderakku(Z, L, v, x, mitte)
  local C, s = Z.C, L.s
  local bb, bh = 16 * s, 26 * s
  local lo, hi = 6.4, 8.4
  if system and system.voltageRange then
    local okr, l, h = pcall(system.voltageRange)
    if okr and type(l) == "number" and type(h) == "number" and h > l then lo, hi = l, h end
  end
  local voll = v.sender and max(0, min(1, (v.sender - lo) / (hi - lo))) or 0
  local fa = v.sender == nil and C.grau or (voll > 0.25 and C.gruen or C.rot)
  local y = mitte - bh / 2 + 3 * s
  Z.rund(x - bb, y, bb, bh - 3 * s, 3 * s, fa)
  Z.rund(x - bb + 2 * s, y + 2 * s, bb - 4 * s, bh - 7 * s, 2 * s, C.panel)
  Z.rechteck(x - bb / 2 - 4 * s, y - 3 * s, 8 * s, 3 * s, fa)
  local fh = (bh - 11 * s) * voll
  if fh >= 1 then Z.rechteck(x - bb + 4 * s, y + bh - 7 * s - fh, bb - 8 * s, fh, fa) end
  return x - bb
end

-- Empfangsbalken aus RSSI (0 … 100), 4 Stufen
local function balken(Z, L, v, x, mitte)
  local C, s = Z.C, L.s
  local r, st = v.rssi, 0
  if r then st = (r >= 75 and 4) or (r >= 55 and 3) or (r >= 40 and 2) or (r > 0 and 1) or 0 end
  for i = 4, 1, -1 do
    local h = (5 + 4 * i) * s
    Z.rechteck(x - 6 * s, mitte + 11 * s - h, 5 * s, h, i <= st and C.gruen or C.rand)
    x = x - 8 * s
  end
  return x + 2 * s
end

-- Pillentext kürzen (Entscheid User 30.11.2026): nie kleinere Schrift. Passt der Text nicht, gilt das erste Wort vor
-- Bindestrich oder Leerzeichen («STANDARD» statt «STANDARD-FLUGPHASE»); passt auch das nicht, wird abgeschnitten und
-- ein Punkt angehängt (die Ethos-Schrift kennt «…» nicht). Ergebnis je Text und Platz gemerkt: die Breiten werden nur
-- bei einer Textänderung gesucht, nicht in jedem Bild (Befehlsgrenze).
local KURZ_T, KURZ_N = {}, 0
local function kuerze(Z, L, t, gr, platz)
  local k = t .. "|" .. platz .. "|" .. gr .. "|" .. L.s
  local e = KURZ_T[k]
  if e then return e end
  e = t
  if Z.breite(L, t, gr) > platz then
    local wort = t:match("^[^%s%-]+")
    if wort and wort ~= t and Z.breite(L, wort, gr) <= platz then
      e = wort
    else
      e = wort or t
      while #e > 1 and Z.breite(L, e .. ".", gr) > platz do
        local i = #e                                   -- letztes Zeichen weg, UTF-8 (Umlaute) nie zerteilen
        while i > 1 and e:byte(i) >= 128 and e:byte(i) < 192 do i = i - 1 end
        e = e:sub(1, i - 1)
      end
      e = e .. "."
    end
  end
  if KURZ_N > 40 then KURZ_T, KURZ_N = {}, 0 end
  KURZ_T[k], KURZ_N = e, KURZ_N + 1
  return e
end

-- Kopfleiste zeichnen. Gibt nichts zurück; die Alarmzeile zeichnet M.meldung (gleich darunter).
function M.zeichne(w, L, Z)
  local C, s, W, T, v, c = Z.C, L.s, L.W, w.T, w.v, w.cfg
  local sb = L.sb
  local mitte = sb / 2
  Z.rechteck(0, 0, W, sb, C.panel)
  local ph = max(22, floor(28 * s))
  local py = floor((sb - ph) / 2)
  local gr = ph * 0.92 / (1.25 * s)
  local ab = max(4, floor(6 * s))

  -- rechts: Seitenzähler, dann Felder 3 … 1 von rechts nach links
  local x = W - 10 * s
  local sz = tostring(w.seite or 1) .. "/" .. tostring(w.seiten or 1)
  x = x - Z.text(L, x, mitte, sz, 16, C.dim, RIGHT) - 14 * s
  local grenze = W * (L.klein and 0.5 or 0.42)        -- Felder nie weiter nach links (Platz für die Pillen)
  for i = 3, 1, -1 do
    local code = c["kf" .. i] or 0
    if code ~= 0 and x > grenze then
      if code == 5 then
        x = senderakku(Z, L, v, x, mitte) - 14 * s
      elseif code == 6 then
        x = balken(Z, L, v, x, mitte) - 14 * s
      else
        local t = feldText(w, code, Z.punkt)
        local bw
        if t then bw = Z.text(L, x, mitte, t, 16, C.text, RIGHT, x - grenze)
        else bw = Z.strich(L, x, mitte, 16, C.grau, RIGHT) end
        x = x - bw
        local k = KURZ[code]
        if code == 1 and not v.vfr and v.ersatz then k = "RSSI" end
        if k and k ~= "" then x = x - 4 * s - Z.text(L, x - 4 * s, mitte, k, 12, C.dim, RIGHT) end
        x = x - 16 * s
      end
    end
  end

  -- links: Pillen 1 … 3 bis zum Platz der Felder
  local px = 8 * s
  local rest = x - 8 * s
  local function pille(t, farbe, voll, mind, tf, hoechst)
    if not t or t == "" then return end
    -- Schrift immer gleich gross; passt der Text nicht in den Platz, wird er gekürzt (einmal je Text und Platz, KURZ)
    local platz = rest - px
    if hoechst and hoechst < platz then platz = hoechst end
    if platz < ph * 1.5 then return end
    t = kuerze(Z, L, t, gr, floor(platz - ph * 0.8))
    local b = max(mind or 0, Z.breite(L, t, gr) + ph * 0.8)
    if b > platz then b = platz end
    Z.pille(L, px, py, b, ph, t, farbe, voll, gr, tf)
    px = px + b + ab
  end
  for i = 1, 3 do
    local code = c["kp" .. i] or 0
    if code == 1 then
      local zf = C[ZUSTAND_FARBE[w.zustand] or "grau"]
      pille(T[w.zustand] or "", zf, not (w.stufe == 2 and w.blink), 112 * s)
    elseif code == 2 then
      if w.phaseAnz then pille(w.phaseAnz, C.hblau, false, nil, C.text, W * (L.klein and 0.3 or 0.24)) end
    elseif code == 3 then
      if v.motor then
        local k = L.klein and "K" or ""
        if v.motor == "laeuft" then pille(T["motorLaeuft" .. k], C.blau, true)
        elseif v.motor == "aus" then pille(T["motorAus" .. k], C.gruen, false)
        else pille(T["motorEin" .. k], C.orange, false) end
      end
    elseif code == 4 and M.status then
      local t, f, vo, tf = M.status(w, T, C, L)
      pille(t, f, vo, nil, tf)
    elseif code >= 10 and M.eigen[code] then
      local t, f, vo, tf = M.eigen[code](w, T, C, L)
      pille(t, f, vo, nil, tf)
    end
  end
end

-- Alarm-/Hinweiszeile unter der Leiste (gleich für alle): Grund im Klartext
function M.meldung(w, L, Z)
  local C, s, W = Z.C, L.s, L.W
  local mt, mf, tf
  if (w.nAktiv or 0) > 0 then
    mt, mf, tf = w.meldText, w.stufe == 2 and C.rot or C.orange, w.stufe == 2 and C.aufRot or C.dunkel
  elseif w.hinweis then
    mt, mf, tf = w.hinweis, C.blau, C.dunkel
  end
  if mt then
    Z.rund(L.gp, L.top, W - 2 * L.gp, L.mh, 8 * s, mf)
    Z.text(L, W / 2, L.top + L.mh / 2, mt, 16, tf, CENTERED, W - 2 * L.gp - 16 * s)
  end
end

return M
