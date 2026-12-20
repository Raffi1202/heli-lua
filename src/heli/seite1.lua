-- Heli: Seite 1 (Anzeige) im Raster der Linie. Vollbild: oben vier Ringe (Akku, Drehzahl, Strom, Reglertemp.),
-- unten links über Spalte 1–2 die Governor-Kachel mit SCHARF/SICHER und die Zählertaste, rechts vier Kacheln
-- (Flugmodus, BEC-Spannung, Zelle, Verbraucht mit Knopf AUF 0). Kompaktfenster: oben vier Ringe, darunter zwei
-- Reihen mit je vier Feldern (Governor, Zelle, Verbraucht, BEC; Flugmodus, Empfang, Leistung, Flüge).
-- Die Inhalte sind fest. Inhalt im wakeup vorbereiten (S.vorbereiten -> w.kz), paint zeichnet nur.
local S = {}
local floor, max, min = math.floor, math.max, math.min

-- Farben des Governor-Zustands (Schlüssel aus kern.lua GOV_FARBE): Fläche/Balken und Schrift
local GOV_FL = { grau = "grau", orange = "orange", gruen = "gruen", rot = "rot", neben = "titel" }
local GOV_SF = { grau = "grau", orange = "sOrange", gruen = "sGruen", rot = "sRot", neben = "titel" }

-- Streifen bzw. Balken nach Entscheid 2: grün, wenn der Wert überwacht wird (Warnung/Alarm färben orange/rot),
-- sonst in Akzent
local function ak(Z, st) return st ~= nil and Z.C.gruen or Z.C.akzent end

local function mx(T, x, e) return x and (T.max .. " " .. x .. e) or nil end

function S.vorbereiten(w, Z, L)
  local v, c, T, C = w.v, w.cfg, w.T, Z.C
  local st = v.st
  local kz = w.kz
  if not kz then kz = {} w.kz = kz end
  kz.ok = false                                          -- erst am Ende wieder true: paint zeichnet nie halb Vorbereitetes
  local komp = L.kompakt
  -- Ringe
  local akku = v.volt and ((v.zellen and (string.format("%.0f", v.zellen) .. "S ") or "") .. Z.zahl(v.volt, 1) .. " V") or nil
  kz.r1 = { titel = T.akku, wert = Z.zahl(v.proz, 0), einheit = "%", anteil = v.proz and v.proz / 100,
    farbe = Z.stufenFarbe(st.proz, C.gruen), unten = akku, st = st.proz, akzent = ak(Z, st.proz) }
  kz.r2 = { titel = T.rpm, wert = Z.tsd(Z.zahl(v.rpm, 0)), einheit = T.uRpm, anteil = v.rpm and v.rpm / max(1, c.rpmMax),
    farbe = C.akzent, unten = mx(T, Z.tsd(Z.zahl(v.rpmHoch, 0)), ""), akzent = C.akzent }
  kz.r3 = { titel = T.strom, wert = Z.zahl(v.strom, 0), einheit = "A", anteil = v.strom and v.strom / max(1, c.aMax),
    farbe = C.akzent, unten = mx(T, Z.zahl(v.stromHoch, 0), " A"), akzent = C.akzent }
  kz.r4 = { titel = T.temp, wert = Z.zahl(v.temp, 0), einheit = "°C", anteil = v.temp and v.temp / max(1, c.tMax),
    farbe = Z.stufenFarbe(st.temp, C.gruen), unten = mx(T, Z.zahl(v.tempHoch, 0), " °C"), st = st.temp,
    akzent = ak(Z, st.temp) }
  -- Governor (Zustand aus dem Flybarless-System); ohne Governor-Telemetrie Strich und «kein Governor»
  local gf = v.gov ~= nil and w.govFarbe or nil
  local gov = { titel = T.gov, wert = v.gov ~= nil and w.govName or nil, farbe = gf and C[GOV_SF[gf]] or C.weiss,
    akzent = gf and C[GOV_FL[gf]] or C.akzent, st = v.gov == 6 and 2 or nil, scharf = v.scharf }
  if komp then
    gov.zusatz = v.scharf ~= nil and (v.scharf and T.scharf or T.sicher) or nil
    if v.gov == nil then gov.links = T.nurRf end
  else
    if v.gov == nil then gov.zusatz = T.nurRf
    elseif v.rpm then gov.zusatz = T.kopfRpm .. " " .. Z.tsd(Z.zahl(v.rpm, 0)) .. " " .. T.uRpm end
  end
  kz.gov = gov
  kz.modus = { titel = T.modus, wert = v.modus, name = v.modus, farbe = C.sGruen, akzent = C.akzent, gr = (not komp) and 28 or nil }
  kz.bec = { titel = komp and T.becK or T.bec, wert = v.bec and (Z.zahl(v.bec, 1) .. " V"),
    zusatz = v.becTief and (T.tief .. " " .. Z.zahl(v.becTief, 1) .. " V"), st = st.bec, akzent = ak(Z, st.bec) }
  if v.zellenFehlt then                                  -- nur Gesamtspannung, Zellenzahl fehlt: gut sichtbar melden
    kz.zelle = { titel = T.zelle, wert = T.zEin, farbe = C.sOrange, zusatz = T.zEin2, zusatzFarbe = C.sOrange,
      akzent = C.orange }
  else
    kz.zelle = { titel = T.zelle, wert = v.zelle and (Z.zahl(v.zelle, 2) .. " V"),
      zusatz = v.zelleTief and (T.tief .. " " .. Z.zahl(v.zelleTief, 2) .. " V"), st = st.zelle, akzent = ak(Z, st.zelle) }
  end
  kz.mah = { titel = (L.klein and not komp) and T.mahK or T.mah, wert = v.mah and (Z.tsd(Z.zahl(v.mah, 0)) .. " mAh"), st = st.mah, akzent = ak(Z, st.mah),
    knopf = not komp, gr = (not komp) and (L.klasse == "L" and 24 or 22) or nil }   -- Wert über dem Knopf frei vom Titel
  local n = tonumber(w.fluege) or 0
  kz.nFl = n
  kz.zaehler = string.format("%.0f", n) .. " " .. (n == 1 and T.flug or T.fluege)
  if komp then
    local p = w.kp or {}
    kz.emp = { titel = T.empfang, wert = p.empWert, zusatz = p.empWert and p.empArt or nil, akzent = C.akzent }
    local lw = (v.volt and v.strom) and v.volt * v.strom or nil
    kz.leistung = { titel = T.leistung, wert = lw and (Z.tsd(string.format("%.0f", lw)) .. " W"), akzent = C.akzent }
    kz.fl = { titel = T.fluegeK, wert = string.format("%.0f", n),
      zusatz = w.akt and (w.akt.pause and T.pause or T.laeuft) or nil, akzent = C.akzent }
  end
  kz.ansage = v.ansage
  kz.ok = true
end

local function feld(w, L, Z, x, y, b, h, k)
  if not k then
    Z.kachel(L, x, y, b, h)
    return
  end
  -- Kompakt in kleinen Fenstern: passt die Zusatzzeile nicht neben den Titel und bliebe unten links neben ihr
  -- für den Wert zu wenig Platz, fällt sie weg (linie.lua legt sie sonst über den Wert, z. B. 472 × 210)
  if L.kompakt and k.zusatz and k.wert and not (k.knopf or k.links or k.balken or k.zusatzB) then
    local s = L.s
    local bz = Z.breite(L, k.zusatz, 10)
    if Z.breite(L, k.titel or "", 12) + bz + 30 * s > b and Z.breite(L, k.wert, 12) > b - 30 * s - min(bz, b * 0.5) then
      k.zusatz = nil
    end
  end
  -- Frei wählbarer Name (Flugphase, z. B. «Standard-Flugphase»): passt er auch in der kleinsten Schrift nicht in
  -- die Kachel, wird er hinten gekürzt, mit Punkt am Ende (wie main). Einmal je Name und Breite, danach aus w.kName.
  if k.name then
    local m = b - (L.kompakt and 22 or 28) * L.s
    local c = w.kName
    if not c or c.t ~= k.name or c.m ~= m then
      local t = k.name
      while #t > 2 and Z.breite(L, t, 1) > m do t = Z.kurz((t:gsub("%.$", "")), #t - 2) end
      c = { t = k.name, m = m, r = t }
      w.kName = c
    end
    k.wert = c.r
  end
  Z.feld(L, x, y, b, h, k)
end

-- Kompaktfenster 784 × 316: vier Ringe (y 41, 144 hoch), darunter zwei Reihen mit je vier Feldern
local function kompakt(w, L, Z, kz)
  local H, g, s = L.H, L.gp, L.s
  local y1, b1 = L.y0, L.spB
  for i = 1, 4 do Z.ring(L, Z.spalte(L, i), y1, b1, L.ringH, kz["r" .. i]) end
  local y2 = y1 + L.ringH + g
  local hf = (H - y2 - 2 * g) / 2
  local y3 = y2 + hf + g
  feld(w, L, Z, Z.spalte(L, 1), y2, b1, hf, kz.gov)
  feld(w, L, Z, Z.spalte(L, 2), y2, b1, hf, kz.zelle)
  local mx3 = Z.spalte(L, 3)
  feld(w, L, Z, mx3, y2, b1, hf, kz.mah)
  Z.ziel(w, "mah", mx3, y2, b1, hf)                      -- ganze Kachel antippbar: «Verbrauch auf 0?»
  feld(w, L, Z, Z.spalte(L, 4), y2, b1, hf, kz.bec)
  feld(w, L, Z, Z.spalte(L, 1), y3, b1, hf, kz.modus)
  feld(w, L, Z, Z.spalte(L, 2), y3, b1, hf, kz.emp)
  feld(w, L, Z, Z.spalte(L, 3), y3, b1, hf, kz.leistung)
  local fx = Z.spalte(L, 4)
  feld(w, L, Z, fx, y3, b1, hf, kz.fl)
  Z.ziel(w, "fluege", fx, y3, b1, hf)
  if kz.ansage then Z.ansagePunkt(fx + 14 * s, y3 + hf - 12 * s, 5 * s) end
end

-- Vollbild 800 × 480: Ringreihe (196 hoch) über 4 Spalten; darunter Spalte 1–2 Governor (144) und Zählertaste (40),
-- Spalten 3–4 vier Kacheln in zwei Reihen (92)
function S.zeichne(w, L, Z)
  local kz = w.kz
  if not kz or not kz.ok then return end                 -- erstes Bild: Inhalt kommt mit dem nächsten wakeup
  if L.kompakt then return kompakt(w, L, Z, kz) end
  local H, g, s, T = L.H, L.gp, L.s, w.T
  local y1, b1 = L.y0, L.spB
  for i = 1, 4 do Z.ring(L, Z.spalte(L, i), y1, b1, L.ringH, kz["r" .. i]) end
  local y2 = y1 + L.ringH + g
  local h2 = H - y2 - g
  local fh = max(floor(40 * s), L.tipp)
  local bl = 2 * b1 + g
  Z.govFeld(L, g, y2, bl, h2 - fh - g, kz.gov, T)
  local zy = H - g - fh
  Z.zaehler(w, L, g, zy, bl, fh, kz.zaehler, "fluege")
  if kz.ansage then Z.ansagePunkt(g + 22 * s, zy + fh / 2, 7 * s) end
  local hf = (h2 - g) / 2
  local x3, x4 = Z.spalte(L, 3), Z.spalte(L, 4)
  feld(w, L, Z, x3, y2, b1, hf, kz.modus)
  feld(w, L, Z, x4, y2, b1, hf, kz.bec)
  feld(w, L, Z, x3, y2 + hf + g, b1, hf, kz.zelle)
  local my = y2 + hf + g
  feld(w, L, Z, x4, my, b1, hf, kz.mah)
  -- Knopf «AUF 0» (Nebenknopf): fragt immer nach; die untere Hälfte der Kachel wirkt mit (Finger)
  local kb, kh = max(64 * s, 46), max(30 * s, 20)
  Z.knopf(w, L, "mah", x4 + 12 * s, my + hf - 6 * s - kh, kb, kh, T.nullen, Z.C.titel, false, 13, Z.C.weiss)
  Z.ziel(w, "mah", x4, my + hf * 0.45, b1 * 0.5, hf * 0.55)
end

return S
