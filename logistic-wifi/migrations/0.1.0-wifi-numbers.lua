-- Uklidí okna s posuvníkem kanálu, která nahradila čísla u budov, ovladač s kalkulačkou a panel vysílače.
for _, player in pairs(game.players) do
  local flow = player.gui.left.mod_gui_frame_flow
  for _, name in pairs({ "logiNetChannelEditor", "logiNetChannelHover", "logiNetChannelChanger" }) do
    if flow and flow[name] then flow[name].destroy() end
  end
end
