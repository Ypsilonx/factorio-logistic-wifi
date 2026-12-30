-- settings.lua 

data:extend({
    -- Největší obsah Wi-Fi oblasti v polích; horní mez odpovídá největšímu dílku (scripts/area.lua, MAX_CELL)
    {
        setting_type = "runtime-global",
        name = "logistic-wifi-max-area",
        type = "int-setting",
        default_value = 1024,
        minimum_value = 9,
        maximum_value = 4096
    },
    {
        setting_type = "runtime-global",
		name = "logiNetChannelLimit",
        type = "int-setting",
        default_value = 30,
		minimum_value = 1,
		maximum_value = 50
	},
	{
        setting_type = "runtime-per-user",
		name = "logiNetChannels-show-hover",
        type = "bool-setting",
        default_value = true
    },
    {
        setting_type = "startup",
		name = "logiNetChannels-require-research",
        type = "bool-setting",
        default_value = false
    },
})