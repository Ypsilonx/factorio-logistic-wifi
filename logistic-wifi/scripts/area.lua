--- Tvar Wi-Fi oblasti: výpočet obdélníku a jeho pokrytí čtvercovými dílky.
--- Engine umí jen čtvercovou oblast roboportu, obdélník proto skládají neviditelné dílky (viz prototypes/area_cell.lua).
--- Čistá logika bez API hry (jednotkové testy v tests/unit/test_area.lua).
local M = {}

M.CELL_PREFIX = "logistic-wifi-cell-"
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

--- Je to jméno neviditelného dílku?
--- @param name string
--- @return boolean
function M.is_cell(name) return string.sub(name, 1, #M.CELL_PREFIX) == M.CELL_PREFIX end

return M
