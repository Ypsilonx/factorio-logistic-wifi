--- Půjčování robotů podle signálu. Každý test má vlastní povrch, aby se pole sousedních testů nespojila.
local NAME = "logistic-wifi-transmitter"

--- Postaví pole (dva roboporty, 40 robotů) a vysílač s konstantním kombinátorem na červeném drátu.
local function scene(ctx, surface_name)
  local s = game.create_surface(surface_name)
  s.generate_with_lab_tiles = true
  s.request_to_generate_chunks({ 0, 0 }, 3)
  s.force_generate_chunk_requests()
  local function build(name, x, y)
    return s.create_entity({ name = name, position = { x, y }, force = "player", raise_built = true })
  end
  build("electric-energy-interface", 0, -10); build("substation", 4, -6); build("substation", 20, -6)
  ctx.ports = { build("roboport", 0, 0), build("roboport", 24, 0) }
  for _, port in pairs(ctx.ports) do port.insert({ name = "logistic-robot", count = 20 }) end
  ctx.tx = build(NAME, 12, 0)
  ctx.combinator = build("constant-combinator", 12, 4)
  local red = defines.wire_connector_id.circuit_red
  ctx.tx.get_wire_connector(red, true).connect_to(ctx.combinator.get_wire_connector(red, true))
  ctx.surface = s
end

--- Nastaví signál „logistický robot“; 0 = žádný signál.
local function signal(ctx, count)
  local section = ctx.combinator.get_control_behavior().get_section(1)
  if count == 0 then
    section.clear_slot(1)
  else
    section.set_slot(1, { value = { type = "item", name = "logistic-robot", quality = "normal", comparator = "=" }, min = count })
  end
end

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
