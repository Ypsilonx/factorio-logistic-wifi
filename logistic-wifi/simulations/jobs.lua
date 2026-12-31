--- Wi-Fi podle signálu postaví zeď z duchů a potom ji zase zbourá.
local sim = require("__logistic-wifi__/simulations/common")

return function()
  sim.start()
  local surface = game.surfaces[1]
  local tx = sim.wifi(-8, 0, { width = 22, height = 9, shift_x = 9 })
  tx.insert({ name = "construction-robot", count = 8 })
  sim.chest("storage-chest", -8.5, 2.5, 1, "stone-wall", 50)
  local combinator = sim.combinator(tx, -5.5, 0.5)
  sim.show_area(tx)
  sim.show_numbers({ tx })

  sim.loop({
    sim.wait(0.5, function()
      sim.say("jobs-build")
      for x = 0, 9 do surface.create_entity({ name = "entity-ghost", inner_name = "stone-wall", position = { x + 0.5, 1.5 }, force = "player" }) end
      sim.signals(combinator, { { "virtual", "logistic-wifi-build", 1 }, { "virtual", "logistic-wifi-deconstruct", 0 } })
    end),
    { condition = function(event, story)
      return surface.count_entities_filtered({ name = "stone-wall" }) == 10 or story_elapsed(story, event, 20)
    end },
    sim.wait(1.5, function()
      sim.say("jobs-deconstruct")
      for _, wall in pairs(surface.find_entities_filtered({ name = "stone-wall" })) do wall.order_deconstruction("player") end
      sim.signals(combinator, { { "virtual", "logistic-wifi-build", 0 }, { "virtual", "logistic-wifi-deconstruct", 1 } })
    end),
    { condition = function(event, story)
      return surface.count_entities_filtered({ name = "stone-wall" }) == 0 or story_elapsed(story, event, 20)
    end },
  }, function()
    for _, entity in pairs(surface.find_entities_filtered({ name = { "stone-wall", "entity-ghost" } })) do entity.destroy() end
  end)
end
