--- Barvy Wi-Fi podle čísla vysílače.
local M = {}

-- Laditelné hodnoty: barvy (červená, zelená, modrá od 0 do 1) se po poslední opakují od začátku.
-- Čistá červená chybí schválně, značí neplatnou oblast.
local PALETTE = {
  { 0.20, 0.65, 1.00 }, -- 1 modrá
  { 1.00, 0.55, 0.10 }, -- 2 oranžová
  { 0.35, 0.90, 0.30 }, -- 3 zelená
  { 0.95, 0.35, 0.90 }, -- 4 růžovofialová
  { 1.00, 0.90, 0.20 }, -- 5 žlutá
  { 0.15, 0.90, 0.80 }, -- 6 tyrkysová
  { 0.60, 0.45, 1.00 }, -- 7 fialová
  { 1.00, 0.65, 0.65 }, -- 8 lososová
  { 0.75, 1.00, 0.45 }, -- 9 limetková
  { 0.90, 0.90, 0.95 }, -- 10 bílá
}
M.INVALID = { 1, 0.25, 0.2 } -- odmítnutá oblast
local FIELD = { 0.6, 0.6, 0.6 } -- vysílač bez vlastní Wi-Fi
local FILL = 0.22            -- krytí výplně oblasti, 0 = žádná, 1 = plná

--- Barva Wi-Fi s daným číslem.
--- @param number integer
--- @return number[]
function M.of(number) return number > 0 and PALETTE[(number - 1) % #PALETTE + 1] or FIELD end

--- Průhledná barva výplně.
--- @param color number[]
--- @return number[]
function M.fill(color) return { color[1] * FILL, color[2] * FILL, color[3] * FILL, FILL } end

return M
