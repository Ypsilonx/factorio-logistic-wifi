---@diagnostic disable: undefined-global
--- Wi-Fi ovladač s napodobeninou GUI.
--- Chrání: klik na bednu → číslo → přiřazení, odmítnutí neexistující Wi-Fi, převzetí čísla z vysílače, návrat do pole
--- a vrácení dílku oblasti do pole (Wi-Fi by přišla o pokrytí).
local A = require("assert")
local element = require("fake_gui").element

--- Připraví hráče s ovladačem a vysílačem číslo 3; vrátí modul, hráče a záznam posledního přiřazení.
local function world()
  local log = {}
  _G.storage = {}
  local player = { index = 1, force = { name = "player" }, gui = { screen = element({ type = "root" }) } }
  function player.create_local_flying_text(spec) log.text = spec.text[1] end
  _G.game = { get_player = function() return player end }
  package.loaded["scripts.badges"] = { refresh = function() end, refresh_all = function() end, holds_tool = function() return log.holds end }
  package.loaded["scripts.zones"] = {
    TOOL = "tool", TRANSMITTER = "tx", CHARGER = "charger",
    number = function(entity) return entity.number end,
    is_assignable = function(entity) return entity.name == "chest" end,
    find = function(base, number) return base == "player" and number == 3 and {} or nil end,
    get = function(entity) return entity end,
    title = function() return "3 Ocel" end,
    assign = function(entities, number) log.count, log.number = #entities, number return #entities, 0 end,
  }
  package.loaded["scripts.number_tool"] = nil
  return require("scripts.number_tool"), player, log
end

--- Entita pro výběr.
local function entity(name, number) return { valid = true, name = name, type = name, number = number, force = { name = "player" } } end

--- Událost výběru ovladačem.
local function selection(...) return { player_index = 1, item = "tool", entities = { ... } } end

--- Klikne na tlačítka kalkulačky.
local function press(tool, player, ...)
  for _, key in ipairs({ ... }) do tool.on_click({ player_index = 1, element = player.gui.screen.lw_keypad.lw_keys["lw_key_" .. key] }) end
end

return {
  { "kalkulačka přiřadí číslo a neexistující Wi-Fi odmítne", function()
    local tool, player, log = world()
    tool.on_selected_area(selection(entity("chest", 1), entity("chest", 1), entity("roboport", 0)))
    press(tool, player, "3", "3", "OK")
    A.eq(log.number, nil, "Wi-Fi 33 neexistuje")
    A.eq(player.gui.screen.lw_keypad.lw_status.caption[1], "logistic-wifi.number-missing", "hláška")
    press(tool, player, "C", "3", "OK")
    A.eq(log.count .. "→" .. log.number, "2→3", "přiřazení")
    A.eq(player.gui.screen.lw_keypad, nil, "kalkulačka po potvrzení")
  end },
  { "číslo z vysílače platí pro další kliky, dokud hráč ovladač neodloží", function()
    local tool, player, log = world()
    tool.on_selected_area(selection(entity("tx", 3)))
    tool.on_selected_area(selection(entity("chest", 0)))
    A.eq(log.number, 3, "převzaté číslo")
    A.eq(player.gui.screen.lw_keypad, nil, "bez kalkulačky")
    tool.on_reverse_selected_area(selection(entity("chest", 3), entity("tx", 3)))
    A.eq(log.count .. "→" .. log.number, "1→0", "návrat do pole bez vysílače")
    local cell = entity("logistic-wifi-cell-8", 3)
    cell.type = "roboport"
    tool.on_reverse_selected_area(selection(entity("chest", 3), cell, entity("roboport", 3)))
    A.eq(log.count, 2, "bedna a roboport ze savu původního modu, bez dílku oblasti")
    log.holds = false
    tool.on_cursor_changed({ player_index = 1 })
    tool.on_selected_area(selection(entity("chest", 0)))
    A.truthy(player.gui.screen.lw_keypad, "kalkulačka po odložení ovladače")
  end },
}
