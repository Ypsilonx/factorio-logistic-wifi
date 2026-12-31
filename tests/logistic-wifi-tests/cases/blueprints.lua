--- Blueprint: každé vložení dostane vlastní číslo, otočí se i oblast a zničená bedna si číslo nese v duchovi.
local field = require("field")

--- Zkratka pro rozhraní modu.
local function call(name, ...) return remote.call("logistic-wifi", name, ...) end

--- Vloží blueprint (vysílač 1, bedna vpravo od něj) na dané místo.
local function paste(ctx, x, direction)
  local inventory = game.create_inventory(1)
  inventory[1].set_stack("blueprint")
  inventory[1].set_blueprint_entities({
    { entity_number = 1, name = "logistic-wifi-transmitter", position = { 0, 0 },
      tags = { lw = { number = 1, own = true, refill = true, name = "Ocel", area = { width = 20, height = 6, shift_x = 0, shift_y = 0 } } } },
    { entity_number = 2, name = "requester-chest", position = { 4.5, 0.5 }, tags = { lw = { number = 1, own = true, offset = { 4.5, 0.5 } } } },
  })
  inventory[1].build_blueprint({ surface = ctx.surface, force = "player", position = { x, 20 }, direction = direction, raise_built = true })
  inventory.destroy()
end

--- Oživí duchy na povrchu, bedny před vysílači (horší pořadí), a vrátí postavené budovy podle jména.
local function revive(ctx)
  local built = { ["requester-chest"] = {}, ["logistic-wifi-transmitter"] = {} }
  for _, name in ipairs({ "requester-chest", "logistic-wifi-transmitter" }) do
    for _, ghost in pairs(ctx.surface.find_entities_filtered({ ghost_name = name })) do
      local _, entity = ghost.revive({ raise_revive = true })
      table.insert(built[name], entity)
    end
  end
  return built
end

return {
  {
    name = "dvakrát vložený blueprint má dvě nová čísla a otočená oblast zahrne své bedny",
    setup = function(ctx)
      field.scene(ctx, "lw-blueprints")
      paste(ctx, 0, defines.direction.north)
      paste(ctx, 30, defines.direction.east)
    end,
    steps = { { ticks = 5, run = function(ctx)
      local built, seen = revive(ctx), { [call("get_channel", ctx.tx)] = true }
      if #built["logistic-wifi-transmitter"] ~= 2 or #built["requester-chest"] ~= 2 then error("blueprint se nevložil celý") end
      for _, tx in pairs(built["logistic-wifi-transmitter"]) do
        local number, shape, mine = call("get_channel", tx), call("get_area", tx), 0
        if number == 0 or seen[number] then error("číslo " .. number .. " není nové") end
        seen[number] = true
        if call("get_name", tx) ~= "Ocel" then error("jméno se nepřeneslo") end
        local want = tx.position.x < 15 and "20x6" or "6x20"
        if shape.width .. "x" .. shape.height ~= want then error("oblast " .. shape.width .. "x" .. shape.height .. ", čekáno " .. want) end
        for _, chest in pairs(built["requester-chest"]) do
          if call("get_channel", chest) == number then
            mine = mine + 1
            if chest.logistic_network ~= tx.logistic_network then error("bedna není v síti svého vysílače") end
          end
        end
        if mine ~= 1 then error("vysílač " .. number .. " má " .. mine .. " beden") end
      end
      -- Zničená bedna a vysílač
      ctx.chest, ctx.built_tx = built["requester-chest"][1], nil
      ctx.number = call("get_channel", ctx.chest)
      game.forces.player.create_ghost_on_entity_death = true
      game.forces[ctx.chest.force.name].create_ghost_on_entity_death = true
      for _, tx in pairs(built["logistic-wifi-transmitter"]) do
        if call("get_channel", tx) == ctx.number then tx.die() end
      end
      ctx.chest.die()
    end }, { ticks = 5, run = function(ctx)
      local built = revive(ctx)
      if #built["requester-chest"] ~= 1 or #built["logistic-wifi-transmitter"] ~= 1 then error("chybí duch zničené budovy") end
      if call("get_name", built["logistic-wifi-transmitter"][1]) ~= "Ocel" then error("jméno nepřežilo přestavbu") end
      for _, entity in pairs({ built["requester-chest"][1], built["logistic-wifi-transmitter"][1] }) do
        if call("get_channel", entity) ~= ctx.number then error(entity.name .. " má po přestavbě číslo " .. call("get_channel", entity)) end
      end
    end } },
  },
}
