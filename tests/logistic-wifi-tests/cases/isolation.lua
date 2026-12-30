--- Uzavřenost Wi-Fi: bedny sítě si vyměňují zboží jen mezi sebou, obyčejné bedny ve stejné oblasti obsluhuje pole.
local field = require("field")

--- Postaví poptávkovou bednu na dané zboží.
local function requester(ctx, x, y, item, count)
  local chest = field.build(ctx, "requester-chest", x, y)
  chest.get_requester_point().get_section(1).set_slot(1,
    { value = { type = "item", name = item, quality = "normal", comparator = "=" }, min = count })
  return chest
end

--- Zařadí bednu do sítě vysílače.
local function join(ctx, chest)
  remote.call("logistic-wifi", "set_channel", chest, remote.call("logistic-wifi", "get_channel", ctx.tx))
  return chest
end

return {
  {
    name = "zboží Wi-Fi zůstane ve Wi-Fi a obyčejné bedny v její oblasti obslouží pole",
    setup = function(ctx)
      field.scene(ctx, "lw-isolation")
      ctx.tx.insert({ name = "logistic-robot", count = 40 })
      -- Wi-Fi: nabídka 100 železa, poptávka 30 (jedna cesta robotů)
      ctx.wifi_source = join(ctx, field.build(ctx, "passive-provider-chest", 9.5, 3.5))
      ctx.wifi_source.insert({ name = "iron-plate", count = 100 })
      ctx.wifi_target = join(ctx, requester(ctx, 14.5, 3.5, "iron-plate", 30))
      -- Pole: chce železo, které má jen Wi-Fi, a měď, kterou má pole
      ctx.field_iron = requester(ctx, 10.5, 5.5, "iron-plate", 30)
      ctx.field_copper = requester(ctx, 14.5, 5.5, "copper-plate", 10)
      ctx.field_source = field.build(ctx, "passive-provider-chest", 9.5, 5.5)
      ctx.field_source.insert({ name = "copper-plate", count = 50 })
    end,
    steps = {
      { ticks = 100, limit = 2000, ready = function(ctx)
        return ctx.wifi_target.get_item_count("iron-plate") >= 30 and ctx.field_copper.get_item_count("copper-plate") >= 10
      end, run = function() end },
      { ticks = 400, run = function(ctx)
        local text = string.format("Wi-Fi cíl %d (30), Wi-Fi zdroj %d (70), pole železo %d (0), pole měď %d (10)",
          ctx.wifi_target.get_item_count("iron-plate"), ctx.wifi_source.get_item_count("iron-plate"),
          ctx.field_iron.get_item_count("iron-plate"), ctx.field_copper.get_item_count("copper-plate"))
        log("LW-ISOLATION " .. text)
        if text:gsub("(%d+) %((%d+)%)", function(got, want) return got == want and "" or "CHYBA" end):find("CHYBA") then error(text) end
      end },
    },
  },
}
