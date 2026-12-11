-- Store: the shape of QuivermarkDB, the account-wide SavedVariables table.
-- Pure Lua: given whatever the game loaded (nil on first run), return a table
-- with every part the addon reads, keeping what is already there.
local _, ns = ...
ns = ns or {}
local Store = {}
ns.Store = Store

local function tbl(v)
  return type(v) == "table" and v or {}
end

function Store.Ensure(db)
  db = tbl(db)
  db.window = tbl(db.window)
  db.minimapIcon = tbl(db.minimapIcon)
  db.seen = tbl(db.seen) -- npc id -> sighting (see Sightings)
  return db
end
