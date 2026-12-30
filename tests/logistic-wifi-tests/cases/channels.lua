--- Oddělení překrytých sítí a jeho přežití uložení hry.
local runner = require("runner")

--- Postaví roboport hráče ve výřezu testu.
local function roboport(ctx, dx)
  return ctx.surface.create_entity({ name = "roboport", position = { ctx.origin.x + dx, ctx.origin.y }, force = "player" })
end

return {
  {
    name = "překryté roboporty se rozdělí do dvou sítí i po načtení hry",
    setup = function(ctx)
      ctx.a, ctx.b = roboport(ctx, 4), roboport(ctx, 10)
      remote.call("logistic-wifi", "set_channel", ctx.b, 3)
    end,
    steps = { { ticks = runner.SAVE_TICK + 30, run = function(ctx)
      if not runner.was_loaded() then error("test neproběhl po načtení hry") end
      if remote.call("logistic-wifi", "get_channel", ctx.a) ~= 0 then error("první roboport změnil síť") end
      if remote.call("logistic-wifi", "get_channel", ctx.b) ~= 3 then error("druhý roboport ztratil síť") end
      if ctx.a.logistic_network.network_id == ctx.b.logistic_network.network_id then error("sítě se spojily") end
    end } },
  },
  {
    name = "bonus z výzkumu se přenese do sítě",
    setup = function(ctx) remote.call("logistic-wifi", "set_channel", roboport(ctx, 4), 3) end,
    steps = { { ticks = 5, run = function()
      local player = game.forces.player
      player.technologies["worker-robots-speed-1"].researched = true
      local bonus = player.worker_robots_speed_modifier
      if bonus <= 0 or game.forces["player.channel.3"].worker_robots_speed_modifier ~= bonus then error("bonus se nepřenesl") end
    end } },
  },
}
