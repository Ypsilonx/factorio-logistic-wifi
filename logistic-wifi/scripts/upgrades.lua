--- Vylepšování beden s číslem. Bedna zůstává ve své Wi-Fi a vylepší ji její stavební roboti; novou bednu objedná vysílač
--- z pole (scripts/supply.lua). Označení hráčovým plánovačem řeší scripts/planner.lua.
local channels = require("control.channels")

local M = {}

--- Bedny Wi-Fi označené k vylepšení.
--- @return table<integer, LuaEntity> podle unit_number
local function marked()
  storage.upgrades = storage.upgrades or {}
  return storage.upgrades
end

--- Budova je označená k vylepšení; u práce pro Wi-Fi ji zapíše. Šipku kreslí hra sama i u cizí strany.
function M.on_marked(event)
  local entity = event.entity
  local _, number = channels.parse_force_name(entity.force.name)
  if not number or not entity.unit_number then return end
  marked()[entity.unit_number] = entity
end

--- Vylepšení je zrušené.
function M.on_cancelled(event)
  local entity = event.entity
  if not entity.unit_number or not marked()[entity.unit_number] then return end
  storage.upgrades[entity.unit_number] = nil
end

--- Změní stranu budovy a čekající vylepšení předá robotům nové strany.
--- @param entity LuaEntity
--- @param force LuaForce
function M.change_force(entity, force)
  if not entity.to_be_upgraded() then
    entity.force = force
    return
  end
  local target, quality = entity.get_upgrade_target()
  entity.cancel_upgrade(entity.force)
  entity.force = force
  entity.order_upgrade({ force = force, target = { name = target.name, quality = quality.name } })
end

--- Bedny, které čekají na vylepšení v dané síti.
--- @param network LuaLogisticNetwork
--- @return LuaEntity[]
function M.pending(network)
  local result = {}
  for unit_number, entity in pairs(marked()) do
    if not entity.valid or not entity.to_be_upgraded() then
      storage.upgrades[unit_number] = nil
    elseif entity.logistic_network == network then
      result[#result + 1] = entity
    end
  end
  return result
end

--- Čeká ve Wi-Fi vylepšení, které nemá kdo udělat?
--- @param zone WifiZone
--- @return boolean
function M.lacks_robots(zone)
  local network = next(marked()) and zone.entity.logistic_network
  return network and network.all_construction_robots == 0 and #M.pending(network) > 0 or false
end

--- Nové bedny, pro které ještě neletí robot.
--- @param entities LuaEntity[] výsledek pending
--- @param add fun(name: string, quality: string, count: integer)
function M.materials(entities, add)
  for _, entity in pairs(entities) do
    if entity.is_registered_for_upgrade() then
      local target, quality = entity.get_upgrade_target()
      local items = target.items_to_place_this
      if items and items[1] then add(items[1].name, quality.name, items[1].count) end
    end
  end
end

return M
