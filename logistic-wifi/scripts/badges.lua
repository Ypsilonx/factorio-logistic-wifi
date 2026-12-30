--- Čísla Wi-Fi vlevo dole v rámečku budov: jedno po najetí myší, všechna najednou s ovladačem v ruce.
local zones = require("scripts.zones")

local M = {}

-- Laditelné hodnoty
local SCALE_PER_TILE = 0.65  -- velikost čísla na dlaždici šířky budovy: vysílač 2×2 má 1.3, bedna 1×1 má 0.65
local COLOR = { 1, 1, 0.75 }
local COLOR_FIELD = { 0.75, 0.75, 0.75 }   -- číslo 0, bedna pole
local COLOR_OUTSIDE = { 1, 0.35, 0.3 }     -- bedna, na kterou její Wi-Fi nedosáhne
local HOVER_SETTING = "logiNetChannels-show-hover"

--- Drží hráč ovladač?
function M.holds_tool(player)
  local stack = player.cursor_stack
  return stack and stack.valid_for_read and stack.name == zones.TOOL
end

--- Čísla nakreslená hráči podle čísla entity.
--- @return table<integer, LuaRenderObject>
local function drawn(player_index)
  storage.number_badges = storage.number_badges or {}
  storage.number_badges[player_index] = storage.number_badges[player_index] or {}
  return storage.number_badges[player_index]
end

--- Smaže hráči všechna čísla.
local function clear(player_index)
  for _, badge in pairs(drawn(player_index)) do
    if badge.valid then badge.destroy() end
  end
  storage.number_badges[player_index] = nil
end

--- Nakreslí hráči číslo entity.
local function draw(player_index, entity)
  local badges = drawn(player_index)
  local old = badges[entity.unit_number]
  if old and old.valid then old.destroy() end
  local number, zone = zones.number(entity), zones.get(entity)
  local text, color = tostring(number), number == 0 and COLOR_FIELD or COLOR
  if zone then
    local outside = zones.outside(zone)
    if outside > 0 then text = { "logistic-wifi.badge-outside", number, outside } end
  elseif number > 0 and not entity.logistic_network then
    color = COLOR_OUTSIDE
  end
  local box = entity.prototype.selection_box
  local width = box.right_bottom.x - box.left_top.x
  badges[entity.unit_number] = rendering.draw_text({
    text = text, color = color, scale = SCALE_PER_TILE * width, font = "default-game", surface = entity.surface,
    target = { entity = entity, offset = { box.left_top.x + 0.06 * width, box.right_bottom.y } },
    vertical_alignment = "bottom", players = { player_index },
  })
end

--- Překreslí hráči čísla podle toho, co drží a na co ukazuje.
--- @param player LuaPlayer
function M.refresh(player)
  clear(player.index)
  if M.holds_tool(player) then
    for _, entity in pairs(zones.numbered(player.surface, player.force)) do draw(player.index, entity) end
    return
  end
  local selected = player.selected
  if selected and settings.get_player_settings(player)[HOVER_SETTING].value
    and (zones.get(selected) or zones.is_assignable(selected) and zones.number(selected) > 0) then
    draw(player.index, selected)
  end
end

--- Překreslí čísla všem připojeným hráčům, kteří nějaká vidí (po změně čísla).
function M.refresh_all()
  for _, player in pairs(game.connected_players) do
    if next(drawn(player.index)) then M.refresh(player) end
  end
end

return M
