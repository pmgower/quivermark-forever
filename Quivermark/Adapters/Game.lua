-- Game: what the WoW API says about the player and the map, in Core's terms.
local _, ns = ...
local Game = {}
ns.Game = Game

local RANGED_SLOT = 18
local WEAPON_CLASS = 2

local function hbd()
  return LibStub and LibStub("HereBeDragons-2.0", true)
end

-- The ammo kind the equipped ranged weapon fires, or nil.
local function weaponKind()
  local id = GetInventoryItemID("player", RANGED_SLOT)
  if not id then
    return nil
  end
  local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(id)
  if classID ~= WEAPON_CLASS then
    return nil
  end
  return ns.Ammo.KindForWeapon(subClassID)
end

-- { faction = "Alliance"|"Horde", level, kind = "arrow"|"shot"|nil }
function Game.Shooter()
  return { faction = UnitFactionGroup("player"), level = UnitLevel("player") or 1, kind = weaponKind() }
end

-- Where the player is, as a place in the world, or nil (e.g. in an instance).
function Game.Here()
  local lib = hbd()
  if not lib then
    return nil
  end
  local x, y, world = lib:GetPlayerWorldPosition()
  if not x then
    return nil
  end
  return { world = world, x = x, y = y }
end

-- Where a vendor spawn is, as a place in the world, or nil if the zone is unknown.
function Game.Locate(spawn)
  local map, lib = ns.Zones[spawn.zone], hbd()
  if not (map and lib) then
    return nil
  end
  local x, y, world = lib:GetWorldCoordinatesFromZone(spawn.x / 100, spawn.y / 100, map)
  if not x then
    return nil
  end
  return { world = world, x = x, y = y }
end

function Game.MapOf(spawn)
  return ns.Zones[spawn.zone]
end

function Game.ZoneName(spawn)
  local map = ns.Zones[spawn.zone]
  local info = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
  return info and info.name or ("zone " .. tostring(spawn.zone))
end

function Game.Print(text)
  DEFAULT_CHAT_FRAME:AddMessage("|cff9fd0ffQuivermark|r: " .. text)
end
