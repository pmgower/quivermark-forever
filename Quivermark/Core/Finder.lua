-- Finder: ranks the vendors a hunter can buy their ammo from, nearest first.
-- Pure Lua. Where things are comes in through `locate`, which the adapter
-- builds from the game's map API, so this file never touches it.
local _, ns = ...
ns = ns or {}
local Finder = {}
ns.Finder = Finder

-- A place in the world: { world = instance id, x = yards, y = yards }.
-- Distance in yards; math.huge on another continent; nil if either is unknown.
function Finder.Distance(a, b)
  if not (a and b) then
    return nil
  end
  if a.world ~= b.world then
    return math.huge
  end
  local dx, dy = a.x - b.x, a.y - b.y
  return math.sqrt(dx * dx + dy * dy)
end

local function rank(d)
  return d or math.huge + 1 -- unknown sorts after other continents
end

local function before(a, b)
  local ra, rb = rank(a.distance), rank(b.distance)
  if ra ~= rb then
    return ra < rb
  end
  return a.vendor.name < b.vendor.name
end

-- query = { vendors, faction, items (list of ammo), here (a place or nil), locate (spawn -> place or nil) }.
-- Returns { vendor, spawn, distance } for each vendor that trades with the faction and
-- sells any of the items, at its closest spawn, nearest first.
function Finder.Nearest(query)
  local results = {}
  for _, v in ipairs(query.vendors) do
    if ns.Vendors.TradesWith(v, query.faction) and ns.Vendors.SellsAny(v, query.items) then
      local best
      for _, spawn in ipairs(v.spawns) do
        local r = { vendor = v, spawn = spawn, distance = Finder.Distance(query.here, query.locate(spawn)) }
        if not best or before(r, best) then
          best = r
        end
      end
      if best then
        results[#results + 1] = best
      end
    end
  end
  table.sort(results, before)
  return results
end
