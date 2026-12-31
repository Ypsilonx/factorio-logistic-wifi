--- Wi-Fi na mapě: barevné oblasti s číslem a jménem. Každý hráč si je zapíná tlačítkem v liště zkratek.
--- Na tlačítko hry „Logistické sítě“ se napojit nejde, jeho stav hra modům neprozradí (map_view_settings jen zapisuje).
--- Překresluje se jen při změně vysílače, nikdy pravidelně.
local area = require("scripts.area")
local channels = require("control.channels")
local colors = require("scripts.colors")
local zones = require("scripts.zones")

local M = {}

M.SHORTCUT = "logistic-wifi-map"

-- Laditelné hodnoty
local TEXT_SCALE = 10   -- velikost popisku; mění se s přiblížením mapy, jinak by se popisky v minimapě slily
local OUTLINE_WIDTH = 2 -- tloušťka obrysu v pixelech

--- Hráči strany, kteří mají Wi-Fi na mapě zapnuté.
--- @param force LuaForce|nil
--- @return integer[]
local function viewers(force)
  local result = {}
  for _, player in pairs(force and force.players or {}) do
    if not (storage.map_off and storage.map_off[player.index]) then result[#result + 1] = player.index end
  end
  return result
end

--- Smaže oblast vysílače z mapy.
--- @param zone WifiZone
function M.clear(zone)
  for _, object in pairs(zone.map_objects or {}) do
    if object.valid then object.destroy() end
  end
  zone.map_objects = nil
end

--- Nakreslí oblast vysílače znovu podle jeho současného stavu.
--- @param zone WifiZone
function M.update(zone)
  M.clear(zone)
  local entity = zone.entity
  if not entity.valid then return end
  local players = viewers(game.forces[channels.parse_force_name(entity.force.name)])
  local rect, color = area.rectangle(zone.area, entity.position), colors.of(zones.number(entity))
  -- Prázdný seznam hráčů by pro hru znamenal „vidí všichni“, proto se objekty navíc skryjí.
  local visible = #players > 0
  local function rectangle(filled)
    return rendering.draw_rectangle({
      surface = entity.surface, render_mode = "chart", players = players, visible = visible,
      left_top = { rect.left, rect.top }, right_bottom = { rect.right, rect.bottom },
      filled = filled, width = OUTLINE_WIDTH, color = filled and colors.fill(color) or color,
    })
  end
  zone.map_objects = {
    rectangle(true), rectangle(false),
    rendering.draw_text({
      surface = entity.surface, render_mode = "chart", players = players, visible = visible,
      text = zones.title(zone), target = { (rect.left + rect.right) / 2, (rect.top + rect.bottom) / 2 },
      color = { 1, 1, 1 }, scale = TEXT_SCALE, use_rich_text = true,
      alignment = "center", vertical_alignment = "middle",
    }),
  }
end

--- Překreslí všechny vysílače a srovná tlačítka hráčů (nová verze modu, nový hráč, změna strany).
function M.refresh_all()
  for _, player in pairs(game.players) do
    player.set_shortcut_toggled(M.SHORTCUT, not (storage.map_off and storage.map_off[player.index]))
  end
  for _, zone in pairs(storage.zones) do M.update(zone) end
end

--- Klik na tlačítko v liště zkratek.
function M.on_shortcut(event)
  if event.prototype_name ~= M.SHORTCUT then return end
  storage.map_off = storage.map_off or {}
  storage.map_off[event.player_index] = not storage.map_off[event.player_index] or nil
  M.refresh_all()
end

return M
