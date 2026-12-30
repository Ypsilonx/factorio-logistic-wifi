--- Wi-Fi vysílač: malý roboport 2×2, který po postavení dostane vlastní síť. Entita, předmět, recept a výzkum.
local sprites = require("prototypes.transmitter_sprites")

local NAME = "logistic-wifi-transmitter"
-- Laditelné hodnoty
-- Vlastní oblast je jen pod vysílačem; skutečnou Wi-Fi oblast skládají dílky (scripts/area.lua, tam je i výchozí velikost).
local OWN_RADIUS = 1
local RESEARCH_COUNT_FACTOR = 0.5 -- cena výzkumu vůči výzkumu logistických robotů
local PULSE_SECONDS = 3 -- délka jednoho pulzu světla; sílu a tvar vlny určuje blender/build_sprites.py

--- Vrstva spritu vysílače.
--- @param layer string base | shadow | door | pulse
--- @param extra table|nil další vlastnosti vrstvy
--- @return table
local function layer(layer, extra)
  local s = sprites[layer]
  local result = {
    filename = "__logistic-wifi__/graphics/entity/transmitter-" .. layer .. ".png",
    width = s.width, height = s.height, shift = s.shift, scale = 0.5,
    frame_count = s.frame_count, line_length = s.line_length,
  }
  for key, value in pairs(extra or {}) do result[key] = value end
  return result
end

local entity = table.deepcopy(data.raw.roboport.roboport)
entity.name = NAME
entity.icon = "__logistic-wifi__/graphics/icons/transmitter.png"
entity.icon_size = 64
entity.icons = nil
entity.minable = { mining_time = 0.2, result = NAME }
entity.fast_replaceable_group = nil
entity.next_upgrade = nil
entity.max_health = 300
entity.corpse = "medium-remnants"
entity.dying_explosion = "medium-explosion"
entity.collision_box = { { -0.7, -0.7 }, { 0.7, 0.7 } }
entity.selection_box = { { -1, -1 }, { 1, 1 } }
entity.drawing_box_vertical_extension = 1.6
entity.logistics_radius = OWN_RADIUS
entity.logistics_connection_distance = OWN_RADIUS
entity.construction_radius = OWN_RADIUS
entity.draw_logistic_radius_visualization = false
entity.draw_construction_radius_visualization = false
entity.charge_approach_distance = 3
entity.charging_offsets = sprites.chargers
entity.stationing_offset = { 0.13, -0.18 } -- střed poklopu (HATCH v blender/lw_model.py)
entity.base = { layers = { layer("base"), layer("shadow", { draw_as_shadow = true }) } }
entity.base_patch = util.empty_sprite()
entity.base_animation = layer("pulse", { draw_as_glow = true, animation_speed = sprites.pulse.frame_count / (PULSE_SECONDS * 60) })
-- Dvířka se rozjíždějí do stran, stačí jim jedna vrstva; engine je otevírá sám při odletu a příletu robota.
entity.door_animation_up = layer("door")
entity.door_animation_down = util.empty_animation(sprites.door.frame_count)
entity.recharging_animation.scale = 1
entity.water_reflection = nil
entity.circuit_connector = circuit_connector_definitions.create_single(universal_connector_template,
  { variation = 26, main_offset = util.by_pixel(20, 18), shadow_offset = util.by_pixel(24, 22), show_shadow = true })

local item = table.deepcopy(data.raw.item.roboport)
item.name = NAME
item.icon = entity.icon
item.icon_size = 64
item.icons = nil
item.order = "c[signal]-b[" .. NAME .. "]"
item.place_result = NAME

local recipe = {
  type = "recipe",
  name = NAME,
  enabled = false,
  energy_required = 5,
  ingredients = {
    { type = "item", name = "roboport", amount = 1 },
    { type = "item", name = "radar", amount = 1 },
    { type = "item", name = "advanced-circuit", amount = 10 },
  },
  results = { { type = "item", name = NAME, amount = 1 } },
}

-- Jednotka výzkumu se přebírá z výzkumu, který odemyká roboport, aby seděla i v modech s jinou vědou.
local base_technology = data.raw.technology["logistic-robotics"]
local technology = {
  type = "technology",
  name = NAME,
  icon = "__logistic-wifi__/graphics/technology/transmitter.png",
  icon_size = 256,
  prerequisites = { "logistic-robotics" },
  effects = { { type = "unlock-recipe", recipe = NAME } },
  unit = table.deepcopy(base_technology.unit),
}
if data.raw.technology.radar then table.insert(technology.prerequisites, "radar") end
if technology.unit and technology.unit.count then
  technology.unit.count = math.max(1, math.floor(technology.unit.count * RESEARCH_COUNT_FACTOR))
end

data:extend({ entity, item, recipe, technology })
