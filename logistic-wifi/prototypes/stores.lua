--- Neviditelné bedny uvnitř vysílače, přes které jde zboží mezi polem a zónou (scripts/supply.lua):
--- intake objednává z pole, outlet nabízí zóně, back vrací přebytek do pole
--- a salvage přijímá zbourané věci od robotů zóny.
local hidden = require("scripts.hidden")

local INVENTORY_SIZE = 200 -- musí pojmout všechny druhy zboží, které si zóna může najednou objednat

local SOURCES = {
  intake = "requester-chest", outlet = "passive-provider-chest", back = "active-provider-chest", salvage = "storage-chest",
}

for role, source in pairs(SOURCES) do
  local chest = table.deepcopy(data.raw["logistic-container"][source])
  chest.name = hidden.STORE_PREFIX .. role
  chest.localised_name = { "entity-name.logistic-wifi-transmitter" }
  chest.hidden, chest.hidden_in_factoriopedia = true, true
  chest.flags = { "not-on-map", "placeable-off-grid", "not-blueprintable", "not-deconstructable", "not-upgradable",
    "not-flammable", "not-repairable", "hide-alt-info", "not-in-kill-statistics", "no-automated-item-insertion",
    "no-automated-item-removal" }
  chest.selectable_in_game = false
  chest.collision_mask = { layers = {} }
  chest.collision_box = { { -0.1, -0.1 }, { 0.1, 0.1 } }
  chest.selection_box, chest.selection_priority = hidden.SELECTION_BOX, hidden.SELECTION_PRIORITY
  chest.minable, chest.fast_replaceable_group, chest.next_upgrade = nil, nil, nil
  chest.corpse, chest.dying_explosion, chest.water_reflection, chest.circuit_connector = nil, nil, nil, nil
  chest.open_sound, chest.close_sound = nil, nil
  chest.robot_door = { animation = util.empty_animation(1), opened_duration = 0 }
  chest.inventory_size = INVENTORY_SIZE
  data:extend({ chest })
end
