-- Commands: /qm (or /quivermark) lists the nearest ammo vendors and sets a
-- waypoint to the closest. /qm 2 sets one to the second, and so on.
local _, ns = ...
local Commands = {}
ns.Commands = Commands

local SHOWN = 3
local last = {}

local function waypoint(r)
  local ok = ns.Waypoints.Set(ns.Game.MapOf(r.spawn), r.spawn.x, r.spawn.y, r.vendor.name)
  if ok then
    ns.Game.Print("Waypoint set to " .. r.vendor.name .. ".")
  else
    ns.Game.Print("Couldn't set a waypoint to " .. r.vendor.name .. " (" .. ns.Format.Coords(r.spawn) .. ").")
  end
end

function Commands.Run(msg)
  local text = (msg or ""):match("^%s*(.-)%s*$"):lower()
  local pick = tonumber(text)
  if pick then
    local r = last[pick]
    if r then
      waypoint(r)
    else
      ns.Game.Print("Type /qm first, then /qm 1 to " .. SHOWN .. " to pick a vendor.")
    end
    return
  end
  local catalog = ns.App.Data()
  if not catalog then
    ns.Game.Print("Needs QuestieDB for vendor data. It comes with Questie.")
    return
  end
  local shooter = ns.Game.Shooter()
  local items, label = ns.Request.Items(catalog, shooter, text)
  if not items then
    ns.Game.Print(label)
    return
  end
  last = ns.App.Find(items, shooter.faction)
  if #last == 0 then
    ns.Game.Print("No " .. shooter.faction .. " vendor sells " .. label .. ".")
    return
  end
  ns.Game.Print("Nearest vendors for " .. label .. ":")
  for i = 1, math.min(SHOWN, #last) do
    ns.Game.Print(ns.Format.Line(i, last[i], ns.Game.ZoneName(last[i].spawn)))
  end
  waypoint(last[1])
end

SLASH_QUIVERMARK1, SLASH_QUIVERMARK2 = "/qm", "/quivermark"
SlashCmdList.QUIVERMARK = Commands.Run
