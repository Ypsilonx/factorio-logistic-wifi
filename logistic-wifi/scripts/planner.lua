--- Plánovač bourání a vylepšení v ruce hráče. Hra s ním dosáhne jen na budovy hráčovy force, ne na bedny s číslem ani na práci
--- převzatou Wi-Fi; tady se výběr hráče uplatní i na ně.
local channels = require("control.channels")
local jobs = require("scripts.jobs")
local crosses = require("scripts.crosses")
local zones = require("scripts.zones")

local M = {}

M.UPGRADE_PLANNER = "upgrade-planner"
local HALF = 0.05 -- polovina plošky ve středu bedny, kterou se plánovač použije jen na ni

--- Strany všech Wi-Fi hráče.
local function wifi_forces(base_name)
  local result = {}
  for name in pairs(game.forces) do
    local base, number = channels.parse_force_name(name)
    if number and base == base_name then result[#result + 1] = name end
  end
  return result
end

--- Zavolá funkci s plánovačem jako předmětem; z plánovače v knihovně udělá dočasný, ať platí jeho filtry.
local function with_planner(event, run)
  if event.stack and event.stack.valid_for_read then return run(event.stack) end
  if not event.record then return end
  local inventory = game.create_inventory(1)
  inventory[1].import_stack(event.record.export_record())
  if inventory[1].valid_for_read then run(inventory[1]) end
  inventory.destroy()
end

--- Označí k bourání i budovy s číslem a smaže převzaté duchy. Filtry plánovače vyhodnotí hra: budovy na chvíli
--- dostanou force hráče a co plánovač nevybral, vrátí se zpět.
--- @param surface LuaSurface
--- @param selection BoundingBox
--- @param base_name string strana hráče
--- @param player LuaPlayer|nil
--- @param planner LuaItemStack|nil nil = bez filtrů
function M.mark(surface, selection, base_name, player, planner)
  local forces, moved = wifi_forces(base_name), {}
  if #forces == 0 then return end
  for _, entity in pairs(surface.find_entities_filtered({ area = selection, force = forces })) do
    local building = zones.is_assignable(entity) or entity.name == zones.TRANSMITTER
    local ghost = entity.type == "entity-ghost" or entity.type == "tile-ghost"
    if ghost or building and not entity.to_be_deconstructed() then
      moved[#moved + 1] = { entity = entity, force = entity.force.name, building = building }
    end
  end
  if #moved == 0 then return end
  for _, item in pairs(moved) do item.entity.force = base_name end
  -- Volitelný argument nesmí být výslovně nil, v tabulce prostě chybí.
  surface.deconstruct_area({ area = selection, force = base_name, player = player, item = planner })
  jobs.prune_homes()
  for _, item in pairs(moved) do
    local entity = item.entity
    if item.building and entity.valid then
      if not entity.to_be_deconstructed() then
        entity.force = item.force
      else
        local _, number = channels.parse_force_name(item.force)
        jobs.homes()[entity.unit_number] = { entity = entity, number = number }
        if entity.name == zones.TRANSMITTER then
          -- Vysílač musí do pole přejít celý, i s dílky, bednami a letícími roboty.
          entity.force = item.force
          zones.assign({ entity }, 0)
        end
      end
    end
  end
end

--- Zruší bourání převzaté Wi-Fi sítěmi; budovám vrátí číslo on_cancelled. Hráče hra u cizí force odmítne.
--- @param surface LuaSurface
--- @param selection BoundingBox
--- @param base_name string strana hráče
--- @param planner LuaItemStack|nil nil = bez filtrů
function M.unmark(surface, selection, base_name, planner)
  for _, force in pairs(wifi_forces(base_name)) do
    surface.cancel_deconstruct_area({ area = selection, force = force, item = planner })
  end
end

--- Hráč vybral plochu plánovačem; s Shiftem bourání ruší.
function M.on_area(event)
  local player = game.get_player(event.player_index)
  with_planner(event, function(planner)
    local base_name = channels.parse_force_name(player.force.name)
    if event.alt then
      M.unmark(event.surface, event.area, base_name, planner)
    else
      M.mark(event.surface, event.area, base_name, player, planner)
    end
  end)
end

--- Bourání je zrušené: budova se vrátí, kam patřila. Číslo vysílače mohl mezitím dostat jiný.
function M.on_cancelled(event)
  local entity = event.entity
  crosses.hide(entity)
  local home = entity.unit_number and jobs.homes()[entity.unit_number]
  if not home then return end
  storage.homes[entity.unit_number] = nil
  -- Číslo mohlo mezitím zaniknout snížením limitu sítí.
  local number, base_name = home.number < storage.channelLimit and home.number or 0, channels.parse_force_name(entity.force.name)
  if entity.name == zones.TRANSMITTER and (zones.find(base_name, number) or zones.is_reserved(base_name, number)) then
    number = zones.free_channel(base_name) or 0
  end
  zones.assign({ entity }, number)
end

--- Vrátí bednu do stavu, v jakém byla před výběrem.
local function restore(item)
  local entity = item.entity
  if not entity.valid then return end
  if entity.to_be_upgraded() then entity.cancel_upgrade(entity.force) end
  if item.target then entity.order_upgrade({ force = entity.force, target = item.target }) end
end

--- Označí k vylepšení (nebo zruší označení) bedny s číslem v ploše. Bedny, které z plochy mezitím vypadly, vrátí zpět.
--- @param surface LuaSurface
--- @param selection BoundingBox
--- @param base_name string strana hráče
--- @param cancel boolean rušit označení
--- @param planner LuaItemStack
--- @param touched table<integer, table> bedny, kterých se tento výběr už dotkl, a jejich původní stav; funkce ho upraví
function M.upgrade(surface, selection, base_name, cancel, planner, touched)
  local forces, inside = wifi_forces(base_name), {}
  if #forces == 0 then return end
  for _, entity in pairs(surface.find_entities_filtered({
    area = selection, force = forces, type = { "logistic-container", "infinity-container" },
  })) do
    if zones.is_assignable(entity) and not entity.to_be_deconstructed() then
      inside[entity.unit_number] = true
      if not touched[entity.unit_number] then
        local item = { entity = entity }
        if entity.to_be_upgraded() then
          local target, quality = entity.get_upgrade_target()
          item.target = { name = target.name, quality = quality.name }
        end
        touched[entity.unit_number] = item
        local x, y = entity.position.x, entity.position.y
        local order = { area = { { x - HALF, y - HALF }, { x + HALF, y + HALF } }, force = entity.force, item = planner }
        if cancel then surface.cancel_upgrade_area(order) else surface.upgrade_area(order) end
      end
    end
  end
  for unit_number, item in pairs(touched) do
    if not inside[unit_number] then
      restore(item)
      touched[unit_number] = nil
    end
  end
end

--- Zapomene (dokončený výběr) nebo vrátí zpět (zrušený výběr) bedny, kterých se výběr hráče dotkl.
local function end_selection(player_index, undo)
  storage.upgrade_selections = storage.upgrade_selections or {}
  local selection = storage.upgrade_selections[player_index]
  if undo and selection then
    for _, item in pairs(selection.touched) do restore(item) end
  end
  storage.upgrade_selections[player_index] = nil
end

--- Hráč táhne plánovačem vylepšení. Puštění tlačítka hra modu neohlásí, bedny se proto značí průběžně.
function M.on_upgrade_selection(event)
  if event.item ~= M.UPGRADE_PLANNER then return end
  local modes = defines.selection_mode
  local current = storage.upgrade_selections and storage.upgrade_selections[event.player_index]
  if event.name == defines.events.on_player_start_selected_area then
    end_selection(event.player_index, false)
  elseif current and current.mode ~= event.selection_mode then
    end_selection(event.player_index, true) -- během tažení přibyl nebo zmizel Shift
  end
  if event.selection_mode ~= modes.select and event.selection_mode ~= modes.alt_select then return end
  local selection = storage.upgrade_selections and storage.upgrade_selections[event.player_index]
  if not selection then
    selection = { mode = event.selection_mode, touched = {} }
    storage.upgrade_selections = storage.upgrade_selections or {}
    storage.upgrade_selections[event.player_index] = selection
  end
  local player = game.get_player(event.player_index)
  with_planner({ stack = player.cursor_stack, record = player.cursor_record }, function(planner)
    if planner.name ~= M.UPGRADE_PLANNER then return end
    M.upgrade(event.surface, event.area, (channels.parse_force_name(player.force.name)),
      event.selection_mode == modes.alt_select, planner, selection.touched)
  end)
end

--- Hráč výběr zrušil, aniž pustil tlačítko.
function M.on_upgrade_selection_cancelled(event)
  if event.item == M.UPGRADE_PLANNER then end_selection(event.player_index, true) end
end

return M
