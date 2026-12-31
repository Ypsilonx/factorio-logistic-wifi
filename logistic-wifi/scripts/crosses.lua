--- Červený křížek na budovách, jejichž bourání převzala Wi-Fi. Hra ho kreslí jen u práce hráčovy force.
local M = {}

-- Laditelné hodnoty, odečtené ze snímku křížků, které kreslí hra
local SCALE = 0.4  -- velikost křížku; 1 = obrázek v původní velikosti (dvě dlaždice)
local ALPHA = 0.7  -- průhlednost, 1 = plný křížek

--- Nakreslené křížky podle registračního čísla entity (stromy nemají unit_number).
--- @return table<integer, LuaRenderObject>
local function drawn()
  storage.crosses = storage.crosses or {}
  return storage.crosses
end

--- Nakreslí křížek, pokud na entitě ještě není; s entitou ho hra smaže sama.
--- @param entity LuaEntity
--- @param force_name string strana hráče, která ho uvidí
function M.show(entity, force_name)
  local id = script.register_on_object_destroyed(entity)
  local object = drawn()[id]
  if object and object.valid then return end
  drawn()[id] = rendering.draw_sprite({
    sprite = "utility/deconstruction_mark", target = entity, surface = entity.surface, forces = { force_name },
    tint = { ALPHA, ALPHA, ALPHA, ALPHA }, x_scale = SCALE, y_scale = SCALE, render_layer = "entity-info-icon-above",
  })
end

--- Smaže křížek entity, pokud na ní nějaký je.
--- @param entity LuaEntity
function M.hide(entity)
  if not next(drawn()) then return end
  local id = script.register_on_object_destroyed(entity)
  local object = drawn()[id]
  if object and object.valid then object.destroy() end
  drawn()[id] = nil
end

--- Entita zanikla, záznam už není potřeba.
--- @param registration_number integer
function M.on_destroyed(registration_number)
  if storage.crosses then storage.crosses[registration_number] = nil end
end

return M
