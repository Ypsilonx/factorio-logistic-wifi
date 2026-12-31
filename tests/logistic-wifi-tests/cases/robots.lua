--- Půjčování robotů podle signálu. Každý test má vlastní povrch, aby se pole sousedních testů nespojila.
local field = require("field")
local scene, signal = field.scene, field.signal

--- Ověří počty robotů v zóně a v poli.
local function expect(ctx, what, zone, field)
  local z = ctx.tx.valid and ctx.tx.logistic_network
  local zone_count = z and z.all_logistic_robots or 0
  local field_count = ctx.ports[1].logistic_network.all_logistic_robots
  if zone_count ~= zone or field_count ~= field then
    error(string.format("%s: zóna %d (čekáno %d), pole %d (čekáno %d)", what, zone_count, zone, field_count, field))
  end
end

return {
  {
    name = "signál 10 přivede 10 robotů, zrušený signál je vrátí (i přes uložení hry)",
    setup = function(ctx) scene(ctx, "lw-robots-a"); signal(ctx, 10) end,
    steps = {
      -- Vysílač čte signál jednou za 60 ticků, dřív se ptát nejde.
      { ticks = 75, run = function(ctx) if not next(remote.call("logistic-wifi", "get_borrowed", ctx.tx)) then error("nikdo nevyletěl") end end },
      { ticks = 525, run = function(ctx) expect(ctx, "po signálu", 10, 30); signal(ctx, 4) end },
      { ticks = 300, run = function(ctx) expect(ctx, "po snížení", 4, 36); signal(ctx, 0) end },
      { ticks = 300, run = function(ctx) expect(ctx, "po zrušení", 0, 40) end },
    },
  },
  {
    -- Chrání: požadavek v okně vysílače, který hra nabízí, ale sama ho z pole nesplní
    name = "roboty přivolá i požadavek v okně vysílače a signál má přednost",
    setup = function(ctx)
      scene(ctx, "lw-robots-c")
      ctx.section = ctx.tx.get_logistic_sections().get_section(1)
      ctx.section.set_slot(1, { value = { type = "item", name = "logistic-robot", quality = "normal", comparator = "=" }, min = 6 })
    end,
    steps = {
      { ticks = 600, run = function(ctx) expect(ctx, "po požadavku", 6, 34); signal(ctx, 2) end },
      { ticks = 300, run = function(ctx) expect(ctx, "se signálem", 2, 38); signal(ctx, 0); ctx.section.clear_slot(1) end },
      { ticks = 300, run = function(ctx) expect(ctx, "po zrušení", 0, 40) end },
    },
  },
  {
    -- Chrání: snížený počet robotů, který se neprojeví, dokud mají co vozit, a zboží ztracené při odvolání
    name = "snížení počtu platí i uprostřed práce a zboží se neztratí",
    setup = function(ctx)
      scene(ctx, "lw-robots-d")
      local number = remote.call("logistic-wifi", "get_channel", ctx.tx)
      ctx.source, ctx.target = field.build(ctx, "passive-provider-chest", 8.5, 3.5), field.build(ctx, "requester-chest", 17.5, 3.5)
      for _, chest in pairs({ ctx.source, ctx.target }) do remote.call("logistic-wifi", "set_channel", chest, number) end
      ctx.source.insert({ name = "iron-plate", count = 100 })
      ctx.target.get_requester_point().get_section(1).set_slot(1,
        { value = { type = "item", name = "iron-plate", quality = "normal", comparator = "=" }, min = 30 })
      signal(ctx, 10)
    end,
    steps = {
      { ticks = 100, limit = 1500, ready = function(ctx) return ctx.target.get_item_count("iron-plate") >= 5 end, run = function(ctx)
        if ctx.target.get_item_count("iron-plate") > 15 then error("test neměří nic, práce už skoro skončila") end
        signal(ctx, 4)
      end },
      { ticks = 300, run = function(ctx)
        if ctx.target.get_item_count("iron-plate") >= 30 then error("test neměří nic, práce skončila") end
        expect(ctx, "uprostřed práce", 4, 36)
      end },
      { ticks = 100, limit = 2500, ready = function(ctx) return ctx.target.get_item_count("iron-plate") == 30 end, run = function() end },
      { ticks = 200, run = function(ctx)
        local got, rest = ctx.target.get_item_count("iron-plate"), ctx.source.get_item_count("iron-plate")
        if got ~= 30 or rest ~= 70 then error("v cíli " .. got .. " (30), ve zdroji " .. rest .. " (70)") end
      end },
    },
  },
  {
    name = "ručně vložení roboti v zóně zůstanou a po zbourání vysílače se letící vrátí do pole",
    setup = function(ctx)
      scene(ctx, "lw-robots-b")
      ctx.tx.insert({ name = "logistic-robot", count = 3 })
      signal(ctx, 10)
    end,
    steps = {
      { ticks = 600, run = function(ctx) expect(ctx, "se stálými", 10, 33); signal(ctx, 0) end },
      { ticks = 300, run = function(ctx) expect(ctx, "po zrušení", 3, 40); signal(ctx, 13) end },
      -- Zbourání ve chvíli, kdy jsou půjčení ještě na cestě: zaparkovaní stálí zmizí s vysílačem jako u roboportu.
      { ticks = 70, run = function(ctx)
        ctx.flying = #ctx.surface.find_entities_filtered({ type = "logistic-robot" })
        if ctx.flying == 0 then error("test neměří nic, nikdo neletí") end
        ctx.expected = ctx.ports[1].logistic_network.all_logistic_robots + ctx.flying
        ctx.tx.destroy()
      end },
      { ticks = 300, run = function(ctx) expect(ctx, "po zbourání", 0, ctx.expected) end },
    },
  },
}
