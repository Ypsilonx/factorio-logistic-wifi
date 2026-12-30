--- Zásobování zóny z pole přes vysílač: doručení, žádné zboží navíc a návrat zbytků po zrušení požadavku.
local field = require("field")

local START = 1000 -- železo v poli na začátku
local WANTED = 30  -- méně než 40 robotů pole, ať vše zvládne jedna cesta

--- Nastaví požadavek bedny zóny na železné desky.
local function request(ctx, count)
  ctx.chest.get_requester_point().get_section(1).set_slot(1,
    { value = { type = "item", name = "iron-plate", quality = "normal", comparator = "=" }, min = count })
end

--- Nastaví oblast vysílače.
local function call_area(tx, width, height) remote.call("logistic-wifi", "set_area", tx, { width = width, height = height }) end

--- Železo ve skrytých bednách vysílače.
local function inside(ctx)
  local count = 0
  for _, chest in pairs(ctx.surface.find_entities_filtered({ type = "logistic-container", position = ctx.tx.position, radius = 0.5 })) do
    count = count + chest.get_item_count("iron-plate")
  end
  return count
end

--- Železo, které právě nesou roboti.
local function carried(ctx)
  local count = 0
  for _, robot in pairs(ctx.surface.find_entities_filtered({ type = "logistic-robot" })) do count = count + robot.get_item_count("iron-plate") end
  return count
end

--- Železo v bednách pole.
local function in_field(ctx) return ctx.source.get_item_count("iron-plate") + ctx.storage.get_item_count("iron-plate") end

return {
  {
    name = "bedna zóny dostane přesně to, co chce, a zbytky se vrátí do pole",
    setup = function(ctx)
      field.scene(ctx, "lw-supply")
      -- Bez výzkumu nese robot po jednom kuse a dlaždici letí 20 ticků, proto jich je tolik.
      ctx.tx.insert({ name = "logistic-robot", count = 60 })
      ctx.source = field.build(ctx, "passive-provider-chest", 3.5, 3.5)
      ctx.source.insert({ name = "iron-plate", count = START })
      ctx.storage = field.build(ctx, "storage-chest", 3.5, 5.5)
      ctx.chest = field.build(ctx, "requester-chest", 14.5, 2.5)
      remote.call("logistic-wifi", "set_channel", ctx.chest, remote.call("logistic-wifi", "get_channel", ctx.tx))
      request(ctx, WANTED)
    end,
    steps = {
      -- Uzavřená Wi-Fi (výchozí stav) si z pole nic nevezme
      { ticks = 300, run = function(ctx)
        if in_field(ctx) ~= START then error("uzavřená Wi-Fi si vzala zboží z pole") end
        remote.call("logistic-wifi", "set_refill", ctx.tx, true)
      end },
      { ticks = 100, limit = 1500, ready = function(ctx) return ctx.chest.get_item_count("iron-plate") >= WANTED end,
        run = function() end },
      -- Rezerva, ve které by se projevilo zboží objednané navíc
      { ticks = 200, run = function(ctx)
        local got, hidden, rest = ctx.chest.get_item_count("iron-plate"), inside(ctx), in_field(ctx)
        if got ~= WANTED or hidden ~= 0 or rest ~= START - WANTED then
          error(string.format("v bedně %d (čekáno %d), ve vysílači %d (0), v poli %d (%d)", got, WANTED, hidden, rest, START - WANTED))
        end
        request(ctx, 400)
      end },
      -- Zrušení uprostřed dovozu
      { ticks = 10, limit = 800, ready = function(ctx) return in_field(ctx) < START - WANTED end, run = function(ctx)
        if in_field(ctx) >= START - WANTED then error("test neměří nic, dovoz se nerozběhl") end
        request(ctx, WANTED)
      end },
      { ticks = 70, limit = 1000, ready = function(ctx) return inside(ctx) == 0 and carried(ctx) == 0 end, run = function(ctx)
        local got, hidden, rest = ctx.chest.get_item_count("iron-plate"), inside(ctx), in_field(ctx)
        if hidden + carried(ctx) ~= 0 then error("ve vysílači zůstalo " .. hidden .. ", v letu " .. carried(ctx)) end
        if got + rest ~= START then error(string.format("zboží nesedí: bedna %d + pole %d", got, rest)) end
      end },
    },
  },
  {
    name = "nabíječka se připojí k zóně, ve které stojí, a zboží ze zbouraného vysílače zůstane na zemi",
    setup = function(ctx)
      field.scene(ctx, "lw-charger")
      call_area(ctx.tx, 10, 10)
      ctx.charger = field.build(ctx, "logistic-wifi-charger", 15.5, 2.5)
      ctx.outside = field.build(ctx, "logistic-wifi-charger", 5.5, 8.5)
    end,
    steps = { { ticks = 5, run = function(ctx)
      if ctx.charger.logistic_network ~= ctx.tx.logistic_network then error("nabíječka není v síti zóny") end
      if ctx.outside.force.name ~= "player" then error("nabíječka mimo oblast patří " .. ctx.outside.force.name) end
      for _, chest in pairs(ctx.surface.find_entities_filtered({ name = "logistic-wifi-store-outlet" })) do chest.insert({ name = "iron-plate", count = 7 }) end
      ctx.tx.destroy()
    end }, { ticks = 5, run = function(ctx)
      local ground = 0
      for _, item in pairs(ctx.surface.find_entities_filtered({ type = "item-entity" })) do ground = ground + item.stack.count end
      if ground ~= 7 then error("na zemi je " .. ground .. " kusů, čekáno 7") end
      if #ctx.surface.find_entities_filtered({ type = "logistic-container" }) ~= 0 then error("skryté bedny zůstaly") end
    end } },
  },
}
