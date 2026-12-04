local ns = {}
for _, f in ipairs({ "Ammo", "Vendors", "Finder", "Format", "Request" }) do
  loadfile("Quivermark/Core/" .. f .. ".lua")("Quivermark", ns)
end
local Ammo, Vendors, Finder, Format, Request = ns.Ammo, ns.Vendors, ns.Finder, ns.Format, ns.Request

local razor = Ammo.New(3030, "Razor Arrow", "arrow", 25)
local catalog = { Ammo.New(2512, "Rough Arrow", "arrow", 1), razor, Ammo.New(3033, "Solid Shot", "shot", 25) }

-- Places are given straight in yards: zone 1 is one continent, zone 2 another, zone 3 unknown.
local function locate(spawn)
  if spawn.zone == 3 then
    return nil
  end
  return { world = spawn.zone, x = spawn.x, y = spawn.y }
end

local function vendor(id, name, access, spawns, sells)
  local set = {}
  for _, i in ipairs(sells) do
    set[i] = true
  end
  return Vendors.New(id, name, "Fletcher", access, spawns, set)
end

local vendors = {
  vendor(1, "Far", "A", { { zone = 1, x = 900, y = 0 } }, { 3030 }),
  vendor(2, "Near", "AH", { { zone = 1, x = 30, y = 40 } }, { 2512, 3030 }),
  vendor(3, "Horde only", "H", { { zone = 1, x = 1, y = 1 } }, { 3030 }),
  vendor(4, "Overseas", "A", { { zone = 2, x = 0, y = 0 } }, { 3030 }),
  vendor(5, "Unmapped", "A", { { zone = 3, x = 0, y = 0 } }, { 3030 }),
  vendor(6, "Shots only", "A", { { zone = 1, x = 2, y = 2 } }, { 3033 }),
  vendor(7, "Two posts", "A", { { zone = 1, x = 800, y = 0 }, { zone = 1, x = 100, y = 0 } }, { 3030 }),
}

describe("Finder", function()
  local here = { world = 1, x = 0, y = 0 }

  it("ranks friendly vendors that sell the ammo, nearest first, unknown last", function()
    local r = Finder.Nearest({
      vendors = vendors,
      faction = "Alliance",
      items = { razor },
      here = here,
      locate = locate,
    })
    local names = {}
    for i, x in ipairs(r) do
      names[i] = x.vendor.name
    end
    assert.are.same({ "Near", "Two posts", "Far", "Overseas", "Unmapped" }, names)
    assert.are.equal(50, r[1].distance)
    assert.are.equal(math.huge, r[4].distance)
    assert.is_nil(r[5].distance)
  end)

  it("uses a vendor's closest spawn", function()
    local r = Finder.Nearest({
      vendors = vendors,
      faction = "Alliance",
      items = { razor },
      here = here,
      locate = locate,
    })
    assert.are.equal(100, r[2].spawn.x)
  end)

  it("keeps hostile vendors out", function()
    local r = Finder.Nearest({
      vendors = vendors,
      faction = "Horde",
      items = { razor },
      here = here,
      locate = locate,
    })
    assert.are.equal("Horde only", r[1].vendor.name)
    for _, x in ipairs(r) do
      assert.truthy(x.vendor.access:find("H"))
    end
  end)

  it("knows nothing of distance when you are nowhere on the map", function()
    local r = Finder.Nearest({
      vendors = vendors,
      faction = "Alliance",
      items = { razor },
      here = nil,
      locate = locate,
    })
    assert.is_nil(r[1].distance)
  end)
end)

describe("Request", function()
  it("asks for the best ammo for your weapon and level by default", function()
    local items, label = Request.Items(catalog, { level = 28, kind = "arrow" }, "")
    assert.are.same({ razor }, items)
    assert.are.equal("Razor Arrow", label)
  end)

  it("looks for any usable ammo of your kind on 'all'", function()
    local items = Request.Items(catalog, { level = 28, kind = "arrow" }, "all")
    assert.are.equal(2, #items)
  end)

  it("looks up ammo by name, even without a ranged weapon", function()
    local items = Request.Items(catalog, { level = 5 }, "solid")
    assert.are.equal("Solid Shot", items[1].name)
  end)

  it("explains what to do without a ranged weapon or a matching name", function()
    assert.is_nil((Request.Items(catalog, { level = 5 }, "")))
    local _, msg = Request.Items(catalog, { level = 5, kind = "arrow" }, "pebble")
    assert.truthy(msg:find("pebble", 1, true))
  end)
end)

describe("Format", function()
  it("writes distances in rounded yards", function()
    assert.are.equal("100 yd", Format.Distance(98))
    assert.are.equal("1,960 yd", Format.Distance(1957))
    assert.are.equal("another continent", Format.Distance(math.huge))
    assert.are.equal("distance unknown", Format.Distance(nil))
  end)

  it("writes a result as one chat line", function()
    local r = { vendor = vendors[2], spawn = { zone = 1, x = 22, y = 45.5 }, distance = 98 }
    assert.are.equal(
      "1. Near (Fletcher), Redridge Mountains 22.0, 45.5: 100 yd",
      Format.Line(1, r, "Redridge Mountains")
    )
  end)
end)
