-- App: loads the saved settings, holds the vendor data once read, and
-- starts the window and minimap button.
local addonName, ns = ...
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
