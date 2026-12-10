-- Telemetrie für Simulator-Makros (Ethos 26.2, simulator.injectSPortFrame).
-- Einbinden im Makro:  local T = dofile("/macros/telemetrie.lua")   (Datei vorher nach /macros/ kopieren)
-- T.senden(liste, sekunden): sendet alle 0,1 s jeden Eintrag { physId, appId, rohwert }.
-- Wichtig (gemessen 10.12.2026, Ethos 26.2.0):
--   * Ethos meldet «Telemetrie aktiv» erst, wenn laufend RSSI-Rahmen kommen: T.RSSI(wert) immer mitsenden.
--   * VFR (0xF010) und RX VFR (0xF011) werden als Verlustzähler gesendet: Ethos zeigt 100 minus Rohwert.
--     Für «VFR 97 %» also Rohwert 3 senden:  T.VFR(97).
--   * Neue Sensoren erscheinen erst nach «Sensoren suchen» (Modell › Telemetrie) oder durch die Suche des Luas.
local T = {}
function T.rahmen(phys, app, wert)
  simulator.injectSPortFrame({ module = 0, band = 0, rx = 0, physId = phys, primId = 0x10, appId = app, value = wert })
end
function T.RSSI(prozent) return { 0x18, 0xF101, prozent } end          -- Empfänger-RSSI (dB-Wert)
function T.VFR(prozent) return { 0x1A, 0xF010, 100 - prozent } end     -- VFR in % (Ethos rechnet 100 - Rohwert)
function T.RXVFR(prozent) return { 0x1A, 0xF011, 100 - prozent } end   -- RX VFR in %
function T.senden(liste, sekunden)
  for _ = 1, math.max(1, math.floor((sekunden or 1) / 0.1)) do
    for _, e in ipairs(liste) do T.rahmen(e[1], e[2], e[3]) end
    if simulator.resetBacklightTimer then simulator.resetBacklightTimer() end
    simulator.sleep(0.1)
  end
end
return T
