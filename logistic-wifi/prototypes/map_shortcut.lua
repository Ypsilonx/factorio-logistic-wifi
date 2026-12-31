--- Tlačítko „Wi-Fi na mapě“ v liště zkratek; obsluhuje ho scripts/map_view.lua, ikonu kreslí tools/signal_icons.py.
local ICON = "__logistic-wifi__/graphics/icons/shortcut-map.png"

data:extend({
  {
    type = "shortcut",
    name = "logistic-wifi-map",
    action = "lua",
    toggleable = true,
    style = "green",
    icon = ICON,
    icon_size = 64,
    small_icon = ICON,
    small_icon_size = 64,
  },
})
