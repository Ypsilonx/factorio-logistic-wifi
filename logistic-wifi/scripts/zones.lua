--- Wi-Fi zóny: evidence vysílačů, přidělování volných sítí a dílky oblasti.
--- Číslo sítě se neukládá, je vždy dané stranou (force) vysílače.
local channels = require("control.channels")
local area = require("scripts.area")
local hidden = require("scripts.hidden")
local jobs = require("scripts.jobs")
local robots = require("scripts.robots")
local supply = require("scripts.supply")

local M = {}

M.TRANSMITTER = "logistic-wifi-transmitter"
M.CHARGER = "logistic-wifi-charger"
M.TOOL = "logistic-channel-changer" -- Wi-Fi ovladač; jméno je z původního modu kvůli uloženým hrám
M.MAX_AREA_SETTING = "logistic-wifi-max-area"

--- @class WifiZone
--- @field entity LuaEntity vysílač
--- @field slot integer pořadí, podle kterého se práce vysílačů rozkládá do různých ticků (scripts/commands.lua)
--- @field area WifiArea platná oblast, podle které stojí dílky
--- @field manual WifiArea oblast nastavená hráčem; platí pro rozměry, které neřídí signál
--- @field area_signals table|nil rozměry naposledy přečtené ze signálů (klíče jako WifiArea)
--- @field cells LuaEntity[] neviditelné dílky oblasti
--- @field borrowed table<string, { name: string, quality: string, count: integer }> půjčení roboti podle druhu
--- @field incoming LuaEntity[] půjčení roboti, kteří do zóny teprve letí
--- @field robot_state { lines: table[], problem: string|nil }|nil počty robotů a překážka pro panel (scripts/robots.lua)
--- @field force_name string strana vysílače; po jeho zániku se podle ní dohledají letící roboti
--- @field surface LuaSurface
--- @field stores table<string, LuaEntity> skryté bedny intake, outlet, back a podle potřeby salvage (scripts/supply.lua)
--- @field priorities table<string, integer>|nil priorita stavění a bourání ze signálů (scripts/jobs.lua)
--- @field claims table<string, LuaEntity[]>|nil převzatí duchové a bourané budovy podle druhu práce
--- @field request_signature string|nil naposledy zapsaná objednávka
--- @field name string|nil jméno od hráče (smí obsahovat rich text), jen popisek; síť určuje číslo
--- @field map_objects LuaRenderObject[]|nil oblast nakreslená na mapě
--- @field refill boolean|nil doplňovat z pole, co ve Wi-Fi chybí; nil = uzavřená Wi-Fi

--- Přepnutí entity do sítě; dodá control.lua, kde je převzatá logika sítí.
--- @type fun(entity: LuaEntity, channel: integer)
local set_channel

--- Hlášení, že se vysílač změnil (číslo, oblast, jméno) nebo zanikl; poslouchá mapa (scripts/map_view.lua).
--- @type fun(zone: WifiZone)
local on_changed, on_removed

--- Napojí modul na převzatou logiku sítí a na mapu.
--- @param functions { set_channel: fun(entity: LuaEntity, channel: integer), on_changed: fun(zone: WifiZone), on_removed: fun(zone: WifiZone) }
function M.setup(functions)
  set_channel, on_changed, on_removed = functions.set_channel, functions.on_changed, functions.on_removed
end

--- Největší povolený obsah oblasti (nastavení mapy).
--- @return integer
function M.max_area() return settings.global[M.MAX_AREA_SETTING].value end

--- Zóna vysílače.
--- @param entity LuaEntity|nil
--- @return WifiZone|nil
function M.get(entity)
  return entity and entity.valid and entity.name == M.TRANSMITTER and storage.zones[entity.unit_number] or nil
end

--- Popisek vysílače pro hráče: číslo a případně jméno.
--- @param zone WifiZone
--- @return string
function M.title(zone)
  return M.number(zone.entity) .. (zone.name and " " .. zone.name or "")
end

--- Pojmenuje Wi-Fi.
--- @param zone WifiZone
--- @param name string|nil prázdné jméno se bere jako žádné
function M.set_name(zone, name)
  zone.name = name ~= "" and name or nil
  on_changed(zone)
end

--- Typy entit, kterým hráč dává číslo ovladačem (k nim ještě nabíječka).
local CHEST_TYPES = { "logistic-container", "infinity-container" }

--- Číslo Wi-Fi, do které entita patří; 0 = pole.
--- @param entity LuaEntity
--- @return integer
function M.number(entity) return select(2, channels.parse_force_name(entity.force.name)) or 0 end

--- Jde entitě přiřadit číslo ovladačem?
--- @param entity LuaEntity
--- @return boolean
function M.is_assignable(entity)
  if not entity.valid or hidden.is_hidden(entity.name) then return false end
  if entity.name == M.CHARGER then return true end
  return (entity.type == "logistic-container" or entity.type == "infinity-container") and entity.prototype.logistic_mode ~= nil
end

--- Bedny a nabíječky na povrchu, které patří dané straně.
--- @param surface LuaSurface
--- @param forces ForceID|ForceID[]
--- @return LuaEntity[]
local function assignable(surface, forces)
  local result = {}
  for _, filter in pairs({ { type = CHEST_TYPES, force = forces }, { name = M.CHARGER, force = forces } }) do
    for _, entity in pairs(surface.find_entities_filtered(filter)) do
      if M.is_assignable(entity) then result[#result + 1] = entity end
    end
  end
  return result
end

--- Všechny očíslované budovy hráče na povrchu: bedny, nabíječky i vysílače (včetně čísla 0).
--- @param surface LuaSurface
--- @param force LuaForce
--- @return LuaEntity[]
function M.numbered(surface, force)
  local base_name = channels.parse_force_name(force.name)
  local forces = {}
  for name in pairs(game.forces) do
    if channels.parse_force_name(name) == base_name then forces[#forces + 1] = name end
  end
  local result = assignable(surface, forces)
  for _, zone in pairs(storage.zones) do
    local entity = zone.entity
    if entity.valid and entity.surface == surface and channels.parse_force_name(entity.force.name) == base_name then
      result[#result + 1] = entity
    end
  end
  return result
end

--- Vysílač s daným číslem.
--- @param base_name string strana hráče
--- @param number integer
--- @return WifiZone|nil
function M.find(base_name, number)
  for _, zone in pairs(storage.zones) do
    if zone.entity.valid and zone.entity.force.name == channels.to_force_name(base_name, number) then return zone end
  end
end

--- Zamluví číslo pro ducha vysílače, než ho roboti postaví.
--- @param base_name string
--- @param number integer
--- @param ghost LuaEntity
function M.reserve(base_name, number, ghost)
  storage.reserved = storage.reserved or {}
  storage.reserved[channels.to_force_name(base_name, number)] = ghost
end

--- Čeká na číslo duch vysílače?
--- @param base_name string
--- @param number integer
--- @return boolean
function M.is_reserved(base_name, number)
  local ghost = storage.reserved and storage.reserved[channels.to_force_name(base_name, number)]
  return ghost ~= nil and ghost.valid
end

--- Stojí entita v oblasti vysílače?
--- @param zone WifiZone
--- @param entity LuaEntity
--- @return boolean
function M.contains(zone, entity)
  if zone.entity.surface ~= entity.surface then return false end
  return area.contains(area.rectangle(zone.area, zone.entity.position), entity.position)
end

--- Bedny a nabíječky, které patří vysílači.
--- @param zone WifiZone
--- @return LuaEntity[]
function M.members(zone)
  if M.number(zone.entity) == 0 then return {} end
  return assignable(zone.entity.surface, zone.entity.force)
end

--- Kolik beden a nabíječek vysílače stojí mimo jeho oblast, takže čekají bez sítě.
--- @param zone WifiZone
--- @return integer
function M.outside(zone)
  local count = 0
  for _, entity in pairs(M.members(zone)) do
    if not entity.logistic_network then count = count + 1 end
  end
  return count
end

--- Přiřadí entitám číslo.
--- @param entities LuaEntity[]
--- @param number integer
--- @return integer changed kolika entitám patří nové číslo
--- @return integer outside kolik z nich je mimo oblast své Wi-Fi
function M.assign(entities, number)
  local changed, outside = 0, 0
  for _, entity in pairs(entities) do
    if entity.valid then
      set_channel(entity, number)
      changed = changed + 1
      if number > 0 and not entity.logistic_network then outside = outside + 1 end
    end
  end
  return changed, outside
end

--- Může mít vysílač toto číslo?
--- @param zone WifiZone
--- @param number number|nil
--- @return string|nil problem invalid | taken (texty number-* v locale)
function M.check_number(zone, number)
  if number == M.number(zone.entity) then return nil end
  if not number or number < 1 or number >= storage.channelLimit or number ~= math.floor(number) then return "invalid" end
  local base_name = channels.parse_force_name(zone.entity.force.name)
  if M.find(base_name, number) or M.is_reserved(base_name, number) then return "taken" end
end

--- Změní číslo vysílače; jeho bedny a nabíječky se přečíslují s ním.
--- @param zone WifiZone
--- @param number integer
--- @return string|nil problem viz check_number
function M.renumber(zone, number)
  local problem, old = M.check_number(zone, number), M.number(zone.entity)
  if problem or number == old then return problem end
  local followers = M.members(zone)
  set_channel(zone.entity, number)
  M.assign(followers, number)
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

--- Uvede platnou oblast do souladu s ručním nastavením a signály. Neplatná kombinace nechá poslední platnou oblast.
--- @param zone WifiZone
--- @return boolean changed
local function update_area(zone)
  local wanted = zone.manual
  -- Samotné ruční nastavení se znovu nekontroluje: po snížení limitu v nastavení mapy si vysílač velikost nechá.
  if zone.area_signals then wanted = area.normalize(area.merge(zone.manual, zone.area_signals), M.max_area()) end
  if not wanted or area.equal(wanted, zone.area) then return false end
  zone.area = wanted
  rebuild_cells(zone)
  on_changed(zone)
  return true
end

--- Převezme rozměry ze signálů.
--- @param zone WifiZone
--- @param signals table rozměry, které signál řídí; prázdná = platí ruční nastavení
--- @return boolean signals_changed
--- @return boolean area_changed
function M.set_area_signals(zone, signals)
  local signals_changed = not area.equal(signals, zone.area_signals)
  zone.area_signals = next(signals) and signals or nil
  -- I beze změny signálu: neplatnou kombinaci mohlo opravit zvýšení limitu v nastavení mapy.
  return signals_changed, update_area(zone)
end

--- Nastaví oblast vysílače ručně; rozměry řízené signálem se projeví až po jeho zrušení.
--- @param zone WifiZone
--- @param wanted WifiArea
--- @return string|nil problem důvod odmítnutí (viz area.normalize)
--- @return integer|nil orphans počet beden, které zůstaly mimo oblast bez sítě
function M.set_area(zone, wanted)
  local normalized, problem = area.normalize(wanted, M.max_area())
  if not normalized then return problem end
  zone.manual = normalized
  update_area(zone)
  return nil, M.outside(zone)
end

--- Doplní údaje, které zóně chybějí (nový vysílač nebo uložená hra ze starší verze).
local function complete(zone)
  if not zone.slot then
    -- Ne unit_number: u pravidelně stavěných vysílačů má stejný zbytek po dělení a všechny by běžely v jednom ticku.
    storage.next_slot = (storage.next_slot or 0) + 1
    zone.slot = storage.next_slot
  end
  zone.manual = zone.manual or zone.area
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
      on_removed(zone)
      jobs.release(zone)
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
    if not used[channel] and not M.is_reserved(base_name, channel) then
      if not game.forces[channels.to_force_name(base_name, channel)] then return channel end
      fallback = fallback or channel
    end
  end
  return fallback
end

--- Postavený vysílač zaeviduje, dá mu vlastní síť (pokud ji ještě nemá) a postaví dílky oblasti.
--- @param entity LuaEntity
--- @param settings { area: WifiArea|nil, refill: boolean|nil, name: string|nil }|nil převzaté nastavení, jinak výchozí
--- @param number integer|nil číslo zamluvené duchem; když ho mezitím má jiný vysílač, dostane volné
function M.on_built(entity, settings, number)
  settings = settings or {}
  local base_name, channel = channels.parse_force_name(entity.force.name)
  if not channel then
    channel = number and number > 0 and number < storage.channelLimit and not M.find(base_name, number) and number or M.free_channel(base_name)
    if channel then
      set_channel(entity, channel)
    else
      entity.force.print({ "logistic-wifi.no-free-network", storage.channelLimit - 1 })
    end
  end
  local zone = {
    entity = entity, cells = {}, refill = settings.refill, name = settings.name,
    area = settings.area and area.normalize(settings.area, M.max_area()) or area.default(M.max_area()),
  }
  complete(zone)
  storage.zones[entity.unit_number] = zone
  script.register_on_object_destroyed(entity)
  -- Vysílač by jinak posílal obsah své sítě na stejný drát, ze kterého čte požadavky. Z blueprintu platí volba hráče.
  if not next(settings) then entity.get_or_create_control_behavior().read_items_mode = defines.control_behavior.roboport.read_items_mode.none end
  rebuild_cells(zone)
  on_changed(zone)
end

--- Postavená nabíječka se připojí k zóně, v jejíž oblasti stojí; v překryvu k nejbližšímu vysílači.
--- @param entity LuaEntity
function M.on_charger_built(entity)
  local base_name, channel = channels.parse_force_name(entity.force.name)
  if channel then return end
  local position, best, best_distance = entity.position, nil, nil
  for _, zone in pairs(storage.zones) do
    local owner = zone.entity
    if owner.valid and channels.parse_force_name(owner.force.name) == base_name and M.contains(zone, entity) then
      local dx, dy = position.x - owner.position.x, position.y - owner.position.y
      local distance = dx * dx + dy * dy
      if not best or distance < best_distance then best, best_distance = owner, distance end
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
    M.on_built(destination, original and { area = original.manual, refill = original.refill, name = original.name })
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
    jobs.release(zone)
    release_flying(zone, entity.force.name)
    zone.force_name = entity.force.name
    supply.ensure(zone)
    if not select(2, channels.parse_force_name(zone.force_name)) then zone.borrowed, zone.incoming = {}, {} end
    on_changed(zone)
  end
end

--- Uklidí záznam a dílky zaniklého vysílače (těžba, zničení i odstranění skriptem).
--- @param unit_number integer
function M.on_destroyed(unit_number)
  local zone = storage.zones[unit_number]
  if not zone then return end
  on_removed(zone)
  jobs.release(zone)
  supply.remove(zone)
  destroy_cells(zone.cells)
  release_flying(zone, (channels.parse_force_name(zone.force_name)))
  storage.zones[unit_number] = nil
end

return M
