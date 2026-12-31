-- data.lua


-- Technology prototypes
data:extend({
    {
        type = "technology",
        name = "logistic-channels",
        icons = {
            {icon = "__logistic-wifi__/graphics/technology/transmitter.png", icon_size = 256},
            {icon = "__logistic-wifi__/graphics/icons/channel-changer-shortcut-x32-white.png", icon_size = 32, scale = 1.5, shift = {40, 40}},
        },
        effects = {
            {
                type = "nothing",
                effect_description = {"logiNetChannel.tech_effect_description"}
            }
        },
        -- TODO: need to account for the possibility that the prereqs might not exist (overhaul mods can delete them)
        -- Notes from Discord discussion (thanks calciumwizard):
        -- 1. Conditionally creating the tech based on a mod setting is possible, but not a great idea; the user might
        --    not be able to get to the settings menu if the error is already occurring (b/c it's a data phase error)
        -- 2. It should be possible to just simply check if the prereqs are available here in data.lua, and skip
        --    creating the tech based on that (or, maybe create the tech but only include prereqs if they exist)
        -- 3. Deleting vanilla prototypes is generally frowned upon, so I shouldn't worry about it too much (i.e.
        --    I probably shouldn't let it hold up the 1.1 release)
        prerequisites = { "utility-science-pack", "logistic-robotics" },
        unit = {
          count = 100,
          ingredients = {
            {"automation-science-pack", 1},
            {"logistic-science-pack", 1},
            {"chemical-science-pack", 1},
            {"utility-science-pack", 1}
          },
          time = 30
        },
        --order = "c-k-d"
    }
})


--- Režim výběru ovladače. Vysílač a nabíječka jsou roboporty; co ze zbytku nejde přiřadit, vyřadí scripts/number_tool.lua.
local function selectionMode()
    return {
        border_color = data.raw["upgrade-item"]["upgrade-planner"].select.border_color,
        cursor_box_type = "copy",
        mode = {"entity-with-owner"},
        entity_type_filters = {"logistic-container", "infinity-container", "roboport"},
        started_sound = { filename = "__core__/sound/upgrade-select-start.ogg" },
        ended_sound = { filename = "__core__/sound/upgrade-select-end.ogg" }
    }
end

-- Wi-Fi ovladač
local channelChanger = {
    type = "selection-tool",
    name = "logistic-channel-changer",
    icons = {
        {icon = "__base__/graphics/icons/upgrade-planner.png", icon_size = 64, icon_mipmaps = 4},
        {icon = "__logistic-wifi__/graphics/icons/channel-changer-shortcut-x32-white.png", icon_size = 32, scale = 0.75},
    },
    -- Bez "draw-logistic-overlay": oranžové a zelené pokrytí roboportů by překrylo barvy Wi-Fi oblastí.
    flags = {"not-stackable", "spawnable", "only-in-cursor"},
    hidden = true,
    subgroup = "other",
    stack_size = 1,
    select = selectionMode(),
    alt_select = selectionMode(),
    reverse_select = selectionMode(),
}

local channelChangerShortcut = {
    name = "give-logistic-channel-changer",
    type = "shortcut",
    action = "spawn-item",
    item_to_spawn = "logistic-channel-changer",
    -- TODO: polish existing shortcut icon (improve appearance, etc.)
    -- TODO: add small_icon variants
    icon = "__logistic-wifi__/graphics/icons/channel-changer-shortcut-x32-white.png",
    icon_size = 32,
    small_icon = "__logistic-wifi__/graphics/icons/channel-changer-shortcut-x32-white.png",
    small_icon_size = 32,
    style = "green",
    technology_to_unlock = "logistic-channels",
}

data:extend{
    channelChanger,
    channelChangerShortcut
}
-- Hra modu výběr plochy plánovačem vylepšení neohlásí; z průběžných událostí ho čte scripts/planner.lua.
data.raw["upgrade-item"]["upgrade-planner"].send_pre_selection_events = true

require("prototypes.transmitter")
require("prototypes.charger")
require("prototypes.area_cell")
require("prototypes.stores")
require("prototypes.signals")
require("prototypes.map_shortcut")
require("prototypes.tips")
