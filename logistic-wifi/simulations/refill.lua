--- Doplňování z pole: roboti pole vozí do vysílače, roboti Wi-Fi z něj do truhly.
local sim = require("__logistic-wifi__/simulations/common")

return function()
  sim.start()
  local port = sim.build("roboport", -10, 0)
  port.insert({ name = "logistic-robot", count = 8 })
  local source = sim.chest("passive-provider-chest", -7.5, 2.5, 0, "iron-plate", 400)
  local tx = sim.wifi(1, 0, { width = 14, height = 8, shift_x = 5 }, 6)
  sim.api("set_refill", tx, true)
  local target = sim.chest("requester-chest", 9.5, 1.5, 1, "iron-plate", 60)
  sim.show_area(tx)
  sim.show_numbers({ source, tx, target })
  sim.label("refill-field", -5.5, 5.5)
  sim.label("refill-wifi", 6, 5.5)
  sim.say("refill")
  sim.keep_moving({ source }, { target })
end
