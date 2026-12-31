--- Doplnění výzkumu podle surovin receptů: overhaul mody (Bob's, Pyanodon) suroviny přesouvají za jiné výzkumy a vysílač
--- by se pak odemkl dřív, než ho jde vyrobit. Čistá logika nad data.raw, testy v tests/unit/test_research.lua.
local M = {}

--- Výzkum a všechno, co je potřeba před ním.
--- @param technologies table data.raw.technology
--- @param name string
--- @param known table<string, boolean>|nil množina, do které se výsledek přidá
--- @return table<string, boolean>
function M.closure(technologies, name, known)
  known = known or {}
  if known[name] or not technologies[name] then return known end
  known[name] = true
  for _, prerequisite in ipairs(technologies[name].prerequisites or {}) do M.closure(technologies, prerequisite, known) end
  return known
end

--- Výzkumy, které odemykají recept na daný předmět.
--- @return string[]|nil technologies seřazené podle jména, nil = předmět jde vyrobit od začátku nebo recept nemá
local function sources(raw, item)
  local result, seen, craftable = {}, {}, false
  for name, recipe in pairs(raw.recipe) do
    -- Skryté recepty (recyklace) „vyrábějí“ suroviny, hráč je ale nepoužije.
    for _, product in ipairs(not recipe.hidden and recipe.results or {}) do
      if product.name == item then
        craftable = true
        if recipe.enabled ~= false then return nil end
        for tech_name, tech in pairs(raw.technology) do
          for _, effect in ipairs(not tech.hidden and tech.enabled ~= false and tech.effects or {}) do
            if effect.type == "unlock-recipe" and effect.recipe == name and not seen[tech_name] then
              seen[tech_name] = true
              result[#result + 1] = tech_name
            end
          end
        end
      end
    end
  end
  table.sort(result)
  return craftable and #result > 0 and result or nil
end

--- Doplní výzkumu předpoklady, bez kterých nejdou vyrobit suroviny receptů, a případně i dražší sadu věd z nich.
--- Když nic nechybí (základní hra), výzkum nezmění.
--- @param raw table data.raw
--- @param name string upravovaný výzkum
--- @param recipes string[] recepty, které odemyká
function M.complete(raw, name, recipes)
  local tech = raw.technology[name]
  local known = M.closure(raw.technology, name)
  for _, recipe in ipairs(recipes) do
    for _, ingredient in ipairs(raw.recipe[recipe].ingredients) do
      local best, best_size
      for _, source in ipairs(sources(raw, ingredient.name) or {}) do
        local size, closure = 0, M.closure(raw.technology, source)
        for _ in pairs(closure) do size = size + 1 end
        if known[source] then size = 0 end
        -- Výzkum, který sám stojí na našem, by vytvořil kruh.
        if (known[source] or not closure[name]) and (not best or size < best_size) then best, best_size = source, size end
      end
      if best and not known[best] then
        table.insert(tech.prerequisites, best)
        M.closure(raw.technology, best, known)
        local unit = raw.technology[best].unit
        if unit and tech.unit and #unit.ingredients > #tech.unit.ingredients then tech.unit.ingredients = unit.ingredients end
      end
    end
  end
end

--- Vyřadí předpoklady a vědy, které jiný mod smazal; hra by se s nimi nenačetla.
--- @param raw table data.raw
--- @param name string
function M.drop_missing(raw, name)
  local tech = raw.technology[name]
  local prerequisites, ingredients = {}, {}
  for _, prerequisite in ipairs(tech.prerequisites) do
    if raw.technology[prerequisite] then prerequisites[#prerequisites + 1] = prerequisite end
  end
  for _, ingredient in ipairs(tech.unit.ingredients) do
    if raw.item[ingredient[1]] then ingredients[#ingredients + 1] = ingredient end
  end
  tech.prerequisites, tech.unit.ingredients = prerequisites, ingredients
end

return M
