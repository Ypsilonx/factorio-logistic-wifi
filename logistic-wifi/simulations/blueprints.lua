--- Kopírování vysílače i s truhlami: kopie dostane vlastní číslo.
local sim = require("__logistic-wifi__/simulations/common")

return function()
  sim.start()
  local surface = game.surfaces[1]
  local player = sim.player(0, 5)
  local tx = sim.wifi(-7, 0, { width = 9, height = 7 })
  local original = { tx, sim.chest("requester-chest", -8.5, 2.5, 1), sim.chest("passive-provider-chest", -5.5, 2.5, 1) }
  sim.show_area(tx)
  sim.show_numbers(original)

  --- Všechny budovy ukázky vpravo od středu, tedy kopie.
  local function copies()
    return surface.find_entities_filtered({ area = { { 0, -4 }, { 13, 5 } }, name = { "logistic-wifi-transmitter", "requester-chest", "passive-provider-chest" } })
  end

  sim.loop({
    sim.wait(0.5, function()
      sim.say("blueprints-copy")
      sim.press("copy")
    end),
    sim.move(-10, -2, function() game.simulation.control_down({ control = "select-for-blueprint", notify = false }) end),
    sim.move(-4, 3.5, function() game.simulation.control_up({ control = "select-for-blueprint" }) end),
    sim.wait(0.5, function() sim.say("blueprints-paste") end),
    sim.move(6, 0, function() sim.press("build") end),
    -- Místo stavebních robotů postaví duchy skript
    sim.wait(1.5, function()
      player.clear_cursor()
      for _, ghost in pairs(surface.find_entities_filtered({ type = "entity-ghost" })) do ghost.revive({ raise_revive = true }) end
    end),
    sim.wait(0.3, function()
      local all = copies()
      for _, entity in pairs(all) do
        if entity.name == "logistic-wifi-transmitter" then sim.show_area(entity) end
      end
      for _, entity in pairs(original) do all[#all + 1] = entity end
      sim.show_numbers(all)
      sim.say("blueprints-number")
    end),
    sim.wait(2),
  }, function()
    for unit_number, objects in pairs(storage.areas) do
      if unit_number ~= tx.unit_number then
        for _, object in pairs(objects) do object.destroy() end
        storage.areas[unit_number] = nil
      end
    end
    for _, entity in pairs(copies()) do entity.destroy({ raise_destroy = true }) end
    sim.show_numbers(original)
  end)
end
