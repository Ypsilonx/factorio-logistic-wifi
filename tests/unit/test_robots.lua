---@diagnostic disable: undefined-global
--- Výpočet půjčování robotů. Chrání: stálí roboti se nevracejí, ztracení se nedopočítávají donekonečna
--- a dva vysílače jedné sítě se o roboty nepřetahují.
local A = require("assert")
local plan = require("scripts.robots").plan

--- Porovná výsledek plánu.
local function check(what, wanted, total, own, others, expected_own, expected_change)
  local new_own, change = plan(wanted, total, own, others)
  A.eq(new_own, expected_own, what .. " – půjčeno")
  A.eq(change, expected_change, what .. " – změna")
end

return {
  { "půjčení, vrácení, stálí a zničení roboti", function()
    check("prázdná zóna", 10, 0, 0, 0, 0, 10)
    check("hotovo", 10, 10, 10, 0, 10, 0)
    check("snížení", 4, 10, 10, 0, 10, -6)
    check("stálí se počítají", 10, 3, 0, 0, 0, 7)
    check("stálí se nevracejí", 0, 10, 7, 0, 7, -7)
    check("bez signálu a jen stálí", 0, 3, 0, 0, 0, 0)
    check("dva zničení", 10, 8, 10, 0, 8, 2)
  end },
  { "dva vysílače jedné sítě se ustálí", function()
    check("první", 10, 30, 10, 20, 10, 0)
    check("druhý", 20, 30, 20, 10, 20, 0)
  end },
}
