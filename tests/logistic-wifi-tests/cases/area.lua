--- Nastavitelná oblast vysílače: obsluha uvnitř a za hranou, zmenšení a úklid dílků.
local field = require("field")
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

--- Pošle vysílači signály oblasti; prázdná tabulka = žádný signál.
local function send(ctx, values)
  local section = ctx.combinator.get_control_behavior().get_section(1)
  for i, name in ipairs({ "width", "height", "shift-x", "shift-y" }) do
    if values[name] then
      section.set_slot(i, { value = { type = "virtual", name = "logistic-wifi-" .. name, quality = "normal", comparator = "=" }, min = values[name] })
    else
      section.clear_slot(i)
    end
  end
end

--- Oblasti nakreslené na mapě na povrchu testu, každá jako „x1 y1 x2 y2“.
local function on_map(ctx)
  local found = {}
  for _, object in pairs(rendering.get_all_objects("logistic-wifi")) do
    if object.surface == ctx.surface and object.render_mode == "chart" and object.type == "rectangle" and not object.filled then
      local a, b = object.left_top.position, object.right_bottom.position
      found[#found + 1] = table.concat({ a.x, a.y, b.x, b.y }, " ")
    end
  end
  return table.concat(found, "; ")
end

--- Ověří platnou oblast vysílače i to, že na ní opravdu stojí dílky a že ji stejně ukazuje mapa.
local function expect_area(ctx, what, expected)
  local a = call("get_area", ctx.tx)
  local text = table.concat({ a.width, a.height, a.shift_x, a.shift_y }, " ")
  if text ~= expected then error(what .. ": oblast " .. text .. ", čekáno " .. expected) end
  local p, left, right, top, bottom = ctx.tx.position, math.huge, -math.huge, math.huge, -math.huge
  for _, cell in pairs(ctx.surface.find_entities_filtered({ type = "roboport", force = ctx.tx.force })) do
    local radius = cell.name ~= NAME and cell.logistic_cell.logistic_radius
    if radius then
      left, right = math.min(left, cell.position.x - radius), math.max(right, cell.position.x + radius)
      top, bottom = math.min(top, cell.position.y - radius), math.max(bottom, cell.position.y + radius)
    end
  end
  local x, y = p.x - math.floor(a.width / 2) + a.shift_x, p.y - math.floor(a.height / 2) + a.shift_y
  if left ~= x or right ~= x + a.width or top ~= y or bottom ~= y + a.height then error(what .. ": dílky nesedí s oblastí") end
  local want = table.concat({ left, top, right, bottom }, " ")
  if on_map(ctx) ~= want then error(what .. ": na mapě je „" .. on_map(ctx) .. "“, čekáno „" .. want .. "“") end
end

return {
  {
    name = "signály řídí oblast, neplatné nechají poslední platnou a po zrušení se vrátí ruční (i přes uložení hry)",
    setup = function(ctx)
      field.scene(ctx, "lw-area-signals")
      call("set_area", ctx.tx, { width = 12, height = 8, shift_x = 2, shift_y = 0 })
      send(ctx, { width = 20, ["shift-x"] = -3 })
    end,
    steps = {
      { ticks = 75, run = function(ctx) expect_area(ctx, "šířka a posun", "20 8 -3 0"); send(ctx, { width = 2, height = 10 }) end },
      { ticks = 75, run = function(ctx)
        expect_area(ctx, "neplatný signál", "20 8 -3 0")
        call("set_area", ctx.tx, { width = 14, height = 6, shift_x = 1, shift_y = 0 })
        send(ctx, { height = 10, ["shift-y"] = 2 })
      end },
      { ticks = 600, run = function(ctx) expect_area(ctx, "výška a posun dolů", "14 10 1 2"); send(ctx, {}) end },
      { ticks = 75, run = function(ctx) expect_area(ctx, "po zrušení", "14 6 1 0"); ctx.tx.destroy() end },
      { ticks = 5, run = function(ctx) if on_map(ctx) ~= "" then error("oblast zbouraného vysílače zůstala na mapě") end end },
    },
  },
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
