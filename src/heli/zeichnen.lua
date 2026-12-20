-- Heli: Zeichen-Baukasten. Die gemeinsamen Bausteine der Linie (Raster, Farben, Ring, Kachel, Feld, Balken, Pille,
-- Knopf, Zählertaste, Rückfrage …) kommen aus linie.lua; hier steht nur, was Heli allein braucht: Kompaktleiste,
-- Pille SCHARF/SICHER und Governor-Kachel (Entscheid 9 A), Studio-«!», Ansage-Punkt und die Texte der Rückfragen.
-- Zeichnet nur, rechnet nichts aus.
local f, e = loadfile("linie.lua")
if not f then error(e, 0) end
local Z = f()
local floor, max, min = math.floor, math.max, math.min

local ZUSTAND_FARBE = { ok = "gruen", warnung = "orange", alarm = "rot" }

-- Pille SCHARF/SICHER wie im Kopf (Entscheid 9 A): SCHARF in Akzent gefüllt, SICHER mit grünem Rand
function Z.motorPille(L, x, y, b, h, scharf, T, gr)
  local C = Z.C
  if scharf then Z.pille(L, x, y, b, h, T.scharf, C.akzent, true, gr)
  else Z.pille(L, x, y, b, h, T.sicher, C.gruen, false, gr, C.sGruen) end
end

-- Governor-Kachel im Vollbild (Spalten 1–2): Titel links oben, rechts oben die Pille SCHARF/SICHER (92 × 28),
-- Zustand gross (42) rechts in der Farbe des Governors, darunter rechts «Kopf 1840 U/min». Balken links in der
-- Farbe des Governors (ohne Governor in Akzent). k = { titel, wert, farbe, akzent, zusatz, scharf, st }
function Z.govFeld(L, x, y, b, h, k, T)
  local C, s = Z.C, L.s
  local alarm = k.st == 2
  Z.kachel(L, x, y, b, h, alarm and C.rot or nil)
  Z.rechteck(x + 4 * s, y + 10 * s, max(2, floor(4 * s + 0.5)), h - 20 * s, alarm and C.rot or (k.akzent or C.akzent))
  local pb = 0
  if k.scharf ~= nil then
    local t = k.scharf and T.scharf or T.sicher
    local ph = max(18, floor(28 * s))
    pb = max(92 * s, Z.breite(L, t, 15) + ph * 0.8)
    Z.motorPille(L, x + b - 12 * s - pb, y + 8 * s, pb, ph, k.scharf, T, 15)
  end
  Z.text(L, x + 16 * s, y + 19 * s, k.titel, 14, alarm and C.titelAlarm or C.titel, LEFT, b - 40 * s - pb)
  Z.wert(L, x + b - 12 * s, y + 0.535 * h, k.wert, 42, k.farbe or C.weiss, RIGHT, b - 28 * s, true)
  if k.zusatz then Z.text(L, x + b - 12 * s, y + h - 14 * s, k.zusatz, 12, k.zusatzFarbe or C.titel, RIGHT, b - 28 * s) end
end

-- Ansage-Punkt (Drehzahlansage aktiv): kleiner Kreis in Akzent
function Z.ansagePunkt(x, ym, r)
  lcd.color(Z.C.akzent)
  lcd.drawFilledCircle(floor(x), floor(ym), max(2, floor(r)))
end

-- Kompaktleiste nach der Linie (784 × 316): y 0–36, links die Flugzeit, dann die Pillen (26 hoch, Zustand mindestens
-- 90 breit, blinkt bei Alarm), Motor SCHARF/SICHER, Flugphase; rechts der Empfang («VFR 97 %», sonst «RSSI 80 dB»).
-- Eine Warnung, ein Alarm oder ein Hinweis ersetzt die Pillen durch eine breite Pille mit dem Grund. Kein
-- Seitenzähler (blättern mit Wischen und Drehrad). p = Werte der Kopfleiste (w.kp, im wakeup vorbereitet).
function Z.leiste(p, L)
  local C, s, W, T, v = Z.C, L.s, L.W, p.T, p.v
  local sb = L.kh
  Z.rechteck(0, 0, W, sb, C.kachel)
  local x = 8 * s
  local zt = Z.zeit(p.kopfZeit or 0)
  Z.text(L, x, sb / 2, zt, 18, C.weiss, LEFT, nil, true)
  x = x + Z.breite(L, zt, 18) + 12 * s
  local rt = p.empT
  local rb = 0
  if rt then
    rb = Z.breite(L, rt, 15)
    Z.text(L, W - 8 * s, sb / 2, rt, 15, C.weiss, RIGHT)
  end
  local rest = W - 8 * s - rb - 12 * s
  local ph = max(18, floor(26 * s))
  local py = floor((sb - ph) / 2)
  local gr = ph * 0.92 / (1.25 * s)
  local mt, mf, tf
  if (p.nAktiv or 0) > 0 and p.meldText then
    mt, mf, tf = p.meldText, p.stufe == 2 and C.rot or C.orange, p.stufe == 2 and C.auf or C.dunkel
  elseif p.hinweis then
    mt, mf, tf = p.hinweis, C.akzent, C.dunkel
  end
  if mt and rest - x > 40 then
    Z.rund(x, py, rest - x, ph, ph / 2, mf)
    Z.text(L, x + (rest - x) / 2, sb / 2, mt, 16, tf, CENTERED, rest - x - 12 * s)
    return
  end
  local ab = max(4, floor(6 * s))
  local function pille(t, fb, voll, mind, tf2)
    local b = max(mind or 0, Z.breite(L, t, gr) + ph * 0.8)
    if x + b > rest then b = rest - x end
    if b < ph * 1.5 then return end
    Z.pille(L, x, py, b, ph, t, fb, voll, gr, tf2)
    x = x + b + ab
  end
  pille(T[p.zustand] or "", C[ZUSTAND_FARBE[p.zustand] or "grau"], not (p.stufe == 2 and p.blink), 90 * s)
  if v.motor == "laeuft" then pille(T.motorLaeuft, C.akzent, true, 90 * s)
  elseif v.motor == "aus" then pille(T.motorAus, C.gruen, false, 90 * s, C.sGruen) end
  if p.phaseAnz then pille(Z.kurz(p.phaseAnz, L.klasse == "L" and 18 or 10), C.akzent, false, nil, C.akzent) end
end

-- Studio-Hinweis vorbei: orangener Punkt mit «!» rechts in der Meldezeile (Vollbild) bzw. rechts in der Leiste
-- (Kompaktfenster), bis zum nächsten Modellwechsel. Steht ein Text in der Zeile, kein Punkt.
function Z.ausruf(w, p, L)
  if not w.sAusruf or (p and (p.hinweis or (p.nAktiv or 0) > 0)) then return end
  local r = 9
  local W = L.W
  local ym = L.kompakt and max(r + 2, floor(L.kh / 2)) or floor(L.top + L.mh / 2)
  local x = L.kompakt and (W - r - 3) or (W - L.gp - r - 6)
  lcd.color(Z.C.orange)
  lcd.drawFilledCircle(floor(x), ym, r)
  Z.text(L, x, ym, "!", 14, Z.C.dunkel, CENTERED, nil, true)
end

-- Rückfragen: Titel, Ja, Nein (je deutsch, englisch); die Zeile «Dieser Flug: …» kommt vom Kern (w.dlgZeile)
local DIALOG = {
  flug = { "Flug beendet?", "Flight finished?", "JA, BEENDET", "YES, FINISHED", "NEIN, NUR PAUSE", "NO, JUST PAUSE" },
  mah = { "Verbrauch auf 0 mAh setzen?", "Reset used capacity to 0 mAh?", "JA, AUF 0", "YES, RESET", "NEIN", "NO" },
  liste = { "Alle Flüge aus der Liste löschen?", "Clear all flights from the list?", "JA, LÖSCHEN", "YES, CLEAR", "NEIN", "NO" },
  loeschen = { "Flug %s löschen?", "Delete flight %s?", "JA, LÖSCHEN", "YES, DELETE", "NEIN", "NO" },
}

-- Rückfrage nach der Linie (Z.rueckfrage): links Nein, rechts Ja. de = deutsch.
function Z.dialog(w, L, de)
  local d = DIALOG[w.dialog]
  if d == nil then
    w.dialog = nil
    return
  end
  local o = de and 0 or 1
  local titel = d[1 + o]
  if w.dialog == "loeschen" then titel = string.format(titel, string.format("%.0f", tonumber(w.wahl) or 0)) end
  Z.rueckfrage(w, L, titel, w.dialog == "flug" and w.dlgZeile or nil, d[5 + o], "dlgNein", d[3 + o], "dlgJa")
end

return Z
