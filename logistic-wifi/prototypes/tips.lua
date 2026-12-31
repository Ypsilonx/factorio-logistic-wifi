--- Tipy a triky ve hře (texty v locale, sekce tips-and-tricks-item-*).
data:extend({
  { type = "tips-and-tricks-item-category", name = "logistic-wifi", order = "z[logistic-wifi]" },
  {
    type = "tips-and-tricks-item",
    name = "logistic-wifi",
    category = "logistic-wifi",
    order = "a",
    is_title = true,
    starting_status = "unlocked",
  },
  {
    type = "tips-and-tricks-item",
    name = "logistic-wifi-chests",
    category = "logistic-wifi",
    order = "b",
    indent = 1,
    starting_status = "unlocked",
  },
  {
    type = "tips-and-tricks-item",
    name = "logistic-wifi-map",
    category = "logistic-wifi",
    order = "c",
    indent = 1,
    starting_status = "unlocked",
  },
})
