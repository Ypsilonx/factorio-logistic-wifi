--- Zásobování zóny z hlavního pole. Bedna smí být jen v jedné síti, proto má vysílač tři skryté bedny:
--- intake (poptávková, pole) → skript → outlet (nabízející, zóna) a přebytky přes back (aktivně nabízející, pole).
--- Čtvrtá, salvage (skladová, zóna), stojí jen při stavění a bourání: roboti do ní odkládají zbourané věci.
local channels = require("control.channels")
local hidden = require("scripts.hidden")
local jobs = require("scripts.jobs")
local upgrades = require("scripts.upgrades")

local M = {}

-- Laditelná hodnota: nejvíc balíků jednoho předmětu objednaných najednou
local MAX_STACKS = 10

--- Klíč předmětu a kvality.
local function key_of(name, quality) return name .. "/" .. quality end

--- Přičte počet do tabulky podle předmětu.
local function add(items, name, quality, count)
  local key = key_of(name, quality)
  local entry = items[key]
  if entry then entry.count = entry.count + count else items[key] = { name = name, quality = quality, count = count } end
end

--- Obsah bedny a jejího logistického bodu.
local function contents(owner) return owner.get_inventory(defines.inventory.chest).get_contents() end

--- Kolik čeho bednám zóny chybí a ještě to pro ně nikdo neveze.
--- @param network LuaLogisticNetwork
--- @return table<string, { name: string, quality: string, count: integer }>
local function shortages(network)
  local missing = {}
  for _, point in pairs(network.requester_points) do
    if point.owner.type == "logistic-container" and point.enabled then
      local have = {}
      for _, item in pairs(contents(point.owner)) do add(have, item.name, item.quality, item.count) end
      for _, item in pairs(point.targeted_items_deliver) do add(have, item.name, item.quality or "normal", item.count) end
      for _, filter in pairs(point.filters or {}) do
        local quality = filter.quality or "normal"
        local count = 0
        if filter.comparator == nil or filter.comparator == "=" then
          local entry = have[key_of(filter.name, quality)]
          count = entry and entry.count or 0
        else
          -- Požadavek na rozsah kvalit („aspoň…“): počítá se obsah ve všech kvalitách, objednává se uvedená.
          for _, entry in pairs(have) do
            if entry.name == filter.name then count = count + entry.count end
          end
        end
        if filter.count > count then add(missing, filter.name, quality, filter.count - count) end
      end
    end
  end
  return missing
end

--- Volné zboží v bednách bodů (bez kusů, pro které už robot letí).
local function available(points)
  local free, seen = {}, {}
  for _, point in pairs(points) do
    local owner = point.owner
    if owner.type == "logistic-container" and not seen[owner.unit_number] then
      seen[owner.unit_number] = true
      for _, item in pairs(contents(owner)) do add(free, item.name, item.quality, item.count) end
      for _, item in pairs(point.targeted_items_pickup) do add(free, item.name, item.quality or "normal", -item.count) end
    end
  end
  return free
end

--- Volné zboží v nabízejících a skladových bednách zóny.
local function free_in_zone(network)
  local free = available(network.provider_points)
  for key, entry in pairs(available(network.storage_points)) do
    if free[key] then free[key].count = free[key].count + entry.count else free[key] = entry end
  end
  return free
end

--- Chybí bednám zóny zboží, které v ní nikdo nenabízí?
--- @param zone WifiZone
--- @return boolean
function M.is_short(zone)
  local network = zone.stores.outlet.valid and zone.stores.outlet.logistic_network
  if not network then return false end
  local free = free_in_zone(network)
  for key, entry in pairs(shortages(network)) do
    if entry.count > (free[key] and free[key].count or 0) then return true end
  end
  return false
end

--- Přesune zboží mezi skrytými bednami po balících, aby se zachovala kvalita, poškození i zkáza.
--- @param from LuaEntity
--- @param to LuaEntity
--- @param limits table<string, { count: integer }>|nil nejvyšší počty podle předmětu, nil = vše
local function move(from, to, limits)
  local source, target = from.get_inventory(defines.inventory.chest), to.get_inventory(defines.inventory.chest)
  for i = 1, #source do
    local stack = source[i]
    if stack.valid_for_read then
      local limit = limits and limits[key_of(stack.name, stack.quality.name)]
      local count = limits and math.min(limit and limit.count or 0, stack.count) or stack.count
      if count > 0 then
        local moved
        if count == stack.count then
          moved = target.insert(stack)
          if moved > 0 then stack.count = stack.count - moved end
        else
          local empty = target.find_empty_stack()
          moved = empty and empty.set_stack(stack) and count or 0
          if moved > 0 then
            empty.count = count
            stack.count = stack.count - count
          end
        end
        if limit then limit.count = limit.count - moved end
      end
    end
  end
  target.sort_and_merge()
end

--- Zapíše požadavky do poptávkové bedny vysílače, jen když se změnily.
local function set_requests(zone, requests)
  local filters, signature = {}, {}
  for _, entry in pairs(requests) do
    filters[#filters + 1] = {
      value = { type = "item", name = entry.name, quality = entry.quality, comparator = "=" }, min = entry.count,
    }
    signature[#signature + 1] = entry.name .. "/" .. entry.quality .. "=" .. entry.count
  end
  local text = table.concat(signature, ";")
  if text == zone.request_signature then return end
  zone.request_signature = text
  local point = zone.stores.intake.get_requester_point()
  local section = point.get_section(1) or point.add_section()
  section.filters = filters
end

--- Postaví skryté bedny vysílače, pokud chybějí, a srovná jejich strany.
--- @param zone WifiZone
function M.ensure(zone)
  local entity = zone.entity
  local base = channels.parse_force_name(entity.force.name)
  zone.stores = zone.stores or {}
  for role, force in pairs({ intake = base, outlet = entity.force.name, back = base }) do
    local store = zone.stores[role]
    if not (store and store.valid) then
      store = entity.surface.create_entity({ name = hidden.STORE_PREFIX .. role, position = entity.position, force = force })
      store.destructible = false
      zone.stores[role] = store
      if role == "intake" then zone.request_signature = nil end
    end
    store.force = force
  end
  if zone.stores.salvage then zone.stores.salvage.force = entity.force end
end

--- Nesou stavební roboti zóny ještě něco, co bude potřeba odložit?
local function has_cargo(network)
  for _, robot in pairs(network.construction_robots) do
    if not robot.get_inventory(defines.inventory.robot_cargo).is_empty() then return true end
  end
  return false
end

--- Postaví nebo odstraní bednu na zbourané věci a její obsah předá do outlet, odkud jde přebytek do pole.
--- Bez skladu by robot s nákladem zůstal viset. Má-li Wi-Fi vlastní skladovou bednu, nechá se práce na ní.
--- @param zone WifiZone
--- @param network LuaLogisticNetwork síť zóny
--- @param working boolean staví, bourá nebo vylepšuje se
local function update_salvage(zone, network, working)
  local stores = zone.stores
  if stores.salvage then
    move(stores.salvage, stores.outlet)
    local empty = stores.salvage.get_inventory(defines.inventory.chest).is_empty()
    if empty and not working and not has_cargo(network) then
      stores.salvage.destroy()
      stores.salvage = nil
    end
  elseif working and #network.storage_points == 0 then
    stores.salvage = zone.entity.surface.create_entity({
      name = hidden.STORE_PREFIX .. "salvage", position = zone.entity.position, force = zone.entity.force,
    })
    stores.salvage.destructible = false
  end
end

--- Jeden krok zásobování: převezme dovezené, vrátí přebytek a upraví objednávku.
--- Uzavřená Wi-Fi (bez zone.refill) bednám nic neobjednává a vrátí i to, co ještě přiletí. Materiál na převzaté duchy a vylepšení
--- se objednává vždy, jinak by je nikdo nepostavil.
--- Objednávka = chybí − volné v zóně. Zboží na cestě do vysílače odečítá engine sám, proto se nic neobjedná dvakrát.
--- @param zone WifiZone
function M.update(zone)
  local stores = zone.stores
  local _, channel = channels.parse_force_name(zone.entity.force.name)
  local network = stores.outlet.logistic_network
  if not channel or not network then
    set_requests(zone, {})
    return
  end
  move(stores.intake, stores.outlet)
  -- Bez stavebních robotů by nová bedna jen ležela ve vysílači.
  local upgrading = network.all_construction_robots > 0 and upgrades.pending(network) or {}
  update_salvage(zone, network, zone.priorities ~= nil or #upgrading > 0)

  local missing = zone.refill and shortages(network) or {}
  local function need(name, quality, count) add(missing, name, quality, count) end
  jobs.materials(zone, need)
  upgrades.materials(upgrading, need)
  local surplus = available({ stores.outlet.get_logistic_point(defines.logistic_member_index.logistic_container) })
  for key, entry in pairs(surplus) do entry.count = entry.count - (missing[key] and missing[key].count or 0) end
  move(stores.outlet, stores.back, surplus)

  if next(missing) then
    local free = free_in_zone(network)
    for key, entry in pairs(missing) do
      local limit = prototypes.item[entry.name].stack_size * MAX_STACKS
      entry.count = math.min(limit, entry.count - (free[key] and free[key].count or 0))
      if entry.count <= 0 then missing[key] = nil end
    end
  end
  set_requests(zone, missing)
end

--- Zánik vysílače: obsah skrytých beden vysype na zem a označí k odvozu do pole.
--- @param zone WifiZone
function M.remove(zone)
  for _, store in pairs(zone.stores or {}) do
    if store.valid then
      local base = channels.parse_force_name(zone.force_name)
      local inventory = store.get_inventory(defines.inventory.chest)
      for i = 1, #inventory do
        if inventory[i].valid_for_read then
          store.surface.spill_item_stack({ position = store.position, stack = inventory[i], force = base, allow_belts = false })
        end
      end
      store.destroy()
    end
  end
end

return M
