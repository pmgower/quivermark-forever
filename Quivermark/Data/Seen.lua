-- Seen: merchants checked in game on Forever, shipped so every player gets
-- them. Each entry is our own observation, never copied from another database.
-- items is the set of ammo item ids the merchant sells; empty means none.
-- Players' own sightings (QuivermarkDB.seen) are newer and win over these.
local _, ns = ...
ns.Seen = {
  [3313] = {
    items = {
      [2512] = true,
      [2515] = true,
      [2516] = true,
      [2519] = true,
      [3030] = true,
      [3033] = true,
      [11284] = true,
      [11285] = true,
    },
    at = "2026-12-11",
    name = "Trak'gen",
  },
  [3348] = { items = {}, at = "2026-12-11", name = "Kor'geld" },
  [3358] = { items = {}, at = "2026-12-11", name = "Gorina" },
  [3367] = { items = {}, at = "2026-12-11", name = "Felika" },
  [3410] = {
    items = { [2512] = true, [2515] = true, [3030] = true, [11285] = true },
    at = "2026-12-11",
    name = "Jin'sora",
  },
  [3497] = { items = {}, at = "2026-12-11", name = "Kilxx" },
  [4775] = { items = {}, at = "2026-12-11", name = "Felicia Doan" },
  [5817] = { items = {}, at = "2026-12-11", name = "Shimra" },
  -- Burkrum, Heavy Armor Merchant, Ashenvale 73.5, 60.3 (Splintertree Post).
  -- QuestieDB lists seven kinds of ammo; he sells only armor and shields.
  [6028] = { items = {}, at = "2026-12-11", name = "Burkrum" },
}
