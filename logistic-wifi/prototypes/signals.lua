--- Signály, kterými obvodová síť řídí oblast vysílače a prioritu stavění a bourání. Čte je scripts/commands.lua, ikony kreslí tools/signal_icons.py.
local prototypes = {
  { type = "item-subgroup", name = "logistic-wifi-signals", group = "signals", order = "z[logistic-wifi]" },
}
for i, field in ipairs({ "width", "height", "shift-x", "shift-y", "build", "deconstruct" }) do
  prototypes[#prototypes + 1] = {
    type = "virtual-signal",
    name = "logistic-wifi-" .. field,
    icon = "__logistic-wifi__/graphics/icons/signal-" .. field .. ".png",
    icon_size = 64,
    subgroup = "logistic-wifi-signals",
    order = "a[signal]-" .. i,
  }
end
data:extend(prototypes)
