# Glossary

| Term | Meaning |
| --- | --- |
| Ammo | An arrow or shot a vendor sells: item id, name, kind (arrow or shot), and the level needed to use it. |
| Kind | Arrow (bows, crossbows) or shot (guns). Set by the equipped ranged weapon. |
| Best ammo | The highest-level ammo of your kind that you are high enough level to use. |
| Vendor | An NPC that sells ammo: name, title, who it trades with (A, H or AH), its spawns, and what it sells. |
| Sighting | What a merchant was seen selling in game: the ammo it sells, or none. Shipped in `Data/Seen.lua` or recorded when you open a merchant. Wins over QuestieDB. |
| Confirmed | A vendor with a sighting that shows it sells ammo. Vendors seen selling none are dropped; the rest are unconfirmed. |
| Spawn | Where a vendor stands: zone (area ID) and x, y on that zone's map (0 to 100). |
| Place | A point in the world in yards on one continent (instance), for measuring distance. |
| Nearest | Vendors that trade with your faction and sell the ammo, each at its closest spawn, by distance. Other continents and unknown places come last. |
