-- control.lua: převzaté přepínání sítí (force podle čísla) a napojení událostí na moduly ve scripts/.
local channels = require("control.channels")
local zones = require("scripts.zones")
local badges = require("scripts.badges")
local area_gui = require("scripts.area_gui")
local number_tool = require("scripts.number_tool")
local blueprints = require("scripts.blueprints")
local commands = require("scripts.commands")
local map_view = require("scripts.map_view")
local jobs = require("scripts.jobs")
local crosses = require("scripts.crosses")
local upgrades = require("scripts.upgrades")
local planner = require("scripts.planner")

-- Replaying researched technologies on a new force raises a completion event for
-- each one. Other mods may scan the whole map in every callback. Mirror the
-- effective logistics bonuses directly and leave diplomacy and research alone.
local logistics_effects = {
    "worker_robots_speed_modifier", "worker_robots_storage_bonus", "worker_robots_battery_modifier",
    "inserter_stack_size_bonus", "bulk_inserter_capacity_bonus", "belt_stack_size_bonus",
    "unlock_logistic_network", "vehicle_logistics", "circuit_network_enabled",
    "create_ghost_on_entity_death"
}

local function sync_logistics(base, target)
    for _, key in ipairs(logistics_effects) do
        local value = base[key]
        if target[key] ~= value then
            target[key] = value
        end
    end
end

local function get_or_create_channel_force(base_force, channel)
    if not channel or channel == 0 then
        return base_force
    else
        local channel_force_name = channels.to_force_name(base_force.name, channel)
        if not game.forces[channel_force_name] then
            local channel_force = game.create_force(channel_force_name)
            channel_force.set_friend(base_force, true)
            channel_force.set_cease_fire(base_force, true)
            base_force.set_friend(channel_force, true)
            base_force.set_cease_fire(channel_force, true)
        end
        local target = game.forces[channel_force_name]
        sync_logistics(base_force, target)
        return target
    end
end

local function get_channel(entity)
    local _, channel = channels.parse_force_name(entity.force.name)
    return channel or 0
end

local function set_channels(entities, channel)
    local baseForceCache = {}
    local newForceCache = {}

    for _, entity in pairs(entities) do
        if entity.force.name ~= 'neutral' then
            local base_force = baseForceCache[entity.force]
            if not base_force then
                local base_force_name, _ = channels.parse_force_name(entity.force.name)
                base_force = game.forces[base_force_name]
                if not base_force then
                    -- TODO: do something better...
                    game.print("Unable to set entity channel: cannot find player force '"..base_force_name.."'")
                    return
                end
                baseForceCache[entity.force] = base_force
            end

            local new_force = newForceCache[base_force]
            if not new_force then
                new_force = get_or_create_channel_force(base_force, channel)
                newForceCache[base_force] = new_force
            end

            if (entity.force ~= new_force) then
                upgrades.change_force(entity, new_force)
                zones.on_channel_changed(entity)
            end
        end
    end
end

local function set_channel(entity, channel)
    set_channels({entity}, channel)
end

local function syncChannelLimit()
    local currentLimit = storage.channelLimit
    local newLimit = settings.global["logiNetChannelLimit"].value;
    
    if currentLimit and currentLimit ~= newLimit then
        game.print({"logistic-wifi.limit-changed", currentLimit, newLimit})
    end
        
    if currentLimit and currentLimit > newLimit then
        local mergedForceCount = 0
        for name,force in pairs(game.forces) do
            local baseName, channel = channels.parse_force_name(name)
            if channel and channel >= newLimit then
                game.merge_forces(name, baseName)
                mergedForceCount = mergedForceCount + 1
            end
        end
        
        if mergedForceCount > 0 then
            game.print({"logistic-wifi.limit-merged", mergedForceCount})
        end
    end
    
    storage.channelLimit = newLimit;
end

local function refresh_logistics(force)
    local base_name, channel = channels.parse_force_name(force.name)
    if channel then
        -- A reset on a channel can clear its bonuses independently.
        local base = game.forces[base_name]
        if base then sync_logistics(base, force) end
    else
        for i = 1, (storage.channelLimit or 1) - 1 do
            local target = game.forces[channels.to_force_name(force.name, i)]
            if target then sync_logistics(force, target) end
        end
    end
end

local function syncChannelTechEnabled()
    -- Enable/disable channel tech based on mod startup setting.  Disabling channel tech removes
    -- it from the research screen.  Mod features will always be enabled if the tech is disabled

    for name, force in pairs(game.forces) do
        if not channels.is_channel_force_name(name) then
            local channelTech = force.technologies["logistic-channels"]
            local enable_research = settings.startup["logiNetChannels-require-research"].value

            if enable_research then
                channelTech.enabled = true
            else
                -- This is a small hack to deal with the tech unlock for channel changer shortcuts. If
                -- a player hasn't unlocked the shortcut yet, and joins a map with tech disabled, they
                -- won't be able to use the shortcut at all.  Hack is to temporarily research the tech,
                -- and then disable it.  This causes the channel changer to appear for that player.
                channelTech.researched = true
                channelTech.enabled = false
            end
        end
    end
end


-----------------------------------------------------------
--  [EVENTS]                                             --
-----------------------------------------------------------

script.on_init(
    function()
        -- Převzetí dat z předchůdců, ze kterých tento mod vychází (viz migrates_from v info.json)
        for _, old_name in ipairs({"loginetchannels-21", "LogiNetChannels"}) do
            local previous = storage._migrated and storage._migrated[old_name]
            if previous then
                storage.channel_labels = previous.channel_labels or {}
                storage.channelLimit = previous.channelLimit
                storage._migrated[old_name] = nil
                break
            end
        end
        syncChannelLimit()
        syncChannelTechEnabled()
        zones.init_storage()
        map_view.refresh_all()
    end
)

script.on_configuration_changed(
    function(data)
        -- game.print("on_configuration_changed: ".. serpent.block(data))
        
        syncChannelLimit()
        syncChannelTechEnabled()
        zones.init_storage()
        map_view.refresh_all()
        
        -- Sync channel tech during mod upgrade:
        --   When loading a map that was using a pre-tech version of the mod, auto-research the
        --   tech if its prerequisites are already researched (but only when research is enabled!)
        local mod_changes = data.mod_changes["LogiNetChannels"]
        local mod_old_version = mod_changes and mod_changes.old_version
        local is_pretech_upgrade =  mod_old_version and mod_old_version:find("^1.0") ~= nil
        if is_pretech_upgrade then
            -- game.print("[LogiNetChannels] Detected pre-tech previous mod version: " .. mod_old_version)
            log("[LogiNetChannels] Detected pre-tech previous mod version: " .. mod_old_version)
            for name, force in pairs(game.forces) do
                local channelTech = force.technologies["logistic-channels"]
                -- game.print("[LogiNetChannels] Channel tech enabled? " .. tostring(channelTech.enabled))
                log("[LogiNetChannels] ".. force.name ..": channel tech enabled? " .. tostring(channelTech.enabled))
                if channelTech.enabled then
                    local allPrereqsResearched = true
                    for _, prereq in pairs(channelTech.prerequisites) do
                        allPrereqsResearched = allPrereqsResearched and prereq.researched
                    end
                    -- game.print("[LogiNetChannels] " .. force.name .. ": channel tech prereqs already researched?  " .. tostring(allPrereqsResearched))
                    log("[LogiNetChannels] " .. force.name .. ": channel tech prereqs already researched?  " .. tostring(allPrereqsResearched))
                    if allPrereqsResearched then
                        channelTech.researched = true
                    end
                end
            end
        end
        
        for name, force in pairs(game.forces) do
            if not channels.is_channel_force_name(force.name) then
                refresh_logistics(force)
            end
        end
    end
)

script.on_event(defines.events.on_runtime_mod_setting_changed,
    function(event)
        if event.setting == "logiNetChannelLimit" then
            -- game.print("on_runtime_mod_setting_changed")
            syncChannelLimit()
            map_view.refresh_all()
        end
    end
)

-- Snížení limitu: hra spojí zrušené sítě s polem až po události nastavení, vysílače a mapa se srovnají tady.
script.on_event(defines.events.on_forces_merged, function()
    for _, zone in pairs(storage.zones) do
        if zone.entity.valid then zones.on_channel_changed(zone.entity) end
    end
end)

script.on_event(defines.events.on_entity_settings_pasted,
    function(event)
        -- Číslo vysílače se nekopíruje, dvě Wi-Fi se stejným číslem by se spojily.
        local source, destination = event.source, event.destination
        if zones.is_assignable(source) and zones.is_assignable(destination) then
            zones.assign({ destination }, zones.number(source))
            badges.refresh_all()
        end
    end
)


script.on_event({defines.events.on_research_finished, defines.events.on_research_reversed},
    function(event)
        refresh_logistics(event.research.force)
    end
)

script.on_event({defines.events.on_technology_effects_reset, defines.events.on_force_reset},
    function(event)
        refresh_logistics(event.force)
    end
)

-----------------------------------------------------------
--  [WI-FI ZÓNY]                                         --
-----------------------------------------------------------

zones.setup({ set_channel = set_channel, on_changed = map_view.update, on_removed = map_view.clear })

-- Kromě budov modu i bedny a jejich duchové: číslo si nesou v tagu blueprintu.
local built_filter = {
    { filter = "name", name = zones.TRANSMITTER }, { filter = "name", name = zones.CHARGER },
    { filter = "type", type = "logistic-container" }, { filter = "type", type = "infinity-container" },
    { filter = "ghost_name", name = zones.TRANSMITTER }, { filter = "ghost_name", name = zones.CHARGER },
    { filter = "ghost_type", type = "logistic-container" }, { filter = "ghost_type", type = "infinity-container" },
}
for _, event_name in pairs({ "on_built_entity", "on_space_platform_built_entity", "script_raised_built" }) do
    script.on_event(defines.events[event_name], blueprints.on_built, built_filter)
end
-- Bez filtru: z ducha převzatého Wi-Fi může být jakákoli budova a ta se musí vrátit hráči.
script.on_event({ defines.events.on_robot_built_entity, defines.events.script_raised_revive }, function(event)
    jobs.on_built(event.entity, event.tags)
    blueprints.on_built(event)
end)
script.on_event(defines.events.on_player_deconstructed_area, planner.on_area)
script.on_event(defines.events.on_cancelled_deconstruction, planner.on_cancelled)
script.on_event({ defines.events.on_player_start_selected_area, defines.events.on_player_change_selected_area }, planner.on_upgrade_selection)
script.on_event(defines.events.on_player_cancel_selected_area, planner.on_upgrade_selection_cancelled)
script.on_event(defines.events.on_marked_for_upgrade, upgrades.on_marked)
script.on_event(defines.events.on_cancelled_upgrade, upgrades.on_cancelled)
script.on_event(defines.events.on_entity_cloned, function(event) zones.on_cloned(event.source, event.destination) end)
script.on_event(defines.events.on_object_destroyed, function(event)
    zones.on_destroyed(event.useful_id)
    crosses.on_destroyed(event.registration_number)
end)
script.on_event(defines.events.on_post_entity_died, blueprints.on_died)
script.on_event(defines.events.on_player_setup_blueprint, blueprints.on_setup)
script.on_event(defines.events.on_blueprint_settings_pasted, blueprints.on_pasted_over)
script.on_event(defines.events.on_tick, blueprints.on_tick)
script.on_event(defines.events.on_gui_opened, area_gui.on_opened)
script.on_event(defines.events.on_gui_closed, function(event)
    area_gui.on_closed(event)
    number_tool.on_closed(event)
end)
script.on_event(defines.events.on_gui_text_changed, function(event)
    area_gui.on_text_changed(event)
    number_tool.on_text_changed(event)
end)
script.on_event(defines.events.on_gui_confirmed, function(event)
    area_gui.on_confirmed(event)
    number_tool.on_confirmed(event)
end)
script.on_event(defines.events.on_gui_click, function(event)
    area_gui.on_click(event)
    number_tool.on_click(event)
end)
script.on_event(defines.events.on_gui_checked_state_changed, area_gui.on_checked)
script.on_event(defines.events.on_selected_entity_changed, function(event)
    local player = game.get_player(event.player_index)
    if not badges.holds_tool(player) then badges.refresh(player) end
end)
script.on_event(defines.events.on_lua_shortcut, map_view.on_shortcut)
script.on_event({ defines.events.on_player_created, defines.events.on_player_changed_force }, map_view.refresh_all)
script.on_event(defines.events.on_player_cursor_stack_changed, number_tool.on_cursor_changed)
script.on_event(defines.events.on_player_changed_surface, number_tool.on_cursor_changed)
script.on_event(defines.events.on_player_selected_area, number_tool.on_selected_area)
script.on_event(defines.events.on_player_alt_selected_area, number_tool.on_alt_selected_area)
script.on_event(defines.events.on_player_reverse_selected_area, number_tool.on_reverse_selected_area)
script.on_nth_tick(commands.STEP, function(event) commands.on_step(event.tick) end)

-----------------------------------------------------------
--  [REMOTE]                                             --
-----------------------------------------------------------

--- Rozhraní pro jiné mody a integrační testy.
remote.add_interface("logistic-wifi", {
    --- Zařadí entitu do sítě s daným číslem (0 = hlavní pole).
    --- @param entity LuaEntity
    --- @param channel integer
    set_channel = function(entity, channel) set_channel(entity, channel) end,
    --- Vrátí číslo sítě, které entita patří.
    --- @param entity LuaEntity
    --- @return integer
    get_channel = function(entity) return get_channel(entity) end,
    --- Je entita s tímto číslem evidovaný vysílač?
    --- @param unit_number integer
    --- @return boolean
    is_zone = function(unit_number) return storage.zones[unit_number] ~= nil end,
    --- Nastaví oblast vysílače (šířka, výška, posun).
    --- @param entity LuaEntity
    --- @param wanted WifiArea
    --- @return string|nil problem
    --- @return integer|nil orphans
    set_area = function(entity, wanted) return zones.set_area(zones.get(entity), wanted) end,
    --- Vrátí oblast vysílače.
    --- @param entity LuaEntity
    --- @return WifiArea
    get_area = function(entity) return zones.get(entity).area end,
    --- Změní číslo vysílače i jeho beden.
    --- @param entity LuaEntity
    --- @param number integer
    --- @return string|nil problem invalid | taken
    renumber = function(entity, number) return zones.renumber(zones.get(entity), number) end,
    --- Pojmenuje Wi-Fi; nil jméno smaže.
    --- @param entity LuaEntity
    --- @param name string|nil
    set_name = function(entity, name) zones.set_name(zones.get(entity), name) end,
    --- Vrátí jméno Wi-Fi.
    --- @param entity LuaEntity
    --- @return string|nil
    get_name = function(entity) return zones.get(entity).name end,
    --- Zapne nebo vypne doplňování Wi-Fi z pole.
    --- @param entity LuaEntity
    --- @param enabled boolean
    set_refill = function(entity, enabled) zones.get(entity).refill = enabled end,
    --- Vrátí roboty půjčené vysílačem podle druhu (klíč „jméno/kvalita“).
    --- @param entity LuaEntity
    --- @return table
    get_borrowed = function(entity) return zones.get(entity).borrowed end,
    --- Označí plochu k bourání včetně budov Wi-Fi, jako plánovač hráče bez filtrů.
    --- @param surface LuaSurface
    --- @param area BoundingBox
    --- @param force_name string strana hráče
    deconstruct_area = function(surface, area, force_name)
        surface.deconstruct_area({ area = area, force = force_name })
        planner.mark(surface, area, force_name)
    end,
    --- Zruší bourání v ploše včetně práce převzaté Wi-Fi.
    --- @param surface LuaSurface
    --- @param area BoundingBox
    --- @param force_name string strana hráče
    cancel_deconstruct_area = function(surface, area, force_name)
        surface.cancel_deconstruct_area({ area = area, force = force_name })
        planner.unmark(surface, area, force_name)
    end,
    --- Označí bedny Wi-Fi v ploše k vylepšení, nebo označení zruší.
    --- @param surface LuaSurface
    --- @param area BoundingBox
    --- @param force_name string strana hráče
    --- @param item LuaItemStack plánovač vylepšení
    --- @param cancel boolean|nil
    upgrade_area = function(surface, area, force_name, item, cancel)
        planner.upgrade(surface, area, force_name, cancel == true, item, {})
    end,
})
