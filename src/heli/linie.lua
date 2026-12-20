-- linie.lua 1.0.0 (20.12.2026): gemeinsame Bausteine aller Luas nach dem Konzept «Ethos-Luas – einheitliche Linie».
-- Jedes Lua trägt eine WÖRTLICHE Kopie dieser Datei (wie kopf.lua). Hier stehen nur Dinge, die in allen Luas gleich
-- aussehen: Raster, Farben, Schrift, Kachel, Ring, Grossfeld, Balken, Pille, Knopf, Zählertaste, Rückfrage, «Kein
-- Wert», Zahl und Zeit. Was nur ein Lua braucht (Kopfzeile im Kompaktfenster, Texte der Rückfragen …), steht in dessen
-- zeichnen.lua, das diese Datei lädt und erweitert. Zeichnet nur, rechnet nichts aus.
--
-- Masse (Konzept Abschnitte 3 und 4) gelten bei Faktor 1. Vollbild 800 × 480: Faktor = kleiner von B/800 und H/480.
-- Kompaktfenster 784 × 316: Faktor = kleiner von B/784 und H/316 (kein Zusatzfaktor 0,72 mehr).
-- Schrift: Das Lua sucht für Grösse × 1,25 × Faktor die grösste Ethos-Schrift, die nicht höher ist.
local Z = {}
local floor, max, min = math.floor, math.max, math.min

Z.C = nil       -- Farben
local SCHRIFT   -- vorhandene Schriften mit gemessener Höhe, klein nach gross
local SF_F, SF_H = {}, {}   -- dasselbe flach (Schrift, Höhe je Stufe), spart Befehle im paint

-- Farben nach Ethos 26.2 (gemessen 30.11.2026), gleich in allen Luas. Zwei Tabellen mit denselben Schlüsseln:
--   bg = Seite, kachel = Kachel, rand/linie = Rand und Linie, weiss = Haupttext, titel/neben/gelb = Nebentext,
--   grau = kein Wert, spur/wahl = Fläche (leerer Balken, Zählertaste, Auswahl), blau/hblau/akzent = Akzent,
--   gruen/orange/rot = Flächen, sGruen/sOrange/sRot = farbige Schrift, titelAlarm = Titel einer Alarmkachel,
--   dunkel = Schrift auf Grün/Orange/Akzent, auf = Schrift auf Rot, aufOrange, grundHinweis/hinweisSchrift.
Z.hell = false
Z.gen = 1       -- Zähler der Designwechsel; Studio-Farben gelten für t.g == Z.gen
local function tabelle(hell)
  local R = lcd.RGB
  local gruen, orange, rot = R(139, 194, 24), R(238, 93, 0), R(230, 32, 24)
  local t
  if hell then
    local akzent, neben, flaeche, rand = R(238, 93, 0), R(115, 117, 115), R(205, 202, 205), R(164, 161, 164)
    t = {
      bg = R(238, 238, 246), kachel = R(213, 214, 213), rand = rand, linie = rand,
      weiss = R(90, 85, 90), titel = neben, grau = R(148, 145, 148), dunkelgrau = neben,
      spur = flaeche, gelb = neben, hblau = akzent, blau = akzent,
      orange = orange, rot = rot, gruen = gruen, akzent = akzent,
      dunkel = R(0, 0, 0), wahl = flaeche, auf = R(255, 255, 255), grundHinweis = flaeche,
      neben = neben, aufOrange = R(0, 0, 0), hinweisSchrift = R(154, 52, 18),
      sGruen = R(22, 101, 52), sOrange = R(154, 52, 18), sRot = R(153, 27, 27), titelAlarm = R(153, 27, 27),
      abdunkeln = R(90, 85, 90, 0.35),
    }
  else
    local akzent, neben, flaeche, rand = R(255, 178, 57), R(180, 178, 180), R(41, 48, 57), R(65, 76, 82)
    t = {
      bg = R(16, 16, 16), kachel = R(24, 32, 41), rand = rand, linie = rand,
      weiss = R(255, 255, 255), titel = neben, grau = R(148, 145, 148), dunkelgrau = neben,
      spur = flaeche, gelb = neben, hblau = akzent, blau = akzent,
      orange = orange, rot = rot, gruen = gruen, akzent = akzent,
      dunkel = R(0, 0, 0), wahl = flaeche, auf = R(0, 0, 0), grundHinweis = flaeche,
      neben = neben, aufOrange = R(0, 0, 0), hinweisSchrift = akzent,
      sGruen = gruen, sOrange = orange, sRot = rot, titelAlarm = R(255, 255, 255),
      abdunkeln = R(0, 0, 0, 0.6),
    }
  end
  t.panel, t.dim, t.text, t.aufRot = t.kachel, t.neben, t.weiss, t.auf   -- Namen, die kopf.lua erwartet
  return t
end
-- Z.CD = dunkle Tabelle, immer vorhanden (Studio-Plätze mit eigenem dunklem Hintergrund)
local function farben(hell)
  local t = tabelle(hell)
  if not Z.CD then Z.CD = tabelle(false) end
  if Z.C then for k, v in pairs(t) do Z.C[k] = v end else Z.C = t end   -- gleiche Tabelle behalten (Verweise bleiben)
end

-- Design setzen (true = hell). Gibt true zurück, wenn sich etwas geändert hat.
function Z.design(hell)
  hell = hell == true
  if Z.C and Z.hell == hell then return false end
  Z.hell = hell
  Z.gen = Z.gen + 1
  farben(hell)
  return true
end

-- Farbe {r, g, b} aus der Studio-Datei für das aktuelle Design, Ergebnis in t.c (gültig für t.g == Z.gen).
-- Nur im hellen Design: fast weiss oder grau wird Text R(24, 29, 36), sonst ab L >= 0,6 derselbe Farbton auf
-- L = 0,45 abgedunkelt. roh = true: unverändert. Nur im wakeup aufrufen, nie im paint.
function Z.studioFarbe(t, roh)
  local r, g, b = t[1], t[2], t[3]
  if Z.hell and not roh then
    local l = (0.299 * r + 0.587 * g + 0.114 * b) / 255
    if l >= 0.85 and max(r, g, b) - min(r, g, b) <= 24 then r, g, b = 24, 29, 36
    elseif l >= 0.6 then
      local k = 0.45 / l
      r, g, b = floor(r * k + 0.5), floor(g * k + 0.5), floor(b * k + 0.5)
    end
  end
  t.c, t.g = lcd.RGB(r, g, b), Z.gen
  return t.c
end

local function schriften()
  SCHRIFT = {}
  local kand = { FONT_XXS, FONT_XS, FONT_S, FONT_STD, FONT_L, FONT_XL, FONT_XXL }
  for i = 1, 7 do
    local f = kand[i]
    if f ~= nil then
      lcd.font(f)
      local _, h = lcd.getTextSize("0")
      local n = #SCHRIFT
      if n == 0 or h > SCHRIFT[n][2] then SCHRIFT[n + 1] = { f, h } SF_F[n + 1], SF_H[n + 1] = f, h end
    end
  end
end

-- Raster für eine Fenstergrösse (im Kern je Grösse einmal gerechnet und gemerkt).
--   Vollbild:  Rand/Abstand 6, Kopfleiste 0–44, Meldezeile y 50 (26 hoch, immer reserviert), Inhalt ab y 82,
--              4 Spalten, Ringreihe 196, darunter zwei Reihen (Kacheln 92 bzw. Grossfeld 144 + Zählertaste 40).
--   Kompakt:   Rand/Abstand 5, Leiste 0–36, Ringreihe y 41 (144 hoch), zwei Feldreihen zu 58.
-- Bei anderen Seitenverhältnissen füllen die unteren Reihen den Rest (Ringreihe bleibt fest).
function Z.layout(W, H)
  if not Z.C then farben(Z.hell) end
  if not SCHRIFT then schriften() end
  local kompakt = H < W * 0.5 or W < 400 or H < 250
  local s = kompakt and min(W / 784, H / 316) or min(W / 800, H / 480)
  local klasse = W >= 700 and "L" or (W >= 560 and "M" or "S")
  local L = { W = W, H = H, s = s, klasse = klasse, klein = klasse == "S", kompakt = kompakt }
  L.tipp = 32                                    -- Pixel: antippbare Flächen sind nie niedriger
  if kompakt then
    L.gp = max(2, floor(5 * s + 0.5))
    L.kh = floor(36 * s)                         -- Leiste
    L.y0 = L.kh + L.gp                           -- Ringreihe ab y 41
    L.ringH = floor(144 * s)
  else
    L.gp = max(3, floor(6 * s + 0.5))
    L.kh = floor(56 * s)                         -- nur für Studio-Ansichten (Plätze nie über dieser Linie)
    L.sb = floor(44 * s)                         -- Kopfleiste
    L.top = floor(50 * s)                        -- Oberkante der Meldezeile
    L.mh = floor(26 * s)                         -- Höhe der Meldezeile
    L.y0 = L.top + L.mh + L.gp                   -- Inhalt ab y 82
    L.ringH = floor(196 * s)
  end
  L.spB = (W - 5 * L.gp) / 4                     -- Spaltenbreite (192 bzw. 190)
  L.fi = {}
  return L
end

-- linke Kante der Spalte i (1 … 4)
function Z.spalte(L, i)
  return L.gp + (i - 1) * (L.spB + L.gp)
end

local function stufe(L, gr)
  local i = L.fi[gr]
  if i then return i end
  local ziel = gr * 1.25 * L.s + 0.5
  i = 1
  for k = 2, #SCHRIFT do
    if SCHRIFT[k][2] <= ziel then i = k end
  end
  L.fi[gr] = i
  return i
end
Z.stufe = stufe

-- Text mit senkrechter Mitte ym. ausr: LEFT / RIGHT / CENTERED. maxB: passt der Text nicht, wird die Schrift
-- kleiner. fett: zweimal mit 1 Pixel Versatz. Rückgabe: Breite, Höhe.
function Z.text(L, x, ym, t, gr, farbe, ausr, maxB, fett)
  if t == nil then return 0, 0 end
  if type(t) ~= "string" then t = tostring(t) end
  local i = L.fi[gr] or stufe(L, gr)
  local l = lcd
  l.font(SF_F[i])
  local b = l.getTextSize(t)
  if maxB then
    while b > maxB and i > 1 do
      i = i - 1
      l.font(SF_F[i])
      b = l.getTextSize(t)
    end
  end
  l.color(farbe)
  local h = SF_H[i]
  local y, a = floor(ym - h / 2), ausr or LEFT
  x = floor(x)
  l.drawText(x, y, t, a)
  if fett then l.drawText(x + 1, y, t, a) end
  return b, h
end

-- Schrifthöhe in Pixeln für eine Grösse
function Z.hoehe(L, gr) return SF_H[L.fi[gr] or stufe(L, gr)] end

-- Schrift für eine Grösse setzen (für Schleifen mit vielen kurzen Texten, z. B. Zellwerte); Rückgabe: Höhe
function Z.schrift(L, gr)
  local i = L.fi[gr] or stufe(L, gr)
  lcd.font(SF_F[i])
  return SF_H[i]
end

function Z.breite(L, t, gr)
  lcd.font(SF_F[L.fi[gr] or stufe(L, gr)])
  return (lcd.getTextSize(t))
end

function Z.rechteck(x, y, b, h, farbe)
  if b < 1 or h < 1 then return end
  local l = lcd
  l.color(farbe)
  l.drawFilledRectangle(floor(x), floor(y), floor(b + 0.5), floor(h + 0.5))
end

-- Rechteck mit runden Ecken (Ethos kennt keines: zwei Rechtecke und vier Kreise).
function Z.rund(x, y, b, h, r, farbe)
  x, y, b, h, r = floor(x), floor(y), floor(b), floor(h), floor(r)
  if b < 1 or h < 1 then return end
  local l = lcd
  l.color(farbe)
  if r * 2 + 1 > h then r = floor((h - 1) / 2) end
  if r * 2 + 1 > b then r = floor((b - 1) / 2) end
  local rect = l.drawFilledRectangle
  if r < 2 then
    rect(x, y, b, h)
    return
  end
  rect(x + r, y, b - 2 * r, h)
  rect(x, y + r, b, h - 2 * r)
  local k, xr, yr, x2, y2 = l.drawFilledCircle, x + r, y + r, x + b - r - 1, y + h - r - 1
  k(xr, yr, r)
  k(x2, yr, r)
  k(xr, y2, r)
  k(x2, y2, r)
end

-- Kachel und Feld: Radius 8, Rand 1 px; randFarbe gesetzt = Rahmen 3 px (Alarm, laufender Flug)
function Z.kachel(L, x, y, b, h, randFarbe)
  local s, C = L.s, Z.C
  Z.rund(x, y, b, h, 8 * s, randFarbe or C.rand)
  local d = randFarbe and max(2, floor(3 * s + 0.5)) or 1
  local l = lcd                                    -- Innenfläche: zwei Rechtecke, Ecken 2 Pixel abgeschrägt
  x, y, b, h = floor(x) + d, floor(y) + d, floor(b) - 2 * d, floor(h) - 2 * d
  if b < 5 or h < 5 then return end
  l.color(C.kachel)
  l.drawFilledRectangle(x + 2, y, b - 4, h)
  l.drawFilledRectangle(x, y + 2, b, h - 4)
end

-- Innenfläche einer Kachel mit Rand d: zwei Rechtecke, Ecken 2 Pixel abgeschrägt
function Z.innen(x, y, b, h, d, farbe)
  local l = lcd
  x, y, b, h = floor(x) + d, floor(y) + d, floor(b) - 2 * d, floor(h) - 2 * d
  if b < 5 or h < 5 then return end
  l.color(farbe)
  l.drawFilledRectangle(x + 2, y, b - 4, h)
  l.drawFilledRectangle(x, y + 2, b, h - 4)
end

-- Kreisbogen; Winkel in Grad, 0 = oben, im Uhrzeigersinn. Geht auch über 360 hinaus.
function Z.bogen(cx, cy, r1, r2, a0, a1, farbe)
  if a1 <= a0 then return end
  lcd.color(farbe)
  cx, cy, r1, r2 = floor(cx), floor(cy), floor(r1), floor(r2)
  if a0 >= 360 then a0, a1 = a0 - 360, a1 - 360 end
  if a1 > 360 then
    lcd.drawAnnulusSector(cx, cy, r1, r2, a0, 360)
    lcd.drawAnnulusSector(cx, cy, r1, r2, 0, a1 - 360)
  else
    lcd.drawAnnulusSector(cx, cy, r1, r2, a0, a1)
  end
end

-- Zahl mit dez Stellen: deutsch mit Komma, englisch mit Punkt (Z.punkt). nil bleibt nil.
function Z.zahl(x, dez)
  if x == nil then return nil end
  local t = string.format("%." .. (dez or 0) .. "f", x)
  if t == "-0" then t = "0" end
  if dez and dez > 0 then
    local a, b = t:match("^(-?%d+)%.(%d+)$")
    if a and not Z.punkt then t = a .. "," .. b end
  end
  return t
end

-- Tausendertrennung ab 10 000, deutsch mit Apostroph («12'400»), englisch ohne. nil bleibt nil.
function Z.tsd(t)
  if t == nil or Z.punkt then return t end
  local z = t:match("^-?(%d+)")
  if z and #z >= 5 then
    local n
    repeat t, n = t:gsub("^(-?%d+)(%d%d%d)", "%1'%2") until n == 0
  end
  return t
end

-- Sekunden als m:ss unter einer Stunde, h:mm:ss ab einer Stunde
function Z.zeit(sek)
  if sek == nil then return nil end
  local n = floor(sek)
  if n < 0 then n = 0 end
  if n >= 3600 then return string.format("%.0f:%02.0f:%02.0f", n // 3600, (n % 3600) // 60, n % 60) end
  return string.format("%.0f:%02.0f", n // 60, n % 60)
end

function Z.grund(L)
  lcd.color(Z.C.bg)
  lcd.drawFilledRectangle(0, 0, L.W, L.H)
end

-- «Kein Wert»: grauer Strich, Breite 70 % der Schrifthöhe (gr = Grösse)
function Z.strich(L, x, ym, gr, farbe, ausr)
  local b = floor(gr * 0.7 * L.s + 0.5)
  local d = max(2, floor(gr * 0.09 * L.s + 0.5))
  if ausr == CENTERED then x = x - b / 2 elseif ausr == RIGHT then x = x - b end
  Z.rechteck(x, ym - d / 2, b, d, farbe or Z.C.grau)
  return b
end

-- Text oder, wenn t nil ist, der Strich «Kein Wert». Jeder Messwert wird mit Z.wert gezeichnet.
-- Wert und Einheit stehen mit genau einem Leerzeichen im Text («96 km/h»). In den grossen Ethos-Schriften ist das
-- Leerzeichen aber kaum sichtbar; ab Grösse 20 werden Zahl und Einheit darum getrennt gezeichnet, mit einem
-- Abstand von 20 % der Schrifthöhe (sieht aus wie ein normales Leerzeichen).
function Z.wert(L, x, ym, t, gr, farbe, ausr, maxB, fett)
  if t == nil then return Z.strich(L, x, ym, gr, Z.C.grau, ausr) end
  local a, e
  if gr >= 20 then a, e = t:match("^(.-%S) (%S+)$") end
  if not a then return Z.text(L, x, ym, t, gr, farbe, ausr, maxB, fett) end
  local l = lcd
  local i = L.fi[gr] or stufe(L, gr)
  l.font(SF_F[i])
  local ba, be, lz = l.getTextSize(a), l.getTextSize(e), floor(SF_H[i] * 0.2)
  while maxB and ba + lz + be > maxB and i > 1 do
    i = i - 1
    l.font(SF_F[i])
    ba, be, lz = l.getTextSize(a), l.getTextSize(e), floor(SF_H[i] * 0.2)
  end
  local bt, h = ba + lz + be, SF_H[i]
  local x0 = floor(ausr == RIGHT and x - bt or (ausr == CENTERED and x - bt / 2 or x))
  local y = floor(ym - h / 2)
  l.color(farbe)
  l.drawText(x0, y, a, LEFT)
  l.drawText(x0 + ba + lz, y, e, LEFT)
  if fett then
    l.drawText(x0 + 1, y, a, LEFT)
    l.drawText(x0 + ba + lz + 1, y, e, LEFT)
  end
  return bt, h
end

local function stufenFarbe(st, sonst)
  if st == 2 then return Z.C.rot end
  if st == 1 then return Z.C.orange end
  return sonst
end
Z.stufenFarbe = stufenFarbe
local function stufenSchrift(st, sonst)
  if st == 2 then return Z.C.sRot end
  if st == 1 then return Z.C.sOrange end
  return sonst
end
Z.stufenSchrift = stufenSchrift

-- Balken: Spur grau, Füllung 2 px eingezogen (Vollbild 14 hoch, Kompakt 10 hoch, Radius 3)
function Z.balken(L, x, y, b, h, anteil, farbe)
  local s = L.s
  Z.rund(x, y, b, h, 3 * s, Z.C.spur)
  local f = max(0, min(1, anteil or 0))
  if f > 0 then Z.rund(x + 2, y + 2, max(2, (b - 4) * f), h - 4, 2 * s, farbe) end
end

-- Ring: Aussenradius 66 / Strich 12 (Kompakt 48 / 9), nie aus der Kachel gerechnet. Bogen 270°, beginnt unten
-- links. Titel mittig oben, Zahl 42 bzw. ab 4 Zeichen 34 (Kompakt 24 / 20), Einheit 9 darunter, Zusatzzeile mittig
-- unten. Streifen oben in der Zustandsfarbe (überwacht) bzw. in k.akzent. Ist der Platz für keine der zwei
-- Ringgrössen hoch oder breit genug (Studio-Ansicht), wird der Wert als Kachel gezeigt.
-- k = { titel, wert, einheit, anteil, farbe (Bogen), unten (Zusatz), untenFarbe, st, akzent }
function Z.ring(L, x, y, b, h, k)
  local C, s = Z.C, L.s
  local komp = L.kompakt
  local oben, unten = (komp and 24 or 32) * s, (komp and 22 or 28) * s
  local frei = h - oben - unten
  local ra, st = (komp and 48 or 66) * s, (komp and 9 or 12) * s
  if frei < ra * 1.71 or b < 2 * ra + 12 * s then
    ra, st = 48 * s, 9 * s                            -- kleinere der zwei Ringgrössen
    if frei < ra * 1.71 or b < 2 * ra + 12 * s then   -- auch die passt nicht: als Kachel zeigen
      local e = k.einheit
      return Z.feld(L, x, y, b, h, { titel = k.titel, wert = k.wert and ((e and e ~= "") and (k.wert .. " " .. e) or k.wert),
        zusatz = k.unten, zusatzFarbe = k.untenFarbe, st = k.st, akzent = k.akzent })
    end
  end
  local alarm = k.st == 2
  Z.kachel(L, x, y, b, h, alarm and C.rot or nil)
  Z.rechteck(x + 10 * s, y + 3 * s, b - 20 * s, max(2, floor((komp and 3 or 4) * s + 0.5)), stufenFarbe(k.st, k.akzent or C.akzent))
  local tg, zg = komp and 12 or 14, komp and 10 or 12
  Z.text(L, x + b / 2, y + (komp and 14 or 19) * s, k.titel, tg, alarm and C.titelAlarm or C.titel, CENTERED, b - 16 * s)
  local cx = x + b / 2
  local cy = y + oben + ra + (frei - ra * 1.71) / 2
  Z.bogen(cx, cy, ra - st, ra, 225, 495, C.spur)
  if k.anteil and k.anteil > 0 then Z.bogen(cx, cy, ra - st, ra, 225, 225 + min(1, k.anteil) * 270, k.farbe or C.gruen) end
  local lang = k.wert and #k.wert > 3                 -- ab 4 Zeichen die kleinere Stufe
  local gr
  if ra < 60 * s then gr = lang and 20 or 24 else gr = lang and 34 or 42 end
  local vy = cy - 4 * s
  local _, hw = Z.wert(L, cx, vy, k.wert, gr, stufenSchrift(k.st, C.weiss), CENTERED, 2 * (ra - st) - 6 * s, true)
  if k.einheit and k.einheit ~= "" then
    Z.text(L, cx, vy + max(hw or 0, 16 * s) / 2 + (komp and 7 or 9) * s, k.einheit, 9, C.titel, CENTERED, 2 * (ra - st) - 10 * s)
  end
  local zy = y + h - (komp and 12 or 16) * s
  if k.unten then
    Z.text(L, cx, zy, k.unten, zg, k.untenFarbe or C.titel, CENTERED, b - 16 * s)
  end
end

-- Kachel mit Wert (Vollbild: Titel 14 links oben, Wert 34 bzw. ab 8 Zeichen 28 rechts, Zusatzzeile 12 rechts unten;
-- Kompakt: Titel 12 links oben, Zusatzzeile 10 rechts oben, Wert 22 rechts unten). Balken links in der
-- Zustandsfarbe (überwacht) bzw. in k.akzent.
-- Grossfeld (k.gross): Wert 42 (Text, der nicht passt, 34), darunter wahlweise ein Balken (k.balken = Anteil),
-- Zusatzzeile rechts unten. Im Kompaktfenster wird das Grossfeld eine Kachel, der Balken steht dann links unten.
-- k.knopf: links unten bleibt Platz für einen Knopf (VERBRAUCHT mit AUF 0): Wert 28 höher, ohne Zusatzzeile.
-- k.zusatzB: höchste Breite der Zusatzzeile, wenn links unten etwas anderes steht (Zellenbalken).
-- k = { titel, wert, zusatz, zusatzFarbe, zusatzB, farbe (Wert), st, akzent, links, linksFarbe, gross, balken,
--       balkenFarbe, gr, knopf }
-- Wert neben dem Knopf: passt er auch in der kleinsten Schrift nicht, nur die Zahl ohne Einheit
-- (die Einheit kommt dann klein oben rechts in die Kachel). Rückgabe: Wert, abgetrennte Einheit oder nil
local function ohneEinheit(t, mb)
  if not t then return t end
  lcd.font(SF_F[1])
  if lcd.getTextSize(t) + 4 > mb then
    local a, e = t:match("^(.-%S) (%S+)$")
    if a then return a, e end
  end
  return t
end

function Z.feld(L, x, y, b, h, k)
  local C, s = Z.C, L.s
  local komp = L.kompakt
  local alarm = k.st == 2
  Z.kachel(L, x, y, b, h, alarm and C.rot or nil)
  local bf = stufenFarbe(k.st, k.akzent or C.akzent)
  local wf = stufenSchrift(k.st, k.farbe or C.weiss)
  local tf = alarm and C.titelAlarm or C.titel
  if komp then
    Z.rechteck(x + 3 * s, y + 8 * s, max(2, floor(3 * s + 0.5)), h - 16 * s, bf)
    -- Zusatzzeile oben rechts; passt sie nicht neben den Titel (kleine Fenster), unten links, wenn dort frei, sonst weg
    local zb, unten = 0, false
    local kb = k.balken and b * 0.40
    if k.zusatz then
      local bz = Z.breite(L, k.zusatz, 10)
      if Z.breite(L, k.titel or "", 12) + bz + 30 * s <= b then
        zb = Z.text(L, x + b - 10 * s, y + 12 * s, k.zusatz, 10, k.zusatzFarbe or C.titel, RIGHT, b * 0.5)
      elseif not (kb or k.knopf or k.links or k.zusatzB) then unten = true end
    end
    local kw, ke = k.wert, nil
    if k.knopf then
      kw, ke = ohneEinheit(k.wert, b - max(54 * s, 46) - 22 * s)
      if ke then zb = Z.text(L, x + b - 10 * s, y + 12 * s, ke, 10, C.titel, RIGHT) end
    end
    Z.text(L, x + 12 * s, y + 13 * s, k.titel, 12, tf, LEFT, b - 24 * s - zb)
    if kb then
      local bh = max(6, floor(10 * s))
      Z.balken(L, x + 12 * s, y + h - 10 * s - bh, kb, bh, k.balken, stufenFarbe(k.st, k.balkenFarbe or C.akzent))
    end
    local frei = b - 22 * s
    if kb then frei = b - kb - 30 * s elseif k.knopf then frei = b - max(54 * s, 46) - 22 * s
    elseif k.zusatzB then frei = b - 22 * s - (b * 0.4) end
    if unten then
      local zw = Z.text(L, x + 12 * s, y + h - 12 * s, k.zusatz, 10, k.zusatzFarbe or C.titel, LEFT, b * 0.5)
      frei = b - 30 * s - zw
    end
    Z.wert(L, x + b - 10 * s, y + h - 19 * s, kw, k.gr or 22, wf, RIGHT, frei, true)
    if k.links and not kb then Z.text(L, x + 12 * s, y + h - 12 * s, k.links, 10, k.linksFarbe or C.titel, LEFT, b * 0.45) end
    return
  end
  Z.rechteck(x + 4 * s, y + 10 * s, max(2, floor(4 * s + 0.5)), h - 20 * s, bf)
  local kw, ke = k.wert, nil
  if k.knopf and L.klein then kw, ke = ohneEinheit(k.wert, b - max(64 * s, 46) - 28 * s) end
  local eb = ke and Z.text(L, x + b - 12 * s, y + 19 * s, ke, 12, C.titel, RIGHT) or 0
  Z.text(L, x + 16 * s, y + 19 * s, k.titel, 14, tf, LEFT, b - 28 * s - (eb > 0 and eb + 6 * s or 0))
  local zy = y + h - 14 * s
  if k.gross then
    Z.wert(L, x + b - 12 * s, y + (k.balken and 0.47 or 0.52) * h, k.wert, k.gr or 42, wf, RIGHT, b - 28 * s, true)
    if k.balken then
      local bh = max(6, floor(14 * s))
      Z.balken(L, x + 16 * s, y + 0.667 * h, b - 28 * s, bh, k.balken, stufenFarbe(k.st, k.balkenFarbe or C.akzent))
    end
  elseif k.knopf then
    if L.klein then                                     -- kleines Vollbild: Wert rechts neben dem Knopf (unten)
      Z.wert(L, x + b - 12 * s, y + h - 6 * s - max(30 * s, 20) / 2, kw, k.gr or 28, wf, RIGHT, b - max(64 * s, 46) - 28 * s, true)
    else
      Z.wert(L, x + b - 12 * s, y + 41 * s, k.wert, k.gr or 28, wf, RIGHT, b - 28 * s, true)
    end
    return
  else
    local gr = k.gr or ((k.wert and #k.wert >= 8) and 28 or 34)
    Z.wert(L, x + b - 12 * s, y + 0.55 * h, k.wert, gr, wf, RIGHT, b - 28 * s, true)
  end
  if k.zusatz then
    Z.text(L, x + b - 12 * s, zy, k.zusatz, 12, k.zusatzFarbe or C.titel, RIGHT, k.zusatzB or (k.links and b * 0.5) or (b - 28 * s))
  end
  if k.links then Z.text(L, x + 16 * s, zy, k.links, 12, k.linksFarbe or C.titel, LEFT, b * 0.45) end
end

-- Antippbare Fläche merken (beim Zeichnen); der Kern prüft damit die Berührungen.
function Z.ziel(w, id, x, y, b, h, arg)
  local n = (w.nZiele or 0) + 1
  w.nZiele = n
  local z = w.ziele[n] or {}
  z.id, z.x, z.y, z.b, z.h, z.arg = id, x, y, b, h, arg
  w.ziele[n] = z
end

-- Knopf: Radius 8, Rand 2. voll = gefüllt (Hauptknopf grün mit schwarzer Schrift), sonst Rand in farbe
-- (Nebenknopf grau mit weisser Schrift, Löschen orange). Meldet seine Fläche als Ziel.
function Z.knopf(w, L, id, x, y, b, h, t, farbe, voll, gr, textFarbe, arg)
  local C, s = Z.C, L.s
  local r = 8 * s
  Z.rund(x, y, b, h, r, farbe)
  if not voll then
    local d = max(2, floor(2 * s + 0.5))
    Z.rund(x + d, y + d, b - 2 * d, h - 2 * d, r - d, C.kachel)
  end
  Z.text(L, x + b / 2, y + h / 2, t, gr or 15, voll and (farbe == C.rot and C.auf or C.dunkel) or (textFarbe or C.weiss), CENTERED, b - 10 * s, true)
  if id then Z.ziel(w, id, x, y, b, h, arg) end
end

-- Zählertaste (Flüge, Läufe): Fläche in der Spurfarbe, Text 16 fett, antippbar
function Z.zaehler(w, L, x, y, b, h, t, id)
  Z.rund(x, y, b, h, 8 * L.s, Z.C.spur)
  Z.text(L, x + b / 2, y + h / 2, t, 16, Z.C.weiss, CENTERED, b - 12 * L.s, true)
  if id then Z.ziel(w, id, x, y, b, h) end
end

-- Pille: ganz rund, voll = gefüllt (Schrift schwarz, auf Rot nach Design), sonst Rand 2 px mit Schrift in der Farbe
function Z.pille(L, x, y, b, h, t, farbe, voll, gr, tf)
  local C = Z.C
  Z.rund(x, y, b, h, h / 2, farbe)
  if not voll then Z.rund(x + 2, y + 2, b - 4, h - 4, h / 2 - 2, C.kachel) end
  Z.text(L, x + b / 2, y + h / 2, t, gr, voll and (farbe == C.rot and C.auf or C.dunkel) or tf or farbe, CENTERED, b - h * 0.3)
end

-- Text auf n Bytes kürzen (UTF-8 bleibt ganz), mit Punkt
function Z.kurz(t, n)
  if type(t) ~= "string" or #t <= n then return t end
  local i = n
  while i > 0 and t:byte(i + 1) and t:byte(i + 1) >= 128 and t:byte(i + 1) < 192 do i = i - 1 end
  local k = t:sub(1, i):gsub("[%s%-%.]+$", "")
  return k .. "."
end

-- Rückfrage: 460 × 200 (mindestens 400 breit), Radius 14, Rand 2 in Akzent, Titel 26, Text 15, Knöpfe 46 hoch.
-- Links Nein bzw. Abbrechen (Nebenknopf), rechts Ja (Hauptknopf grün). Hintergrund abgedunkelt. Solange sie offen
-- ist, wirken nur ihre Knöpfe (Ziel «aussen» über alles).
function Z.rueckfrage(w, L, titel, zeile, tNein, idNein, tJa, idJa, argJa)
  local C, s, W, H = Z.C, L.s, L.W, L.H
  lcd.color(C.abdunkeln)
  lcd.drawFilledRectangle(0, 0, W, H)
  local b, h = min(W - 16, max(460 * s, 400)), min(H - 8, max(200 * s, 140))
  local x, y = (W - b) / 2, (H - h) / 2
  Z.rund(x, y, b, h, 14 * s, C.akzent)
  Z.rund(x + 2, y + 2, b - 4, h - 4, 14 * s - 2, C.bg)
  Z.text(L, W / 2, y + 44 * s, titel, 26, C.weiss, CENTERED, b - 30 * s, true)
  Z.text(L, W / 2, y + 84 * s, zeile, 15, C.titel, CENTERED, b - 30 * s)
  local kb, kh = (b - 66 * s) / 2, max(46 * s, L.tipp)
  local ky = y + h - kh - 20 * s
  Z.ziel(w, "aussen", 0, 0, W, H)
  Z.knopf(w, L, idNein, x + 22 * s, ky, kb, kh, tNein, C.titel, false, 15, C.weiss)
  Z.knopf(w, L, idJa, x + 44 * s + kb, ky, kb, kh, tJa, C.gruen, true, 15, nil, argJa)
end

return Z
