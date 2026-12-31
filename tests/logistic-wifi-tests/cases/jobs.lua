--- Stavění a bourání podle priority. Pole nemá stavební roboty, pracovat proto mohou jen Wi-Fi.
local field = require("field")

local function api(name, ...) return remote.call("logistic-wifi", name, ...) end

--- Nastaví signál s prioritou (slot 2 = stavět, 3 = bourat); 0 = žádný signál.
local function priority(combinator, kind, value)
  local slot = kind == "build" and 2 or 3
  local section = combinator.get_control_behavior().get_section(1)
  if value == 0 then return section.clear_slot(slot) end
  section.set_slot(slot, { value = { type = "virtual", name = "logistic-wifi-" .. kind, quality = "normal", comparator = "=" }, min = value })
end

local function ghost(ctx, name, x, y)
  return ctx.surface.create_entity({ name = "entity-ghost", inner_name = name, position = { x, y }, force = "player" })
end

local function wifi(entity) return "player.channel." .. api("get_channel", entity) end

--- Ověří, komu entita patří.
local function owned(what, entity, force)
  local actual = entity.valid and entity.force.name or "nic"
  if actual ~= force then error(what .. " patří " .. actual .. ", čekáno " .. force) end
end

--- Počet červených křížků modu na entitě.
local function crosses(entity)
  local count = 0
  for _, object in pairs(rendering.get_all_objects("logistic-wifi")) do
    if object.type == "sprite" and object.target.entity == entity then count = count + 1 end
  end
  return count
end

--- Najde postavenou budovu hráče.
local function built(ctx, name, x, y)
  local entity = ctx.surface.find_entity(name, { x, y })
  return entity and entity.force.name == "player" and entity or nil
end

return {
  {
    -- Chrání: stavbu nesprávnou Wi-Fi, budovu ponechanou cizí force a ducha bez materiálu v uzavřené Wi-Fi
    name = "v překryvu staví Wi-Fi s vyšší prioritou, budovy patří hráči a materiál přijde z pole",
    setup = function(ctx)
      field.scene(ctx, "lw-jobs-build")
      ctx.tx2 = field.build(ctx, "logistic-wifi-transmitter", 18, 0)
      ctx.combinator2 = field.build(ctx, "constant-combinator", 18, 4)
      local red = defines.wire_connector_id.circuit_red
      ctx.tx2.get_wire_connector(red, true).connect_to(ctx.combinator2.get_wire_connector(red, true))
      -- Oblasti x 7–17 a 13–23
      for _, tx in pairs({ ctx.tx, ctx.tx2 }) do
        api("set_area", tx, { width = 10, height = 12 })
        tx.insert({ name = "construction-robot", count = 5 })
      end
      local source = field.build(ctx, "passive-provider-chest", 9.5, -4.5)
      for _, name in pairs({ "stone-wall", "medium-electric-pole", "requester-chest" }) do source.insert({ name = name, count = 5 }) end
      ctx.left, ctx.shared = ghost(ctx, "stone-wall", 9.5, 3.5), ghost(ctx, "stone-wall", 15.5, 3.5)
      ctx.outside = ghost(ctx, "stone-wall", 2.5, 8.5)
      ghost(ctx, "medium-electric-pole", 14.5, 2.5)
      ghost(ctx, "requester-chest", 15.5, -3.5)
      priority(ctx.combinator, "build", 5)
      priority(ctx.combinator2, "build", 10)
    end,
    steps = {
      { ticks = 130, run = function(ctx)
        owned("duch jen v první", ctx.left, wifi(ctx.tx))
        owned("duch v překryvu", ctx.shared, wifi(ctx.tx2))
        owned("duch mimo", ctx.outside, "player")
      end },
      { ticks = 100, limit = 2500, ready = function(ctx) return #ctx.surface.find_entities_filtered({ type = "entity-ghost" }) == 1 end,
        run = function(ctx)
          for _, item in pairs({ { "stone-wall", 9.5, 3.5 }, { "stone-wall", 15.5, 3.5 }, { "medium-electric-pole", 14.5, 2.5 }, { "requester-chest", 15.5, -3.5 } }) do
            if not built(ctx, item[1], item[2], item[3]) then error(item[1] .. " na " .. item[2] .. " není postavený nebo nepatří hráči") end
          end
          ctx.later = ghost(ctx, "stone-furnace", 9, -1) -- pec v poli není, duch tedy počká
        end },
      { ticks = 70, run = function(ctx)
        owned("čekající duch", ctx.later, wifi(ctx.tx))
        priority(ctx.combinator, "build", 0)
      end },
      { ticks = 70, run = function(ctx) owned("duch po zrušení signálu", ctx.later, "player") end },
    },
  },
  {
    -- Chrání: robota viset s nákladem bez skladu a ztrátu zbouraných věcí
    name = "Wi-Fi zbourá budovu i strom a věci skončí v poli",
    setup = function(ctx)
      field.scene(ctx, "lw-jobs-deconstruct")
      ctx.tx.insert({ name = "construction-robot", count = 5 })
      ctx.storage = field.build(ctx, "storage-chest", 3.5, 5.5)
      ctx.chest = field.build(ctx, "wooden-chest", 9.5, 3.5)
      ctx.chest.insert({ name = "iron-plate", count = 7 })
      ctx.tree = ctx.surface.create_entity({ name = "tree-01", position = { 14.5, 5.5 }, force = "neutral" })
      ctx.chest.order_deconstruction("player")
      ctx.tree.order_deconstruction("player")
      priority(ctx.combinator, "deconstruct", 1)
    end,
    steps = {
      { ticks = 100, limit = 2500, ready = function(ctx) return ctx.storage.get_item_count("iron-plate") == 7 and ctx.storage.get_item_count("wood") > 0
        and ctx.storage.get_item_count("wooden-chest") == 1 end, run = function(ctx)
        if ctx.chest.valid or ctx.tree.valid then error("bedna nebo strom pořád stojí") end
        if ctx.storage.get_item_count("iron-plate") ~= 7 or ctx.storage.get_item_count("wooden-chest") ~= 1 then
          error("do pole nedorazilo všechno: " .. serpent.line(ctx.storage.get_inventory(defines.inventory.chest).get_contents()))
        end
        priority(ctx.combinator, "deconstruct", 0)
      end },
      { ticks = 130, run = function(ctx)
        if #ctx.surface.find_entities_filtered({ name = "logistic-wifi-store-salvage" }) ~= 0 then error("sklad na zbourané věci zůstal") end
      end },
    },
  },
  {
    -- Chrání: bednu s číslem nezbouratelnou plánovačem a ztrátu čísla po zrušení bourání
    name = "plánovač hráče dosáhne na bedny s číslem i na práci převzatou Wi-Fi",
    setup = function(ctx)
      field.scene(ctx, "lw-jobs-planner")
      ctx.number = api("get_channel", ctx.tx)
      ctx.chest = field.build(ctx, "requester-chest", 9.5, 3.5)
      api("set_channel", ctx.chest, ctx.number)
      ctx.wall = field.build(ctx, "stone-wall", 14.5, 5.5)
      ctx.ghost = ghost(ctx, "stone-furnace", 15, -4)
      ctx.tree = ctx.surface.create_entity({ name = "tree-01", position = { 11.5, 5.5 }, force = "neutral" })
      ctx.area = { { 9, 3 }, { 15, 6 } }
      api("deconstruct_area", ctx.surface, ctx.area, "player")
      if not (ctx.chest.to_be_deconstructed() and ctx.wall.to_be_deconstructed()) then error("bourání neoznačeno") end
      owned("bouraná bedna", ctx.chest, "player")
      priority(ctx.combinator, "build", 1)
      priority(ctx.combinator, "deconstruct", 1)
    end,
    steps = { { ticks = 75, run = function(ctx)
      for what, entity in pairs({ ["zeď"] = ctx.wall, bedna = ctx.chest, duch = ctx.ghost }) do owned(what, entity, wifi(ctx.tx)) end
      for what, entity in pairs({ ["zdi"] = ctx.wall, ["bedně"] = ctx.chest, stromu = ctx.tree }) do
        if crosses(entity) ~= 1 then error("křížků na " .. what .. ": " .. crosses(entity)) end
      end
      api("cancel_deconstruct_area", ctx.surface, ctx.area, "player")
      if ctx.chest.to_be_deconstructed() or ctx.wall.to_be_deconstructed() then error("bourání se nezrušilo") end
      if crosses(ctx.wall) + crosses(ctx.chest) + crosses(ctx.tree) > 0 then error("křížek po zrušení bourání zůstal") end
      owned("zeď po zrušení", ctx.wall, "player")
      owned("bedna po zrušení", ctx.chest, "player.channel." .. ctx.number)
      api("deconstruct_area", ctx.surface, { { 14, -5 }, { 16, -3 } }, "player")
      if ctx.ghost.valid then error("převzatý duch nejde smazat") end
      api("deconstruct_area", ctx.surface, { { 11.5, -0.5 }, { 12.5, 0.5 } }, "player")
      owned("bouraný vysílač", ctx.tx, "player")
      api("cancel_deconstruct_area", ctx.surface, { { 11.5, -0.5 }, { 12.5, 0.5 } }, "player")
      owned("vysílač po zrušení", ctx.tx, "player.channel." .. ctx.number)
    end } },
  },
  {
    -- Chrání: ztrátu čísla a požadavků při vylepšení, starou bednu viset na robotovi a bednu vylepšenou navzdory zrušení
    name = "plánovač vylepší bednu s číslem roboty Wi-Fi, bedna přijde z pole a stará se tam vrátí",
    setup = function(ctx)
      field.scene(ctx, "lw-jobs-upgrade")
      ctx.number = api("get_channel", ctx.tx)
      ctx.tx.insert({ name = "construction-robot", count = 3 })
      ctx.source = field.build(ctx, "storage-chest", 3.5, 5.5)
      ctx.source.insert({ name = "buffer-chest", count = 5 })
      ctx.chest, ctx.kept = field.build(ctx, "requester-chest", 9.5, 3.5), field.build(ctx, "requester-chest", 10.5, 3.5)
      ctx.chest.get_requester_point().add_section().set_slot(1,
        { value = { type = "item", name = "iron-plate", quality = "normal", comparator = "=" }, min = 50 })
      for _, chest in pairs({ ctx.chest, ctx.kept }) do api("set_channel", chest, ctx.number) end
      local inventory = game.create_inventory(1)
      local planner = inventory[1]
      planner.set_stack("upgrade-planner")
      planner.set_mapper(1, "from", { type = "entity", name = "requester-chest" })
      planner.set_mapper(1, "to", { type = "entity", name = "buffer-chest" })
      api("upgrade_area", ctx.surface, { { 9, 3 }, { 11, 4 } }, "player", planner)
      if not (ctx.chest.to_be_upgraded() and ctx.kept.to_be_upgraded()) then error("bedny nejsou označené") end
      api("upgrade_area", ctx.surface, { { 10.2, 3.2 }, { 10.8, 3.8 } }, "player", planner, true)
      if ctx.kept.to_be_upgraded() then error("označení nejde zrušit") end
      -- Změna čísla nesmí čekající vylepšení ztratit
      api("renumber", ctx.tx, 28)
      if not ctx.chest.to_be_upgraded() then error("změna čísla vylepšení zrušila") end
      inventory.destroy()
    end,
    steps = {
      { ticks = 100, limit = 2500, ready = function(ctx) return ctx.source.get_item_count("requester-chest") == 1 end, run = function(ctx)
        local new = ctx.surface.find_entity("buffer-chest", { 9.5, 3.5 })
        if not new then error("bedna není vylepšená") end
        owned("vylepšená bedna", new, "player.channel.28")
        local filter = new.get_requester_point().filters[1]
        if not (filter and filter.name == "iron-plate" and filter.count == 50) then error("požadavek bedny se ztratil") end
        if not ctx.kept.valid then error("vylepšila se i bedna se zrušeným označením") end
        if ctx.source.get_item_count("requester-chest") ~= 1 then error("stará bedna se nevrátila do pole") end
        if ctx.source.get_item_count("buffer-chest") ~= 4 then error("z pole odešel jiný počet beden") end
      end },
    },
  },
}
