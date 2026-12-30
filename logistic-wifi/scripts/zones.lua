--- Wi-Fi zóny: evidence vysílačů a přidělování volných sítí.
--- Číslo sítě se neukládá, je vždy dané stranou (force) vysílače.
local channels = require("control.channels")

local M = {}

M.TRANSMITTER = "logistic-wifi-transmitter"

--- Přepnutí entity do sítě; dodá control.lua, kde je převzatá logika sítí.
--- @type fun(entity: LuaEntity, channel: integer)
local set_channel

--- Napojí modul na převzatou logiku sítí.
--- @param functions { set_channel: fun(entity: LuaEntity, channel: integer) }
function M.setup(functions) set_channel = functions.set_channel end

--- Doplní tabulky ve storage (on_init, on_configuration_changed) a uklidí neplatné záznamy.
function M.init_storage()
  storage.zones = storage.zones or {}
  for unit_number, zone in pairs(storage.zones) do
    if not zone.entity.valid then storage.zones[unit_number] = nil end
  end
end

--- Najde nejnižší volnou síť. Přednost má číslo, které ještě nikdo nepoužil (nemá force), ať se nový vysílač
--- nepřipojí k bednám, které hráč do sítě zařadil ručně.
--- @param base_name string jméno strany hráče
--- @return integer|nil číslo sítě, nil = všechny obsazené vysílači
function M.free_channel(base_name)
  local used = {}
  for _, zone in pairs(storage.zones) do
    if zone.entity.valid then
      local name, channel = channels.parse_force_name(zone.entity.force.name)
      if name == base_name and channel then used[channel] = true end
    end
  end
  local fallback
  for channel = 1, storage.channelLimit - 1 do
    if not used[channel] then
      if not game.forces[channels.to_force_name(base_name, channel)] then return channel end
      fallback = fallback or channel
    end
  end
  return fallback
end

--- Postavený vysílač zaeviduje a dá mu vlastní síť. Vysílač, který už síť má, si ji nechá.
--- @param entity LuaEntity
function M.on_built(entity)
  storage.zones[entity.unit_number] = { entity = entity }
  script.register_on_object_destroyed(entity)
  local base_name, channel = channels.parse_force_name(entity.force.name)
  if channel then return end
  channel = M.free_channel(base_name)
  if channel then
    set_channel(entity, channel)
  else
    entity.force.print({ "logistic-wifi.no-free-network", storage.channelLimit - 1 })
  end
end

--- Uklidí záznam zaniklého vysílače (těžba, zničení i odstranění skriptem).
--- @param unit_number integer
function M.on_destroyed(unit_number) storage.zones[unit_number] = nil end

--- Duch zničené entity patří zpět straně hráče, jinak by ho roboti hlavního pole nepostavili.
--- @param ghost LuaEntity|nil
function M.on_ghost_after_death(ghost)
  if not ghost then return end
  local base_name, channel = channels.parse_force_name(ghost.force.name)
  if channel and game.forces[base_name] then ghost.force = base_name end
end

return M
