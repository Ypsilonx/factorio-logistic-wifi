--- Příkazy z obvodové sítě: jednou za sekundu přečte dráty vysílače a předá požadavky dál.
local robots = require("scripts.robots")
local supply = require("scripts.supply")

local M = {}

-- Laditelné hodnoty: zóna se zpracuje jednou za STEP × SLOTS ticků, zóny jsou rozložené do SLOTS skupin
M.STEP = 6
local SLOTS = 10

local ROBOT_TYPES = { ["logistic-robot"] = true, ["construction-robot"] = true }

--- Požadované počty robotů ze signálů na červeném i zeleném drátu.
--- @param entity LuaEntity vysílač
--- @return table<string, { name: string, quality: string, count: integer }>
local function wanted_robots(entity)
  local wanted = {}
  local ids = defines.wire_connector_id
  for _, entry in pairs(entity.get_signals(ids.circuit_red, ids.circuit_green) or {}) do
    local signal = entry.signal
    if entry.count > 0 and (signal.type == nil or signal.type == "item") then
      local item = prototypes.item[signal.name]
      local robot = item and item.place_result
      if robot and ROBOT_TYPES[robot.type] then
        local quality = signal.quality or "normal"
        wanted[robots.key(robot.name, quality)] = { name = robot.name, quality = quality, count = entry.count }
      end
    end
  end
  return wanted
end

--- Zpracuje skupinu zón, která je v tomto kroku na řadě.
--- @param tick integer
function M.on_step(tick)
  local slot = (tick / M.STEP) % SLOTS
  for unit_number, zone in pairs(storage.zones) do
    if unit_number % SLOTS == slot and zone.entity.valid then
      robots.update(zone, wanted_robots(zone.entity))
      supply.update(zone)
    end
  end
end

return M
