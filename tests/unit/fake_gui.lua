---@diagnostic disable: undefined-global
--- Napodobenina LuaGuiElement pro testy oken.
local A = require("assert")

--- Vlastnosti a metody LuaGuiElement, které okna používají; prvek se tak jmenovat nesmí.
local RESERVED = { add = true, destroy = true, style = true, text = true, caption = true, enabled = true, visible = true, parent = true, name = true, type = true, state = true, focus = true, select_all = true, force_auto_center = true }

--- Vytvoří napodobeninu prvku GUI; čtení neznámé vlastnosti je chyba jako ve hře.
local function element(spec, parent)
  local self = { type = spec.type, name = spec.name or "", text = spec.text or "", caption = spec.caption or "", enabled = true, visible = true, parent = parent, style = {} }
  local children = {}
  function self.add(child_spec)
    A.truthy(not RESERVED[child_spec.name], "jméno prvku " .. tostring(child_spec.name))
    local child = element(child_spec, self)
    if child_spec.name then
      A.truthy(not children[child_spec.name], "duplicitní prvek " .. child_spec.name)
      children[child_spec.name] = child
    end
    return child
  end
  function self.destroy() parent.forget(self.name) end
  function self.focus() end
  function self.select_all() end
  function self.force_auto_center() end
  function self.forget(name) children[name] = nil end
  return setmetatable(self, { __index = function(_, key)
    if children[key] then return children[key] end
    if parent and not string.find(key, "^lw_") then error("neznámá vlastnost prvku: " .. tostring(key)) end
  end })
end


return { element = element }
