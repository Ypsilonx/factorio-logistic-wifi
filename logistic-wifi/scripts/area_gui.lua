--- Panel „Wi-Fi oblast“ vedle okna vysílače a zvýraznění oblasti na mapě hry.
--- Nativní okno zůstává (vkládají se v něm roboti), panel je k němu jen ukotvený.
local area = require("scripts.area")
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
local function refresh(player_index, frame, entity)
  local wanted, max_area = read_fields(frame), zones.max_area()
  local shape, problem
  if wanted then shape, problem = area.normalize(wanted, max_area) else problem = "incomplete" end
  frame.lw_size.caption = { "logistic-wifi.area-size", wanted and wanted.width * wanted.height or "?", max_area }
  frame.lw_status.caption = problem and { "logistic-wifi.area-" .. problem, area.MIN_SIDE, area.MAX_SIDE } or ""
  frame.lw_apply.enabled = problem == nil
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

--- Uloží rozměry z panelu do vysílače a oznámí bedny, které zůstaly mimo.
local function apply(player, frame, zone)
  local wanted = read_fields(frame)
  if not wanted then return end
  local problem, orphans = zones.set_area(zone, wanted)
  if not problem then write_fields(frame, zone.area) end
  refresh(player.index, frame, zone.entity)
  if orphans and orphans > 0 then frame.lw_status.caption = { "logistic-wifi.area-orphans", orphans } end
end

--- Otevření vysílače: postaví panel a ukáže oblast.
function M.on_opened(event)
  local zone = zones.get(event.entity)
  if not zone then return end
  local player = game.get_player(event.player_index)
  if player.gui.relative[FRAME] then player.gui.relative[FRAME].destroy() end
  local frame = player.gui.relative.add({
    type = "frame", name = FRAME, direction = "vertical", caption = { "logistic-wifi.area-title" },
    anchor = { gui = defines.relative_gui_type.roboport_gui, position = defines.relative_gui_position.right, names = { zones.TRANSMITTER } },
  })
  local fields = frame.add({ type = "table", name = "lw_fields", column_count = 2 })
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
  refresh(event.player_index, frame, zone.entity)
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
  if frame and event.element.parent == frame.lw_fields then refresh(event.player_index, frame, zone.entity) end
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

--- Najetí myší na vysílač ukáže jeho oblast.
function M.on_selected(event)
  local player = game.get_player(event.player_index)
  if player.gui.relative[FRAME] then return end
  local zone = zones.get(player.selected)
  if zone then draw_outline(event.player_index, zone.entity, zone.area, COLOR_OK) else clear_outline(event.player_index) end
end

return M
