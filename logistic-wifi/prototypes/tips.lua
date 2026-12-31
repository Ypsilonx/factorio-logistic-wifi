--- Tipy a triky ve hře (texty v locale, sekce tips-and-tricks-item-*, popisky ve scénách sekce logistic-wifi-tips).
-- Pořadí tipů pod titulní položkou; prototyp se jmenuje „logistic-wifi-<jméno>“, ukázka je v simulations/<jméno>.lua.
-- { jméno, ikona v seznamu, scény (výchozí je jedna stejného jména) }
local TIPS = {
  { "start", "[item=logistic-wifi-transmitter]" },
  { "remote", "[item=logistic-channel-changer]", { { "remote" }, { "chests", 10 } } },
  { "robots", "[item=logistic-robot]", { { "robots" }, { "charger", 9 } } },
  { "refill", "[item=passive-provider-chest]", { { "refill", 12 }, { "reading", 10 } } },
  { "area", "[virtual-signal=logistic-wifi-width]", { { "area" }, { "map", 6 } } },
  { "jobs", "[virtual-signal=logistic-wifi-build]" },
  { "blueprints", "[item=blueprint]" },
}

--- Živá ukázka: scény ze složky simulations, ve kterých běží i tento mod; víc scén se střídá.
--- @param scenes table[] { jméno souboru, délka v sekundách | nil = jedno kolo kroků scény }
local function simulation(scenes)
  local list = {}
  for i, scene in ipairs(scenes) do
    list[i] = string.format('{ run = require("__logistic-wifi__/simulations/%s"), seconds = %s }', scene[1], tostring(scene[2]))
  end
  local init = 'require("__logistic-wifi__/simulations/common").play({ ' .. table.concat(list, ", ") .. " })"
  return { mods = { "logistic-wifi" }, init = init, init_update_count = 1 }
end

local prototypes = {
  { type = "tips-and-tricks-item-category", name = "logistic-wifi", order = "z[logistic-wifi]" },
  {
    type = "tips-and-tricks-item", name = "logistic-wifi", category = "logistic-wifi",
    order = "a", is_title = true, starting_status = "unlocked", simulation = simulation({ { "overview" } }),
  },
}
for i, tip in ipairs(TIPS) do
  local name = tip[1]
  prototypes[#prototypes + 1] = {
    type = "tips-and-tricks-item", name = "logistic-wifi-" .. name, category = "logistic-wifi", tag = tip[2],
    order = string.format("b-%02d", i), indent = 1, starting_status = "unlocked",
    simulation = simulation(tip[3] or { { name } }),
  }
end
data:extend(prototypes)

-- Obrázek mapy pro scénu simulations/map.lua
data:extend({ { type = "sprite", name = "logistic-wifi-tip-map", filename = "__logistic-wifi__/graphics/tips/map.png", width = 690, height = 346 } })
