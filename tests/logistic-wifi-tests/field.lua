--- Společná scéna testů: pole dvou roboportů na vlastním povrchu, vysílač a kombinátor se signálem.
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

--- Postaví ve scéně další entitu.
local function build(ctx, name, x, y)
  return ctx.surface.create_entity({ name = name, position = { x, y }, force = "player", raise_built = true })
end

return { scene = scene, signal = signal, build = build }
