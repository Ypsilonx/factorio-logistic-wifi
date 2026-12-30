--control.lua

-- TODO: fix bug by which Spidertron channel badge cannot be seen unless it is within range of a
--       Roboport.  This is due to how I'm searching for logistic entities; I'm only searching
--       within networks.  Spidertrons won't always be within range of a network.
--       This also has potential implications for inserters, etc. too; sometimes they may have
--       logistic support enabled, but not be within range of a roboport.  I might have to rethink
--       how I've implemented the entity search logic.

local util = require("control.util")
local guis = require("control.guis")
local channels = require("control.channels")
local badges = require("control.badges")
local zones = require("scripts.zones")
local hidden = require("scripts.hidden")
local area_gui = require("scripts.area_gui")
local commands = require("scripts.commands")

-- Forward declarations for local functions that require them (TODO: reorganize code to avoid this)
local update_changer_gui
local update_editor_gui
local update_hover_gui

local function is_map_multichannel()
    local channelLimit = storage.channelLimit
    return channelLimit ~= nil and channelLimit > 1
end

local function is_hover_enabled(player)
    return settings.get_player_settings(player)["logiNetChannels-show-hover"].value
end

local function has_logistic_channels(entity)
    local function is_channel_tech_researched(force)
        -- Channel tech is considered to be researched for the purposes of mod features if it is disabled
        -- Research belongs to the owning force, including for entities already on a channel.
        local base_name = channels.parse_force_name(force.name)
        local channelTech = (game.forces[base_name] or force).technologies["logistic-channels"]
        return (not channelTech.enabled) or channelTech.researched
    end
    
    local function is_logistics_entity(entity)
        -- Note:  the parameter value MUST be a LuaEntity!  There is no way to safely check the type
        -- of an arbitrary Factorio object, so this must be the caller's responsibility
        local function has_logistic_network()
            return (entity and entity.logistic_network) ~= nil
        end
        local function has_logistic_points()
            return (entity and entity.get_logistic_point) ~= nil and #entity.get_logistic_point() > 0;
        end
    
        return has_logistic_network() or has_logistic_points()
    end

    return entity and entity.type ~= "character"
        and not hidden.is_hidden(entity.name)
        and is_channel_tech_researched(entity.force)
        and is_logistics_entity(entity)
end

local function entities_with_channels(entities)
    local result = {}
    for _, entity in pairs(entities) do
        if has_logistic_channels(entity) then
            table.insert(result, entity)
        end
    end
    return result
end

local function find_all_logistic_entities(force, surfaceName)
    local function entity_filter(entity)
        return entity.type ~= "character"
    end

    local results = {}

    local surfaceNetworks = force.logistic_networks[surfaceName]
    if surfaceNetworks and #surfaceNetworks > 0 then
        for _, network in pairs(surfaceNetworks) do
            if network and network.valid then
                for _, cell in pairs(network.cells) do
                    table.insert(results, cell.owner)
                end
                util.table_appendArrayFiltered(results, network.providers, entity_filter)
                util.table_appendArrayFiltered(results, network.empty_providers, entity_filter)
                util.table_appendArrayFiltered(results, network.requesters, entity_filter)
                util.table_appendArrayFiltered(results, network.storages, entity_filter)
                util.table_appendArrayFiltered(results, network.logistic_members, entity_filter)
                -- This actually works, but is not very performant
                --util.table_appendArray(results, network.robots)
            end
        end
    end

    return results
end

local function get_friends_of(target_force)
    local result = {}
    for _, force in pairs(game.forces) do
        if force == target_force or target_force.get_friend(force) then
            table.insert(result, force)
        end
    end
    return result
end

local function has_entity_opened(player)
    return player.opened_gui_type == defines.gui_type.entity
end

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
    local updatedEntities = {}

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
                entity.force = new_force
                zones.on_channel_changed(entity)
                table.insert(updatedEntities, entity)
            end
        end
    end

    for _, player in pairs(game.connected_players) do
        if is_hover_enabled(player) and has_logistic_channels(player.selected) then
            update_hover_gui(player)
        end

        for _, entity in pairs(updatedEntities) do
            badges.updateIfValid(player.index, entity, channel)
        end
    end
end

local function set_channel(entity, channel)
    set_channels({entity}, channel)
end

local function get_channel_label(channel_force_name)
    storage.channel_labels = storage.channel_labels or {}
    return storage.channel_labels[channel_force_name] or ''
end

local function set_channel_label(channel_force_name, label)
    storage.channel_labels = storage.channel_labels or {}
    
    local _, channel = channels.parse_force_name(channel_force_name)
    if channel and channel > 0 then
        if label == '' then
            label = nil;
        end
        storage.channel_labels[channel_force_name] = label;
    end
end

local function is_holding_changer(player)
    return player.cursor_stack and player.cursor_stack.valid_for_read
        and player.cursor_stack.name == "logistic-channel-changer"
end

local function show_hide_guis(player)
    -- NOTE: this function is called on_tick so keep performance in mind!

    local hover = guis.hover_gui(player)
    local editor = guis.editor_gui(player)
    local changer = guis.changer_gui(player)
    
    local show = nil
    if is_map_multichannel() then
        if has_entity_opened(player) and has_logistic_channels(player.opened) then
            show = "editor"
        elseif is_holding_changer(player) then
            show = "changer"
        elseif is_hover_enabled(player) and has_logistic_channels(player.selected) then
            show = "hover"
        end
        
        if show == "editor" and not editor.visible then
            editor.sliderRow.slider.set_slider_minimum_maximum(0, storage.channelLimit - 1)
            update_editor_gui(player, get_channel(player.opened))
        elseif show == "changer" and not changer.visible then
            update_changer_gui(player, changer.sliderRow.slider.slider_value)
        elseif show == "hover" then
            update_hover_gui(player)
        end
    end

    editor.visible = (show == "editor")
    hover.visible = (show == "hover")
    changer.visible = (show == "changer")
end

update_editor_gui = function(player, channel)
    if channel and channel > 0 then
        local base_force_name, _ = channels.parse_force_name(player.opened.force.name)
        local channel_force_name = channels.to_force_name(base_force_name, channel)
        guis.update_editor(player, channel, get_channel_label(channel_force_name))
    else
        -- Note: channel_label can be nil; it isn't used for the default channel
        guis.update_editor(player, 0, nil)
    end
end

update_hover_gui = function(player)
    local channel_force_name = player.selected.force.name
    local _, channel = channels.parse_force_name(channel_force_name)

    if channel and channel > 0 then
        guis.update_hover(player, channel, get_channel_label(channel_force_name))
    else
        guis.update_hover(player, 0, {"logiNetChannel.default_label"})
    end
end

update_changer_gui = function(player, channel)
    if channel and channel > 0 then
        local channel_force_name = channels.to_force_name(player.force.name, channel)
        guis.update_changer(player, channel, get_channel_label(channel_force_name))
    else
        -- Note: channel_label can be nil; it isn't used for the default channel
        guis.update_changer(player, 0, nil)
    end
end

local function syncChannelLimit()
    local currentLimit = storage.channelLimit
    local newLimit = settings.global["logiNetChannelLimit"].value;
    
    if (currentLimit ~= newLimit) then
        game.print("[Logistic Network Channels] Channel limit changing from "..tostring(currentLimit).." to "..
            tostring(newLimit));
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
            game.print("[Logistic Network Channels] Warning!  Channel limit has been reduced, "..mergedForceCount..
                " channels above the new limit have been merged into the default channel.")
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
    end
)

script.on_configuration_changed(
    function(data)
        -- game.print("on_configuration_changed: ".. serpent.block(data))
        
        syncChannelLimit()
        syncChannelTechEnabled()
        zones.init_storage()
        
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

        for name, player in pairs(game.players) do
            guis.reset_guis(player)
        end
    end
)

script.on_event(defines.events.on_runtime_mod_setting_changed,
    function(event)
        if event.setting == "logiNetChannelLimit" then
            -- game.print("on_runtime_mod_setting_changed")
            syncChannelLimit()
        end
    end
)

script.on_event(defines.events.on_gui_value_changed,
    function(event)
        local player = game.get_player(event.player_index)

        local editor = guis.editor_gui(player);
        if editor.visible and event.element == editor.sliderRow.slider then
            local channel = editor.sliderRow.slider.slider_value
            update_editor_gui(player, channel)
        end

        local changer = guis.changer_gui(player);
        if changer.visible and event.element == changer.sliderRow.slider then
            local channel = changer.sliderRow.slider.slider_value
            update_changer_gui(player, channel)
        end
    end
)

script.on_event(defines.events.on_gui_confirmed,
    function(event)
        area_gui.on_confirmed(event)
        local player = game.get_player(event.player_index)
        if player == nil then return end

        local editor = guis.editor_gui(player);
        if editor.visible and event.element == editor.sliderRow.textfield then
            local channel = channels.parse_nearest_channel(editor.sliderRow.textfield.text)
            update_editor_gui(player, channel)
        elseif editor.visible and event.element == editor.labelRow.textfield then
            local channel = channels.parse_nearest_channel(editor.sliderRow.textfield.text)
            local base_force_name, _ = channels.parse_force_name(player.opened.force.name)
            local channel_force_name = channels.to_force_name(base_force_name, channel)
            set_channel_label(channel_force_name, editor.labelRow.textfield.text)
        end

        local changer = guis.changer_gui(player);
        if changer.visible and event.element == changer.sliderRow.textfield then
            local channel = channels.parse_nearest_channel(changer.sliderRow.textfield.text)
            update_changer_gui(player, channel)
        elseif changer.visible and event.element == changer.labelRow.textfield then
            local channel = channels.parse_nearest_channel(changer.sliderRow.textfield.text)
            local base_force_name, _ = channels.parse_force_name(player.force.name)
            local channel_force_name = channels.to_force_name(base_force_name, channel)
            set_channel_label(channel_force_name, changer.labelRow.textfield.text)
        end

        -- Apply new channel label setting
        
    end
)

script.on_event(defines.events.on_player_cursor_stack_changed,
    function(event)
        local player = game.get_player(event.player_index)
        if player == nil then return end

        if is_holding_changer(player) then
            local friendlyForces = get_friends_of(player.force)
            
            local foundEntities = {}
            for _, force in pairs(friendlyForces) do
                local entities = find_all_logistic_entities(force, player.surface.name)
                util.table_appendArray(foundEntities, entities_with_channels(entities))
            end

            for _, entity in pairs(foundEntities) do
                local channel = get_channel(entity)
                badges.createOrUpdate(player.index, entity, channel)
            end
        else
            badges.destroyAll(player.index)
        end
    end
)

script.on_event(defines.events.on_gui_closed,
    function(event)
        area_gui.on_closed(event)
        if event.gui_type == defines.gui_type.entity and is_map_multichannel() then
            local entity = event.entity
            if entity and has_logistic_channels(entity) then
                local player = game.get_player(event.player_index)
                local editor = guis.editor_gui(player);
                
                -- Apply new channel setting
                local channel = editor.sliderRow.slider.slider_value
                set_channel(entity, channel)
            end
        end
    end
)

script.on_event(defines.events.on_entity_settings_pasted,
    function(event)
        if is_map_multichannel() then
            local source = event.source;
            local destination = event.destination;
            if has_logistic_channels(source) and has_logistic_channels(destination) then
                local player = game.get_player(event.player_index)
                
                local channel = get_channel(source)
                set_channel(destination, channel)
            end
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

script.on_event(defines.events.on_mod_item_opened,
    function(event)
        game.print("on_mod_item_opened")
        if event.item.name == 'logistic-channel-changer' then
            game.print("logistic-channel-changer: item opened")
        end
    end
)

script.on_event(defines.events.on_player_selected_area,
    function(event)
        -- game.print("test")

        if event.item == 'logistic-channel-changer' then
            local player = game.get_player(event.player_index)
            if player == nil then return end
            
            local friendlyForces = get_friends_of(player.force)

            local entities = event.surface.find_entities_filtered {
                area = event.area,
                force = friendlyForces
            }
            local entitiesWithChannels = entities_with_channels(entities)

            if #entitiesWithChannels > 0 then
                local channel = guis.changer_gui(player).sliderRow.slider.slider_value
                --game.print("logistic-channel-changer: updating "..tostring(#entitiesWithChannels).." entities to channel "..channel)
                set_channels(entitiesWithChannels, channel)
            end
        end
    end
)

script.on_event(defines.events.on_tick,
    function(event)
        if is_map_multichannel() then
            for _, player in pairs(game.connected_players) do
                show_hide_guis(player)
            end
        end
    end
)

-----------------------------------------------------------
--  [WI-FI ZÓNY]                                         --
-----------------------------------------------------------

zones.setup({ set_channel = set_channel })

local built_filter = {{ filter = "name", name = zones.TRANSMITTER }, { filter = "name", name = zones.CHARGER }}

--- Postavená budova modu.
local function on_built(event)
    if event.entity.name == zones.CHARGER then zones.on_charger_built(event.entity) else zones.on_built(event.entity) end
end

for _, event_name in pairs({ "on_built_entity", "on_robot_built_entity", "on_space_platform_built_entity",
    "script_raised_built", "script_raised_revive" }) do
    script.on_event(defines.events[event_name], on_built, built_filter)
end
script.on_event(defines.events.on_entity_cloned, function(event) zones.on_cloned(event.source, event.destination) end)
script.on_event(defines.events.on_object_destroyed, function(event) zones.on_destroyed(event.useful_id) end)
script.on_event(defines.events.on_post_entity_died, function(event) zones.on_ghost_after_death(event.ghost) end)
script.on_event(defines.events.on_gui_opened, function(event)
    area_gui.on_opened(event)
    -- Převzatý panel sítě při zavření okna zapíše svůj posuvník do entity. Naplnit ho proto hned, ne až v on_tick:
    -- při přechodu z jiné budovy by jinak v něm zůstalo její číslo a vysílač by spadl do hlavního pole.
    if event.entity and has_logistic_channels(event.entity) then
        local player = game.get_player(event.player_index)
        guis.editor_gui(player).sliderRow.slider.set_slider_minimum_maximum(0, storage.channelLimit - 1)
        update_editor_gui(player, get_channel(event.entity))
    end
end)
script.on_event(defines.events.on_gui_text_changed, area_gui.on_text_changed)
script.on_event(defines.events.on_gui_click, area_gui.on_click)
script.on_event(defines.events.on_selected_entity_changed, area_gui.on_selected)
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
    --- Vrátí roboty půjčené vysílačem podle druhu (klíč „jméno/kvalita“).
    --- @param entity LuaEntity
    --- @return table
    get_borrowed = function(entity) return zones.get(entity).borrowed end,
})
