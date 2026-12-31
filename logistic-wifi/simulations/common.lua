--- Společné pomůcky živých ukázek v Tipech a tricích. Běží uvnitř ukázky, kde je načtený i tento mod; scénu tvoří
--- ostatní soubory této složky a zapojuje je prototypes/tips.lua. Vidět je zhruba x −13 až 13, y −7 až 7.
require("__core__/lualib/story")
local area = require("__logistic-wifi__/scripts/area")
local colors = require("__logistic-wifi__/scripts/colors")

local M = {}

local TRANSMITTER = "logistic-wifi-transmitter"
local TOOL = "logistic-channel-changer"
local CAPTION_Y = -5.6 -- řádek s popisem právě probíhajícího kroku
local TIMER = 60       -- interval kontroly konce scény; scény ho nesmí použít pro své on_nth_tick
local finish_at        -- tick, kdy skončí scéna z více scén tipu; nil = tip má jen jednu

--- Volání rozhraní modu.
function M.api(name, ...) return remote.call("logistic-wifi", name, ...) end

--- Postaví budovu hráče.
--- @return LuaEntity
function M.build(name, x, y, direction)
  return game.surfaces[1].create_entity({ name = name, position = { x, y }, direction = direction, force = "player", raise_built = true })
end

--- Připraví scénu: kameru, výzkum a proud (zdroj je mimo záběr).
--- @param zoom number|nil
function M.start(zoom)
  game.simulation.camera_position = { 0, 0.5 }
  game.simulation.camera_zoom = zoom or 1.5
  game.simulation.camera_alt_info = true
  game.forces.player.worker_robots_speed_modifier = 1
  M.build("electric-energy-interface", 0, -13)
  for _, x in pairs({ -9, 9 }) do
    M.build("substation", x, -8)
  end
end

--- Popisek ve scéně v jazyce hráče.
--- @param key string|table klíč ze sekce [logistic-wifi-tips], nebo hotový text
--- @return LuaRenderObject
function M.label(key, x, y, color, scale)
  return rendering.draw_text({
    text = type(key) == "string" and { "logistic-wifi-tips." .. key } or key, surface = game.surfaces[1], target = { x, y },
    color = color or { 1, 1, 1 }, scale = scale or 1.2, font = "default-game", alignment = "center", vertical_alignment = "middle", use_rich_text = true,
  })
end

--- Vypíše nahoře, co se právě děje; předchozí popis nahradí.
function M.say(key)
  if storage.caption and storage.caption.valid then storage.caption.destroy() end
  storage.caption = key and M.label(key, 0, CAPTION_Y, { 1, 0.9, 0.5 }, 1.5) or nil
end

--- Nakreslí oblast vysílače v barvě jeho čísla; při dalším volání ji nahradí novou.
function M.show_area(tx)
  storage.areas = storage.areas or {}
  for _, object in pairs(storage.areas[tx.unit_number] or {}) do object.destroy() end
  local rect, color = area.rectangle(M.api("get_area", tx), tx.position), colors.of(M.api("get_channel", tx))
  local spec = {
    surface = tx.surface, left_top = { rect.left, rect.top }, right_bottom = { rect.right, rect.bottom }, draw_on_ground = true,
    filled = true, color = colors.fill(color),
  }
  local fill = rendering.draw_rectangle(spec)
  spec.filled, spec.color, spec.width = false, color, 4
  storage.areas[tx.unit_number] = { fill, rendering.draw_rectangle(spec) }
end

--- Postaví vysílač s oblastí a stálými roboty.
--- @param shape { width: integer, height: integer, shift_x: integer|nil, shift_y: integer|nil }
--- @param robots integer|nil
--- @return LuaEntity
function M.wifi(x, y, shape, robots)
  local tx = M.build(TRANSMITTER, x, y)
  -- V další scéně by mod přidělil vyšší číslo, scény ale počítají od 1
  storage.wifi_count = (storage.wifi_count or 0) + 1
  M.api("renumber", tx, storage.wifi_count)
  M.api("set_area", tx, shape)
  if robots then tx.insert({ name = "logistic-robot", count = robots }) end
  return tx
end

--- Rámeček a číslo budovy, jako je ukazuje mod při najetí myší. Značky modu patří jen hráči ukázky a v tipu nejsou vidět.
local function show_number(entity)
  local objects = {}
  storage.numbers[#storage.numbers + 1] = objects
  local number, box = M.api("get_channel", entity), entity.prototype.selection_box
  if number > 0 then
    objects[#objects + 1] = rendering.draw_rectangle({
      surface = entity.surface, color = colors.of(number), width = 3,
      left_top = { entity = entity, offset = box.left_top }, right_bottom = { entity = entity, offset = box.right_bottom },
    })
  end
  objects[#objects + 1] = rendering.draw_text({
    text = tostring(number), surface = entity.surface, color = number > 0 and { 1, 1, 0.75 } or { 0.75, 0.75, 0.75 }, scale = 1,
    font = "default-game", target = { entity = entity, offset = { box.left_top.x + 0.06, box.right_bottom.y } }, vertical_alignment = "bottom",
  })
end

--- Ukáže čísla budov místo těch, která ukazovala dosud.
--- @param entities LuaEntity[]
function M.show_numbers(entities)
  for _, objects in pairs(storage.numbers or {}) do
    for _, object in pairs(objects) do object.destroy() end
  end
  storage.numbers = {}
  for _, entity in pairs(entities) do
    if entity.valid then show_number(entity) end
  end
end

--- Postaví bednu; `number` ji přiřadí Wi-Fi, `item` je zásoba, nebo u přijímací truhly požadavek.
--- @return LuaEntity
function M.chest(name, x, y, number, item, count)
  local chest = M.build(name, x, y)
  if number and number > 0 then M.api("set_channel", chest, number) end
  if item then
    local point = chest.get_requester_point()
    if point then
      local section = point.get_section(1) or point.add_section()
      section.set_slot(1, { value = { type = "item", name = item, quality = "normal", comparator = "=" }, min = count })
    else
      chest.insert({ name = item, count = count })
    end
  end
  return chest
end

--- Kombinátor připojený k vysílači červeným drátem.
--- @return LuaEntity
function M.combinator(tx, x, y)
  local combinator, red = M.build("constant-combinator", x, y), defines.wire_connector_id.circuit_red
  tx.get_wire_connector(red, true).connect_to(combinator.get_wire_connector(red, true))
  return combinator
end

--- Nastaví signály kombinátoru; hodnota 0 signál vynechá.
--- @param list { [1]: string, [2]: string, [3]: integer }[] druh, jméno a hodnota
function M.signals(combinator, list)
  local section = combinator.get_control_behavior().get_section(1)
  for slot, signal in ipairs(list) do
    if signal[3] == 0 then
      section.clear_slot(slot)
    else
      section.set_slot(slot, { value = { type = signal[1], name = signal[2], quality = "normal", comparator = "=" }, min = signal[3] })
    end
  end
end

--- Udržuje rozvoz v chodu: zásobu doplňuje a přijímací truhly průběžně vyprazdňuje.
--- @param sources LuaEntity[]
--- @param targets LuaEntity[]
function M.keep_moving(sources, targets)
  local stock = {}
  for i, source in pairs(sources) do stock[i] = source.get_inventory(defines.inventory.chest).get_contents() end
  script.on_nth_tick(240, function()
    for i, source in pairs(sources) do
      if source.valid then
        source.clear_items_inside()
        for _, item in pairs(stock[i]) do source.insert(item) end
      end
    end
    for _, target in pairs(targets) do
      if target.valid then target.clear_items_inside() end
    end
  end)
end

--- Hráč, za kterého ukázka kliká.
--- @return LuaPlayer
function M.player(x, y)
  local player = storage.player or game.simulation.create_test_player({ name = "Wi-Fi" })
  storage.player = player
  player.teleport({ x, y })
  game.simulation.hide_cursor = false
  game.simulation.camera_player = player
  game.simulation.camera_position = { 0, 0.5 }
  game.simulation.camera_player_cursor_position = player.position
  return player
end

--- Dá hráči do ruky Wi-Fi ovladač.
function M.take_tool(player) player.cursor_stack.set_stack(TOOL) end

--- Krok příběhu: počká a případně něco udělá.
function M.wait(seconds, action) return { condition = story_elapsed_check(seconds), action = action } end

--- Krok příběhu: dojede kurzorem na místo a případně něco udělá.
function M.move(x, y, action)
  return { condition = function() return game.simulation.move_cursor({ position = { x, y }, speed = 0.15 }) end, action = action }
end

--- Krok příběhu: najede kurzorem na tlačítko okna podle jeho nápisu.
function M.point_at(text)
  return { condition = function()
    local target = game.simulation.get_widget_position({ type = "text-button", text = text })
    return target and game.simulation.move_cursor({ position = target, speed = 0.15 })
  end }
end

--- Stiskne a pustí ovládací prvek hry na místě kurzoru.
function M.press(control) game.simulation.control_press({ control = control, notify = false }) end

--- Spustí kroky dokola; `reset` vrátí scénu na začátek.
--- @param steps table[]
--- @param reset fun()
function M.loop(steps, reset)
  steps[1].name = "start"
  steps[#steps + 1] = M.wait(2, function()
    reset()
    if finish_at then finish_at = 0 end
    story_jump_to(storage.story, "start")
  end)
  tip_story_init({ steps })
end

--- Uklidí scénu před další: budovy, kresbu, plánované akce i předmět v ruce.
local function clear()
  script.on_event(defines.events.on_tick, nil)
  script.on_nth_tick(nil)
  for _, entity in pairs(game.surfaces[1].find_entities()) do
    if entity.valid and entity.type ~= "character" then entity.destroy({ raise_destroy = true }) end
  end
  rendering.clear("") -- prázdné jméno = jen kresba scény, ne modu
  local player = storage.player
  for key in pairs(storage) do storage[key] = nil end
  storage.player = player
  if player then
    player.clear_cursor()
    player.teleport({ 0, 40 }) -- mimo záběr, scéna bez hráče ho nepotřebuje
    game.simulation.camera_player = nil
    game.simulation.hide_cursor = true
  end
end

--- Přehraje scény tipu; víc scén se střídá dokola.
--- @param scenes { run: fun(), seconds: number|nil }[] bez `seconds` se čeká na konec kroků z M.loop
function M.play(scenes)
  if #scenes == 1 then return scenes[1].run() end
  local index = 0
  local function next_scene()
    index = index % #scenes + 1
    if index > 1 or finish_at then clear() end
    local scene = scenes[index]
    finish_at = scene.seconds and game.tick + scene.seconds * 60 or math.huge
    scene.run()
    script.on_nth_tick(TIMER, function(event)
      if event.tick >= finish_at then next_scene() end
    end)
  end
  next_scene()
end

return M
