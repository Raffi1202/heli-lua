-- Heli: Seite 3 «Flüge» nach der Linie (bis 1.20.0 Seite 2, fluege.lua). Links die Werte des gewählten Flugs
-- (2 Spalten, 4 Zeilen), rechts die Liste (neueste oben, der laufende oder pausierte Flug zuerst, mit Akzentrand,
-- Rollbalken), unten die Knopfreihe ZURÜCK, FLUG n LÖSCHEN und LISTE LÖSCHEN (mit Rückfrage); ohne gewählten Flug
-- steht in der Mitte der Hinweis. Nach dem Flug ist der beendete Flug gewählt (Entscheid 7 A, kern.lua flugEnde).
-- Ein Flug ist eine Liste: 1 Nr, 2 Dauer s, 3 mAh, 4 max. Drehzahl, 5 max. Strom, 6 max. Reglertemp., 7 tiefste
-- Zelle, 8 tiefste BEC-Spannung, 9 Akku % am Ende. Fehlende Werte sind nil: der Wert entfällt, die anderen rücken nach.
-- Alle Texte werden im wakeup vorbereitet (S.vorbereiten -> w.e3), paint zeichnet nur (Befehlsgrenze mit Kopfleiste).
local S = {}
local floor, max, min = math.floor, math.max, math.min

-- Beschriftung so weit kürzen (mit Punkt), bis sie in die Breite m passt (nur kleine Fenster, einzeilige Werte)
local function kuerzen(Z, L, t, gr, m)
  while #t > 4 and Z.breite(L, t, gr) > m do t = Z.kurz((t:gsub("%.$", "")), #t - 2) end
  return t
end

-- Lage der Teile (aus dem Raster, gleich in vorbereiten und zeichne)
local function lage(L)
  local W, H, g, s = L.W, L.H, L.gp, L.s
  local komp = L.kompakt
  local y0 = L.y0
  local kh = max(floor((komp and 32 or 40) * s), L.tipp)
  local h = H - y0 - kh - 2 * g
  local bl = (W - 3 * g) / 2
  local xl = 2 * g + bl
  local br = W - g - xl
  local yl = y0 + (komp and 49 or 51) * s
  local ys = yl + 4 * s
  local platz = y0 + h - 4 * s - ys
  local sicht = max(1, min(6, floor(platz / L.tipp)))   -- Zeilen sind antippbar: nie niedriger als L.tipp
  return y0, kh, h, bl, xl, br, yl, ys, platz, sicht
end

function S.vorbereiten(w, Z, L)
  local T = w.T
  local komp = L.kompakt
  local s = L.s
  local y0, kh, h, bl, xl, br, yl, ys, platz, sicht = lage(L)
  -- Einträge: der laufende oder pausierte Flug zuerst, dann die Liste, neueste oben
  local e = {}
  local a = w.akt
  if a and a.nr then
    e[1] = { a.nr, a.dauer, a.mah, a.rpm, a.a, a.t, a.z, a.bec, a.proz, laeuft = true, pause = a.pause }
  end
  for i = #w.liste, 1, -1 do e[#e + 1] = w.liste[i] end
  local sel = nil
  for _, r in ipairs(e) do if r[1] == w.wahl then sel = r end end
  if sel == nil then w.wahl = nil end
  local d = { n = #e, sicht = sicht }
  w.sicht, w.zeilenH = sicht, platz / sicht              -- für Drehrad und Rollen (kern.lua)
  w.oben = max(0, min(floor(tonumber(w.oben) or 0), max(0, #e - sicht)))
  -- links: Werte des gewählten Flugs
  if sel then
    local nr = string.format("%.0f", sel[1])
    local ft = sel.laeuft and (sel.pause and T.flugNP or T.flugNL) or T.flugN
    d.titel = string.format(ft, nr)
    local function f(x, dez, e2) return x and (Z.zahl(x, dez) .. e2) or nil end
    -- Reihenfolge der Linie: Dauer, Verbrauch, Höchstwerte, Tiefstwerte, Werte am Ende
    local D = {
      { T.dauer, Z.zeit(sel[2] or 0), 1 }, { T.dVerbrauch, sel[3] and Z.tsd(f(sel[3], 0, "")) .. " mAh", 2 },
      { T.dRpm, sel[4] and (Z.tsd(f(sel[4], 0, "")) .. " " .. T.uRpm), 3 }, { T.dStrom, f(sel[5], 0, " A"), 4 },
      { T.dTemp, f(sel[6], 0, " °C"), 5 }, { T.dZelle, f(sel[7], 2, " V"), 6 }, { T.dBec, f(sel[8], 1, " V"), 7 },
      { T.dAkku, f(sel[9], 0, " %"), 8 },
    }
    for i = #D, 2, -1 do if D[i][2] == nil then table.remove(D, i) end end   -- ohne Sensor: Wert entfällt, Rest rückt nach
    -- kleine Fenster: Beschriftung und Wert auf einer Zeile, lange Beschriftung als Kurztext bzw. gekürzt
    local oben = (komp and 32 or 36) * s
    local zh = (h - oben - 6 * s) / 4
    local bg, wg = komp and 10 or 12, komp and 17 or 22
    local eine = zh < Z.hoehe(L, bg) + Z.hoehe(L, wg) + 2
    if eine then
      local kurz = {}
      for t in (T.dKurz or ""):gmatch("[^|]+") do kurz[#kurz + 1] = t end
      local sb = bl / 2 - 18 * s
      for _, x in ipairs(D) do
        local vb = Z.breite(L, x[2], bg) + 4
        local m = sb - min(vb, sb * 0.6) - 6 * s
        if Z.breite(L, x[1], bg) > m then x[1] = kuerzen(Z, L, kurz[x[3]] or x[1], bg, m) end
      end
    end
    d.D, d.eine, d.zh, d.oben = D, eine, zh, oben
  else
    d.leer = #e > 0 and T.antippen or T.keineFluege
  end
  d.wahl = sel and sel[1] or nil
  d.loeschen = sel and string.format(T.flugLoeschen, string.format("%.0f", sel[1])) or nil
  -- rechts: Kopf und sichtbare Zeilen
  local hg = komp and 10 or 12
  local sp = { xl + 14 * s, xl + br * 0.40, xl + br * 0.72, xl + br - 14 * s - (#e > sicht and 6 * s or 0) }
  local kopf = { T.nr, T.dauer, T.dVerbrauch, T.dTemp }
  if Z.breite(L, kopf[3], hg) > sp[3] - sp[2] - 6 * s or Z.breite(L, kopf[4], hg) > sp[4] - sp[3] - 6 * s then
    kopf[3], kopf[4] = T.kVerbrauch, T.kTemp
  end
  d.kopf, d.sp = kopf, sp
  d.gesamt = string.format(T.gesamt, string.format("%.0f", tonumber(w.fluege) or 0))
  local z = {}
  for k = 1, sicht do
    local r = e[k + w.oben]
    if r == nil then break end
    local nr = string.format("%.0f", r[1])
    if r.laeuft then nr = nr .. " " .. (r.pause and T.pause or T.laeuft) end
    z[k] = { nr, Z.zeit(r[2] or 0), r[3] and Z.tsd(string.format("%.0f", r[3])), r[6] and (string.format("%.0f", r[6]) .. " °C"),
      laeuft = r.laeuft, nr = r[1] }
  end
  d.z = z
  w.e3 = d
end

function S.zeichne(w, L, Z)
  local d = w.e3
  if not d then return end                              -- erstes Bild: Texte kommen mit dem nächsten wakeup
  local C, W, H, g, s, T = Z.C, L.W, L.H, L.gp, L.s, w.T
  local komp = L.kompakt
  local y0, kh, h, bl, xl, br, yl, ys, platz, sicht = lage(L)
  Z.kachel(L, g, y0, bl, h)
  Z.kachel(L, xl, y0, br, h)
  local tg = komp and 14 or 17                         -- Feldtitel
  local ty = y0 + (komp and 17 or 18) * s
  -- links: Werte des gewählten Flugs (Beschriftung 12 grau, Wert 22; Kompakt 10 und 17)
  if d.D then
    Z.text(L, g + 12 * s, ty, d.titel, tg, C.weiss, LEFT, bl - 24 * s, true)
    local zh, oben = d.zh, d.oben
    local bg, wg = komp and 10 or 12, komp and 17 or 22
    local hb, hw = Z.hoehe(L, bg), Z.hoehe(L, wg)
    local sb = bl / 2 - 18 * s
    local pad = max(0, (zh - hb - hw - 2) / 2)
    for i, x in ipairs(d.D) do
      local cx = g + 12 * s + ((i - 1) % 2) * (bl / 2)
      local cy = y0 + oben + ((i - 1) // 2) * zh
      if d.eine then
        local vb = Z.wert(L, cx + sb, cy + zh / 2, x[2], bg, C.weiss, RIGHT, sb * 0.6, true) or 0
        Z.text(L, cx, cy + zh / 2, x[1], bg, C.titel, LEFT, sb - vb - 6 * s)
      else                                              -- Beschriftung und Wert als Paar in der Zeile, 2 px Abstand
        Z.text(L, cx, cy + pad + hb / 2, x[1], bg, C.titel, LEFT, sb)
        Z.wert(L, cx, cy + pad + hb + 2 + hw / 2, x[2], wg, C.weiss, LEFT, sb, true)
      end
    end
  else
    Z.text(L, g + bl / 2, y0 + h / 2, d.leer, 16, C.titel, CENTERED, bl - 20 * s)
  end
  Z.ziel(w, "abwahl", g, y0, bl, h)

  -- rechts: Liste
  Z.text(L, xl + 12 * s, ty, T.fluegeK, tg, C.weiss, LEFT, br * 0.5, true)
  Z.text(L, xl + br - 12 * s, ty, d.gesamt, komp and 11 or 13, C.titel, RIGHT, br * 0.4)
  local sp = d.sp
  local yk = y0 + (komp and 40 or 42) * s
  local hg = komp and 10 or 12
  for i = 1, 4 do Z.text(L, sp[i], yk, d.kopf[i], hg, C.titel, i == 1 and LEFT or RIGHT) end
  Z.rechteck(xl + 10 * s, yl, br - 20 * s, 1, C.linie)
  local rh = platz / sicht
  local n = d.n
  if n == 0 then
    Z.text(L, xl + br / 2, y0 + h / 2, T.keineFluege, 16, C.titel, CENTERED, br - 20 * s)
  end
  if n > sicht then                                     -- Rollbalken: es gibt mehr Flüge, als Platz haben
    local bh = platz - 4 * s
    local bx = xl + br - 7 * s
    Z.rechteck(bx, ys, max(2, floor(3 * s)), bh, C.spur)
    Z.rechteck(bx, ys + bh * w.oben / n, max(2, floor(3 * s)), max(4, bh * sicht / n), C.akzent)
  end
  local zg = komp and 14 or 17
  local rb = br - 12 * s - (n > sicht and 8 * s or 0)
  for k = 1, sicht do
    local r = d.z[k]
    if r == nil then break end
    local yy = ys + (k - 1) * rh
    local gewaehlt = r.nr == d.wahl
    local rx = xl + 6 * s
    if r.laeuft then                                     -- laufender Flug: Akzentrand 2 px
      Z.rund(rx, yy + 1, rb, rh - 2, 6 * s, C.akzent)
      Z.rund(rx + 2, yy + 3, rb - 4, rh - 6, 6 * s - 2, gewaehlt and C.wahl or C.kachel)
    elseif gewaehlt then
      Z.rund(rx, yy + 1, rb, rh - 2, 6 * s, C.wahl)
    end
    for i = 1, 4 do
      Z.wert(L, sp[i], yy + rh / 2, r[i], zg, C.weiss, i == 1 and LEFT or RIGHT, i == 1 and br * 0.3 or nil, gewaehlt)
    end
    Z.ziel(w, "flug", xl, yy, br, rh, r.nr)
  end

  -- Knopfreihe: Nebenknopf ZURÜCK, Löschen mit orangem Rand (ohne Ziel grau); ohne Wahl der Hinweis in der Mitte
  local kb, ky = (W - 4 * g) / 3, H - g - kh
  local kg = komp and 14 or 15
  Z.knopf(w, L, "seite1", g, ky, kb, kh, T.zurueck, C.titel, false, kg, C.weiss)
  if d.loeschen then
    Z.knopf(w, L, "loeschen", 2 * g + kb, ky, kb, kh, d.loeschen, C.orange, false, kg, C.weiss)
  elseif n > 0 then
    -- Hinweis passt nicht in die Mitte: Kurzfassung (Z.text verkleinert nur die Schrift, kürzt nicht)
    local tg = komp and 11 or 12
    local t = Z.breite(L, T.tipp, tg - 2) <= kb - 8 * s and T.tipp or T.tippK
    Z.text(L, 2 * g + kb + kb / 2, ky + kh / 2, t, tg, C.titel, CENTERED, kb - 8 * s)
  end
  local liste = n > 0
  Z.knopf(w, L, liste and "liste" or nil, 3 * g + 2 * kb, ky, kb, kh, T.listeLoeschen,
    liste and C.orange or C.rand, false, kg, liste and C.weiss or C.grau)
end

return S
