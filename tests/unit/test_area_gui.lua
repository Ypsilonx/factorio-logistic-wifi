---@diagnostic disable: undefined-global
--- Panel Wi-Fi oblasti s napodobeninou LuaGuiElement.
--- Chrání: otevření → změna hodnot → použití → zavření nespadne, neplatná oblast nejde použít a jména prvků
--- nekolidují s vlastnostmi LuaGuiElement.
local A = require("assert")
local area = require("scripts.area")

--- Vlastnosti a metody LuaGuiElement, které panel používá; prvek se tak jmenovat nesmí.
local RESERVED = { add = true, destroy = true, style = true, text = true, caption = true, enabled = true, parent = true, name = true, type = true, state = true }

--- Vytvoří napodobeninu prvku GUI; čtení neznámé vlastnosti je chyba jako ve hře.
local function element(spec, parent)
  local self = { type = spec.type, name = spec.name or "", text = spec.text or "", caption = spec.caption or "", enabled = true, parent = parent, style = {} }
  local children = {}
  function self.add(child_spec)
    A.truthy(not RESERVED[child_spec.name], "jméno prvku " .. tostring(child_spec.name))
    local child = element(child_spec, self)
    if child_spec.name then
      A.truthy(not children[child_spec.name], "duplicitní prvek " .. child_spec.name)
      children[child_spec.name] = child
    end
    return child
  end
  function self.destroy() parent.forget(self.name) end
  function self.forget(name) children[name] = nil end
  return setmetatable(self, { __index = function(_, key)
    if children[key] then return children[key] end
    if parent and not string.find(key, "^lw_") then error("neznámá vlastnost prvku: " .. tostring(key)) end
  end })
end

--- Připraví svět s jedním hráčem a otevřeným vysílačem; vrátí modul, hráče, zónu a seznam obrysů.
local function world()
  local outlines = {}
  local entity = { valid = true, name = "logistic-wifi-transmitter", position = { x = 0, y = 0 }, surface = "s" }
  local zone = { entity = entity, area = area.default(1024) }
  _G.defines = { gui_type = { entity = 1 }, relative_gui_type = { roboport_gui = 1 }, relative_gui_position = { right = 1 } }
  _G.storage = {}
  _G.rendering = { draw_rectangle = function(spec)
    local object = { valid = true, color = spec.color, left_top = spec.left_top, right_bottom = spec.right_bottom }
    function object.destroy() object.valid = false end
    outlines[#outlines + 1] = object
    return object
  end }
  local player = { index = 1, gui = { relative = element({ type = "root" }) }, opened = entity, opened_gui_type = 1, selected = nil }
  _G.game = { get_player = function() return player end }
  package.loaded["scripts.zones"] = {
    TRANSMITTER = entity.name,
    max_area = function() return 1024 end,
    get = function(e) return e == entity and zone or nil end,
    set_area = function(z, wanted)
      local shape, problem = area.normalize(wanted, 1024)
      if not shape then return problem end
      z.area = shape
      return nil, 2
    end,
  }
  package.loaded["scripts.area_gui"] = nil
  local gui = require("scripts.area_gui")
  gui.on_opened({ player_index = 1, entity = entity })
  return gui, player, zone, outlines
end

--- Přepíše pole panelu a ohlásí změnu.
local function write(gui, player, field, value)
  local box = player.gui.relative.lw_area_frame.lw_fields["lw_" .. field]
  box.text = value
  gui.on_text_changed({ player_index = 1, element = box })
end

return {
  { "nastavení 5 × 20, upozornění na bedny a zavření", function()
    local gui, player, zone, outlines = world()
    local frame = player.gui.relative.lw_area_frame
    write(gui, player, "width", "5"); write(gui, player, "height", "20")
    A.truthy(frame.lw_apply.enabled, "platná oblast jde použít")
    gui.on_click({ player_index = 1, element = frame.lw_apply })
    A.eq(zone.area.width .. "×" .. zone.area.height, "5×20", "uložená oblast")
    A.eq(frame.lw_status.caption[1], "logistic-wifi.area-orphans", "upozornění na bedny")
    local last = outlines[#outlines]
    A.eq(last.right_bottom[1] - last.left_top[1], 5, "šířka obrysu")
    gui.on_closed({ player_index = 1, entity = zone.entity })
    A.eq(player.gui.relative.lw_area_frame, nil, "panel po zavření")
    A.eq(last.valid, false, "obrys po zavření")
  end },
  { "neplatná a nedopsaná oblast nejde použít", function()
    local gui, player, zone = world()
    local frame = player.gui.relative.lw_area_frame
    for _, value in ipairs({ "", "-", "2", "99" }) do
      write(gui, player, "width", value)
      A.eq(frame.lw_apply.enabled, false, "tlačítko pro šířku „" .. value .. "“")
      gui.on_confirmed({ player_index = 1, element = frame.lw_fields.lw_width })
      A.eq(zone.area.width, 32, "oblast beze změny")
    end
  end },
}
