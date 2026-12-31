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
