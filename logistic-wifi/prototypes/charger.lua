--- Wi-Fi nabíječka 1×1: roboport bez slotů a bez vlastní oblasti. Nabíjí jen roboty zóny, ve které stojí.
local sprites = require("prototypes.charger_sprites")

local NAME = "logistic-wifi-charger"
-- Laditelná hodnota
local PULSE_SECONDS = 3 -- délka jednoho pulzu světla

--- Vrstva spritu nabíječky.
--- @param layer string base | shadow | pulse
--- @param extra table|nil další vlastnosti vrstvy
--- @return table
local function layer(layer, extra)
  local s = sprites[layer]
  local result = {
    filename = "__logistic-wifi__/graphics/entity/charger-" .. layer .. ".png",
    width = s.width, height = s.height, shift = s.shift, scale = 0.5, frame_count = s.frame_count, line_length = s.line_length,
  }
  for key, value in pairs(extra or {}) do result[key] = value end
  return result
end

local entity = table.deepcopy(data.raw.roboport.roboport)
entity.name = NAME
entity.icon = "__logistic-wifi__/graphics/icons/charger.png"
entity.icon_size = 64
entity.icons = nil
entity.minable = { mining_time = 0.1, result = NAME }
entity.fast_replaceable_group, entity.next_upgrade = nil, nil
entity.max_health = 150
entity.corpse = "small-remnants"
entity.dying_explosion = "medium-explosion"
entity.collision_box = { { -0.3, -0.3 }, { 0.3, 0.3 } }
entity.selection_box = { { -0.5, -0.5 }, { 0.5, 0.5 } }
entity.drawing_box_vertical_extension = 0.6
-- Dílky oblasti pokrývají celou zónu, takže se k nim nabíječka připojí i s nejmenší vzdáleností
-- a nemůže propojit sítě, které spolu nesousedí.
entity.logistics_radius, entity.construction_radius, entity.logistics_connection_distance = 0, 0, 0.5
entity.robot_slots_count, entity.material_slots_count = 0, 0
entity.radar_range = 0
entity.draw_logistic_radius_visualization, entity.draw_construction_radius_visualization = false, false
entity.charge_approach_distance = 2
entity.charging_offsets = sprites.chargers
entity.base = { layers = { layer("base"), layer("shadow", { draw_as_shadow = true }) } }
entity.base_patch = util.empty_sprite()
entity.base_animation = layer("pulse", { draw_as_glow = true, animation_speed = sprites.pulse.frame_count / (PULSE_SECONDS * 60) })
entity.door_animation_up, entity.door_animation_down = util.empty_sprite(), util.empty_sprite()
entity.recharging_animation.scale = 1
entity.water_reflection, entity.circuit_connector = nil, nil
entity.circuit_wire_max_distance = 0

local item = table.deepcopy(data.raw.item.roboport)
item.name = NAME
item.icon = entity.icon
item.icon_size = 64
item.icons = nil
item.order = "c[signal]-c[" .. NAME .. "]"
item.place_result = NAME

local recipe = {
  type = "recipe",
  name = NAME,
  enabled = false,
  energy_required = 2,
  ingredients = {
    { type = "item", name = "steel-plate", amount = 5 },
    { type = "item", name = "copper-cable", amount = 20 },
    { type = "item", name = "advanced-circuit", amount = 5 },
  },
  results = { { type = "item", name = NAME, amount = 1 } },
}

data:extend({ entity, item, recipe })
table.insert(data.raw.technology["logistic-wifi-transmitter"].effects, { type = "unlock-recipe", recipe = NAME })
