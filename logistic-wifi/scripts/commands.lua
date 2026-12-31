--- Příkazy z obvodové sítě: jednou za sekundu přečte dráty vysílače a předá požadavky dál.
local area = require("scripts.area")
local area_gui = require("scripts.area_gui")
local badges = require("scripts.badges")
local robots = require("scripts.robots")
local supply = require("scripts.supply")
local zones = require("scripts.zones")

local M = {}

-- Laditelné hodnoty: zóna se zpracuje jednou za STEP × SLOTS ticků, zóny jsou rozložené do SLOTS skupin
M.STEP = 6
local SLOTS = 10

local ROBOT_TYPES = { ["logistic-robot"] = true, ["construction-robot"] = true }

-- Jméno signálu → rozměr oblasti, který řídí
local AREA_SIGNALS = {}
for _, field in ipairs(area.FIELDS) do AREA_SIGNALS[area.signal_name(field)] = field end

--- Přečte požadavky ze signálů na červeném i zeleném drátu.
--- @param entity LuaEntity vysílač
--- @return table<string, { name: string, quality: string, count: integer }> wanted počty robotů
--- @return table shape rozměry oblasti, jen ty řízené signálem
local function read(entity)
  local wanted, shape = {}, {}
  local ids = defines.wire_connector_id
  for _, entry in pairs(entity.get_signals(ids.circuit_red, ids.circuit_green) or {}) do
    local signal = entry.signal
    local field = signal.type == "virtual" and AREA_SIGNALS[signal.name]
    if field then
      -- Stejný signál může přijít ve víc kvalitách, ty se sčítají.
      shape[field] = (shape[field] or 0) + entry.count
    elseif entry.count > 0 and (signal.type == nil or signal.type == "item") then
      local item = prototypes.item[signal.name]
      local robot = item and item.place_result
      if robot and ROBOT_TYPES[robot.type] then
        local quality = signal.quality or "normal"
        wanted[robots.key(robot.name, quality)] = { name = robot.name, quality = quality, count = entry.count }
      end
    end
  end
  return wanted, shape
end

--- Zpracuje skupinu zón, která je v tomto kroku na řadě.
--- @param tick integer
function M.on_step(tick)
  local slot = (tick / M.STEP) % SLOTS
  for unit_number, zone in pairs(storage.zones) do
    if unit_number % SLOTS == slot and zone.entity.valid then
      local wanted, shape = read(zone.entity)
      local signals_changed, area_changed = zones.set_area_signals(zone, shape)
      if signals_changed or area_changed then area_gui.on_signals(zone) end
      if area_changed then
        -- Síť se po výměně dílků teprve skládá; roboti a zásoby se spočítají až v dalším kole.
        badges.refresh_all()
      else
        robots.update(zone, wanted)
        supply.update(zone)
      end
    end
  end
end

return M
