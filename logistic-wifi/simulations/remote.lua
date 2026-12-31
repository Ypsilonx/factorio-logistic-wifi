--- Ovladač: tažení přes bedny a číslo v kalkulačce, potom vrácení pravým tlačítkem.
local sim = require("__logistic-wifi__/simulations/common")

return function()
  sim.start()
  local player = sim.player(0, 5)
  local tx = sim.wifi(-7, 0, { width = 20, height = 7, shift_x = 7 })
  local all = { tx }
  for _, x in pairs({ 4.5, 6.5, 8.5 }) do all[#all + 1] = sim.chest("requester-chest", x, 0.5) end
  sim.show_area(tx)
  sim.show_numbers(all)

  sim.loop({
    sim.wait(0.5, function()
      sim.take_tool(player)
      sim.say("remote-drag")
    end),
    sim.move(3.5, -0.5, function() game.simulation.control_down({ control = "select-for-blueprint", notify = false }) end),
    sim.move(9.5, 1.5, function() game.simulation.control_up({ control = "select-for-blueprint" }) end),
    sim.move(8, 3, function() sim.say("remote-number") end), -- výběr se uzavře až s dalším pohybem kurzoru
    sim.point_at("1"),
    sim.wait(0.4, function() game.simulation.mouse_click() end),
    sim.wait(0.4),
    sim.point_at("OK"),
    sim.wait(0.4, function() game.simulation.mouse_click() end),
    sim.wait(0.2, function() sim.show_numbers(all) end),
    sim.wait(2, function() sim.say("remote-return") end),
    sim.move(6.5, 0.5, function() sim.press("reverse-select") end),
    sim.move(7.5, 3),
    sim.wait(0.2, function() sim.show_numbers(all) end),
    sim.wait(1.5),
  }, function()
    for i = 2, #all do sim.api("set_channel", all[i], 0) end
    sim.show_numbers(all)
  end)
end
