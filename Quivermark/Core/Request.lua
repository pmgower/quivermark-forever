-- Request: turns what the player typed into the ammo to look for. Pure Lua.
local _, ns = ...
ns = ns or {}
local Request = {}
ns.Request = Request

local NO_WEAPON = "Equip a bow, crossbow or gun, or name the ammo: /qm razor arrow"

-- shooter = { level, kind }. text is what follows /qm, trimmed.
-- Returns items (a list of ammo) and a label for them, or nil and a message.
function Request.Items(catalog, shooter, text)
  text = text or ""
  if text == "" or text == "all" then
    if not shooter.kind then
      return nil, NO_WEAPON
    end
    local usable = ns.Ammo.Usable(catalog, shooter.kind, shooter.level)
    if #usable == 0 then
      return nil, "No vendor sells " .. shooter.kind .. "s you can use yet."
    end
    if text == "all" then
      return usable, "any " .. shooter.kind .. " you can use"
    end
    return { usable[1] }, usable[1].name
  end
  local named = ns.Ammo.Named(catalog, text)
  if #named == 0 then
    return nil, 'No vendor ammo is named "' .. text .. '".'
  end
  if #named == 1 then
    return named, named[1].name
  end
  local names = {}
  for i, a in ipairs(named) do
    names[i] = a.name
  end
  return named, table.concat(names, ", ")
end
