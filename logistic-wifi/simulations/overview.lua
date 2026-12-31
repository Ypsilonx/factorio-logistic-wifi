--- Dvě Wi-Fi, které se překrývají, a přesto si každá vozí jen své.
local sim = require("__logistic-wifi__/simulations/common")

return function()
  sim.start()
  local left = sim.wifi(-6, 0, { width = 14, height = 8, shift_x = 1 }, 6)
  local right = sim.wifi(6, 0, { width = 14, height = 8, shift_x = -1 }, 6)
  local sources = { sim.chest("passive-provider-chest", -10.5, 2.5, 1, "iron-plate", 200), sim.chest("passive-provider-chest", 10.5, 2.5, 2, "copper-plate", 200) }
  local targets = { sim.chest("requester-chest", 0.5, -2.5, 1, "iron-plate", 60), sim.chest("requester-chest", -0.5, 2.5, 2, "copper-plate", 60) }
  sim.show_numbers({ left, right, sources[1], sources[2], targets[1], targets[2] })
  sim.show_area(left)
  sim.show_area(right)
  sim.say("overview")
  sim.keep_moving(sources, targets)
end
