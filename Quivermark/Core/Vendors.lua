-- Vendors: the NPCs that sell ammo, where they stand, and who may buy from them.
-- Pure Lua, no WoW API.
local _, ns = ...
ns = ns or {}
local Vendors = {}
ns.Vendors = Vendors

-- A vendor: { id, name, title, access, spawns, sells, confirmed }.
-- access is "A", "H" or "AH" (the player factions it trades with), or nil for neither.
-- spawns is a list of { zone = areaId, x = 0-100, y = 0-100 }; sells is a set of item ids.
-- confirmed is true once someone has seen it selling that ammo in game (see Sightings).
function Vendors.New(id, name, title, access, spawns, sells)
  return { id = id, name = name, title = title, access = access, spawns = spawns or {}, sells = sells or {} }
end

local CODE = { Alliance = "A", Horde = "H" }

function Vendors.TradesWith(vendor, faction)
  local code = CODE[faction]
  return code ~= nil and vendor.access ~= nil and vendor.access:find(code, 1, true) ~= nil
end

-- True when the vendor sells any of the items (a list of ammo).
function Vendors.SellsAny(vendor, items)
  for _, a in ipairs(items) do
    if vendor.sells[a.id] then
      return true
    end
  end
  return false
end
