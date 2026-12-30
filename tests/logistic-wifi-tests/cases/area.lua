--- Nastavitelná oblast vysílače: obsluha uvnitř a za hranou, zmenšení a úklid dílků.
local NAME = "logistic-wifi-transmitter"

--- Zavolá rozhraní modu.
local function call(name, ...) return remote.call("logistic-wifi", name, ...) end

--- Počet dílků ve výřezu testu.
local function cells(ctx)
  local o, count = ctx.origin, 0
  for _, entity in pairs(ctx.surface.find_entities_filtered({ type = "roboport", area = { { o.x, o.y - 6 }, { o.x + 23, o.y + 6 } } })) do
    if entity.name ~= NAME then count = count + 1 end
  end
  return count
end

--- Postaví entitu ve výřezu testu.
local function build(ctx, name, dx, dy, force)
  return ctx.surface.create_entity({ name = name, position = { ctx.origin.x + dx, ctx.origin.y + dy }, force = force or "player", raise_built = true })
end

--- Postaví vysílač s oblastí 20 × 5 (x 1–21, y −2–3 od počátku výřezu).
local function wide_transmitter(ctx)
  local entity = build(ctx, NAME, 11, 0)
  local problem = call("set_area", entity, { width = 20, height = 5, shift_x = 0, shift_y = 0 })
  if problem then error("oblast odmítnuta: " .. problem) end
  return entity
end

return {
  {
    name = "oblast 20 × 5 obslouží bednu uvnitř a ne za hranou",
    setup = function(ctx)
      build(ctx, "electric-energy-interface", 4, -8); build(ctx, "substation", 9, -5)
      local tx = wide_transmitter(ctx)
      tx.insert({ name = "logistic-robot", count = 5 })
      build(ctx, "passive-provider-chest", 2.5, 1.5, tx.force).insert({ name = "iron-plate", count = 200 })
      -- Jen 5 kusů: bez výzkumu nese robot po jednom a přes celou oblast letí stovky ticků.
      local function requester(dx, dy)
        local chest = build(ctx, "requester-chest", dx, dy, tx.force)
        chest.get_requester_point().get_section(1).set_slot(1, { value = { type = "item", name = "iron-plate", quality = "normal", comparator = "=" }, min = 5 })
        return chest
      end
      ctx.inside, ctx.outside = requester(20.5, 2.5), requester(15.5, 4.5)
    end,
    steps = { { ticks = 1200, run = function(ctx)
      if ctx.inside.get_item_count("iron-plate") < 5 then error("bedna uvnitř nedostala zboží") end
      if ctx.outside.get_item_count("iron-plate") > 0 then error("roboti obsloužili bednu za hranou") end
    end } },
  },
  {
    name = "zmenšení ohlásí bedny bez sítě, přepnutí sítě vezme dílky a odstranění je uklidí",
    setup = function(ctx)
      ctx.tx = wide_transmitter(ctx)
      if cells(ctx) ~= 4 then error("čekány 4 dílky, je jich " .. cells(ctx)) end
      ctx.chest = build(ctx, "passive-provider-chest", 20.5, 2.5, ctx.tx.force)
    end,
    steps = {
      { ticks = 5, run = function(ctx)
        if call("set_area", ctx.tx, { width = 60, height = 60 }) ~= "too-large" then error("příliš velká oblast prošla") end
        local problem, orphans = call("set_area", ctx.tx, { width = 5, height = 5 })
        if problem or orphans ~= 1 then error("problém " .. tostring(problem) .. ", bez sítě " .. tostring(orphans)) end
        if cells(ctx) ~= 1 then error("po zmenšení zbylo dílků " .. cells(ctx)) end
        call("set_channel", ctx.tx, 9)
      end },
      { ticks = 100, run = function(ctx)
        if #ctx.tx.logistic_network.cells ~= 2 then error("dílek není v síti vysílače") end
        ctx.tx.destroy()
      end },
      { ticks = 5, run = function(ctx) if cells(ctx) ~= 0 then error("dílky zůstaly") end end },
    },
  },
}
