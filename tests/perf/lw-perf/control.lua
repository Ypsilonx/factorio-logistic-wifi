-- Výkonový scénář: pole 10 × 10 roboportů a COUNT míst, kde robotí rozvoz plní bedny, které skript zase vyprazdňuje.
-- Režimy (mode.lua a count.lua generuje tools/run-perf.sh):
--   field    bedny patří poli, žádný vysílač (srovnání s vanillou)
--   wifi     každé místo je Wi-Fi s půjčenými roboty, doplňováním z pole a prioritou stavění
--   starved  jako wifi, ale pole nemá volné roboty, takže je vysílače hledají marně každou sekundu
local MODE = require("mode")
local COUNT = require("count")

local PORTS, STEP = 10, 50 -- pole PORTS × PORTS roboportů po STEP dlaždicích

local function signal(kind, name, count)
  return { value = { type = kind, name = name, quality = "normal", comparator = "=" }, min = count }
end

script.on_init(function()
  local s = game.create_surface("lw-perf")
  s.generate_with_lab_tiles = true
  s.request_to_generate_chunks({ 0, 0 }, 9)
  s.force_generate_chunk_requests()
  game.forces.player.worker_robots_speed_modifier = 2
  local function build(name, x, y)
    return assert(s.create_entity({ name = name, position = { x, y }, force = "player", raise_built = true }), "nelze postavit " .. name)
  end
  local power = build("electric-energy-interface", -262, -262)
  power.power_production, power.electric_buffer_size = 1e9, 1e10
  build("substation", -258, -262)
  local half = PORTS * STEP / 2
  for i = 0, PORTS - 1 do
    for j = 0, PORTS - 1 do
      local x, y = i * STEP - half, j * STEP - half
      local port = build("roboport", x, y)
      if MODE ~= "starved" then port.insert({ name = "logistic-robot", count = 20 }) end
      local source = build("passive-provider-chest", x + 5.5, y + 5.5)
      source.insert({ name = "iron-plate", count = 4800 })
    end
  end
  -- Souvislá síť rozvoden
  for x = -258, 262, 16 do
    for y = -262, 262, 16 do s.create_entity({ name = "substation", position = { x, y }, force = "player" }) end
  end
  storage.chests, storage.delivered = {}, 0
  for n = 0, COUNT - 1 do
    local x, y = (n % PORTS) * STEP - half + 20, math.floor(n / PORTS) * STEP * 3 - half + 20
    local number
    if MODE ~= "field" then
      local tx = build("logistic-wifi-transmitter", x, y)
      number = remote.call("logistic-wifi", "get_channel", tx)
      remote.call("logistic-wifi", "set_refill", tx, true)
      local combinator = build("constant-combinator", x + 2.5, y + 0.5)
      local section = combinator.get_control_behavior().get_section(1)
      section.set_slot(1, signal("item", "logistic-robot", 10))
      section.set_slot(2, signal("virtual", "logistic-wifi-build", 1))
      local red = defines.wire_connector_id.circuit_red
      tx.get_wire_connector(red, true).connect_to(combinator.get_wire_connector(red, true))
    end
    for i = 0, 9 do
      local chest = build("requester-chest", x - 5.5 + i, y + 5.5)
      chest.get_requester_point().add_section().set_slot(1, signal("item", "iron-plate", 100))
      if number then remote.call("logistic-wifi", "set_channel", chest, number) end
      storage.chests[#storage.chests + 1] = chest
    end
  end
end)

--- Vyprázdní bedny, ať rozvoz neustane, a vypíše stav, aby se nezměřila nečinná mapa.
script.on_nth_tick(300, function(event)
  for _, chest in pairs(storage.chests) do
    storage.delivered = storage.delivered + chest.remove_item({ name = "iron-plate", count = 1000 })
  end
  if event.tick % 3000 == 0 then log("LW-PERF delivered=" .. storage.delivered) end
end)
