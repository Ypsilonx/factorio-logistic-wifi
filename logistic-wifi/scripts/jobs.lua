--- Stavění a bourání podle priority: Wi-Fi si z pole převezme duchy a označené bourání ve své oblasti.
--- Roboti pracují jen pro svou force, převzetí je proto dočasná změna force; hotová budova se vrátí hráči.
--- Přesouvá se jen práce, na které ještě žádný robot nepracuje.
local area = require("scripts.area")
local channels = require("control.channels")
local crosses = require("scripts.crosses")

local M = {}

--- Druhy práce; stejně se jmenují i signály s prioritou.
M.KINDS = { "build", "deconstruct" }

local GHOST_TYPES = { "entity-ghost", "tile-ghost", "item-request-proxy" }
local CONTAINER_TYPES = { ["logistic-container"] = true, ["infinity-container"] = true }

--- Signál s prioritou daného druhu práce.
--- @param kind string jedno z KINDS
--- @return string
function M.signal_name(kind) return "logistic-wifi-" .. kind end

--- Bourané budovy, které mají dočasně jinou force: číslo Wi-Fi, které dostanou po zrušení bourání (0 = pole).
--- @return table<integer, { entity: LuaEntity, number: integer }> podle unit_number
function M.homes()
  storage.homes = storage.homes or {}
  return storage.homes
end

--- Zapomene budovy, které už nestojí.
function M.prune_homes()
  for unit_number, home in pairs(M.homes()) do
    if not home.entity.valid then storage.homes[unit_number] = nil end
  end
end

--- Čeká práce na robota? Jakmile je robot na cestě, hra ji z čekajících vyřadí.
local function is_waiting(kind, entity, force)
  if kind == "build" then return entity.is_registered_for_construction() end
  return entity.is_registered_for_deconstruction(force)
end

--- Předá práci jiné force. Stromy, kameny a věci na zemi zůstávají neutrální, u nich se mění jen to, kdo je bourá.
local function transfer(entity, from, to)
  if entity.force.name == "neutral" then
    entity.cancel_deconstruction(from)
    entity.order_deconstruction(to)
  else
    entity.force = to
  end
end

--- Patří práce pořád této Wi-Fi? Mohla ji převzít jiná s vyšší prioritou nebo ji hráč zrušil.
local function is_held(zone, kind, entity)
  if not entity.valid then return false end
  if kind == "deconstruct" and not entity.to_be_deconstructed() then return false end
  local owner = entity.force.name
  return owner == zone.force_name or owner == "neutral"
end

--- Vrátí práci poli.
local function give_back(zone, entity)
  crosses.hide(entity)
  transfer(entity, zone.force_name, (channels.parse_force_name(zone.force_name)))
  local home = entity.unit_number and M.homes()[entity.unit_number]
  if home and home.number == 0 then storage.homes[entity.unit_number] = nil end
end

--- Od koho lze práci převzít a kdo má přednost.
--- @return string[] holders pole a Wi-Fi s nižší prioritou
--- @return table[] rivals oblasti Wi-Fi s vyšší prioritou
local function competition(zone, kind, priority)
  local base = channels.parse_force_name(zone.force_name)
  local holders, rivals = { base }, {}
  for _, other in pairs(storage.zones) do
    if other.entity.valid and other.surface == zone.surface and other.force_name ~= zone.force_name then
      local other_base, number = channels.parse_force_name(other.force_name)
      if number and other_base == base then
        local theirs = other.priorities and other.priorities[kind] or 0
        if theirs > priority then
          rivals[#rivals + 1] = area.rectangle(other.area, other.entity.position)
        elseif theirs < priority then
          holders[#holders + 1] = other.force_name
        end
      end
    end
  end
  return holders, rivals
end

--- Smí se tato označená budova převzít?
local function can_take_marked(entity, base)
  -- Roboport by svou oblast a roboty odnesl do cizí sítě, bourá ho proto vždy pole.
  if entity.type == "roboport" then return false end
  if entity.force.name == base or entity.force.name == "neutral" or not entity.unit_number then return true end
  return M.homes()[entity.unit_number] ~= nil -- bednu, která do cizí Wi-Fi opravdu patří, nebrat
end

--- Převezme čekající práci v oblasti a přidá ji do seznamu.
--- @param zone WifiZone
--- @param kind string jedno z KINDS
--- @param priority integer
--- @param list LuaEntity[] práce, kterou už Wi-Fi drží
local function claim(zone, kind, priority, list)
  local holders, rivals = competition(zone, kind, priority)
  local rect = area.rectangle(zone.area, zone.entity.position)
  local filter = { area = { { rect.left, rect.top }, { rect.right, rect.bottom } } }
  if kind == "build" then filter.type, filter.force = GHOST_TYPES, holders else filter.to_be_deconstructed = true end

  for _, entity in pairs(zone.surface.find_entities_filtered(filter)) do
    local position = entity.position
    local allowed = area.contains(rect, position) and (kind == "build" or can_take_marked(entity, holders[1]))
    for _, rival in pairs(rivals) do allowed = allowed and not area.contains(rival, position) end
    if allowed then
      local owner = entity.force.name
      for _, holder in pairs(holders) do
        if (owner == holder or owner == "neutral") and is_waiting(kind, entity, holder) then
          transfer(entity, holder, zone.force_name)
          list[#list + 1] = entity
          if kind == "deconstruct" then crosses.show(entity, holders[1]) end
          if kind == "deconstruct" and entity.unit_number and owner ~= "neutral" then
            local homes = M.homes()
            homes[entity.unit_number] = homes[entity.unit_number] or { entity = entity, number = 0 }
          elseif entity.type == "entity-ghost" and CONTAINER_TYPES[entity.ghost_type] and not (entity.tags and entity.tags.lw) then
            -- Podle tagu se postavená bedna pozná od vylepšené, která si své číslo nechává (viz on_built).
            local tags = entity.tags or {}
            tags.lw = { number = 0, final = true }
            entity.tags = tags
          end
          break
        end
      end
    end
  end
end

--- Srovná převzatou práci s prioritami ze signálů. Vysílač bez proudu nebo bez čísla nechá práci poli.
--- @param zone WifiZone
--- @param priorities table<string, integer> kladná priorita podle druhu práce, chybějící = nepracovat
function M.update(zone, priorities)
  if not select(2, channels.parse_force_name(zone.entity.force.name)) then return M.release(zone) end
  if zone.entity.energy == 0 then priorities = {} end
  zone.priorities = next(priorities) and priorities or nil
  if not zone.priorities and not zone.claims then return end
  if priorities.deconstruct then M.prune_homes() end

  local rect, claims = area.rectangle(zone.area, zone.entity.position), {}
  for _, kind in ipairs(M.KINDS) do
    local list = {}
    for _, entity in pairs(zone.claims and zone.claims[kind] or {}) do
      if is_held(zone, kind, entity) then
        local wanted = priorities[kind] and area.contains(rect, entity.position)
        if wanted or not is_waiting(kind, entity, zone.force_name) then
          list[#list + 1] = entity
        else
          give_back(zone, entity)
        end
      end
    end
    if priorities[kind] then claim(zone, kind, priorities[kind], list) end
    if #list > 0 then claims[kind] = list end
  end
  zone.claims = next(claims) and claims or nil
end

--- Vrátí poli všechnu práci, i rozdělanou (zánik vysílače nebo změna jeho čísla).
--- @param zone WifiZone
function M.release(zone)
  if zone.claims and game.forces[zone.force_name] then
    for kind, list in pairs(zone.claims) do
      for _, entity in pairs(list) do
        if is_held(zone, kind, entity) then give_back(zone, entity) end
      end
    end
  end
  zone.claims, zone.priorities = nil, nil
end

--- Materiál na převzaté duchy a moduly, pro který ještě neletí robot.
--- @param zone WifiZone
--- @param add fun(name: string, quality: string, count: integer)
function M.materials(zone, add)
  for _, entity in pairs(zone.claims and zone.claims.build or {}) do
    if entity.valid and entity.is_registered_for_construction() then
      if entity.type == "item-request-proxy" then
        for _, item in pairs(entity.item_requests) do add(item.name, item.quality or "normal", item.count) end
      else
        local items = entity.ghost_prototype.items_to_place_this
        local quality = entity.type == "entity-ghost" and entity.quality.name or "normal"
        if items and items[1] then add(items[1].name, quality, items[1].count) end
      end
    end
  end
end

--- Budova postavená z převzatého ducha patří hráči, stejně jako čekající moduly do ní.
--- @param entity LuaEntity
--- @param tags Tags|nil
function M.on_built(entity, tags)
  local base, number = channels.parse_force_name(entity.force.name)
  if not number then return end
  -- Bedna bez tagu nevznikla z převzatého ducha, ale vylepšením bedny s číslem.
  if CONTAINER_TYPES[entity.type] and not (tags and tags.lw) then return end
  entity.force = base
  local proxy = entity.item_request_proxy
  if proxy then proxy.force = base end
end

return M
