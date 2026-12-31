--- Číslo vysílače: bedny i nabíječka se přečíslují s ním, cizí číslo ani nula projít nesmí.
local field = require("field")

--- Zkratka pro rozhraní modu.
local function call(name, ...) return remote.call("logistic-wifi", name, ...) end

return {
  {
    name = "vysílač změní číslo i svým bednám, nepustí obsazené číslo ani nulu a po ruční přestavbě se k bednám vrátí",
    setup = function(ctx)
      field.scene(ctx, "lw-numbers")
      ctx.other = field.build(ctx, "logistic-wifi-transmitter", 12, 8)
      ctx.charger = field.build(ctx, "logistic-wifi-charger", 14.5, 1.5)
      ctx.inside, ctx.far, ctx.foreign = field.build(ctx, "requester-chest", 14.5, 3.5), field.build(ctx, "requester-chest", 40.5, 0.5),
        field.build(ctx, "requester-chest", 15.5, 3.5)
      local number = call("get_channel", ctx.tx)
      for _, chest in pairs({ ctx.inside, ctx.far }) do call("set_channel", chest, number) end
      call("set_name", ctx.tx, "Zpracování oceli")
    end,
    steps = { { ticks = 5, run = function(ctx)
      local taken = call("get_channel", ctx.other)
      if call("renumber", ctx.tx, taken) ~= "taken" then error("prošlo obsazené číslo") end
      if call("renumber", ctx.tx, 0) ~= "invalid" then error("prošla nula") end
      local problem = call("renumber", ctx.tx, 29)
      if problem then error("volné číslo odmítnuto: " .. problem) end
    end }, { ticks = 70, run = function(ctx)
      if call("get_name", ctx.tx) ~= "Zpracování oceli" then error("jméno nepřežilo změnu čísla a uložení hry") end
      for name, want in pairs({ tx = 29, inside = 29, far = 29, charger = 29, foreign = 0 }) do
        local got = call("get_channel", ctx[name])
        if got ~= want then error(string.format("%s má číslo %d, čekáno %d", name, got, want)) end
      end
      if ctx.inside.logistic_network ~= ctx.tx.logistic_network then error("bedna není v síti vysílače") end
      if ctx.far.logistic_network then error("bedna mimo oblast má síť") end
      ctx.tx.destroy()
    end }, { ticks = 5, run = function(ctx)
      ctx.tx = field.build(ctx, "logistic-wifi-transmitter", 12, 0)
      if call("get_channel", ctx.tx) == 29 then error("test neměří nic, nový vysílač má staré číslo sám") end
      call("renumber", ctx.tx, 29)
    end }, { ticks = 5, run = function(ctx)
      if ctx.inside.logistic_network ~= ctx.tx.logistic_network then error("bedna se po přestavbě nepřipojila") end
    end } },
  },
}
