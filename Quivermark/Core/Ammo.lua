-- Ammo: the arrows and shots a hunter buys, and which of them fits a hunter.
-- Pure Lua, no WoW API.
local _, ns = ...
ns = ns or {}
local Ammo = {}
ns.Ammo = Ammo

Ammo.ARROW, Ammo.SHOT = "arrow", "shot"

-- Item class 6 is Projectile; its subclasses 2 and 3 are Arrow and Bullet.
Ammo.PROJECTILE_CLASS = 6
local KIND_BY_PROJECTILE = { [2] = Ammo.ARROW, [3] = Ammo.SHOT }

-- Ranged weapon subclasses (class 2): bows and crossbows fire arrows, guns fire shots.
local KIND_BY_WEAPON = { [2] = Ammo.ARROW, [18] = Ammo.ARROW, [3] = Ammo.SHOT }

function Ammo.KindOfProjectile(subClass)
  return KIND_BY_PROJECTILE[subClass]
end

-- nil for anything that takes no ammo (a thrown weapon, a wand, nothing equipped).
function Ammo.KindForWeapon(subClass)
  return KIND_BY_WEAPON[subClass]
end

-- An ammo item: { id, name, kind, level }, where level is the level needed to use it.
function Ammo.New(id, name, kind, level)
  return { id = id, name = name, kind = kind, level = level or 1 }
end

local function better(a, b)
  if a.level ~= b.level then
    return a.level > b.level
  end
  return a.id < b.id
end

-- The ammo of this kind a hunter of this level can use, best first.
function Ammo.Usable(catalog, kind, level)
  local list = {}
  for _, a in ipairs(catalog) do
    if a.kind == kind and a.level <= level then
      list[#list + 1] = a
    end
  end
  table.sort(list, better)
  return list
end

-- The highest-level ammo of this kind a hunter of this level can use, or nil.
function Ammo.Best(catalog, kind, level)
  return Ammo.Usable(catalog, kind, level)[1]
end

-- Ammo whose name contains the text, ignoring case.
function Ammo.Named(catalog, text)
  local want = text:lower()
  local list = {}
  for _, a in ipairs(catalog) do
    if a.name:lower():find(want, 1, true) then
      list[#list + 1] = a
    end
  end
  table.sort(list, better)
  return list
end
