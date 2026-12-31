--- Příkazy vysílači: jednou za sekundu přečte dráty a požadavky na roboty z jeho okna a předá je dál.
local area = require("scripts.area")
local area_gui = require("scripts.area_gui")
local badges = require("scripts.badges")
local jobs = require("scripts.jobs")
local robots = require("scripts.robots")
local supply = require("scripts.supply")
local zones = require("scripts.zones")

local M = {}

-- Laditelné hodnoty: zóna se zpracuje jednou za STEP × SLOTS ticků, zóny jsou rozložené do SLOTS skupin
M.STEP = 6
local SLOTS = 10

local ROBOT_TYPES = { ["logistic-robot"] = true, ["construction-robot"] = true }

-- Jméno signálu → rozměr oblasti, který řídí
local AREA_SIGNALS = {}
for _, field in ipairs(area.FIELDS) do AREA_SIGNALS[area.signal_name(field)] = field end

-- Jméno signálu → druh práce, kterému dává prioritu
local JOB_SIGNALS = {}
for _, kind in ipairs(jobs.KINDS) do JOB_SIGNALS[jobs.signal_name(kind)] = kind end

--- Robot, kterého předmět postaví, nil = předmět není robot.
--- @param item_name string
--- @return string|nil
local function robot_of(item_name)
  local item = prototypes.item[item_name]
  local robot = item and item.place_result
  return robot and ROBOT_TYPES[robot.type] and robot.name or nil
end

--- Doplní požadavky na roboty nastavené v okně vysílače; signál pro stejný druh robota má přednost.
--- Hra podle nich shání roboty jen uvnitř Wi-Fi, z pole je musí přivést mod.
--- @param entity LuaEntity vysílač
--- @param wanted table<string, WifiWanted>
local function add_requests(entity, wanted)
  local sections = entity.get_logistic_sections()
  for _, section in pairs(sections and sections.sections or {}) do
    if section.active then
      for _, filter in pairs(section.filters) do
        local value = filter.value
        local robot = type(value) == "table" and value.name and robot_of(value.name)
        local count = robot and math.floor((filter.min or 0) * section.multiplier) or 0
        if count > 0 then
          local quality = value.quality or "normal"
          local key = robots.key(robot, quality)
          local entry = wanted[key]
          if not entry then
            wanted[key] = { name = robot, quality = quality, count = count }
          elseif not entry.signal then
            entry.count = entry.count + count
          end
        end
      end
    end
  end
end

--- Přečte požadavky ze signálů na červeném i zeleném drátu.
--- @param entity LuaEntity vysílač
--- @return table<string, WifiWanted> wanted počty robotů
--- @return table shape rozměry oblasti, jen ty řízené signálem
--- @return table<string, integer> priorities kladné priority stavění a bourání
local function read(entity)
  local wanted, shape, priorities = {}, {}, {}
  local ids = defines.wire_connector_id
  for _, entry in pairs(entity.get_signals(ids.circuit_red, ids.circuit_green) or {}) do
    local signal = entry.signal
    local field = signal.type == "virtual" and AREA_SIGNALS[signal.name]
    local kind = signal.type == "virtual" and JOB_SIGNALS[signal.name]
    if field then
      -- Stejný signál může přijít ve víc kvalitách, ty se sčítají.
      shape[field] = (shape[field] or 0) + entry.count
    elseif kind then
      priorities[kind] = (priorities[kind] or 0) + entry.count
    elseif entry.count > 0 and (signal.type == nil or signal.type == "item") then
      local robot = robot_of(signal.name)
      if robot then
        local quality = signal.quality or "normal"
        wanted[robots.key(robot, quality)] = { name = robot, quality = quality, count = entry.count, signal = true }
      end
    end
  end
  for kind, priority in pairs(priorities) do
    if priority <= 0 then priorities[kind] = nil end
  end
  return wanted, shape, priorities
end

--- Zpracuje skupinu zón, která je v tomto kroku na řadě.
--- @param tick integer
function M.on_step(tick)
  local slot = (tick / M.STEP) % SLOTS
  for unit_number, zone in pairs(storage.zones) do
    if unit_number % SLOTS == slot and zone.entity.valid then
      local wanted, shape, priorities = read(zone.entity)
      local signals_changed, area_changed = zones.set_area_signals(zone, shape)
      if signals_changed or area_changed then area_gui.on_signals(zone) end
      if area_changed then
        -- Síť se po výměně dílků teprve skládá; roboti a zásoby se spočítají až v dalším kole.
        badges.refresh_all()
      else
        add_requests(zone.entity, wanted)
        robots.update(zone, wanted)
        jobs.update(zone, priorities)
        supply.update(zone)
        area_gui.on_status(zone)
      end
    end
  end
end

return M
