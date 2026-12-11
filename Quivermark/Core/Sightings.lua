-- Sightings: what merchants were seen selling in game. Pure Lua.
--
-- The game is the only source Quivermark trusts. QuestieDB's vendor lists come
-- from old 1.12 server tables, and Forever has changed what merchants sell:
-- Burkrum in Ashenvale is listed with seven kinds of ammo and sells only armor.
-- So a vendor someone has seen in game wins over what QuestieDB says.
--
-- A sighting is { items = set of ammo item ids, at = when, name = merchant's name }. An empty set means
-- the merchant was seen and sells no ammo, so Quivermark never sends anyone there.
local _, ns = ...
ns = ns or {}
local Sightings = {}
ns.Sightings = Sightings

local function isSighting(s)
  return type(s) == "table" and type(s.items) == "table"
end

-- Records a full read of a merchant's wares: the list of ammo item ids it sells
-- (empty when it sells none). Returns the sighting it replaced, if any.
function Sightings.Record(seen, npcId, wares, at, name)
  local items = {}
  for _, id in ipairs(wares) do
    items[id] = true
  end
  local before = seen[npcId]
  seen[npcId] = { items = items, at = at, name = name }
  return isSighting(before) and before or nil
end

-- The sighting for a merchant: your own if you have one (newer), else the shipped one.
function Sightings.Lookup(shipped, mine, npcId)
  if isSighting(mine and mine[npcId]) then
    return mine[npcId]
  end
  if isSighting(shipped and shipped[npcId]) then
    return shipped[npcId]
  end
  return nil
end

function Sightings.SellsAmmo(sighting)
  return next(sighting.items) ~= nil
end

-- QuestieDB's vendors corrected by what was seen in game, as new vendor tables
-- (the originals are left alone). Seen with no ammo: dropped. Seen with ammo:
-- sells exactly what was seen, and confirmed. Never seen: kept, unconfirmed.
function Sightings.Apply(vendors, shipped, mine)
  local out = {}
  for _, v in ipairs(vendors) do
    local s = Sightings.Lookup(shipped, mine, v.id)
    if not s then
      local copy = ns.Vendors.New(v.id, v.name, v.title, v.access, v.spawns, v.sells)
      out[#out + 1] = copy
    elseif Sightings.SellsAmmo(s) then
      local copy = ns.Vendors.New(v.id, v.name, v.title, v.access, v.spawns, s.items)
      copy.confirmed = true
      out[#out + 1] = copy
    end
  end
  return out
end
