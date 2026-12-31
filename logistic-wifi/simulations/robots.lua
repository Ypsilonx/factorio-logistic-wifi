--- Signál přivede roboty z pole a jeho zrušení je pošle zpět.
local sim = require("__logistic-wifi__/simulations/common")

return function()
  sim.start()
  local port = sim.build("roboport", -9, 0)
  port.insert({ name = "logistic-robot", count = 10 })
  local tx = sim.wifi(7, 0, { width = 10, height = 8 })
  local combinator = sim.combinator(tx, 9.5, 2.5)
  sim.show_area(tx)
  sim.show_numbers({ tx })
  sim.label("field", -9, 3)

  sim.loop({
    sim.wait(1, function()
      sim.say("robots-call")
      sim.signals(combinator, { { "item", "logistic-robot", 8 } })
    end),
    sim.wait(7, function()
      sim.say("robots-return")
      sim.signals(combinator, { { "item", "logistic-robot", 0 } })
    end),
    sim.wait(5),
  }, function() end)
end
