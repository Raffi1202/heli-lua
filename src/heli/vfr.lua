-- VFR-Quelle selbst suchen (Vorlage Jet 0.11.0, 30.11.2026) für Luas ohne gespeicherte VFR-Quelle.
-- Andere Luas übernehmen diese Datei WÖRTLICH. Die Quelle wird nicht gespeichert (Widget-Speicher und FORMAT bleiben),
-- sondern je Modell im wakeup gesucht: Sensorliste in Schritten zu 10 Sensoren (Befehlsgrenze), zuerst VFR (0xF010),
-- sonst RX VFR (0xF011). Nichts gefunden: nach 10 s neu versuchen (Sensoren erscheinen erst mit der Telemetrie).
-- Unveröffentlicht: Eine gefundene Quelle bleibt (im Betrieb kein Wechsel). Nur wenn der Sensor in Ethos gelöscht ist
-- (name() == "---"), wird sie verworfen und neu gesucht.
-- X18RS (Ethos 26.2): nur system.getSources(Zahl) liefert Sensoren; Tabellenfilter und getSource{appId} taugen nicht.
--
-- Aufruf im wakeup (nicht im selben Aufruf wie andere schwere Schritte):  VFR(w, now)
-- Ergebnis: w.qVfr (Quelle oder nil). Wert im Lesen: v.vfr = w.qVfr and zahl(w.qVfr) or nil.
-- Zustand: w.vfrJob (nil = neu beginnen, Tabelle = läuft, false = fertig), w.tVfr (Zeit der letzten erfolglosen Suche).
-- Rückgabe: true, wenn in diesem Aufruf gesucht wurde (dann nichts Schweres mehr dazu).
-- Achtung: nach dem Suchschritt das wakeup NICHT mit «return» verlassen, sonst fehlt lcd.invalidate() (Bild und Tippziele
-- stehen still). Jet ruft VFR in der Schrittkette auf und zeichnet danach wie sonst weiter.
local VFR_ID, RXVFR_ID = 0xF010, 0xF011
local JE_AUFRUF = 10

return function(w, now)
  local q0 = w.qVfr
  if q0 then                                       -- einmal gefunden: festhalten (im Betrieb wechselt die Quelle nie)
    local ok, n = pcall(q0.name, q0)
    if not (ok and n == "---") then return false end
    w.qVfr, w.vfrJob, w.tVfr = nil, nil, now        -- Sensor in Ethos gelöscht: Leiste leer, dann neu suchen
  end
  local J = w.vfrJob
  if J == false then
    if now - (w.tVfr or 0) < 10 then return false end
    J = nil
  end
  if J == nil then
    local l = nil
    if system.getSources and CATEGORY_TELEMETRY_SENSOR then
      local ok, r = pcall(system.getSources, CATEGORY_TELEMETRY_SENSOR)
      if ok and type(r) == "table" then l = r end
    end
    if not l then w.vfrJob, w.tVfr = false, now return true end
    w.vfrJob = { l = l, i = 1 }
    return true
  end
  local l, i = J.l, J.i
  local n = #l
  for k = i, math.min(n, i + JE_AUFRUF - 1) do
    local q = l[k]
    if q ~= nil and type(q.appId) == "function" then
      local ok, id = pcall(q.appId, q)
      if ok and id == VFR_ID then
        w.qVfr, w.vfrJob, w.tVfr = q, false, now
        return true
      elseif ok and id == RXVFR_ID and not J.rx then
        J.rx = q
      end
    end
  end
  J.i = i + JE_AUFRUF
  if J.i > n then
    w.qVfr, w.vfrJob, w.tVfr = J.rx, false, now
  end
  return true
end
