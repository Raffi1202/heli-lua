-- Heli: Makro für test/loeschen_sim.py (läuft im Ethos-Simulator, nicht im Widget).
-- Ablauf: Sensoren «Spannung» (0x0210, Volt) und «RSSI» (0xF200) anlegen, 20 s Telemetrie (die Suche weist sie zu), dann
-- Spannung löschen (sensor:drop()), 25 s weiter senden (Telemetrie läuft weiter), dann denselben Namen neu anlegen, 25 s.
local T = dofile("/macros/telemetrie.lua")
local function neu(name, app, phys, unit)
  local ok, s = pcall(function()
    local s = model.createSensor({ type = SENSOR_TYPE_DIY })
    s:appId(app); s:physId(phys); if unit then s:unit(unit) end; s:name(name)
    return s
  end)
  if not ok then print("TEST anlegen Fehler " .. name .. " " .. tostring(s)) return nil end
  return s
end
neu("RSSI", 0xF200, 0x18, UNIT_DB)
local spannung = neu("Spannung", 0x0210, 0x10, UNIT_VOLT)
T.senden({ T.RSSI(80), { 0x18, 0xF200, 80 } }, 20)
print("TEST Sensor wird geloescht")
if spannung then pcall(function() spannung:drop() end) end
T.senden({ T.RSSI(80), { 0x18, 0xF200, 80 } }, 25)
print("TEST Sensor neu angelegt")
neu("Spannung", 0x0210, 0x10, UNIT_VOLT)
T.senden({ T.RSSI(80), { 0x18, 0xF200, 80 } }, 25)
print("TEST Makro Ende")
