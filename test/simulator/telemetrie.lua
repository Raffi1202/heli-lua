-- Telemetrie für Simulator-Makros (Ethos 26.2, simulator.injectSPortFrame).
-- Einbinden im Makro:  local T = dofile("/macros/telemetrie.lua")   (Datei vorher nach /macros/ kopieren)
-- T.senden(liste, sekunden): sendet alle 0,1 s jeden Eintrag { physId, appId, rohwert }.
-- Wichtig (gemessen 10.12.2026, Ethos 26.2.0):
--   * Ethos meldet «Telemetrie aktiv» erst, wenn laufend RSSI-Rahmen kommen: T.RSSI(wert) immer mitsenden.
--   * Telemetrie läuft nur, wenn im Modell das HF-Modul eingeschaltet ist (modell-vorbereiten.py).
--   * Ethos legt im Simulator keine Sensoren von selbst an. T.sensor(...) legt sie als DIY-Sensor an
--     (Name, PhysID, AppID, Einheit, Höchstwert). Ohne Höchstwert begrenzt Ethos DIY-Sensoren auf 10000.
--   * Ein DIY-Sensor zeigt den Rohwert unverändert, auch mit AppID VFR: für «VFR 97 %» also 97 senden (T.VFR(97)).
--     (Ein von Ethos selbst erkannter VFR-Sensor ist ein Verlustzähler und zeigt 100 minus Rohwert.)
--   * Keinen Sensor mit AppID 0xF101 (RSSI) anlegen, sonst meldet Ethos «Telemetrie nicht aktiv».
local T = {}
function T.rahmen(phys, app, wert)
  simulator.injectSPortFrame({ module = 0, band = 0, rx = 0, physId = phys, primId = 0x10, appId = app, value = wert })
end
function T.RSSI(prozent) return { 0x18, 0xF101, prozent } end          -- Empfänger-RSSI (dB-Wert)
function T.VFR(prozent) return { 0x1A, 0xF010, prozent } end           -- VFR in % (an den DIY-Sensor aus T.sensor)
function T.RXVFR(prozent) return { 0x1A, 0xF011, prozent } end         -- RX VFR in %
-- protocolDecimals geht beim Neuladen des Modells verloren: T.sensor in jedem Makro aufrufen (legt nichts doppelt an,
-- setzt die Dezimalen aber nur bei Neuanlage; nach dem Neuladen also Sensor löschen und neu anlegen).
-- DIY-Sensor anlegen, falls es noch keinen mit diesem Namen gibt; gibt den Sensor zurück (oder nil, wenn vorhanden)
function T.sensor(name, phys, app, einheit, hoechst, dezimalen)
  for _, q in ipairs(system.getSources(CATEGORY_TELEMETRY_SENSOR)) do
    if q:name() == name then return nil end
  end
  local s = model.createSensor({ type = SENSOR_TYPE_DIY })
  s:name(name) s:physId(phys) s:appId(app)
  if einheit then s:unit(einheit) end
  if dezimalen then                       -- Rohwert 1260 mit 2 Dezimalen = 12,60; beides nötig (gemessen 26.2.0)
    s:decimals(dezimalen)
    if s.protocolDecimals then s:protocolDecimals(dezimalen) end
  end
  if hoechst then s:maximum(hoechst) end
  return s
end
-- alle Telemetrie-Sensoren löschen (für Lösch-Tests: das Lua muss die Felder danach leeren)
function T.alleLoeschen()
  for _, q in ipairs(system.getSources(CATEGORY_TELEMETRY_SENSOR)) do pcall(q.drop, q) end
end
function T.senden(liste, sekunden)
  for _ = 1, math.max(1, math.floor((sekunden or 1) / 0.1)) do
    for _, e in ipairs(liste) do T.rahmen(e[1], e[2], e[3]) end
    if simulator.resetBacklightTimer then simulator.resetBacklightTimer() end
    simulator.sleep(0.1)
  end
end
return T
