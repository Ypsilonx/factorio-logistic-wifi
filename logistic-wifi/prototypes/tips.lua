--- Tipy a triky ve hře (texty v locale, sekce tips-and-tricks-item-*).
-- Pořadí tipů pod titulní položkou; jméno prototypu je „logistic-wifi-<jméno>“
local TIPS = { "start", "chests", "remote", "robots", "refill", "area", "jobs", "charger", "blueprints", "reading", "map" }

local prototypes = {
  { type = "tips-and-tricks-item-category", name = "logistic-wifi", order = "z[logistic-wifi]" },
  {
    type = "tips-and-tricks-item", name = "logistic-wifi", category = "logistic-wifi",
    order = "a", is_title = true, starting_status = "unlocked",
  },
}
for i, name in ipairs(TIPS) do
  prototypes[#prototypes + 1] = {
    type = "tips-and-tricks-item", name = "logistic-wifi-" .. name, category = "logistic-wifi",
    order = string.format("b-%02d", i), indent = 1, starting_status = "unlocked",
  }
end
data:extend(prototypes)
