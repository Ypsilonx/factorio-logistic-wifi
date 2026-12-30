--- Vysílač: přidělení vlastní sítě, úklid po odstranění a duch po zničení.
local NAME = "logistic-wifi-transmitter"

--- Postaví vysílač tak, jak to ohlásí hra při stavbě.
local function transmitter(ctx, dx)
  return ctx.surface.create_entity({ name = NAME, position = { ctx.origin.x + dx, ctx.origin.y }, force = "player", raise_built = true })
end

--- Číslo sítě entity.
local function channel(entity) return remote.call("logistic-wifi", "get_channel", entity) end

return {
  {
    name = "překryté vysílače uvnitř pole mají každý svou síť i po načtení hry",
    setup = function(ctx)
      ctx.main = ctx.surface.create_entity({ name = "roboport", position = ctx.origin, force = "player" })
      ctx.a, ctx.b = transmitter(ctx, 5), transmitter(ctx, 9)
    end,
    steps = { { ticks = 100, run = function(ctx)
      local a, b = channel(ctx.a), channel(ctx.b)
      if a == 0 or b == 0 or a == b then error("sítě: " .. a .. ", " .. b) end
      if channel(ctx.main) ~= 0 then error("roboport opustil hlavní pole") end
      local ids = { ctx.main.logistic_network.network_id, ctx.a.logistic_network.network_id, ctx.b.logistic_network.network_id }
      if ids[1] == ids[2] or ids[2] == ids[3] or ids[1] == ids[3] then error("sítě se spojily") end
    end } },
  },
  {
    name = "odstraněný vysílač uvolní záznam",
    setup = function(ctx)
      ctx.entity = transmitter(ctx, 5)
      ctx.unit = ctx.entity.unit_number
      if not remote.call("logistic-wifi", "is_zone", ctx.unit) then error("vysílač není v evidenci") end
      ctx.entity.destroy()
    end,
    steps = { { ticks = 5, run = function(ctx)
      if remote.call("logistic-wifi", "is_zone", ctx.unit) then error("záznam zůstal") end
    end } },
  },
  {
    name = "duch zničeného vysílače patří hráči",
    setup = function(ctx)
      game.forces.player.create_ghost_on_entity_death = true
      ctx.entity = transmitter(ctx, 5)
      game.forces[ctx.entity.force.name].create_ghost_on_entity_death = true
      ctx.entity.die("enemy")
    end,
    steps = { { ticks = 5, run = function(ctx)
      local o = ctx.origin
      local ghost = ctx.surface.find_entities_filtered({ type = "entity-ghost", area = { { o.x, o.y - 3 }, { o.x + 10, o.y + 3 } } })[1]
      if not ghost then error("duch nevznikl") end
      if ghost.force.name ~= "player" then error("duch patří " .. ghost.force.name) end
    end } },
  },
}
