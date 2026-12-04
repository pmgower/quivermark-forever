-- Waypoints: a TomTom arrow if TomTom is installed, otherwise the game's own map pin.
local _, ns = ...
local Waypoints = {}
ns.Waypoints = Waypoints

local tomtomUID

-- map: UI map id; x, y: 0-100. Returns true when a waypoint was set.
function Waypoints.Set(map, x, y, title)
  if not (map and x and y) then
    return false
  end
  x, y = x / 100, y / 100
  if TomTom and TomTom.AddWaypoint then
    if tomtomUID and TomTom.RemoveWaypoint then
      pcall(TomTom.RemoveWaypoint, TomTom, tomtomUID)
    end
    tomtomUID = TomTom:AddWaypoint(map, x, y, { title = "Quivermark: " .. title, persistent = false })
    return true
  end
  if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x, y))
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
      C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    end
    return true
  end
  return false
end
