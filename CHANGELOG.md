## 0.1.1

- Fixed: Quivermark sent Horde hunters to Burkrum in Ashenvale, who sells no ammo. The vendor lists it reads from QuestieDB are old and wrong for some Forever merchants.
- Quivermark now learns from the game: open any merchant and it records what ammo they really sell. A vendor seen selling no ammo is removed from your list.
- Only vendors seen selling ammo in game are shown, with a check mark. The vendor list starts short and grows as you and other players visit merchants. The "Show unconfirmed" filter brings back the rest, marked "unconfirmed".

## 0.1.0

- First release: find the nearest vendor that sells your arrows or shots, and set a waypoint to it in one click.
- A window with three tabs (Nearest, Find ammo, All vendors), search, and filters for arrows or shots, best ammo for your level, and the other faction's vendors.
- Minimap button, and `/qm` to open the window (`/qm <text>` opens it with a search).
- Waypoints use TomTom when it's installed, otherwise the game's own map pin.
