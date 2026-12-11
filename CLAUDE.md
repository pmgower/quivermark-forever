# Quivermark: Forever

WoW Forever addon: finds the nearest vendor that sells your arrows or shots, and sets a waypoint to it.
Domain terms are in CONTEXT.md.

## Facts the code can't show
- Game client: WoW Forever, `## Interface: 16001`. It is a modern client, not 1.12.
- Vendor data comes from QuestieDB (ships with Questie), read at run time through its `ItemDB`/`NpcDB`
  globals. Never copy QuestieDB data into this repo: its licence is GPLv3 with an "all rights reserved"
  caveat. `Data/Zones.lua` holds only Forever area ID to UI map ID facts; `Data/Seen.lua` holds only
  merchants we checked in game ourselves.
- QuestieDB's vendor lists are old 1.12 server data and are wrong for some Forever merchants (Burkrum
  in Ashenvale sells no ammo). What a merchant was seen selling in game always wins.
- Wowhead data must not be scraped (its terms forbid it) and is Classic, not Forever.
- Forever's realm name is empty; never key anything by realm.
- Verify Classic facts against Forever (in game, or the installed QuestieDB) before relying on them.

## How work is checked
- `scripts/check.sh` is the gate: luacheck, Core purity (no WoW globals in `Quivermark/Core`), StyLua,
  busted, TOC check, pinned library hashes. Hooks in `.claude/settings.json` run it; CI runs the same.

## Git
- Atomic commits whose message says why. One slice per PR. Rebase only, never merge commits.
- No AI attribution in commits or PRs.
- Releases: a `v*` tag runs the packager to CurseForge. Only Paul tags, from his PC.
- No GitHub activity during Paul's working hours unless he says so.
- Installs for in-game testing copy `Quivermark/` into
  `D:\Blizzard Games\World of Warcraft\_forever_\Interface\AddOns\`; new files need a game restart.
