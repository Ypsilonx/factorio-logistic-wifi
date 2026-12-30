---@diagnostic disable: undefined-global
--- Výpočet Wi-Fi oblasti. Chrání: obdélník je dílky pokrytý přesně, bez děr a přesahu, a vysílač zůstává uvnitř.
local A = require("assert")
local area = require("scripts.area")

--- Ověří po dlaždicích, že dílky pokrývají obdélník a nikde z něj nevyčnívají.
local function check_cover(width, height, expected_count)
  local rect = area.rectangle({ width = width, height = height, shift_x = 0, shift_y = 0 }, { x = 10, y = -4 })
  local side, centers = area.cover(rect)
  local what = width .. "×" .. height
  A.eq(#centers, expected_count, what .. " počet dílků")
  local covered = {}
  for _, c in ipairs(centers) do
    local left, top = c.x - side / 2, c.y - side / 2
    A.truthy(left == math.floor(left) and top == math.floor(top), what .. " na mřížce")
    A.truthy(left >= rect.left and top >= rect.top and left + side <= rect.right and top + side <= rect.bottom, what .. " bez přesahu")
    for x = left, left + side - 1 do for y = top, top + side - 1 do covered[x .. ";" .. y] = true end end
  end
  local tiles = 0
  for _ in pairs(covered) do tiles = tiles + 1 end
  A.eq(tiles, width * height, what .. " pokryté dlaždice")
end

return {
  { "dílky přesně pokryjí obdélník", function()
    check_cover(5, 20, 4); check_cover(20, 5, 4); check_cover(32, 32, 1)
    check_cover(7, 16, 3); check_cover(100, 6, 17); check_cover(3, 100, 34)
  end },
  { "neplatné rozměry se odmítnou s důvodem", function()
    local function problem(w, h) return select(2, area.normalize({ width = w, height = h }, 1024)) end
    A.eq(problem(5, 20), nil, "5×20"); A.eq(problem(32, 32), nil, "32×32")
    A.eq(problem(2, 20), "too-small", "2×20"); A.eq(problem(5, 101), "too-long", "5×101"); A.eq(problem(33, 32), "too-large", "33×32")
  end },
  { "posun nepustí vysílač ven z oblasti", function()
    for _, size in ipairs({ 5, 20 }) do
      for _, shift in ipairs({ -500, 500 }) do
        local shape = area.normalize({ width = size, height = size, shift_x = shift, shift_y = 0 }, 1024)
        local rect = area.rectangle(shape, { x = 0, y = 0 })
        A.truthy(rect.left <= -1 and rect.right >= 1, size .. " posun " .. shift)
      end
    end
  end },
  { "oblast se otočí a převrátí s blueprintem", function()
    local shape = { width = 20, height = 5, shift_x = 4, shift_y = 1 } -- od −6 do 14 a od −1 do 4
    local function rect(moves)
      local r = area.rectangle(area.turn(shape, moves), { x = 0, y = 0 })
      return table.concat({ r.left, r.top, r.right, r.bottom }, " ")
    end
    A.eq(rect({}), "-6 -1 14 4", "bez beden")
    A.eq(rect({ { 3, 2, 3, 2 } }), "-6 -1 14 4", "beze změny")
    A.eq(rect({ { 3, 2, -2, 3 } }), "-4 -6 1 14", "o 90° doprava")
    A.eq(rect({ { 3, 2, -3, -2 } }), "-14 -4 6 1", "o 180°")
    A.eq(rect({ { 3, 2, -3, 2 }, { 1, 0, -1, 0 } }), "-14 -1 6 4", "zrcadlově")
  end },
}
