-- Výzkumy se srovnají až tady, kdy už jiné mody přeskládaly recepty a strom výzkumů.
local research = require("prototypes.research")

research.drop_missing(data.raw, "logistic-channels")
research.complete(data.raw, "logistic-wifi-transmitter", { "logistic-wifi-transmitter", "logistic-wifi-charger" })
