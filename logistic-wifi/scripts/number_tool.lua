--- Wi-Fi ovladač: klik nebo tažení přes bedny otevře kalkulačku, klik na vysílač převezme jeho číslo,
--- pravé tlačítko vrátí bedny poli a Shift otevře kalkulačku i s převzatým číslem.
local badges = require("scripts.badges")
local channels = require("control.channels")
local hidden = require("scripts.hidden")
local zones = require("scripts.zones")

local M = {}

local FRAME = "lw_keypad"
local KEYS = { "7", "8", "9", "4", "5", "6", "1", "2", "3", "C", "0", "OK" }

--- @class WifiToolState
--- @field number integer|nil číslo převzaté z vysílače
--- @field entities LuaEntity[]|nil bedny, pro které je otevřená kalkulačka
--- @field fresh boolean|nil předvyplněné číslo se první číslicí přepíše

--- Stav ovladače hráče.
--- @return WifiToolState
local function state_of(player_index)
  storage.number_tool = storage.number_tool or {}
  storage.number_tool[player_index] = storage.number_tool[player_index] or {}
  return storage.number_tool[player_index]
end

--- Krátká zpráva u kurzoru.
local function say(player, text) player.create_local_flying_text({ text = text, create_at_cursor = true }) end

--- Zavře kalkulačku.
local function close(player)
  local frame = player.gui.screen[FRAME]
  if frame then frame.destroy() end
  state_of(player.index).entities = nil
end

--- Přiřadí bedny a ohlásí výsledek.
local function assign(player, entities, number)
  local changed, outside = zones.assign(entities, number)
  local zone = zones.find(channels.parse_force_name(player.force.name), number)
  local title = zone and zones.title(zone) or number
  badges.refresh_all()
  if number == 0 then
    say(player, { "logistic-wifi.assigned-field", changed })
  elseif outside > 0 then
    say(player, { "logistic-wifi.assigned-outside", title, changed, outside })
  else
    say(player, { "logistic-wifi.assigned", title, changed })
  end
end

--- Otevře kalkulačku pro dané bedny.
local function open(player, entities)
  close(player)
  local state = state_of(player.index)
  state.entities, state.fresh = entities, true
  local common = zones.number(entities[1])
  for _, entity in pairs(entities) do
    if zones.number(entity) ~= common then common = nil break end
  end
  local frame = player.gui.screen.add({ type = "frame", name = FRAME, direction = "vertical", caption = { "logistic-wifi.keypad-title", #entities } })
  local box = frame.add({ type = "textfield", name = "lw_value", text = common and tostring(common) or "", numeric = true })
  box.style.width = 132
  local grid = frame.add({ type = "table", name = "lw_keys", column_count = 3 })
  for _, key in ipairs(KEYS) do
    local button = grid.add({ type = "button", name = "lw_key_" .. key, caption = key, style = key == "OK" and "confirm_button_without_tooltip" or nil })
    button.style.minimal_width, button.style.maximal_width, button.style.height = 40, 40, 36
    button.style.padding = 0
  end
  local status = frame.add({ type = "label", name = "lw_status", caption = { "logistic-wifi.keypad-hint" } })
  status.style.single_line = false
  status.style.maximal_width = 132
  frame.force_auto_center()
  player.opened = frame
  box.focus()
  box.select_all()
end

--- Potvrdí číslo z kalkulačky; neexistující Wi-Fi odmítne a nechá okno otevřené.
local function confirm(player)
  local frame, entities = player.gui.screen[FRAME], state_of(player.index).entities
  if not (frame and entities) then return end
  local number = tonumber(frame.lw_value.text)
  if not number then return end
  if number ~= 0 and not zones.find(channels.parse_force_name(player.force.name), number) then
    frame.lw_status.caption = { "logistic-wifi.number-missing", number }
    return
  end
  close(player)
  assign(player, entities, number)
end

--- Vybere z označených entit ty, které patří hráči a jdou přiřadit; zvlášť vrátí první vysílač.
local function sort_out(player, entities)
  local base, chests, transmitter = channels.parse_force_name(player.force.name), {}, nil
  for _, entity in pairs(entities) do
    if entity.valid and channels.parse_force_name(entity.force.name) == base then
      if zones.is_assignable(entity) then
        chests[#chests + 1] = entity
      elseif entity.name == zones.TRANSMITTER then
        transmitter = transmitter or entity
      end
    end
  end
  return chests, transmitter
end

--- Levé tlačítko: převezme číslo z vysílače, přiřadí převzaté číslo, nebo otevře kalkulačku.
function M.on_selected_area(event)
  if event.item ~= zones.TOOL then return end
  local player, state = game.get_player(event.player_index), state_of(event.player_index)
  local chests, transmitter = sort_out(player, event.entities)
  if #chests == 0 then
    if transmitter then
      state.number = zones.number(transmitter)
      say(player, { "logistic-wifi.number-taken-over", zones.title(zones.get(transmitter)) })
    end
  elseif state.number and (state.number == 0 or zones.find(channels.parse_force_name(player.force.name), state.number)) then
    assign(player, chests, state.number)
  else
    open(player, chests)
  end
end

--- Shift + levé tlačítko: kalkulačka i s převzatým číslem.
function M.on_alt_selected_area(event)
  if event.item ~= zones.TOOL then return end
  local player = game.get_player(event.player_index)
  local chests = sort_out(player, event.entities)
  if #chests > 0 then open(player, chests) end
end

--- Pravé tlačítko: bedny zpět do pole. Vrátí i běžné roboporty, které mají číslo ze savu původního modu.
function M.on_reverse_selected_area(event)
  if event.item ~= zones.TOOL then return end
  local player = game.get_player(event.player_index)
  local result = sort_out(player, event.entities)
  for _, entity in pairs(event.entities) do
    -- Skryté dílky oblasti jsou také roboporty; vrácené do pole by Wi-Fi vzaly pokrytí
    local ordinary = entity.type == "roboport" and entity.name ~= zones.TRANSMITTER and entity.name ~= zones.CHARGER and not hidden.is_hidden(entity.name)
    if ordinary and zones.number(entity) > 0 then
      result[#result + 1] = entity
    end
  end
  if #result > 0 then assign(player, result, 0) end
end

--- Změna předmětu v ruce: ukáže nebo schová čísla; odložený ovladač zapomene převzaté číslo.
function M.on_cursor_changed(event)
  local player = game.get_player(event.player_index)
  if not badges.holds_tool(player) then state_of(event.player_index).number = nil end
  badges.refresh(player)
end

--- Klik na tlačítko kalkulačky.
function M.on_click(event)
  local element = event.element
  local key = string.match(element.name, "^lw_key_(%w+)$")
  if not key then return end
  local player, state = game.get_player(event.player_index), state_of(event.player_index)
  if key == "OK" then return confirm(player) end
  local box = player.gui.screen[FRAME].lw_value
  if key == "C" then box.text = "" else box.text = (state.fresh and "" or box.text) .. key end
  state.fresh = false
end

--- Psaní na klávesnici.
function M.on_text_changed(event)
  if event.element.name == "lw_value" then state_of(event.player_index).fresh = false end
end

--- Enter v poli kalkulačky.
function M.on_confirmed(event)
  if event.element.name == "lw_value" then confirm(game.get_player(event.player_index)) end
end

--- Zavření klávesou E nebo Esc.
function M.on_closed(event)
  if event.element and event.element.valid and event.element.name == FRAME then close(game.get_player(event.player_index)) end
end

return M
