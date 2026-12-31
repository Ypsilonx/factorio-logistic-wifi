---@diagnostic disable: undefined-global
--- Předpoklady výzkumu podle surovin. Chrání: vysílač vyzkoumaný dřív, než jde vyrobit, a změnu výzkumu v základní hře.
local A = require("assert")
local research = require("prototypes.research")

--- data.raw s výzkumem „wifi“, jehož recept potřebuje obvod z výzkumu „circuit“.
local function raw(wifi_prerequisites)
  local function tech(prerequisites, recipe, packs)
    local ingredients = {}
    for i = 1, packs do ingredients[i] = { "pack-" .. i, 1 } end
    return { prerequisites = prerequisites, effects = { { type = "unlock-recipe", recipe = recipe } }, unit = { ingredients = ingredients } }
  end
  return {
    technology = {
      robots = tech({}, "robot", 1), circuit = tech({}, "circuit", 2), late = tech({ "circuit" }, "circuit-alt", 3),
      wifi = tech(wifi_prerequisites, "wifi", 1), after = tech({ "wifi" }, "circuit-after", 1),
    },
    recipe = {
      wifi = { enabled = false, ingredients = { { name = "circuit" }, { name = "plate" }, { name = "ore" } }, results = { { name = "wifi" } } },
      circuit = { enabled = false, results = { { name = "circuit" } } },
      ["circuit-alt"] = { enabled = false, results = { { name = "circuit" } } },
      ["circuit-after"] = { enabled = false, results = { { name = "circuit" } } },
      recycling = { hidden = true, results = { { name = "circuit" } } },
      plate = { results = { { name = "plate" } } },
    },
  }
end

return {
  { "chybějící výzkum suroviny se doplní nejkratší cestou i s vědou", function()
    local data = raw({ "robots" })
    research.complete(data, "wifi", { "wifi" })
    A.eq(table.concat(data.technology.wifi.prerequisites, ","), "robots,circuit", "předpoklady")
    A.eq(#data.technology.wifi.unit.ingredients, 2, "vědy")
  end },
  { "když nic nechybí, výzkum zůstane", function()
    local data = raw({ "late" })
    research.complete(data, "wifi", { "wifi" })
    A.eq(table.concat(data.technology.wifi.prerequisites, ","), "late", "předpoklady")
    A.eq(#data.technology.wifi.unit.ingredients, 1, "vědy")
  end },
}
