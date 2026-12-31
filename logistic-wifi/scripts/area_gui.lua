--- Panel vysílače vedle jeho okna (jméno, číslo, oblast, doplňování z pole) a zvýraznění oblasti na mapě hry.
--- Nativní okno zůstává (vkládají se v něm roboti), panel je k němu jen ukotvený.
local area = require("scripts.area")
local badges = require("scripts.badges")
local colors = require("scripts.colors")
local jobs = require("scripts.jobs")
local supply = require("scripts.supply")
local upgrades = require("scripts.upgrades")
local zones = require("scripts.zones")

local M = {}

local FRAME = "lw_area_frame"
local FIELDS = area.FIELDS
local NAME_WIDTH = 160 -- laditelná šířka pole se jménem v pixelech

--- Smaže oblast nakreslenou panelem.
local function clear_outline(player_index)
  for _, object in pairs(storage.area_outlines and storage.area_outlines[player_index] or {}) do
    if object.valid then object.destroy() end
  end
  if storage.area_outlines then storage.area_outlines[player_index] = nil end
end

--- Nakreslí hráči rozepsanou oblast (vidí ji jen on).
local function draw_outline(player_index, entity, shape, color)
  clear_outline(player_index)
  storage.area_outlines = storage.area_outlines or {}
  storage.area_outlines[player_index] = badges.draw_area(player_index, entity, shape, color)
end

--- Přečte rozměry z polí panelu.
--- @return WifiArea|nil nil = některé pole není vyplněné číslem
local function read_fields(frame)
  local result = {}
  for _, field in ipairs(FIELDS) do
    result[field] = tonumber(frame.lw_fields["lw_" .. field].text)
    if not result[field] then return nil end
  end
  return result
end

--- Zapíše oblast do polí panelu.
local function write_fields(frame, shape)
  for _, field in ipairs(FIELDS) do frame.lw_fields["lw_" .. field].text = tostring(shape[field]) end
end

--- Vypíše ke každému rozměru ikonu jeho signálu a hodnotu, která právě přichází.
local function show_signals(frame, zone)
  for _, field in ipairs(FIELDS) do
    local value = zone.area_signals and zone.area_signals[field]
    frame.lw_fields["lw_signal_" .. field].caption =
      "[virtual-signal=" .. area.signal_name(field) .. "]" .. (value and " " .. value or "")
  end
end

--- Přepočítá obsah a obrys podle rozepsaných hodnot a signálů; tlačítko povolí jen u platného ručního nastavení.
local function refresh(player_index, frame, zone)
  local wanted, max_area, number = read_fields(frame), zones.max_area(), tonumber(frame.lw_fields.lw_number.text)
  local entity, number_problem = zone.entity, zones.check_number(zone, number)
  local shape, problem
  if wanted then shape, problem = area.normalize(wanted, max_area) else problem = "incomplete" end
  frame.lw_apply.enabled = problem == nil and number_problem == nil
  local signal_problem
  if shape and zone.area_signals then
    wanted = area.merge(shape, zone.area_signals)
    shape, signal_problem = area.normalize(wanted, max_area)
    -- Neplatný signál nic nemění, ukáže se proto oblast, která platí dál.
    if signal_problem then shape = zone.area end
  end
  frame.lw_size.caption = { "logistic-wifi.area-size", wanted and wanted.width * wanted.height or "?", max_area }
  frame.lw_status.caption = problem and { "logistic-wifi.area-" .. problem, area.MIN_SIDE, area.MAX_SIDE } or ""
  if signal_problem then
    frame.lw_status.caption = { "logistic-wifi.signal-invalid", { "logistic-wifi.area-" .. signal_problem, area.MIN_SIDE, area.MAX_SIDE } }
  end
  if number_problem then frame.lw_status.caption = { "logistic-wifi.number-" .. number_problem, number or "?", storage.channelLimit - 1 } end
  if shape or wanted and wanted.width >= 1 and wanted.height >= 1 and wanted.width <= 1000 and wanted.height <= 1000 then
    if not shape then
      shape = { width = math.floor(wanted.width), height = math.floor(wanted.height), shift_x = 0, shift_y = 0 }
    end
    draw_outline(player_index, entity, shape, problem and colors.INVALID or colors.of(zones.number(entity)))
  else
    clear_outline(player_index)
  end
end

--- Panel hráče, pokud je otevřený a vysílač stále existuje.
--- @return LuaGuiElement|nil frame
--- @return WifiZone|nil zone
local function current(player)
  local frame = player.gui.relative[FRAME]
  local zone = zones.get(player.opened_gui_type == defines.gui_type.entity and player.opened or nil)
  if frame and zone then return frame, zone end
end

--- Odemkne nebo zamkne číslo. Zamčené je jen text, ať ho hráč nepřepíše omylem; odemčené doplní vysvětlení o bednách.
local function set_number_editing(frame, zone, editing)
  local fields, number = frame.lw_fields, tostring(zones.number(zone.entity))
  fields.lw_number.text, fields.lw_number_text.caption = number, number
  fields.lw_number.visible, fields.lw_number_text.visible = editing, not editing
  frame.lw_number_hint.visible = editing
  if editing then
    fields.lw_number.focus()
    fields.lw_number.select_all()
  end
end

--- Ukáže, kolik beden zůstalo mimo oblast.
local function show_outside(frame, zone)
  local outside = zones.outside(zone)
  frame.lw_outside.caption = outside > 0 and { "logistic-wifi.area-orphans", outside } or ""
end

--- Vypíše roboty, priority práce a důvod, proč ve Wi-Fi něco stojí.
local function show_status(frame, zone)
  local state, text = zone.robot_state or { lines = {} }, { "" }
  local function line(value)
    if #text > 1 then text[#text + 1] = "\n" end
    text[#text + 1] = value
  end
  for i, robot in ipairs(state.lines) do
    if i > 5 then break end -- přeložený text smí mít nejvýš 20 částí
    line({ robot.signal and "logistic-wifi.robots-signal" or "logistic-wifi.robots-request",
      "[entity=" .. robot.name .. ",quality=" .. robot.quality .. "]", robot.count, robot.wanted })
  end
  for _, kind in ipairs(jobs.KINDS) do
    local priority = zone.priorities and zone.priorities[kind]
    if priority then line({ "logistic-wifi.job-" .. kind, "[virtual-signal=" .. jobs.signal_name(kind) .. "]", priority }) end
  end
  frame.lw_robots.caption = text
  local problem = state.problem and "logistic-wifi.robots-" .. state.problem
  if upgrades.lacks_robots(zone) then problem = "logistic-wifi.upgrade-no-robots" end
  if not problem and not zone.refill and supply.is_short(zone) then problem = "logistic-wifi.refill-needed" end
  frame.lw_problem.caption = problem and { problem } or ""
end

--- Uloží číslo a rozměry z panelu do vysílače.
local function apply(player, frame, zone)
  local wanted, number = read_fields(frame), tonumber(frame.lw_fields.lw_number.text)
  if not wanted or zones.check_number(zone, number) then return end
  if not zones.set_area(zone, wanted) then
    write_fields(frame, zone.manual)
    zones.renumber(zone, number)
    set_number_editing(frame, zone, false)
    badges.refresh_all()
  end
  refresh(player.index, frame, zone)
  show_outside(frame, zone)
end

--- Otevření vysílače: postaví panel a ukáže oblast.
function M.on_opened(event)
  local zone = zones.get(event.entity)
  if not zone then return end
  local player = game.get_player(event.player_index)
  if player.gui.relative[FRAME] then player.gui.relative[FRAME].destroy() end
  local frame = player.gui.relative.add({
    type = "frame", name = FRAME, direction = "vertical", caption = { "logistic-wifi.panel-title" },
    anchor = { gui = defines.relative_gui_type.roboport_gui, position = defines.relative_gui_position.right, names = { zones.TRANSMITTER } },
  })
  local name_row = frame.add({ type = "flow", name = "lw_name_row", direction = "horizontal" })
  name_row.style.vertical_align = "center"
  name_row.add({ type = "label", caption = { "logistic-wifi.name" }, tooltip = { "logistic-wifi.name-tooltip" } })
  local name = name_row.add({ type = "textfield", name = "lw_name", text = zone.name or "", icon_selector = true })
  name.style.width = NAME_WIDTH
  local fields = frame.add({ type = "table", name = "lw_fields", column_count = 3 })
  fields.add({ type = "label", caption = { "logistic-wifi.number" }, tooltip = { "logistic-wifi.number-tooltip" } })
  local number = fields.add({ type = "textfield", name = "lw_number", text = "", numeric = true })
  number.style.width = 70
  fields.add({ type = "label", name = "lw_number_text" })
  fields.add({
    type = "sprite-button", name = "lw_number_edit", sprite = "utility/rename_icon", style = "mini_button_aligned_to_text_vertically_when_centered",
    tooltip = { "logistic-wifi.number-edit-tooltip" },
  })
  for _, field in ipairs(FIELDS) do
    fields.add({ type = "label", caption = { "logistic-wifi.area-" .. string.gsub(field, "_", "-") } })
    local box = fields.add({
      type = "textfield", name = "lw_" .. field, text = tostring(zone.manual[field]),
      numeric = true, allow_decimal = false, allow_negative = field == "shift_x" or field == "shift_y",
    })
    box.style.width = 70
    fields.add({ type = "label", name = "lw_signal_" .. field, tooltip = { "logistic-wifi.signal-tooltip" } })
  end
  local hint = frame.add({ type = "label", name = "lw_number_hint", caption = { "logistic-wifi.number-hint" } })
  hint.style.single_line = false
  hint.style.maximal_width = 220
  set_number_editing(frame, zone, false)
  frame.add({ type = "label", name = "lw_size" })
  frame.add({ type = "button", name = "lw_apply", caption = { "logistic-wifi.area-apply" }, style = "confirm_button_without_tooltip" })
  local status = frame.add({ type = "label", name = "lw_status" })
  status.style.single_line = false
  status.style.maximal_width = 220
  local outside = frame.add({ type = "label", name = "lw_outside" })
  outside.style.single_line = false
  outside.style.maximal_width = 220
  outside.style.font_color = colors.INVALID
  frame.add({
    type = "checkbox", name = "lw_refill", state = zone.refill == true,
    caption = { "logistic-wifi.refill" }, tooltip = { "logistic-wifi.refill-tooltip" },
  })
  frame.add({ type = "line" })
  for _, name in ipairs({ "lw_robots", "lw_problem" }) do
    local label = frame.add({ type = "label", name = name, tooltip = { "logistic-wifi.robots-tooltip" } })
    label.style.single_line = false
    label.style.maximal_width = 220
  end
  frame.lw_problem.style.font_color = colors.INVALID
  show_signals(frame, zone)
  show_outside(frame, zone)
  show_status(frame, zone)
  refresh(event.player_index, frame, zone)
  badges.refresh(player)
end

--- Signály vysílače se změnily: přepíše otevřené panely; co má hráč rozepsané v polích, zůstane.
--- @param zone WifiZone
function M.on_signals(zone)
  for _, player in pairs(game.connected_players) do
    local frame, opened = current(player)
    if frame and opened == zone then
      show_signals(frame, zone)
      show_outside(frame, zone)
      refresh(player.index, frame, zone)
    end
  end
end

--- Vysílač dokončil pravidelnou obsluhu: obnoví stav v otevřených panelech.
--- @param zone WifiZone
function M.on_status(zone)
  for _, player in pairs(game.connected_players) do
    local frame, opened = current(player)
    if frame and opened == zone then show_status(frame, zone) end
  end
end

--- Zavření vysílače: uklidí panel i obrys.
function M.on_closed(event)
  if not (event.entity and event.entity.valid and event.entity.name == zones.TRANSMITTER) then return end
  local player = game.get_player(event.player_index)
  local frame = player.gui.relative[FRAME]
  if frame then frame.destroy() end
  clear_outline(event.player_index)
  badges.refresh(player)
end

--- Psaní do polí: jméno platí hned, u čísel se přepočítá obsah a obrys.
function M.on_text_changed(event)
  local frame, zone = current(game.get_player(event.player_index))
  if not frame then return end
  if event.element.name == "lw_name" then
    zones.set_name(zone, event.element.text)
    badges.refresh_all()
  elseif event.element.parent == frame.lw_fields then refresh(event.player_index, frame, zone) end
end

--- Potvrzení pole klávesou Enter.
function M.on_confirmed(event)
  local player = game.get_player(event.player_index)
  local frame, zone = current(player)
  if frame and event.element.parent == frame.lw_fields then apply(player, frame, zone) end
end

--- Klik na „Použít“ nebo na tužku u čísla; druhý klik na tužku úpravu čísla zruší.
function M.on_click(event)
  local name = event.element.name
  if name ~= "lw_apply" and name ~= "lw_number_edit" then return end
  local player = game.get_player(event.player_index)
  local frame, zone = current(player)
  if not frame then return end
  if name == "lw_apply" then return apply(player, frame, zone) end
  set_number_editing(frame, zone, not frame.lw_number_hint.visible)
  refresh(player.index, frame, zone)
end

--- Přepnutí volby „Doplňovat z pole“ platí hned.
function M.on_checked(event)
  if event.element.name ~= "lw_refill" then return end
  local frame, zone = current(game.get_player(event.player_index))
  if not zone then return end
  zone.refill = event.element.state
  show_status(frame, zone)
end

return M
