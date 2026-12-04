-- App: holds the vendor data once read, and answers "where's the nearest?".
local _, ns = ...
local App = {}
ns.App = App

local catalog, vendors

-- The ammo catalog and its vendors, read from QuestieDB on first use. nil without it.
function App.Data()
  if not catalog then
    catalog, vendors = ns.Questie.Load()
  end
  return catalog, vendors
end

-- Vendors that sell any of the items to this faction, nearest first.
function App.Find(items, faction)
  local _, list = App.Data()
  return ns.Finder.Nearest({
    vendors = list or {},
    faction = faction,
    items = items,
    here = ns.Game.Here(),
    locate = ns.Game.Locate,
  })
end
