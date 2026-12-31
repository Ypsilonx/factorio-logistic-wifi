--- Čísla Wi-Fi v blueprintech a na duchách. Údaje cestují v tagu „lw“.
--- Vložený vysílač dostane nové volné číslo a bedny ze stejného blueprintu ho převezmou. Vyhodnocuje se až v dalším
--- ticku, protože hra hlásí budovy po jedné a bedna může přijít dřív než její vysílač.
local area = require("scripts.area")
local channels = require("control.channels")
local zones = require("scripts.zones")

local M = {}

local TAG = "lw"

--- @class WifiTag
--- @field number integer číslo Wi-Fi v okamžiku kopírování; s `final` už výsledné
--- @field own boolean|nil vysílač s tímto číslem je ve stejném blueprintu
--- @field final boolean|nil číslo je vyřešené, stavba ho jen použije (duch čekající na robota)
--- @field offset number[]|nil poloha bedny vůči vysílači, podle které se pozná otočení
--- @field area WifiArea|nil jen vysílač, ruční nastavení bez signálů
--- @field refill boolean|nil jen vysílač
--- @field name string|nil jen vysílač, jméno od hráče

--- Jméno budovy, i když je to zatím duch.
local function name_of(entity) return entity.type == "entity-ghost" and entity.ghost_name or entity.name end

--- Je to vysílač (postavený nebo duch)?
local function is_transmitter(entity) return name_of(entity) == zones.TRANSMITTER end

--- Tag ducha, nil = žádný.
local function ghost_tag(entity)
  local tags = entity.type == "entity-ghost" and entity.tags
  return tags and tags[TAG]
end

--- Zapíše duchovi tag; ostatní tagy (jiných modů) zachová.
local function set_ghost_tag(ghost, tag)
  local tags = ghost.tags or {}
  tags[TAG] = tag
  ghost.tags = tags
end

--- Údaje budovy pro blueprint.
--- @return WifiTag|nil nil = není co ukládat
local function describe(entity)
  if entity.type == "entity-ghost" then
    local tag = ghost_tag(entity)
    return tag and { number = tag.number, area = tag.area, refill = tag.refill, name = tag.name }
  end
  local zone = zones.get(entity)
  if zone then return { number = zones.number(entity), area = zone.manual, refill = zone.refill, name = zone.name } end
  if zones.is_assignable(entity) and zones.number(entity) > 0 then return { number = zones.number(entity) } end
end

--- Uloží údaje do blueprintu, který hráč právě vybral (i Ctrl+C a Ctrl+X).
function M.on_setup(event)
  local blueprint = event.stack or event.record
  if not blueprint then return end
  local mapping, transmitters = event.mapping.get(), {}
  for _, entity in pairs(mapping) do
    local tag = entity.valid and is_transmitter(entity) and describe(entity)
    if tag then transmitters[tag.number] = entity.position end
  end
  for index, entity in pairs(mapping) do
    local tag = entity.valid and describe(entity)
    if tag then
      local owner = transmitters[tag.number]
      tag.own = owner ~= nil
      if owner and not is_transmitter(entity) then tag.offset = { entity.position.x - owner.x, entity.position.y - owner.y } end
      blueprint.set_blueprint_entity_tag(index, TAG, tag)
    elseif entity.valid and entity.type == "entity-ghost" and ghost_tag(entity) then
      blueprint.set_blueprint_entity_tag(index, TAG, nil)
    end
  end
end

--- Zapamatuje budovu z blueprintu na další tick.
local function remember(entity, tag, player_index)
  storage.pasted = storage.pasted or {}
  table.insert(storage.pasted, { entity = entity, tag = tag, group = (player_index or 0) .. ":" .. tag.number })
end

--- Postavená budova nebo duch (hráč, robot, platforma, skript).
function M.on_built(event)
  local entity = event.entity
  local ghost = entity.type == "entity-ghost"
  local tag = ghost and ghost_tag(entity) or not ghost and event.tags and event.tags[TAG] or nil
  local final = not ghost and tag and tag.final
  if entity.name == zones.TRANSMITTER then
    zones.on_built(entity, tag, final and tag.number)
  elseif final then
    zones.assign({ entity }, tag.number)
  elseif entity.name == zones.CHARGER and not tag then
    zones.on_charger_built(entity)
  end
  if tag and not final then remember(entity, tag, event.player_index) end
end

--- Blueprint vložený přes stojící budovu nebo ducha.
function M.on_pasted_over(event)
  local tag = event.tags and event.tags[TAG] or ghost_tag(event.entity)
  if tag then remember(event.entity, tag, event.player_index) end
end

--- Vysílač ze skupiny, který je k budově nejblíž (stejný blueprint může být v jednom ticku vložený dvakrát).
local function nearest(transmitters, position)
  local best, best_distance
  for _, item in pairs(transmitters) do
    local other = item.entity.position
    local distance = (other.x - position.x) ^ 2 + (other.y - position.y) ^ 2
    if not best or distance < best_distance then best, best_distance = item, distance end
  end
  return best
end

--- Dá budově výsledné číslo: postavené hned, duchovi do tagu.
local function finish(entity, number)
  if entity.type ~= "entity-ghost" then
    zones.assign({ entity }, number)
  else
    set_ghost_tag(entity, number > 0 and { number = number, final = true } or nil)
  end
end

--- Vyřeší vložený vysílač: oblast otočí podle beden a duchovi zamluví volné číslo.
--- @return integer number
local function settle_transmitter(item)
  local entity, tag = item.entity, item.tag
  local shape = tag.area and area.turn(tag.area, item.moves)
  local zone = zones.get(entity)
  if zone then
    if shape then zones.set_area(zone, shape) end
    zone.refill = tag.refill
    if tag.name then zones.set_name(zone, tag.name) end
    return zones.number(entity)
  end
  local base_name = channels.parse_force_name(entity.force.name)
  local number = tag.final and tag.number or zones.free_channel(base_name) or 0
  if number > 0 then zones.reserve(base_name, number, entity) end
  set_ghost_tag(entity, { number = number, final = true, area = shape, refill = tag.refill, name = tag.name })
  return number
end

--- Bedna bez svého vysílače v blueprintu: číslo si nechá, jen když stojí v oblasti vysílače s tímto číslem.
local function loose_number(entity, tag)
  local zone = zones.find(channels.parse_force_name(entity.force.name), tag.number)
  return zone and zones.contains(zone, entity) and tag.number or 0
end

--- Vyhodnotí budovy vložené v minulém ticku.
function M.on_tick()
  local pasted = storage.pasted
  if not pasted then return end
  storage.pasted = nil
  local groups, chests = {}, {}
  for _, item in pairs(pasted) do
    if item.entity.valid then
      if is_transmitter(item.entity) then
        item.moves = {}
        groups[item.group] = groups[item.group] or {}
        table.insert(groups[item.group], item)
      else
        chests[#chests + 1] = item
      end
    end
  end
  for _, item in pairs(chests) do
    item.owner = item.tag.own and groups[item.group] and nearest(groups[item.group], item.entity.position)
    if item.owner and item.tag.offset then
      local from, to = item.owner.entity.position, item.entity.position
      table.insert(item.owner.moves, { item.tag.offset[1], item.tag.offset[2], to.x - from.x, to.y - from.y })
    end
  end
  for _, transmitters in pairs(groups) do
    for _, item in pairs(transmitters) do item.number = settle_transmitter(item) end
  end
  for _, item in pairs(chests) do
    finish(item.entity, item.owner and item.owner.number or loose_number(item.entity, item.tag))
  end
end

--- Duch zničené budovy patří zpět hráči, jinak by ho roboti pole nepostavili. Číslo si nese v tagu.
function M.on_died(event)
  local ghost = event.ghost
  if not ghost then return end
  local base_name, number = channels.parse_force_name(ghost.force.name)
  if not game.forces[base_name] then return end
  -- Budova označená k bourání mohla mít dočasně jinou force, platí její původní číslo.
  local home = storage.homes and storage.homes[event.unit_number]
  if home then number = home.number end
  if not number then return end
  ghost.force = base_name
  if number == 0 then return end
  local zone = storage.zones[event.unit_number]
  if is_transmitter(ghost) then zones.reserve(base_name, number, ghost) end
  set_ghost_tag(ghost, {
    number = number, final = true,
    area = zone and zone.manual, refill = zone and zone.refill, name = zone and zone.name,
  })
end

return M
