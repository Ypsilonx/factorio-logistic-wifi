---@diagnostic disable: undefined-global
--- Panel Wi-Fi oblasti s napodobeninou LuaGuiElement.
--- Chrání: otevření → změna hodnot → použití → zavření nespadne, neplatná oblast nejde použít a jména prvků
--- nekolidují s vlastnostmi LuaGuiElement.
local A = require("assert")
local area = require("scripts.area")
local element = require("fake_gui").element

--- Připraví svět s jedním hráčem a otevřeným vysílačem; vrátí modul, hráče, zónu a seznam obrysů.
local function world()
  local outlines = {}
  local entity = { valid = true, name = "logistic-wifi-transmitter", position = { x = 0, y = 0 }, surface = "s" }
  local zone = { entity = entity, area = area.default(1024), manual = area.default(1024), number = 1 }
  _G.defines = { gui_type = { entity = 1 }, relative_gui_type = { roboport_gui = 1 }, relative_gui_position = { right = 1 } }
  _G.storage = { channelLimit = 30 }
  _G.rendering = { draw_rectangle = function(spec)
    local object = { valid = true, color = spec.color, left_top = spec.left_top, right_bottom = spec.right_bottom }
    function object.destroy() object.valid = false end
    outlines[#outlines + 1] = object
    return object
  end }
  local player = { index = 1, gui = { relative = element({ type = "root" }) }, opened = entity, opened_gui_type = 1, selected = nil }
  _G.game = { get_player = function() return player end, connected_players = { player } }
  package.loaded["scripts.zones"] = {
    TRANSMITTER = entity.name,
    max_area = function() return 1024 end,
    get = function(e) return e == entity and zone or nil end,
    set_area = function(z, wanted)
      local shape, problem = area.normalize(wanted, 1024)
      if not shape then return problem end
      z.area, z.manual = shape, shape
      return nil, 2
    end,
    number = function() return zone.number end,
    set_name = function(z, name) z.name = name end,
    outside = function() return 2 end,
    check_number = function(_, number) return number == 5 and "taken" or nil end,
    renumber = function(z, number) z.number = number end,
  }
  package.loaded["scripts.badges"] = {
    refresh = function() end, refresh_all = function() end,
    draw_area = function(_, e, shape, color)
      local rect = area.rectangle(shape, e.position)
      return { rendering.draw_rectangle({ color = color, left_top = { rect.left, rect.top }, right_bottom = { rect.right, rect.bottom } }) }
    end,
  }
  package.loaded["scripts.supply"] = { is_short = function() return true end }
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
    A.eq(frame.lw_outside.caption[1], "logistic-wifi.area-orphans", "upozornění na bedny")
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
  { "signál má v panelu přednost, ruční hodnoty zůstanou a neplatný signál se ohlásí", function()
    local gui, player, zone, outlines = world()
    local frame = player.gui.relative.lw_area_frame
    zone.area_signals = { width = 10 }
    gui.on_signals(zone)
    local last = outlines[#outlines]
    A.eq(last.right_bottom[1] - last.left_top[1], 10, "šířka obrysu podle signálu")
    A.eq(frame.lw_size.caption[2], 320, "obsah podle signálu")
    A.eq(frame.lw_fields.lw_signal_width.caption, "[virtual-signal=logistic-wifi-width] 10", "hodnota signálu")
    A.eq(frame.lw_fields.lw_width.text, "32", "ruční šířka")
    zone.area_signals = { width = -4 }
    gui.on_signals(zone)
    A.eq(frame.lw_status.caption[1], "logistic-wifi.signal-invalid", "hlášení")
    A.eq(frame.lw_apply.enabled, true, "ruční nastavení jde použít i při neplatném signálu")
    last = outlines[#outlines]
    A.eq(last.right_bottom[1] - last.left_top[1], 32, "obrys platné oblasti")
  end },
  { "obsazené číslo nejde použít, volné ano, doplňování se přepne hned", function()
    local gui, player, zone = world()
    local frame = player.gui.relative.lw_area_frame
    A.eq(frame.lw_fields.lw_number.visible, false, "číslo je zamčené")
    gui.on_click({ player_index = 1, element = frame.lw_fields.lw_number_edit })
    A.truthy(frame.lw_fields.lw_number.visible and frame.lw_number_hint.visible, "tužka odemkne číslo a ukáže vysvětlení")
    write(gui, player, "number", "5")
    A.eq(frame.lw_apply.enabled, false, "tlačítko pro obsazené číslo")
    gui.on_confirmed({ player_index = 1, element = frame.lw_fields.lw_number })
    A.eq(zone.number, 1, "číslo beze změny")
    write(gui, player, "number", "7")
    gui.on_confirmed({ player_index = 1, element = frame.lw_fields.lw_number })
    A.eq(zone.number, 7, "nové číslo")
    A.eq(frame.lw_fields.lw_number.visible, false, "číslo je po použití zase zamčené")
    gui.on_checked({ player_index = 1, element = { name = "lw_refill", state = true } })
    A.eq(zone.refill, true, "doplňování z pole")
  end },
}
