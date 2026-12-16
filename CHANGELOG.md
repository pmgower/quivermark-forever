## 0.1.2

- New Pheubar Dusk look, shared by all Pheubar addons: near-black windows with a soft purple accent. Windows are now solid, so the game no longer shows through.
- A redrawn quiver icon for the minimap button.
- 49 more merchants checked in game now ship with Quivermark, so fewer vendors that sell no ammo show up in your list.

## 0.1.1

- Fixed: Quivermark sent Horde hunters to Burkrum in Ashenvale, who sells no ammo. The vendor lists it reads from QuestieDB are old and wrong for some Forever merchants.
- Quivermark now learns from the game: open any merchant and it records what ammo they really sell. A vendor seen selling no ammo is removed from your list.
- Vendors seen selling ammo in game get a check mark. Bowyers, gunsmiths, fletchers and general goods vendors nobody has checked yet are marked "likely". Other vendors, where the wrong listings cluster, are hidden until someone confirms them. The "Show unconfirmed" filter brings them back.

## 0.1.0

- First release: find the nearest vendor that sells your arrows or shots, and set a waypoint to it in one click.
- A window with three tabs (Nearest, Find ammo, All vendors), search, and filters for arrows or shots, best ammo for your level, and the other faction's vendors.
- Minimap button, and `/qm` to open the window (`/qm <text>` opens it with a search).
- Waypoints use TomTom when it's installed, otherwise the game's own map pin.
