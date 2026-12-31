--- Oblast řízená signály z kombinátoru.
local sim = require("__logistic-wifi__/simulations/common")

return function()
  -- Šířka, výška, posun doprava, posun dolů
  local SHAPES = { { 8, 8, 0, 0 }, { 24, 4, 0, 0 }, { 6, 9, -1, 0 }, { 14, 5, 6, 1 } }
  local NAMES = { "width", "height", "shift-x", "shift-y" }

  sim.start()
  local tx = sim.wifi(0, 0, { width = 8, height = 8 })
  local combinator = sim.combinator(tx, 2.5, 0.5)
  sim.show_area(tx)

  local steps = {}
  for _, shape in ipairs(SHAPES) do
    steps[#steps + 1] = sim.wait(#steps == 0 and 0.5 or 1.5, function()
      local signals, text = {}, { "" }
      for i, name in ipairs(NAMES) do
        signals[i] = { "virtual", "logistic-wifi-" .. name, shape[i] }
        text[#text + 1] = "[virtual-signal=logistic-wifi-" .. name .. "] " .. shape[i] .. "   "
      end
      sim.signals(combinator, signals)
      sim.say(text)
    end)
    -- Vysílač čte signály jednou za sekundu
    steps[#steps + 1] = sim.wait(1.2, function() sim.show_area(tx) end)
  end
  sim.loop(steps, function() end)
end
