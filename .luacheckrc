-- Lua 5.1 plus only the WoW API the addon uses. A slice that reaches for a
-- new game API has to add it here, in plain sight.
std = "lua51"
max_line_length = 110
exclude_files = { ".luacheckrc", ".busted", "Quivermark/Libs/**" }
ignore = { "212" } -- unused arguments (event handlers often ignore some)

files["spec/**"] = { std = "+busted" }

-- Globals the addon creates.
globals = { "QuivermarkDB", "SLASH_QUIVERMARK1", "SLASH_QUIVERMARK2", "SlashCmdList" }

-- WoW API the adapters read. Core/ must not use any of these (scripts/check.sh).
read_globals = {
  "C_Item", "C_Map", "C_SuperTrack", "DEFAULT_CHAT_FRAME", "GetInventoryItemID", "LibStub",
  "UiMapPoint", "UnitFactionGroup", "UnitLevel",
  -- Merchant sightings
  "GetMerchantItemID", "GetMerchantNumItems", "UnitGUID", "UnitName", "strsplit", "time",
  -- Window and minimap button
  "CreateFrame", "GameTooltip", "GetCursorPosition", "IsMouseButtonDown", "IsShiftKeyDown", "UIParent",
  "UISpecialFrames",
  -- Other addons: QuestieDB's entity tables, and TomTom
  "ItemDB", "NpcDB", "TomTom",
}
