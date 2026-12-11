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

-- How far to trust that a vendor sells what it's listed for:
--   "confirmed": someone saw it selling that ammo in game (see Sightings).
--   "likely": never seen, but its title says it trades in bows, guns, arrows or
--     general goods, the merchants who have always stocked ammo.
--   "unconfirmed": never seen, and its title says something else. QuestieDB's
--     wrong entries cluster here (Burkrum, a Heavy Armor Merchant), so these
--     are hidden unless asked for.
Vendors.CONFIRMED, Vendors.LIKELY, Vendors.UNCONFIRMED = "confirmed", "likely", "unconfirmed"

local LIKELY_WORDS =
  { "bow", "gun", "fletch", "arrow", "ammo", "ammunition", "general goods", "general supplies" }

function Vendors.Trust(vendor)
  if vendor.confirmed then
    return Vendors.CONFIRMED
  end
  local title = (vendor.title or ""):lower()
  for _, word in ipairs(LIKELY_WORDS) do
    if title:find(word, 1, true) then
      return Vendors.LIKELY
    end
  end
  return Vendors.UNCONFIRMED
end
