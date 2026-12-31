--- Prázdná hra pro prohlížení tipů (tools/ui-check/tips.sh); ukázky běží v okně tipů samy.
script.on_init(function()
  if remote.interfaces.freeplay then
    remote.call("freeplay", "set_skip_intro", true)
    remote.call("freeplay", "set_disable_crashsite", true)
  end
end)
script.on_nth_tick(90, function(event)
  if event.tick == 90 then log("UI PRIPRAVENO") end
end)
