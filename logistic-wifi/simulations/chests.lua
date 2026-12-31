--- Dvě truhly vedle sebe: každou obsluhuje jiná síť podle čísla.
local sim = require("__logistic-wifi__/simulations/common")

return function()
  sim.start()
  local port = sim.build("roboport", -10, 0)
  port.insert({ name = "logistic-robot", count = 6 })
  local tx = sim.wifi(9, 0, { width = 23, height = 8, shift_x = -9 }, 6)
  local sources = { sim.chest("passive-provider-chest", -6.5, 3.5, 0, "iron-plate", 200), sim.chest("passive-provider-chest", 6.5, 2.5, 1, "copper-plate", 200) }
  local targets = { sim.chest("requester-chest", -1.5, 0.5, 0, "iron-plate", 60), sim.chest("requester-chest", 0.5, 0.5, 1, "copper-plate", 60) }
  sim.show_area(tx)
  sim.show_numbers({ tx, sources[1], sources[2], targets[1], targets[2] })
  sim.say("chests")
  sim.keep_moving(sources, targets)
end
