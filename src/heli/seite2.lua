-- Heli: Seite 2 «Elektrik» nach der Linie. Oben die Akkus (je Akku eine Spalte: Flugakku mit Zellen, BEC), unten
-- der Empfang (VFR, RSSI; nur Zeilen mit Sensor). Keine neuen Sensorfelder: alles kommt aus w.v (Zellen aus dem
-- Zellensensor in w.zn). Vollbild: Akku-Zone y 82 bis 322, Empfang y 328 bis 474. Kompaktfenster: Akku-Zone y 41
-- bis 191, Empfang y 196 bis 311. Texte und Farben werden im wakeup vorbereitet (S.vorbereiten), paint zeichnet nur.
local S = {}
local floor, max, min = math.floor, math.max, math.min

-- Leer und voll einer Zelle je Akkutyp (LiPo, LiHV, Li-Ion) für die Höhe der Zellenbalken
local LEER_VOLL = { { 3.3, 4.2 }, { 3.3, 4.35 }, { 2.8, 4.2 } }

local function hoechst(a, b)
  if a and b then return max(a, b) end
  return a or b
end

function S.vorbereiten(w, Z, L)
  local v, c, T, C, st = w.v, w.cfg, w.T, Z.C, w.v.st
  local lv = LEER_VOLL[c.akkutyp] or LEER_VOLL[1]
  local sp = {}
  -- Flugakku: ein Balken je Zelle (Zellensensor), sonst ein waagrechter Balken mit Akku %
  local n = v.zellen
  local k = { titel = T.akku .. ((n and n > 0) and (" " .. string.format("%.0f", n) .. "S") or ""),
    u = v.volt and (Z.zahl(v.volt, 1) .. " V"), st = hoechst(st.proz, st.zelle),
    rechts = v.zelleTief and (T.tief .. " " .. Z.zahl(v.zelleTief, 2) .. " V") or nil }
  local zn = w.zn
  local nz = zn and zn.n or 0
  if v.tele and nz > 0 then
    local z, lo, hi = {}, nil, nil
    local gw, ga = w.zO, w.zG                            -- Schwellen des Zellen-Alarms (nur wenn er an ist)
    for i = 1, nz do
      local x = zn[i] or 0
      local f, sf = C.gruen, C.weiss
      if ga and x < ga then f, sf = C.rot, C.sRot elseif gw and x < gw then f, sf = C.orange, C.sOrange end
      z[i] = { Z.zahl(x, 2), max(0, min(1, (x - lv[1]) / (lv[2] - lv[1]))), f, sf }
      if lo == nil or x < lo then lo = x end
      if hi == nil or x > hi then hi = x end
    end
    k.zellen = z
    if lo and hi and nz > 1 then k.links = "Δ " .. Z.zahl(hi - lo, 2) .. " V" end
  else
    k.anteil = v.proz and v.proz / 100
    k.proz = v.proz and (string.format("%.0f", v.proz) .. " %")
    k.farbe = Z.stufenFarbe(st.proz, C.gruen)
    if v.zellenFehlt then k.links, k.linksFarbe = T.zEin .. " " .. T.zEin2, C.sOrange end
  end
  sp[1] = k
  -- BEC bzw. Empfängerspannung (Balken wie früher: 8,4 V = voll)
  if c.qBec or v.bec then
    sp[2] = { titel = T.bec, u = v.bec and (Z.zahl(v.bec, 1) .. " V"), st = st.bec,
      anteil = v.bec and max(0, min(1, v.bec / 8.4)), farbe = Z.stufenFarbe(st.bec, C.gruen),
      rechts = v.becTief and (T.tief .. " " .. Z.zahl(v.becTief, 1) .. " V") or nil }
  end
  -- Empfang: VFR (gewählt oder selbst gefunden) vor RSSI; nur Zeilen mit Sensor. Heli überwacht den Empfang nicht.
  local p = w.kp or { v = {} }
  local z = {}
  if (w.rssiNm == "VFR" and c.qRssi) or w.qVfr then
    local x = p.v.vfr
    z[#z + 1] = { "VFR", x and (string.format("%.0f", x) .. " %"), x and max(0, min(1, x / 100)), C.gruen }
  end
  if c.qRssi and w.rssiNm ~= "VFR" then
    local x = v.rssi
    local e = w.rssiEh or "dB"
    z[#z + 1] = { "RSSI", x and (string.format("%.0f", x) .. " " .. e),
      x and max(0, min(1, (x < 0 and x + 120 or x) / 100)), C.gruen }
  end
  w.e2 = { sp = sp, z = z }
end

-- eine Akku-Spalte zeichnen
local function spalte(L, Z, x, y, b, h, k)
  local C, s = Z.C, L.s
  local komp = L.kompakt
  Z.kachel(L, x, y, b, h, k.st == 2 and C.rot or nil)
  local ty = y + (komp and 15 or 20) * s
  local ub = Z.wert(L, x + b - 12 * s, ty, k.u, komp and 22 or 34, Z.stufenSchrift(k.st, C.weiss), RIGHT, b * 0.55, true) or 0
  Z.text(L, x + 12 * s, ty, k.titel, komp and 12 or 14, k.st == 2 and C.titelAlarm or C.titel, LEFT, b - 30 * s - ub)
  local fy = y + h - (komp and 11 or 18) * s
  if k.links then Z.text(L, x + 12 * s, fy, k.links, komp and 10 or 13, k.linksFarbe or C.titel, LEFT, b * 0.48) end
  if k.rechts then Z.text(L, x + b - 12 * s, fy, k.rechts, komp and 10 or 13, C.titel, RIGHT, b * 0.48) end
  local oben = y + (komp and 30 or 44) * s
  local unten = fy - (komp and 10 or 16) * s
  local z = k.zellen
  if z then
    local n = #z
    local reihen = n >= 7 and 2 or 1
    local je = (n + reihen - 1) // reihen
    local fb = (b - 24 * s) / je
    local vg = komp and 12 or 15                           -- Schrift der Zellwerte; schmale Spalten eine Stufe kleiner
    if fb < 40 * s then vg = komp and 10 or 12 end
    local vh = Z.hoehe(L, vg)
    local rh = (unten - oben) / reihen
    local bh = floor(min(rh - vh - 6 * s, ((reihen == 2) and (komp and 30 or 40) or (komp and 70 or 120)) * s))
    local bb = floor(min(44 * s, fb * 0.62))
    local l = lcd
    local rect, text = l.drawFilledRectangle, l.drawText
    Z.schrift(L, vg)
    local spur = C.spur
    local x0 = x + 12 * s + fb / 2 - bb / 2
    local dy = (rh - bh - vh - 4 * s) / 2
    local tyz = floor(bh + 3 * s)
    for i = 1, n do
      local r = (i - 1) // je
      local j = i - 1 - r * je
      local bx = floor(x0 + fb * j)
      local by = floor(oben + r * rh + dy)
      local e = z[i]
      l.color(spur)
      rect(bx, by, bb, bh)
      local fh = floor((bh - 4) * e[2])
      if fh > 0 then
        l.color(e[3])
        rect(bx + 2, by + bh - 2 - fh, bb - 4, fh)
      end
      l.color(e[4])
      text(bx + bb // 2, by + tyz, e[1], CENTERED)
    end
  else
    -- ohne Zellensensor: ein waagrechter Balken für den ganzen Akku (34 hoch) mit % darunter
    local bh = (komp and 22 or 34) * s
    local my = (oben + unten) / 2
    local py = k.proz and (komp and 10 or 14) * s or 0
    Z.balken(L, x + 12 * s, my - bh / 2 - py, b - 24 * s, bh, k.anteil, k.farbe)
    if k.proz then Z.text(L, x + b / 2, my + bh / 2 + 4 * s, k.proz, komp and 14 or 18, C.weiss, CENTERED, b - 24 * s, true) end
  end
end

function S.zeichne(w, L, Z)
  local C, W, H, g, s, T = Z.C, L.W, L.H, L.gp, L.s, w.T
  local komp = L.kompakt
  local e = w.e2
  local y0 = L.y0
  local hA = floor((komp and 150 or 240) * s)
  local yE = y0 + hA + g
  local hE = H - g - yE
  if not e then
    Z.kachel(L, g, y0, W - 2 * g, hA)
    Z.kachel(L, g, yE, W - 2 * g, hE)
    return
  end
  -- Akkus
  local n = #e.sp
  local b = (W - (n + 1) * g) / n
  for i = 1, n do spalte(L, Z, g + (i - 1) * (b + g), y0, b, hA, e.sp[i]) end
  -- Empfang
  local bE = W - 2 * g
  Z.kachel(L, g, yE, bE, hE)
  Z.text(L, g + 12 * s, yE + (komp and 13 or 17) * s, T.empfang, komp and 12 or 14, C.titel, LEFT, bE * 0.5)
  local z = e.z
  if #z == 0 then
    Z.strich(L, g + bE / 2, yE + hE / 2, 22, C.grau, CENTERED)
    return
  end
  local r0 = yE + (komp and 36 or 48) * s
  local rs = min((komp and 26 or 32) * s, (yE + hE - 10 * s - r0) / max(1, #z - 1))
  local lg, vg = komp and 10 or 13, komp and 13 or 16
  local lx = g + 12 * s
  local nb, vb = 0, 0
  for _, r in ipairs(z) do
    nb = max(nb, Z.breite(L, r[1], lg))
    if r[2] then vb = max(vb, Z.breite(L, r[2], vg) + 4) end
  end
  local bx = lx + max(nb + 10 * s, (komp and 78 or 98) * s)
  local rechts = g + bE - 12 * s
  local bl = min(bE * 0.42, rechts - vb - 16 * s - bx)
  local wx = bx + bl + 10 * s + vb
  local bh = max(6, floor((komp and 10 or 14) * s))
  for i, r in ipairs(z) do
    local ym = r0 + (i - 1) * rs
    Z.text(L, lx, ym, r[1], lg, C.titel, LEFT, bx - lx - 6 * s)
    if bl > 8 then Z.balken(L, bx, ym - bh / 2, bl, bh, r[3], r[4]) end
    Z.wert(L, wx, ym, r[2], vg, C.weiss, RIGHT, vb + 4, true)
  end
end

return S
