--- Neviditelné čtvercové dílky, ze kterých se skládá obdélníková Wi-Fi oblast. Jeden prototyp na každou délku strany.
local area = require("scripts.area")
local hidden = require("scripts.hidden")

for side = area.MIN_SIDE, area.MAX_CELL do
  local cell = table.deepcopy(data.raw.roboport.roboport)
  cell.name = hidden.CELL_PREFIX .. side
  cell.localised_name = { "entity-name.logistic-wifi-transmitter" }
  cell.hidden = true
  cell.hidden_in_factoriopedia = true
  cell.flags = { "not-on-map", "placeable-off-grid", "not-blueprintable", "not-deconstructable", "not-upgradable",
    "not-flammable", "not-repairable", "hide-alt-info", "not-in-kill-statistics" }
  cell.selectable_in_game = false
  cell.collision_mask = { layers = {} }
  cell.collision_box = { { -0.1, -0.1 }, { 0.1, 0.1 } }
  cell.selection_box, cell.selection_priority = hidden.SELECTION_BOX, hidden.SELECTION_PRIORITY
  cell.minable, cell.fast_replaceable_group, cell.next_upgrade = nil, nil, nil
  cell.corpse, cell.dying_explosion, cell.water_reflection, cell.circuit_connector = nil, nil, nil, nil
  cell.working_sound, cell.open_sound, cell.close_sound = nil, nil, nil
  cell.open_door_trigger_effect, cell.close_door_trigger_effect = nil, nil
  cell.logistics_radius, cell.construction_radius, cell.logistics_connection_distance = side / 2, side / 2, side / 2
  cell.robot_slots_count, cell.material_slots_count, cell.charging_offsets = 0, 0, {}
  cell.energy_source = { type = "void" }
  cell.draw_logistic_radius_visualization, cell.draw_construction_radius_visualization = false, false
  cell.base, cell.base_patch, cell.base_animation = util.empty_sprite(), util.empty_sprite(), util.empty_sprite()
  cell.door_animation_up, cell.door_animation_down = util.empty_sprite(), util.empty_sprite()
  cell.recharging_animation = util.empty_sprite()
  cell.recharging_light = nil
  data:extend({ cell })
end
