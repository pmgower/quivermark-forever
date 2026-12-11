-- View: the rows each tab of the window shows. Pure Lua.
--
-- ctx = { catalog, vendors, faction, level, here, locate(spawn), zoneName(spawn) }
-- state = { kind = "arrow"|"shot", best = bool, item = ammo id or nil, other = bool, text = "",
--           showUnconfirmed = bool }
--   best: only the best ammo for your level (else any you can use); item: one chosen ammo
--   (set from the Find ammo tab); other: include the other faction's vendors; text: search box;
--   showUnconfirmed: also list vendors whose trust is "unconfirmed" (see Vendors.Trust).
local _, ns = ...
ns = ns or {}
local View = {}
ns.View = View

View.NEAREST, View.AMMO, View.ALL = "nearest", "ammo", "all"

local OTHER = { Alliance = "Horde", Horde = "Alliance" }

local function lower(s)
  return (s or ""):lower()
end

local function byId(catalog, id)
  for _, a in ipairs(catalog) do
    if a.id == id then
      return a
    end
  end
end

-- The ammo the Nearest and All tabs look for, and how to name it.
function View.Wanted(ctx, state)
  if state.item then
    local a = byId(ctx.catalog, state.item)
    if a then
      return { a }, a.name
    end
  end
  local usable = ns.Ammo.Usable(ctx.catalog, state.kind, ctx.level)
  if state.best then
    return { usable[1] }, usable[1] and usable[1].name or nil
  end
  return usable, "any " .. state.kind .. " you can use"
end

-- Text the search box matches against: vendor, title, zone and what it sells.
-- Without wares, only the vendor and where it stands.
local function haystack(ctx, r, wares)
  local v = r.vendor
  local parts = { v.name, v.title or "", ctx.zoneName(r.spawn) }
  for _, a in ipairs(wares and ctx.catalog or {}) do
    if v.sells[a.id] then
      parts[#parts + 1] = a.name
    end
  end
  return lower(table.concat(parts, " "))
end

local function matches(ctx, r, text, wares)
  return text == "" or haystack(ctx, r, wares):find(text, 1, true) ~= nil
end

local function trusted(vendors)
  local out = {}
  for _, v in ipairs(vendors) do
    if ns.Vendors.Trust(v) ~= ns.Vendors.UNCONFIRMED then
      out[#out + 1] = v
    end
  end
  return out
end

-- Vendors for the items, friendly ones plus (if asked) the other faction's.
local function find(ctx, state, items)
  local vendors = state.showUnconfirmed and ctx.vendors or trusted(ctx.vendors)
  local query = { vendors = vendors, items = items, here = ctx.here, locate = ctx.locate }
  query.faction = ctx.faction
  local list = ns.Finder.Nearest(query)
  if state.other and OTHER[ctx.faction] then
    query.faction = OTHER[ctx.faction]
    local seen = {}
    for _, r in ipairs(list) do
      seen[r.vendor] = true
    end
    for _, r in ipairs(ns.Finder.Nearest(query)) do
      if not seen[r.vendor] then
        r.hostile = true
        list[#list + 1] = r
      end
    end
  end
  return list
end

local function filter(ctx, list, text, wares)
  local out = {}
  for _, r in ipairs(list) do
    if matches(ctx, r, text, wares ~= false) then
      out[#out + 1] = r
    end
  end
  return out
end

local function sortByDistance(list)
  table.sort(list, function(a, b)
    local da, db = a.distance or math.huge + 1, b.distance or math.huge + 1
    if da ~= db then
      return da < db
    end
    return a.vendor.name < b.vendor.name
  end)
end

-- Nearest tab: vendors for the wanted ammo, nearest first.
function View.Nearest(ctx, state)
  local items, label = View.Wanted(ctx, state)
  if #items == 0 then
    return {}, nil
  end
  local list = filter(ctx, find(ctx, state, items), lower(state.text))
  sortByDistance(list)
  return list, label
end

-- Find ammo tab: each ammo of either kind, with its friendly sellers and the nearest one.
-- The search matches ammo names, or any of its sellers.
function View.Ammo(ctx, state)
  local text, rows = lower(state.text), {}
  local sorted = {}
  for _, a in ipairs(ctx.catalog) do
    sorted[#sorted + 1] = a
  end
  table.sort(sorted, function(a, b)
    if a.level ~= b.level then
      return a.level < b.level
    end
    return a.kind < b.kind
  end)
  for _, a in ipairs(sorted) do
    local sellers = find(ctx, state, { a })
    sortByDistance(sellers)
    local hit = text == ""
      or lower(a.name):find(text, 1, true) ~= nil
      or #filter(ctx, sellers, text, false) > 0
    if hit then
      rows[#rows + 1] = { ammo = a, sellers = #sellers, nearest = sellers[1], usable = a.level <= ctx.level }
    end
  end
  return rows
end

-- All vendors tab: everyone selling ammo of your kind, by zone then name.
function View.All(ctx, state)
  local items = {}
  for _, a in ipairs(ctx.catalog) do
    if a.kind == state.kind then
      items[#items + 1] = a
    end
  end
  local list = filter(ctx, find(ctx, state, items), lower(state.text))
  for _, r in ipairs(list) do
    r.zone = ctx.zoneName(r.spawn)
  end
  table.sort(list, function(a, b)
    if a.zone ~= b.zone then
      return a.zone < b.zone
    end
    return a.vendor.name < b.vendor.name
  end)
  return list
end

-- The ammo a vendor sells, lowest level first.
function View.Sells(ctx, vendor)
  local list = {}
  for _, a in ipairs(ctx.catalog) do
    if vendor.sells[a.id] then
      list[#list + 1] = a
    end
  end
  table.sort(list, function(a, b)
    if a.level ~= b.level then
      return a.level < b.level
    end
    return a.kind < b.kind
  end)
  return list
end
