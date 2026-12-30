--- Panel vysílače vedle jeho okna (číslo, oblast, doplňování z pole) a zvýraznění oblasti na mapě hry.
--- Nativní okno zůstává (vkládají se v něm roboti), panel je k němu jen ukotvený.
local area = require("scripts.area")
local badges = require("scripts.badges")
local zones = require("scripts.zones")

local M = {}

local FRAME = "lw_area_frame"
local FIELDS = { "width", "height", "shift_x", "shift_y" }
-- Laditelné barvy obrysu: platná a odmítnutá oblast
local COLOR_OK = { 0.2, 0.65, 1 }
local COLOR_BAD = { 1, 0.25, 0.2 }

--- Smaže zvýraznění oblasti hráče.
local function clear_outline(player_index)
  local outline = storage.area_outlines and storage.area_outlines[player_index]
  if outline and outline.valid then outline.destroy() end
  if storage.area_outlines then storage.area_outlines[player_index] = nil end
end

--- Nakreslí hráči obrys oblasti (vidí ho jen on).
local function draw_outline(player_index, entity, shape, color)
  clear_outline(player_index)
  local rect = area.rectangle(shape, entity.position)
  storage.area_outlines = storage.area_outlines or {}
  storage.area_outlines[player_index] = rendering.draw_rectangle({
    surface = entity.surface, left_top = { rect.left, rect.top }, right_bottom = { rect.right, rect.bottom },
    color = color, width = 4, players = { player_index }, draw_on_ground = true,
  })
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

--- Přepočítá obsah a obrys podle rozepsaných hodnot; tlačítko povolí jen u platné oblasti.
local function refresh(player_index, frame, zone)
  local wanted, max_area, number = read_fields(frame), zones.max_area(), tonumber(frame.lw_fields.lw_number.text)
  local entity, number_problem = zone.entity, zones.check_number(zone, number)
  local shape, problem
  if wanted then shape, problem = area.normalize(wanted, max_area) else problem = "incomplete" end
  frame.lw_size.caption = { "logistic-wifi.area-size", wanted and wanted.width * wanted.height or "?", max_area }
  frame.lw_status.caption = problem and { "logistic-wifi.area-" .. problem, area.MIN_SIDE, area.MAX_SIDE } or ""
  if number_problem then frame.lw_status.caption = { "logistic-wifi.number-" .. number_problem, number or "?", storage.channelLimit - 1 } end
  frame.lw_apply.enabled = problem == nil and number_problem == nil
  if wanted and wanted.width >= 1 and wanted.height >= 1 and wanted.width <= 1000 and wanted.height <= 1000 then
    if not shape then
      shape = { width = math.floor(wanted.width), height = math.floor(wanted.height), shift_x = 0, shift_y = 0 }
    end
    draw_outline(player_index, entity, shape, problem and COLOR_BAD or COLOR_OK)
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

--- Ukáže, kolik beden zůstalo mimo oblast.
local function show_outside(frame, zone)
  local outside = zones.outside(zone)
  frame.lw_outside.caption = outside > 0 and { "logistic-wifi.area-orphans", outside } or ""
end

--- Uloží číslo a rozměry z panelu do vysílače.
local function apply(player, frame, zone)
  local wanted, number = read_fields(frame), tonumber(frame.lw_fields.lw_number.text)
  if not wanted or zones.check_number(zone, number) then return end
  if not zones.set_area(zone, wanted) then
    write_fields(frame, zone.area)
    zones.renumber(zone, number)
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
  local fields = frame.add({ type = "table", name = "lw_fields", column_count = 2 })
  fields.add({ type = "label", caption = { "logistic-wifi.number" }, tooltip = { "logistic-wifi.number-tooltip" } })
  local number = fields.add({ type = "textfield", name = "lw_number", text = tostring(zones.number(zone.entity)), numeric = true })
  number.style.width = 70
  for _, field in ipairs(FIELDS) do
    fields.add({ type = "label", caption = { "logistic-wifi.area-" .. string.gsub(field, "_", "-") } })
    local box = fields.add({
      type = "textfield", name = "lw_" .. field, text = tostring(zone.area[field]),
      numeric = true, allow_decimal = false, allow_negative = field == "shift_x" or field == "shift_y",
    })
    box.style.width = 70
  end
  frame.add({ type = "label", name = "lw_size" })
  frame.add({ type = "button", name = "lw_apply", caption = { "logistic-wifi.area-apply" }, style = "confirm_button_without_tooltip" })
  local status = frame.add({ type = "label", name = "lw_status" })
  status.style.single_line = false
  status.style.maximal_width = 220
  local outside = frame.add({ type = "label", name = "lw_outside" })
  outside.style.single_line = false
  outside.style.maximal_width = 220
  outside.style.font_color = COLOR_BAD
  frame.add({
    type = "checkbox", name = "lw_refill", state = zone.refill == true,
    caption = { "logistic-wifi.refill" }, tooltip = { "logistic-wifi.refill-tooltip" },
  })
  show_outside(frame, zone)
  refresh(event.player_index, frame, zone)
end

--- Zavření vysílače: uklidí panel i obrys.
function M.on_closed(event)
  if not (event.entity and event.entity.valid and event.entity.name == zones.TRANSMITTER) then return end
  local frame = game.get_player(event.player_index).gui.relative[FRAME]
  if frame then frame.destroy() end
  clear_outline(event.player_index)
end

--- Psaní do polí: průběžný obsah a obrys.
function M.on_text_changed(event)
  local frame, zone = current(game.get_player(event.player_index))
  if frame and event.element.parent == frame.lw_fields then refresh(event.player_index, frame, zone) end
end

--- Potvrzení pole klávesou Enter.
function M.on_confirmed(event)
  local player = game.get_player(event.player_index)
  local frame, zone = current(player)
  if frame and event.element.parent == frame.lw_fields then apply(player, frame, zone) end
end

--- Klik na tlačítko „Použít“.
function M.on_click(event)
  if event.element.name ~= "lw_apply" then return end
  local player = game.get_player(event.player_index)
  local frame, zone = current(player)
  if frame then apply(player, frame, zone) end
end

--- Přepnutí volby „Doplňovat z pole“ platí hned.
function M.on_checked(event)
  if event.element.name ~= "lw_refill" then return end
  local _, zone = current(game.get_player(event.player_index))
  if zone then zone.refill = event.element.state end
end

--- Najetí myší na vysílač ukáže jeho oblast.
function M.on_selected(event)
  local player = game.get_player(event.player_index)
  if player.gui.relative[FRAME] then return end
  local zone = zones.get(player.selected)
  if zone then draw_outline(event.player_index, zone.entity, zone.area, COLOR_OK) else clear_outline(event.player_index) end
end

return M
