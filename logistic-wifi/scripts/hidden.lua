--- Jména neviditelných pomocných entit modu. Přepínání sítí, klonování a výpisy je mají přeskakovat.
local M = {}

M.CELL_PREFIX = "logistic-wifi-cell-"   -- dílky oblasti (prototypes/area_cell.lua)
M.STORE_PREFIX = "logistic-wifi-store-" -- bedny uvnitř vysílače (prototypes/stores.lua)

--- Je to jméno pomocné entity?
--- @param name string
--- @return boolean
function M.is_hidden(name)
  return string.sub(name, 1, #M.CELL_PREFIX) == M.CELL_PREFIX or string.sub(name, 1, #M.STORE_PREFIX) == M.STORE_PREFIX
end

-- Hra kreslí zvýraznění i entitám s nulovým výběrem, a to jako malý rámeček 1×1 uprostřed vysílače. Se stejným výběrem,
-- jako má vysílač, oba rámečky splynou; nejnižší priorita zajistí, že se pod kurzorem vždy vybere vysílač.
M.SELECTION_BOX = { { -1, -1 }, { 1, 1 } }
M.SELECTION_PRIORITY = 1

return M
