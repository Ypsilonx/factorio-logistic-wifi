--- Roboport a vysílač čtou každý jen svou síť.
local sim = require("__logistic-wifi__/simulations/common")

return function()
  sim.start()
  local port = sim.build("roboport", -7, 0)
  local tx = sim.wifi(6, 0, { width = 12, height = 8 })
  local field = { sim.chest("passive-provider-chest", -8.5, 3.5, 0, "iron-plate", 100), sim.chest("passive-provider-chest", 3.5, 2.5, 0, "iron-plate", 100) }
  local own = sim.chest("passive-provider-chest", 8.5, 2.5, 1, "iron-plate", 50)
  sim.show_area(tx)
  sim.show_numbers({ tx, field[1], field[2], own })
  sim.say("reading")
  local counters = { { port, sim.label({ "" }, -7, -3) }, { tx, sim.label({ "" }, 6, -3) } }

  --- Přepíše u roboportu a vysílače, kolik desek jejich síť hlásí.
  local function refresh()
    for _, item in pairs(counters) do
      local network = item[1].logistic_network
      item[2].text = "[item=iron-plate] " .. (network and network.get_item_count("iron-plate") or 0)
    end
  end
  script.on_nth_tick(30, refresh)
  script.on_nth_tick(90, function(event)
    local step = event.tick / 90 % 8
    for i, chest in pairs({ field[1], own }) do
      chest.clear_items_inside()
      chest.insert({ name = "iron-plate", count = 50 * (3 - i) + (step < 4 and step or 8 - step) * 10 })
    end
  end)
  refresh()
end
