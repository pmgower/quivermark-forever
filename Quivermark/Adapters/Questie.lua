-- Questie: reads ammo and the vendors who sell it from QuestieDB, which ships
-- with Questie and holds Forever's NPC and item data. Read in place at run
-- time, never copied into this addon.
local _, ns = ...
local Questie = {}
ns.Questie = Questie

function Questie.Available()
  return type(ItemDB) == "table" and type(NpcDB) == "table" and type(ItemDB.GetAllIds) == "function"
end

-- QuestieDB keeps a spawn at -1, -1 when it is inside an instance; those can't be walked to.
local function spawnsOf(npc)
  local list = {}
  for zone, points in pairs(NpcDB.spawns(npc) or {}) do
    for _, p in ipairs(points) do
      if p[1] and p[2] and p[1] >= 0 and p[2] >= 0 then
        list[#list + 1] = { zone = zone, x = p[1], y = p[2] }
      end
    end
  end
  return list
end

-- Returns catalog (a list of ammo) and vendors (a list), or nil without QuestieDB.
-- Reads every item's class once, so call it on first use, not at login.
function Questie.Load()
  if not Questie.Available() then
    return nil
  end
  local catalog, vendors, byId = {}, {}, {}
  for _, id in ipairs(ItemDB.GetAllIds()) do
    if ItemDB.class(id) == ns.Ammo.PROJECTILE_CLASS then
      local kind = ns.Ammo.KindOfProjectile(ItemDB.subClass(id))
      local sellers = ItemDB.vendors(id)
      if kind and sellers and #sellers > 0 then
        catalog[#catalog + 1] =
          ns.Ammo.New(id, ItemDB.name(id) or ("item " .. id), kind, ItemDB.requiredLevel(id))
        for _, npc in ipairs(sellers) do
          local v = byId[npc]
          if not v then
            v = ns.Vendors.New(
              npc,
              NpcDB.name(npc) or ("NPC " .. npc),
              NpcDB.subName(npc),
              NpcDB.friendlyToFaction(npc),
              spawnsOf(npc)
            )
            byId[npc] = v
            vendors[#vendors + 1] = v
          end
          v.sells[id] = true
        end
      end
    end
  end
  return catalog, vendors
end
