-- Seen: merchants checked in game on Forever, shipped so every player gets
-- them. Each entry is our own observation, never copied from another database.
-- items is the set of ammo item ids the merchant sells; empty means none.
-- Players' own sightings (QuivermarkDB.seen) are newer and win over these.
local _, ns = ...
ns.Seen = {
  -- Burkrum, Heavy Armor Merchant, Ashenvale 73.5, 60.3 (Splintertree Post).
  -- QuestieDB lists seven kinds of ammo; he sells only armor and shields.
  [6028] = { items = {}, at = "2026-12-11", name = "Burkrum" },
}
