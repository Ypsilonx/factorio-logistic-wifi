--- Zvýraznění Wi-Fi: barevná oblast, barevné rámečky jejích budov a číslo vlevo dole v rámečku, u vysílače i jeho jméno.
--- Po najetí myší na vysílač nebo jeho bednu se ukáže jedna Wi-Fi, s ovladačem v ruce všechny.
local area = require("scripts.area")
local colors = require("scripts.colors")
local channels = require("control.channels")
local zones = require("scripts.zones")

local M = {}

-- Laditelné hodnoty
local SCALE_PER_TILE = 0.65  -- velikost čísla na dlaždici šířky budovy: vysílač 2×2 má 1.3, bedna 1×1 má 0.65
local COLOR = { 1, 1, 0.75 }
local COLOR_FIELD = { 0.75, 0.75, 0.75 }   -- číslo 0, bedna pole
local COLOR_OUTSIDE = { 1, 0.35, 0.3 }     -- bedna, na kterou její Wi-Fi nedosáhne
local FRAME_WIDTH = 3   -- tloušťka rámečku budovy v pixelech
local OUTLINE_WIDTH = 4 -- tloušťka obrysu oblasti v pixelech
local HOVER_SETTING = "logiNetChannels-show-hover"

--- Drží hráč ovladač?
function M.holds_tool(player)
  local stack = player.cursor_stack
  return stack and stack.valid_for_read and stack.name == zones.TOOL
end

--- Vše, co má hráč nakreslené.
--- @return LuaRenderObject[]
local function drawn(player_index)
  storage.number_badges = storage.number_badges or {}
  storage.number_badges[player_index] = storage.number_badges[player_index] or {}
  return storage.number_badges[player_index]
end

--- Smaže hráči všechno nakreslené.
local function clear(player_index)
  for _, badge in pairs(drawn(player_index)) do
    if badge.valid then badge.destroy() end
  end
  storage.number_badges[player_index] = nil
end

--- Nakreslí hráči oblast s průhlednou výplní; leží na zemi pod budovami.
--- @param player_index integer
--- @param entity LuaEntity vysílač
--- @param shape WifiArea
--- @param color number[]
--- @return LuaRenderObject[]
function M.draw_area(player_index, entity, shape, color)
  local rect = area.rectangle(shape, entity.position)
  local spec = {
    surface = entity.surface, left_top = { rect.left, rect.top }, right_bottom = { rect.right, rect.bottom },
    players = { player_index }, draw_on_ground = true, filled = true, color = colors.fill(color),
  }
  local fill = rendering.draw_rectangle(spec)
  spec.filled, spec.color, spec.width = false, color, OUTLINE_WIDTH
  return { fill, rendering.draw_rectangle(spec) }
end

--- Nakreslí hráči rámeček a číslo entity.
local function draw(player_index, entity)
  local badges = drawn(player_index)
  local number, zone = zones.number(entity), zones.get(entity)
  local text, color = tostring(number), number == 0 and COLOR_FIELD or COLOR
  if zone then
    text = zones.title(zone)
    local outside = zones.outside(zone)
    if outside > 0 then text = { "logistic-wifi.badge-outside", text, outside } end
  elseif number > 0 and not entity.logistic_network then
    color = COLOR_OUTSIDE
  end
  local box = entity.prototype.selection_box
  local width = box.right_bottom.x - box.left_top.x
  if number > 0 then
    badges[#badges + 1] = rendering.draw_rectangle({
      surface = entity.surface, color = colors.of(number), width = FRAME_WIDTH, players = { player_index },
      left_top = { entity = entity, offset = box.left_top }, right_bottom = { entity = entity, offset = box.right_bottom },
    })
  end
  badges[#badges + 1] = rendering.draw_text({
    text = text, color = color, scale = SCALE_PER_TILE * width, font = "default-game", surface = entity.surface,
    target = { entity = entity, offset = { box.left_top.x + 0.06 * width, box.right_bottom.y } },
    vertical_alignment = "bottom", use_rich_text = true, players = { player_index },
  })
end

--- Nakreslí oblast vysílače. Oblast otevřeného vysílače kreslí jeho panel, který ukazuje i rozepsané hodnoty.
local function draw_zone(player, zone)
  if player.opened_gui_type == defines.gui_type.entity and player.opened == zone.entity then return end
  for _, object in pairs(M.draw_area(player.index, zone.entity, zone.area, colors.of(zones.number(zone.entity)))) do
    table.insert(drawn(player.index), object)
  end
end

--- Budova, jejíž Wi-Fi se má hráči zvýraznit: otevřený vysílač, nebo to, na co ukazuje.
local function focused(player)
  if player.opened_gui_type == defines.gui_type.entity and zones.get(player.opened) then return player.opened end
  local selected = player.selected
  if selected and settings.get_player_settings(player)[HOVER_SETTING].value
    and (zones.get(selected) or zones.is_assignable(selected) and zones.number(selected) > 0) then
    return selected
  end
end

--- Překreslí hráči zvýraznění podle toho, co drží, na co ukazuje a co má otevřené.
--- @param player LuaPlayer
function M.refresh(player)
  clear(player.index)
  if M.holds_tool(player) then
    for _, entity in pairs(zones.numbered(player.surface, player.force)) do
      local zone = zones.get(entity)
      if zone then draw_zone(player, zone) end
      draw(player.index, entity)
    end
    return
  end
  local entity = focused(player)
  if not entity then return end
  local zone = zones.get(entity) or zones.find(channels.parse_force_name(entity.force.name), zones.number(entity))
  if not zone or zone.entity.surface ~= entity.surface then return draw(player.index, entity) end
  draw_zone(player, zone)
  draw(player.index, zone.entity)
  for _, member in pairs(zones.members(zone)) do draw(player.index, member) end
end

--- Překreslí čísla všem připojeným hráčům, kteří nějaká vidí (po změně čísla).
function M.refresh_all()
  for _, player in pairs(game.connected_players) do
    if next(drawn(player.index)) then M.refresh(player) end
  end
end

return M
