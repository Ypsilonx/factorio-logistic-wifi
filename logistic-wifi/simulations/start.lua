--- První Wi-Fi od postavení vysílače po plnou truhlu.
local sim = require("__logistic-wifi__/simulations/common")

return function()
  sim.start()
  local player = sim.player(0, 5)
  local port = sim.build("roboport", -9, 0)
  local source = sim.chest("passive-provider-chest", -9.5, 4.5, 0, "iron-plate", 200)
  local target = sim.chest("requester-chest", 9.5, 1.5, 0)
  local tx, note

  --- Požadavek truhly se objeví až s číslem Wi-Fi, jinak by ji mezitím naplnilo pole.
  local function request(count)
    local section = target.get_requester_point().get_section(1)
    if count == 0 then return section.clear_slot(1) end
    section.set_slot(1, { value = { type = "item", name = "iron-plate", quality = "normal", comparator = "=" }, min = count })
  end

  port.insert({ name = "logistic-robot", count = 12 })

  --- Vysílač, který hráč ukázky právě postavil.
  local function find_transmitter()
    tx = game.surfaces[1].find_entities_filtered({ name = "logistic-wifi-transmitter" })[1]
  end

  sim.loop({
    sim.wait(0.5, function()
      sim.say("start-1")
      player.cursor_stack.set_stack({ name = "logistic-wifi-transmitter", count = 1 })
    end),
    sim.move(3, 0, function() sim.press("build") end),
    sim.wait(1.5, function()
      find_transmitter()
      sim.api("renumber", tx, 1) -- v dalším kole by dostal vyšší číslo
      sim.api("set_area", tx, { width = 18, height = 8, shift_x = 1 })
      sim.show_area(tx)
      sim.say("start-2")
      note = sim.label({ "", "[item=logistic-robot] 5" }, 3, 2)
      local section = tx.get_logistic_sections().add_section()
      section.set_slot(1, { value = { type = "item", name = "logistic-robot", quality = "normal", comparator = "=" }, min = 5 })
    end),
    sim.wait(4, function()
      sim.say("start-3")
      sim.api("set_refill", tx, true)
    end),
    sim.wait(2.5, function()
      sim.say("start-4")
      sim.take_tool(player)
    end),
    sim.move(3, 0, function() sim.press("select-for-blueprint") end),
    sim.wait(0.7),
    sim.move(9.5, 1.5, function() sim.press("select-for-blueprint") end),
    sim.move(8.5, 4), -- výběr se uzavře až s dalším pohybem kurzoru
    sim.wait(0.5, function()
      sim.show_numbers({ tx, target })
      request(10)
      player.clear_cursor()
      sim.say("start-5")
    end),
    { condition = function(event, story) return target.get_item_count("iron-plate") >= 5 or story_elapsed(story, event, 20) end },
  }, function()
    sim.show_numbers({})
    note.destroy()
    sim.api("set_channel", target, 0)
    request(0)
    target.clear_items_inside()
    source.clear_items_inside()
    source.insert({ name = "iron-plate", count = 200 })
    for _, object in pairs(storage.areas[tx.unit_number]) do object.destroy() end
    storage.areas = {}
    tx.destroy({ raise_destroy = true })
  end)
end
