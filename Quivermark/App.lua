-- App: loads the saved settings, holds the vendor data once read, and
-- starts the window and minimap button.
local addonName, ns = ...
local App = {}
ns.App = App

local catalog, listed

-- The ammo catalog and the vendors QuestieDB lists for it, read on first use.
-- nil without QuestieDB.
function App.QuestieVendors()
  if not catalog then
    catalog, listed = ns.Questie.Load()
  end
  return catalog, listed
end

-- The ammo catalog and its vendors, corrected by what was seen in game:
-- the shipped sightings and the player's own. nil without QuestieDB.
function App.Data()
  App.QuestieVendors()
  if not catalog then
    return nil
  end
  return catalog, ns.Sightings.Apply(listed, ns.Seen, ns.db and ns.db.seen)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(_, event, name)
  if event == "ADDON_LOADED" and name == addonName then
    QuivermarkDB = ns.Store.Ensure(QuivermarkDB)
    ns.db = QuivermarkDB
    ns.MainWindow.Init(ns.db)
    ns.MinimapButton.Init(ns.db)
  end
end)
