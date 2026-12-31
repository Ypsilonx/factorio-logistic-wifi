--- Oblasti na mapě. Mapu ukázka nakreslit neumí, proto je to obrázek přes celou scénu.
local sim = require("__logistic-wifi__/simulations/common")

return function()
  sim.start()
  rendering.draw_sprite({ sprite = "logistic-wifi-tip-map", surface = game.surfaces[1], target = { 0, 0.5 }, x_scale = 1.38, y_scale = 1.38 })
end
