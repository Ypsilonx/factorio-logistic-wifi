--- Půjčování robotů: přesuny mezi roboporty hlavního pole a Wi-Fi zónou.
--- Zaparkovaný robot se vypustí s force cíle a doletí sám; letící nečinný robot jen změní force. Práci řídí engine.
local channels = require("control.channels")

local M = {}

local ROBOT_TYPES = { "logistic-robot", "construction-robot" }
-- Laditelná hodnota: kolik robotů jednoho druhu se nejvýš přesune při jednom kroku (krok je jednou za sekundu)
local MAX_PER_STEP = 25

--- @class WifiWanted požadavek na roboty jednoho druhu
--- @field name string prototyp robota
--- @field quality string
--- @field count integer
--- @field signal boolean|nil přišel signálem; jinak je z okna vysílače

--- Spočítá změnu počtu půjčených robotů. Čistá funkce (test v tests/unit/test_robots.lua).
--- Roboti, které hráč vložil do vysílače ručně, jsou stálí: do požadovaného počtu se počítají, ale nevracejí se.
--- @param wanted integer počet ze signálu
--- @param total integer roboti v síti zóny včetně těch na cestě
--- @param own integer kolik si půjčil tento vysílač
--- @param others integer kolik si půjčily ostatní vysílače stejné sítě
--- @return integer own opravený počet půjčených (zničení roboti se odečtou)
--- @return integer change kladné = půjčit, záporné = vrátit
function M.plan(wanted, total, own, others)
  own = math.max(0, own - math.max(0, own + others - total))
  local permanent = math.max(0, total - own - others)
  return own, math.max(0, wanted - permanent) - own
end

--- Klíč druhu robota pro tabulky ve storage.
--- @param name string
--- @param quality string
--- @return string
function M.key(name, quality) return name .. "/" .. quality end

--- Síť zóny. Bere se z dílku, který ji drží i bez proudu ve vysílači.
--- @param zone WifiZone
--- @return LuaLogisticNetwork|nil
local function zone_network(zone)
  local cell = zone.cells[1]
  return cell and cell.valid and cell.logistic_network or nil
end

--- Síť hlavního pole, uvnitř kterého vysílač stojí.
--- @param entity LuaEntity vysílač
--- @return LuaLogisticNetwork|nil
local function field_network(entity)
  local base_name = channels.parse_force_name(entity.force.name)
  local surface = entity.surface
  return surface.find_logistic_network_by_position(entity.position, base_name)
    or surface.find_logistic_networks_by_construction_area(entity.position, base_name)[1]
end

--- Sečte roboty sítě podle druhu: letící, zaparkované i ty, kteří do zóny teprve letí.
--- @param zone WifiZone
--- @param network LuaLogisticNetwork
--- @return table<string, integer>
function M.count(zone, network)
  local counts = {}
  local function add(name, quality, count)
    local key = M.key(name, quality)
    counts[key] = (counts[key] or 0) + count
  end
  for _, robot in pairs(network.robots) do add(robot.name, robot.quality.name, 1) end
  for _, cell in pairs(network.cells) do
    local inventory = cell.owner.get_inventory(defines.inventory.roboport_robot)
    for _, stack in pairs(inventory and inventory.get_contents() or {}) do
      local entity = prototypes.item[stack.name].place_result
      if entity then add(entity.name, stack.quality, stack.count) end
    end
  end
  for i = #zone.incoming, 1, -1 do
    local robot = zone.incoming[i]
    if not robot.valid or robot.logistic_network == network then
      table.remove(zone.incoming, i)
    else
      add(robot.name, robot.quality.name, 1)
    end
  end
  return counts
end

--- Vypustí až `count` zaparkovaných robotů z roboportu s force cíle.
--- @return LuaEntity[]
local function launch(roboport, name, quality, count, force)
  local launched = {}
  local inventory = roboport.get_inventory(defines.inventory.roboport_robot)
  if not inventory then return launched end
  for i = 1, #inventory do
    local stack = inventory[i]
    while #launched < count and stack.valid_for_read and stack.quality.name == quality
      and stack.prototype.place_result and stack.prototype.place_result.name == name do
      local robot = roboport.surface.create_entity({ name = name, quality = quality, position = roboport.position, force = force })
      if not robot then return launched end
      robot.health = robot.max_health * stack.health
      robot.energy = robot.prototype.get_max_energy(quality)
      stack.count = stack.count - 1
      launched[#launched + 1] = robot
    end
  end
  return launched
end

--- Letí robot bez nákladu? Takový jde odvolat i s úkolem: změnou force hra úkol zruší a dá ho jinému robotovi.
local function is_empty(robot)
  local cargo = robot.get_inventory(defines.inventory.robot_cargo)
  return not cargo or cargo.is_empty()
end

--- Půjčí roboty z nejbližších roboportů hlavního pole.
--- @param zone WifiZone
--- @param name string prototyp robota
--- @param quality string
--- @param count integer
--- @return integer kolik jich vyletělo
function M.lend(zone, name, quality, count)
  local field = field_network(zone.entity)
  if not field then return 0 end
  -- Bez volných robotů by se každou sekundu marně procházely všechny roboporty pole.
  local logistic = prototypes.entity[name].type == "logistic-robot"
  if (logistic and field.available_logistic_robots or not logistic and field.available_construction_robots) == 0 then return 0 end
  count = math.min(count, MAX_PER_STEP)
  local origin, ports = zone.entity.position, {}
  for _, cell in pairs(field.cells) do
    local owner = cell.owner
    if owner.type == "roboport" then
      local dx, dy = owner.position.x - origin.x, owner.position.y - origin.y
      ports[#ports + 1] = { entity = owner, distance = dx * dx + dy * dy }
    end
  end
  table.sort(ports, function(a, b)
    if a.distance ~= b.distance then return a.distance < b.distance end
    return a.entity.unit_number < b.entity.unit_number
  end)
  local moved = 0
  for _, port in ipairs(ports) do
    if moved >= count then break end
    for _, robot in ipairs(launch(port.entity, name, quality, count - moved, zone.entity.force)) do
      zone.incoming[#zone.incoming + 1] = robot
      moved = moved + 1
    end
  end
  return moved
end

--- Vrátí roboty do hlavního pole: napřed bez úkolu, pak letící naprázdno. Kdo něco nese, vrátí se až po doručení.
--- @param zone WifiZone
--- @param network LuaLogisticNetwork síť zóny
--- @param name string
--- @param quality string
--- @param count integer
--- @return integer kolik jich odešlo
function M.recall(zone, network, name, quality, count)
  local field = field_network(zone.entity)
  if not field then return 0 end
  count = math.min(count, MAX_PER_STEP)
  local base = channels.parse_force_name(zone.entity.force.name)
  local moved = 0
  --- Přeřadí do pole letící roboty bez nákladu; `busy` = i ty, kteří mají úkol.
  local function take_flying(busy)
    for _, list in ipairs({ zone.incoming, network.robots }) do
      for _, robot in pairs(list) do
        if moved >= count then return end
        if robot.valid and robot.force == zone.entity.force and robot.name == name and robot.quality.name == quality
          and is_empty(robot) and (busy or #robot.robot_order_queue == 0) then
          robot.force = base
          moved = moved + 1
        end
      end
    end
  end
  take_flying(false)
  for _, cell in pairs(network.cells) do
    if moved >= count then break end
    moved = moved + #launch(cell.owner, name, quality, count - moved, base)
  end
  take_flying(true)
  for i = #zone.incoming, 1, -1 do
    local robot = zone.incoming[i]
    if not robot.valid or robot.force ~= zone.entity.force then table.remove(zone.incoming, i) end
  end
  return moved
end

--- Srovná počty robotů zóny s požadavkem a výsledek zapíše do zone.robot_state pro panel vysílače.
--- @param zone WifiZone
--- @param wanted table<string, WifiWanted> požadavek podle druhu robota
function M.update(zone, wanted)
  local _, channel = channels.parse_force_name(zone.entity.force.name)
  local network = channel and zone_network(zone)
  local state = { lines = {} }
  zone.robot_state = state
  if not network then return end
  -- Druhy, které už nikdo nechce, ale jsou ještě půjčené, mají požadavek 0.
  local kinds = {}
  for key, entry in pairs(wanted) do kinds[key] = entry end
  for key, entry in pairs(zone.borrowed) do
    kinds[key] = kinds[key] or { name = entry.name, quality = entry.quality, count = 0 }
  end
  if not next(kinds) then
    if network.all_logistic_robots + network.all_construction_robots == 0 then state.problem = "none-wanted" end
    return
  end

  local counts = M.count(zone, network)
  local others = {}
  for _, cell in pairs(network.cells) do
    local other = storage.zones[cell.owner.unit_number]
    if other and other ~= zone then
      for key, entry in pairs(other.borrowed) do others[key] = (others[key] or 0) + entry.count end
    end
  end
  for key, kind in pairs(kinds) do
    local borrowed = zone.borrowed[key] and zone.borrowed[key].count or 0
    local own, change = M.plan(kind.count, counts[key] or 0, borrowed, others[key] or 0)
    local moved = 0
    if change > 0 then
      if zone.entity.energy == 0 then
        state.problem = "no-power"
      else
        moved = M.lend(zone, kind.name, kind.quality, change)
        if moved == 0 then state.problem = field_network(zone.entity) and "none-free" or "no-field" end
      end
    elseif change < 0 then
      moved = -M.recall(zone, network, kind.name, kind.quality, -change)
    end
    own = own + moved
    state.lines[#state.lines + 1] = {
      name = kind.name, quality = kind.quality, count = (counts[key] or 0) + moved, wanted = kind.count, signal = kind.signal,
    }
    zone.borrowed[key] = own > 0 and { name = kind.name, quality = kind.quality, count = own } or nil
  end
end

--- Přeřadí letící roboty na jinou force (zánik vysílače nebo změna jeho sítě), ať nezůstanou viset bez sítě.
--- @param surface LuaSurface
--- @param from string jméno force
--- @param to string jméno force
function M.reassign_flying(surface, from, to)
  if not (surface.valid and game.forces[from] and game.forces[to]) then return end
  for _, robot in pairs(surface.find_entities_filtered({ type = ROBOT_TYPES, force = from })) do robot.force = to end
end

return M
