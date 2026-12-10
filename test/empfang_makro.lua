-- Heli: Makro für test/empfang_sim.py (läuft im Ethos-Simulator, nicht im Widget).
-- Ablauf: erst nur RSSI (0xF200), nach 12 s kommt VFR (0xF010) dazu und bleibt 40 s; die Anzeige im Widget wird vom Haken
-- ausgegeben (der Haken drückt nach 40 s «Suchen»).
local T = dofile("/macros/telemetrie.lua")
local function neu(name, app, phys, unit)
  local ok, e = pcall(function()
    local s = model.createSensor({ type = SENSOR_TYPE_DIY })
    s:appId(app); s:physId(phys); if unit then s:unit(unit) end; s:name(name)
  end)
  if not ok then print("TEST anlegen Fehler " .. name .. " " .. tostring(e)) end
end
-- Empfänger-RSSI als eigener Sensor (0xF200): ein eigener Sensor mit der AppID 0xF101 stört die Telemetrie-Meldung des Simulators
neu("RSSI", 0xF200, 0x18, UNIT_DB)
T.senden({ T.RSSI(80), { 0x18, 0xF200, 80 } }, 12)
print("TEST VFR kommt dazu")
neu("VFR", 0xF010, 0x1A, UNIT_PERCENT)
T.senden({ T.RSSI(80), { 0x18, 0xF200, 80 }, T.VFR(97) }, 40)
print("TEST Makro Ende")
