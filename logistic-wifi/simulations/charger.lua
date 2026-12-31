--- Vybití roboti se rozletí k nabíječkám.
local sim = require("__logistic-wifi__/simulations/common")

return function()
  sim.start(2)
  local tx = sim.wifi(-6, 0, { width = 18, height = 7, shift_x = 5 })
  local chargers = { sim.build("logistic-wifi-charger", 0.5, 0.5), sim.build("logistic-wifi-charger", 4.5, 0.5) }
  sim.show_area(tx)
  sim.show_numbers({ tx, chargers[1], chargers[2] })
  local robots = {}

  --- Přivolá do Wi-Fi vybité roboty místo těch z minulého kola.
  local function arrive()
    for _, robot in pairs(robots) do
      if robot.valid then robot.destroy() end
    end
    tx.get_inventory(defines.inventory.roboport_robot).clear()
    for i = 1, 8 do
      robots[i] = game.surfaces[1].create_entity({ name = "logistic-robot", position = { i * 0.8, -2 }, force = tx.force })
      robots[i].energy = robots[i].prototype.get_max_energy() * 0.1
    end
  end

  sim.say("charger")
  arrive()
  script.on_nth_tick(720, arrive)
end
