--- Pomocný mod: postaví scény a nafotí je pro mod portál (spouští tools/portal-shots.sh, do vydání nepatří).
--- Nový záběr: přidej scénu do on_init a řádek do STILLS.

-- Snímky: tick, jméno, střed, rozlišení, přiblížení, denní doba (0 = den, 0.5 = noc)
local STILLS = {
  { 276, "transmitter-day", { -1.5, -0.5 }, { 1200, 700 }, 3, 0 },
  { 276, "transmitter-night", { -1.5, -0.5 }, { 1200, 700 }, 3, 0.5 },
  { 276, "area-shapes", { 2, -41 }, { 1400, 800 }, 1, 0 },
  { 330, "charger", { 0.5, 23.5 }, { 1200, 700 }, 3, 0 },
}
-- Animace: snímek každých GIF_STEP ticků od GIF_START do GIF_END (délku snímku má make_gif.py)
local GIF_START, GIF_END, GIF_STEP = 243, 783, 9

--- Postaví entitu na povrchu scény.
local function build(surface, name, x, y, force)
  return surface.create_entity({ name = name, position = { x, y }, force = force or "player", raise_built = true })
end

--- Vysílač vedle roboportu, roboti vozí mezi dvěma bednami.
local function scene_transmitter(s)
  build(s, "electric-energy-interface", 14, -10); build(s, "substation", 10, -8); build(s, "roboport", -5, 0)
  local tx = build(s, "logistic-wifi-transmitter", 0, 0)
  tx.insert({ name = "logistic-robot", count = 12 })
  storage.tx = tx
  build(s, "passive-provider-chest", 5.5, 6.5, tx.force).insert({ name = "iron-plate", count = 2000 })
  storage.requester = build(s, "requester-chest", -4.5, 6.5, tx.force)
  storage.requester.get_requester_point().get_section(1).set_slot(1,
    { value = { type = "item", name = "iron-plate", quality = "normal", comparator = "=" }, min = 40 })
end

--- Dva vysílače s oblastí 5 × 20 a 20 × 8 a jejich obrysy.
local function scene_areas(s)
  build(s, "roboport", 0, -37)
  for _, d in pairs({ { -12, -40, 5, 20 }, { 12, -42, 20, 8 } }) do
    local tx = build(s, "logistic-wifi-transmitter", d[1], d[2])
    remote.call("logistic-wifi", "set_area", tx, { width = d[3], height = d[4] })
    local left, top = d[1] - math.floor(d[3] / 2), d[2] - math.floor(d[4] / 2)
    rendering.draw_rectangle({ surface = s, left_top = { left, top }, right_bottom = { left + d[3], top + d[4] },
      color = { 0.2, 0.65, 1 }, width = 4, draw_on_ground = true })
  end
end

--- Vysílač a dvě nabíječky, u kterých se nabíjejí vybití roboti.
local function scene_charger(s)
  build(s, "substation", 8, 18)
  build(s, "electric-energy-interface", 12, 18)
  local tx = build(s, "logistic-wifi-transmitter", -3, 24)
  build(s, "logistic-wifi-charger", 2.5, 24.5)
  build(s, "logistic-wifi-charger", 5.5, 22.5)
  storage.charging = {}
  for i = 1, 8 do
    local robot = build(s, i % 2 == 0 and "logistic-robot" or "construction-robot", 1 + i * 0.7, 21, tx.force)
    robot.energy = robot.prototype.get_max_energy() * 0.1
    storage.charging[i] = robot
  end
end

script.on_init(function()
  local s = game.create_surface("photo", { width = 128, height = 160 })
  s.generate_with_lab_tiles = true
  s.request_to_generate_chunks({ 0, 0 }, 4)
  s.force_generate_chunk_requests()
  local tiles = {}
  for x = -48, 47 do for y = -64, 31 do tiles[#tiles + 1] = { name = "grass-1", position = { x, y } } end end
  s.set_tiles(tiles)
  game.forces.player.research_all_technologies()
  scene_transmitter(s)
  scene_areas(s)
  scene_charger(s)
end)

--- Vyfotí scénu bez hráče.
local function shot(name, position, resolution, zoom, daytime)
  game.take_screenshot({ surface = "photo", position = position, resolution = resolution, zoom = zoom, path = name .. ".png",
    daytime = daytime, show_entity_info = false, force_render = true, hide_clouds = true })
end

script.on_event(defines.events.on_tick, function(event)
  local t = event.tick
  if t == 1 then storage.tx.energy = 1e8 end
  if t % 180 == 60 then storage.requester.clear_items_inside() end
  if t == 330 then
    local text = {}
    for i, robot in pairs(storage.charging) do text[i] = robot.valid and string.format("%.0f%%", 100 * robot.energy / robot.prototype.get_max_energy()) or "zaparkovaný" end
    log("PHOTO nabití robotů: " .. table.concat(text, ", "))
  end
  for _, still in pairs(STILLS) do
    if t == still[1] then shot(still[2], still[3], still[4], still[5], still[6]) end
  end
  if t >= GIF_START and t < GIF_END and (t - GIF_START) % GIF_STEP == 0 then
    shot(string.format("frame-%03d", (t - GIF_START) / GIF_STEP), { 0, -0.3 }, { 360, 360 }, 2.5, 0)
  end
  if t == GIF_END then game.set_wait_for_screenshots_to_finish() end
end)
