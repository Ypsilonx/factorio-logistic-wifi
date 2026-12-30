--- Wi-Fi zóny: evidence vysílačů, přidělování volných sítí a dílky oblasti.
--- Číslo sítě se neukládá, je vždy dané stranou (force) vysílače.
local channels = require("control.channels")
local area = require("scripts.area")
local hidden = require("scripts.hidden")
local robots = require("scripts.robots")
local supply = require("scripts.supply")

local M = {}

M.TRANSMITTER = "logistic-wifi-transmitter"
M.CHARGER = "logistic-wifi-charger"
M.MAX_AREA_SETTING = "logistic-wifi-max-area"

--- @class WifiZone
--- @field entity LuaEntity vysílač
--- @field area WifiArea
--- @field cells LuaEntity[] neviditelné dílky oblasti
--- @field borrowed table<string, { name: string, quality: string, count: integer }> půjčení roboti podle druhu
--- @field incoming LuaEntity[] půjčení roboti, kteří do zóny teprve letí
--- @field force_name string strana vysílače; po jeho zániku se podle ní dohledají letící roboti
--- @field surface LuaSurface
--- @field stores table<string, LuaEntity> skryté bedny intake, outlet a back (scripts/supply.lua)
--- @field request_signature string|nil naposledy zapsaná objednávka

--- Přepnutí entity do sítě; dodá control.lua, kde je převzatá logika sítí.
--- @type fun(entity: LuaEntity, channel: integer)
local set_channel

--- Napojí modul na převzatou logiku sítí.
--- @param functions { set_channel: fun(entity: LuaEntity, channel: integer) }
function M.setup(functions) set_channel = functions.set_channel end

--- Největší povolený obsah oblasti (nastavení mapy).
--- @return integer
function M.max_area() return settings.global[M.MAX_AREA_SETTING].value end

--- Zóna vysílače.
--- @param entity LuaEntity|nil
--- @return WifiZone|nil
function M.get(entity)
  return entity and entity.valid and entity.name == M.TRANSMITTER and storage.zones[entity.unit_number] or nil
end

--- Zničí dílky.
local function destroy_cells(cells)
  for _, cell in pairs(cells or {}) do
    if cell.valid then cell.destroy() end
  end
end

--- Postaví dílky podle oblasti zóny. Staré zmizí až po postavení nových, ať se síť ani na chvíli nerozpadne.
--- @param zone WifiZone
local function rebuild_cells(zone)
  local old = zone.cells
  local side, centers = area.cover(area.rectangle(zone.area, zone.entity.position))
  zone.cells = {}
  for i, position in ipairs(centers) do
    local cell = zone.entity.surface.create_entity({ name = hidden.CELL_PREFIX .. side, position = position, force = zone.entity.force })
    cell.destructible = false
    zone.cells[i] = cell
  end
  destroy_cells(old)
end

--- Bedny a další logistické entity dané sítě kromě roboportů.
local function members(network)
  local result = {}
  if not network then return result end
  for _, list in pairs({ network.providers, network.empty_providers, network.requesters, network.storages }) do
    for _, entity in pairs(list) do
      if entity.type ~= "character" then result[entity.unit_number or #result + 1] = entity end
    end
  end
  return result
end

--- Nastaví oblast vysílače.
--- @param zone WifiZone
--- @param wanted WifiArea
--- @return string|nil problem důvod odmítnutí (viz area.normalize)
--- @return integer|nil orphans počet beden, které zůstaly mimo oblast bez sítě
function M.set_area(zone, wanted)
  local normalized, problem = area.normalize(wanted, M.max_area())
  if not normalized then return problem end
  local before = members(zone.cells[1] and zone.cells[1].logistic_network)
  zone.area = normalized
  rebuild_cells(zone)
  local orphans = 0
  for _, entity in pairs(before) do
    if entity.valid and not entity.logistic_network then orphans = orphans + 1 end
  end
  return nil, orphans
end

--- Doplní údaje, které zóně chybějí (nový vysílač nebo uložená hra ze starší verze).
local function complete(zone)
  zone.borrowed = zone.borrowed or {}
  zone.incoming = zone.incoming or {}
  zone.force_name = zone.entity.force.name
  zone.surface = zone.entity.surface
  supply.ensure(zone)
end

--- Přeřadí letící roboty zóny, pokud její síť na tomto povrchu nepoužívá jiný vysílač.
local function release_flying(zone, to)
  for _, other in pairs(storage.zones) do
    if other ~= zone and other.force_name == zone.force_name and other.surface == zone.surface then return end
  end
  robots.reassign_flying(zone.surface, zone.force_name, to)
end

--- Doplní tabulky ve storage (on_init, on_configuration_changed), uklidí neplatné záznamy a dostaví chybějící dílky.
function M.init_storage()
  storage.zones = storage.zones or {}
  for unit_number, zone in pairs(storage.zones) do
    if not zone.entity.valid then
      supply.remove(zone)
      destroy_cells(zone.cells)
      storage.zones[unit_number] = nil
    else
      zone.area = zone.area or area.default(M.max_area())
      complete(zone)
      rebuild_cells(zone)
    end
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

--- Postavený vysílač zaeviduje, dá mu vlastní síť (pokud ji ještě nemá) a postaví dílky oblasti.
--- @param entity LuaEntity
--- @param wanted WifiArea|nil převzatá oblast, jinak výchozí
function M.on_built(entity, wanted)
  local base_name, channel = channels.parse_force_name(entity.force.name)
  if not channel then
    channel = M.free_channel(base_name)
    if channel then
      set_channel(entity, channel)
    else
      entity.force.print({ "logistic-wifi.no-free-network", storage.channelLimit - 1 })
    end
  end
  local zone = {
    entity = entity, cells = {},
    area = wanted and area.normalize(wanted, M.max_area()) or area.default(M.max_area()),
  }
  complete(zone)
  storage.zones[entity.unit_number] = zone
  script.register_on_object_destroyed(entity)
  -- Vysílač by jinak posílal obsah své sítě na stejný drát, ze kterého čte požadavky.
  entity.get_or_create_control_behavior().read_items_mode = defines.control_behavior.roboport.read_items_mode.none
  rebuild_cells(zone)
end

--- Postavená nabíječka se připojí k zóně, v jejíž oblasti stojí; v překryvu k nejbližšímu vysílači.
--- @param entity LuaEntity
function M.on_charger_built(entity)
  local base_name, channel = channels.parse_force_name(entity.force.name)
  if channel then return end
  local position, best, best_distance = entity.position, nil, nil
  for _, zone in pairs(storage.zones) do
    local owner = zone.entity
    if owner.valid and owner.surface == entity.surface and channels.parse_force_name(owner.force.name) == base_name then
      local rect = area.rectangle(zone.area, owner.position)
      if position.x > rect.left and position.x < rect.right and position.y > rect.top and position.y < rect.bottom then
        local dx, dy = position.x - owner.position.x, position.y - owner.position.y
        local distance = dx * dx + dy * dy
        if not best or distance < best_distance then best, best_distance = owner, distance end
      end
    end
  end
  if best then entity.force = best.force else entity.force.print({ "logistic-wifi.charger-outside" }) end
end

--- Klonování: dílky a skryté bedny si klon staví sám, proto se zkopírované zahodí; vysílač převezme oblast originálu.
--- @param source LuaEntity
--- @param destination LuaEntity
function M.on_cloned(source, destination)
  if hidden.is_hidden(destination.name) then
    destination.destroy()
  elseif destination.name == M.TRANSMITTER then
    local original = M.get(source)
    M.on_built(destination, original and original.area)
  end
end

--- Po přepnutí vysílače do jiné sítě se s ním přesunou i dílky.
--- @param entity LuaEntity
function M.on_channel_changed(entity)
  local zone = M.get(entity)
  for _, cell in pairs(zone and zone.cells or {}) do
    if cell.valid then cell.force = entity.force end
  end
  if zone and zone.force_name ~= entity.force.name then
    release_flying(zone, entity.force.name)
    zone.force_name = entity.force.name
    supply.ensure(zone)
    if not select(2, channels.parse_force_name(zone.force_name)) then zone.borrowed, zone.incoming = {}, {} end
  end
end

--- Uklidí záznam a dílky zaniklého vysílače (těžba, zničení i odstranění skriptem).
--- @param unit_number integer
function M.on_destroyed(unit_number)
  local zone = storage.zones[unit_number]
  if not zone then return end
  supply.remove(zone)
  destroy_cells(zone.cells)
  release_flying(zone, (channels.parse_force_name(zone.force_name)))
  storage.zones[unit_number] = nil
end

--- Duch zničené entity patří zpět straně hráče, jinak by ho roboti hlavního pole nepostavili.
--- @param ghost LuaEntity|nil
function M.on_ghost_after_death(ghost)
  if not ghost then return end
  local base_name, channel = channels.parse_force_name(ghost.force.name)
  if channel and game.forces[base_name] then ghost.force = base_name end
end

return M
