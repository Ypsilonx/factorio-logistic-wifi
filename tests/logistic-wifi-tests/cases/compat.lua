--- Obecné kontroly, které platí s jakoukoli sadou modů (spouští je i varianta „mods“ s overhaul mody a sklady).
local TRANSMITTER = "logistic-wifi-transmitter"
local OWN = { TRANSMITTER, "logistic-wifi-charger" }
-- Větší sklad se do oblasti vysílače nevejde
local MAX_SIZE = 12

local function api(name, ...) return remote.call("logistic-wifi", name, ...) end

--- Výzkum a všechno, co je potřeba před ním.
local function closure(tech, known)
  known = known or {}
  if known[tech.name] then return known end
  known[tech.name] = true
  for _, prerequisite in pairs(tech.prerequisites) do closure(prerequisite, known) end
  return known
end

--- Čím se co odemyká a vyrábí.
--- @return table<string, string[]> unlocked_by výzkumy podle receptu
--- @return table<string, string[]> producers recepty podle předmětu
local function crafting()
  local unlocked_by, producers = {}, {}
  for name, tech in pairs(prototypes.technology) do
    for _, effect in ipairs(tech.effects or {}) do
      if effect.type == "unlock-recipe" then
        unlocked_by[effect.recipe] = unlocked_by[effect.recipe] or {}
        table.insert(unlocked_by[effect.recipe], name)
      end
    end
  end
  for name, recipe in pairs(prototypes.recipe) do
    for _, product in ipairs(recipe.hidden and {} or recipe.products) do
      producers[product.name] = producers[product.name] or {}
      table.insert(producers[product.name], name)
    end
  end
  return unlocked_by, producers
end

--- Logistické bedny všech modů (kromě skrytých), které se vejdou do oblasti.
local function chests()
  local result = {}
  for name, prototype in pairs(prototypes.get_entity_filtered({ { filter = "type", type = { "logistic-container", "infinity-container" } } })) do
    if not prototype.hidden and prototype.logistic_mode and math.max(prototype.tile_width, prototype.tile_height) <= MAX_SIZE then
      result[#result + 1] = prototype
    end
  end
  return result
end

--- Vysílač s proudem a oblastí 32 × 32 na vlastním povrchu.
local function scene(ctx, name)
  local s = game.create_surface(name)
  s.generate_with_lab_tiles = true
  s.request_to_generate_chunks({ 0, 0 }, 2)
  s.force_generate_chunk_requests()
  ctx.surface = s
  s.create_entity({ name = "electric-energy-interface", position = { 0, -10 }, force = "player" })
  s.create_entity({ name = "substation", position = { 4, -6 }, force = "player" })
  ctx.tx = s.create_entity({ name = TRANSMITTER, position = { 0, 0 }, force = "player", raise_built = true })
  ctx.number = api("get_channel", ctx.tx)
end

return {
  {
    -- Chrání: vysílač, který s cizími mody nejde vyzkoumat nebo vyrobit
    name = "kompatibilita: vysílač i nabíječka jdou vyzkoumat a jejich suroviny vyrobit",
    steps = { { ticks = 1, run = function()
      local unlocked_by, producers = crafting()
      local problems = {}
      for _, name in ipairs(OWN) do
        local recipe, vias = prototypes.recipe[name], unlocked_by[name] or {}
        if not recipe or #vias == 0 then error("chybí recept nebo výzkum " .. name) end
        local known = closure(prototypes.technology[vias[1]])
        for tech in pairs(known) do
          if prototypes.technology[tech].hidden or not prototypes.technology[tech].enabled then problems[#problems + 1] = "nedostupný výzkum " .. tech end
        end
        for _, ingredient in ipairs(recipe.ingredients) do
          local ok = producers[ingredient.name] == nil
          for _, producer in ipairs(producers[ingredient.name] or {}) do
            ok = ok or prototypes.recipe[producer].enabled
            for _, via in ipairs(unlocked_by[producer] or {}) do ok = ok or known[via] == true end
          end
          if not ok then problems[#problems + 1] = name .. ": " .. ingredient.name end
        end
      end
      if #problems > 0 then error(table.concat(problems, ", ")) end
    end } },
  },
  {
    -- Chrání: bedny a sklady jiných modů, které by nešly připojit k Wi-Fi
    name = "kompatibilita: každá logistická bedna jde připojit k Wi-Fi",
    setup = function(ctx)
      scene(ctx, "lw-compat-chests")
      local list, failed = chests(), {}
      for _, prototype in pairs(list) do
        local chest = ctx.surface.create_entity({ name = prototype.name, position = { 0, 9 }, force = "player", raise_built = true })
        if chest and chest.valid then
          api("set_channel", chest, ctx.number)
          if not chest.logistic_network or chest.logistic_network ~= ctx.tx.logistic_network then failed[#failed + 1] = prototype.name end
          chest.destroy({ raise_destroy = true })
        else
          failed[#failed + 1] = prototype.name .. " (nejde postavit)"
        end
      end
      log("LW-TEST INFO logistických beden: " .. #list)
      if #failed > 0 then error("nepřipojí se: " .. table.concat(failed, ", ")) end
    end,
    steps = { { ticks = 1, run = function() end } },
  },
  {
    -- Chrání: rozvoz do velkých skladů, jejichž střed může stát jinde než jejich okraj
    name = "kompatibilita: roboti Wi-Fi zásobí největší poptávkový sklad",
    setup = function(ctx)
      scene(ctx, "lw-compat-delivery")
      local best
      for _, prototype in pairs(chests()) do
        if prototype.logistic_mode == "requester" and (not best or prototype.tile_width * prototype.tile_height > best.tile_width * best.tile_height) then
          best = prototype
        end
      end
      log("LW-TEST INFO největší poptávkový sklad: " .. best.name .. " " .. best.tile_width .. "×" .. best.tile_height)
      ctx.tx.insert({ name = "logistic-robot", count = 10 })
      ctx.chest = ctx.surface.create_entity({ name = best.name, position = { 0, 9 }, force = "player", raise_built = true })
      ctx.source = ctx.surface.create_entity({ name = "passive-provider-chest", position = { -8.5, -8.5 }, force = "player", raise_built = true })
      ctx.source.insert({ name = "iron-plate", count = 100 })
      for _, chest in pairs({ ctx.chest, ctx.source }) do api("set_channel", chest, ctx.number) end
      ctx.chest.get_requester_point().add_section().set_slot(1,
        { value = { type = "item", name = "iron-plate", quality = "normal", comparator = "=" }, min = 20 }) -- víc by roboti bez výzkumu rychlosti v limitu nestihli
    end,
    steps = { { ticks = 60, limit = 3000, ready = function(ctx) return ctx.chest.get_item_count("iron-plate") >= 20 end, run = function(ctx)
      if not ctx.chest.valid then error("sklad zmizel") end
      if ctx.chest.get_item_count("iron-plate") < 20 then error("dorazilo jen " .. ctx.chest.get_item_count("iron-plate")) end
    end } },
  },
}
