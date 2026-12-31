--- Tvar Wi-Fi oblasti: výpočet obdélníku a jeho pokrytí čtvercovými dílky.
--- Engine umí jen čtvercovou oblast roboportu, obdélník proto skládají neviditelné dílky (viz prototypes/area_cell.lua).
--- Čistá logika bez API hry (jednotkové testy v tests/unit/test_area.lua).
local M = {}

-- Laditelné hodnoty
M.MIN_SIDE = 3       -- nejkratší strana; vysílač 2×2 se do ní musí vejít
M.MAX_SIDE = 100     -- nejdelší strana (omezuje počet dílků)
M.MAX_CELL = 64      -- největší dílek; odpovídá nejvyššímu obsahu v nastavení mapy (64 × 64)
M.DEFAULT_SIDE = 32  -- strana oblasti nově postaveného vysílače

--- @class WifiArea
--- @field width integer
--- @field height integer
--- @field shift_x integer posun oblasti vůči vysílači, 0 = vysílač uprostřed
--- @field shift_y integer

--- Rozměry oblasti; stejně se jmenují pole panelu a (s pomlčkou místo podtržítka) signály.
M.FIELDS = { "width", "height", "shift_x", "shift_y" }

--- Signál, který řídí daný rozměr.
--- @param field string jedno z FIELDS
--- @return string
function M.signal_name(field) return "logistic-wifi-" .. string.gsub(field, "_", "-") end

--- Jsou oblasti stejné? Porovnává i neúplné tabulky ze signálů, nil = prázdná.
--- @param a table|nil
--- @param b table|nil
--- @return boolean
function M.equal(a, b)
  a, b = a or {}, b or {}
  for _, field in ipairs(M.FIELDS) do
    if a[field] ~= b[field] then return false end
  end
  return true
end

--- Přepíše ruční rozměry těmi, které přišly signálem. Výsledek je potřeba ještě zkontrolovat přes normalize.
--- @param manual WifiArea
--- @param signals table|nil rozměry ze signálů, chybějící platí ruční
--- @return WifiArea
function M.merge(manual, signals)
  local result = {}
  for _, field in ipairs(M.FIELDS) do result[field] = signals and signals[field] or manual[field] end
  return result
end

--- Omezí posun v jedné ose tak, aby vysílač zůstal uvnitř oblasti.
local function clamp_shift(shift, size)
  local half = math.floor(size / 2)
  return math.max(half - size + 1, math.min(half - 1, shift))
end

--- Zkontroluje rozměry a vrátí oblast s posunem omezeným tak, aby vysílač zůstal uvnitř.
--- @param area WifiArea
--- @param max_area integer největší povolený obsah
--- @return WifiArea|nil area
--- @return string|nil problem "too-small" | "too-long" | "too-large"
function M.normalize(area, max_area)
  local w, h = math.floor(area.width), math.floor(area.height)
  if w < M.MIN_SIDE or h < M.MIN_SIDE then return nil, "too-small" end
  if w > M.MAX_SIDE or h > M.MAX_SIDE then return nil, "too-long" end
  if w * h > max_area or math.min(w, h) > M.MAX_CELL then return nil, "too-large" end
  return {
    width = w, height = h,
    shift_x = clamp_shift(math.floor(area.shift_x or 0), w), shift_y = clamp_shift(math.floor(area.shift_y or 0), h),
  }
end

--- Výchozí oblast nového vysílače.
--- @param max_area integer
--- @return WifiArea
function M.default(max_area)
  local side = math.max(M.MIN_SIDE, math.min(M.DEFAULT_SIDE, math.floor(math.sqrt(max_area))))
  return { width = side, height = side, shift_x = 0, shift_y = 0 }
end

--- Obdélník oblasti ve světě.
--- @param area WifiArea
--- @param position { x: number, y: number } střed vysílače
--- @return { left: number, top: number, right: number, bottom: number }
function M.rectangle(area, position)
  local left = position.x - math.floor(area.width / 2) + area.shift_x
  local top = position.y - math.floor(area.height / 2) + area.shift_y
  return { left = left, top = top, right = left + area.width, bottom = top + area.height }
end

--- Leží bod uvnitř obdélníku?
--- @param rect { left: number, top: number, right: number, bottom: number }
--- @param position { x: number, y: number }
--- @return boolean
function M.contains(rect, position)
  return position.x > rect.left and position.x < rect.right and position.y > rect.top and position.y < rect.bottom
end

--- Otočení a převrácení blueprintu: { a, b, c, d } znamená x' = a·x + b·y, y' = c·x + d·y.
local TURNS = {
  { 1, 0, 0, 1 }, { 0, -1, 1, 0 }, { -1, 0, 0, -1 }, { 0, 1, -1, 0 },
  { -1, 0, 0, 1 }, { 1, 0, 0, -1 }, { 0, 1, 1, 0 }, { 0, -1, -1, 0 },
}

--- Otočí oblast stejně, jako blueprint otočil bedny kolem vysílače.
--- @param area WifiArea
--- @param moves number[][] poloha beden vůči vysílači { původní x, y, nová x, y }; bez beden se oblast nezmění
--- @return WifiArea
function M.turn(area, moves)
  for _, t in ipairs(TURNS) do
    local fits = true
    for _, m in ipairs(moves) do
      if math.abs(t[1] * m[1] + t[2] * m[2] - m[3]) > 0.1 or math.abs(t[3] * m[1] + t[4] * m[2] - m[4]) > 0.1 then fits = false break end
    end
    if fits then
      local rect = M.rectangle(area, { x = 0, y = 0 })
      local x1, x2 = t[1] * rect.left + t[2] * rect.top, t[1] * rect.right + t[2] * rect.bottom
      local y1, y2 = t[3] * rect.left + t[4] * rect.top, t[3] * rect.right + t[4] * rect.bottom
      local width, height = math.abs(x2 - x1), math.abs(y2 - y1)
      return {
        width = width, height = height,
        shift_x = math.min(x1, x2) + math.floor(width / 2), shift_y = math.min(y1, y2) + math.floor(height / 2),
      }
    end
  end
  return area
end

--- Pokryje obdélník čtverci o straně jeho kratší strany. Čtverce se smí překrývat, okraj ale přesně sedí.
--- @param rect { left: number, top: number, right: number, bottom: number }
--- @return integer side strana dílku
--- @return { x: number, y: number }[] centers středy dílků
function M.cover(rect)
  local width, height = rect.right - rect.left, rect.bottom - rect.top
  local side, length = math.min(width, height), math.max(width, height)
  local count = math.ceil(length / side)
  local centers = {}
  for i = 0, count - 1 do
    -- Celočíselný začátek dílku, ať hrany leží na mřížce dlaždic.
    local start = count == 1 and 0 or math.floor(i * (length - side) / (count - 1) + 0.5)
    centers[i + 1] = {
      x = rect.left + side / 2 + (width >= height and start or 0),
      y = rect.top + side / 2 + (width >= height and 0 or start),
    }
  end
  return side, centers
end

return M
