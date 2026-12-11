local ns = {}
for _, f in ipairs({ "Ammo", "Vendors", "Finder", "View" }) do
  loadfile("Quivermark/Core/" .. f .. ".lua")("Quivermark", ns)
end
local Ammo, Vendors, View = ns.Ammo, ns.Vendors, ns.View

local rough, razor, solid =
  Ammo.New(2512, "Rough Arrow", "arrow", 1),
  Ammo.New(3030, "Razor Arrow", "arrow", 25),
  Ammo.New(3033, "Solid Shot", "shot", 25)

local function vendor(name, access, x, zone, sells)
  local set = {}
  for _, a in ipairs(sells) do
    set[a.id] = true
  end
  return Vendors.New(#name, name, "Fletcher", access, { { zone = zone, x = x, y = 0 } }, set)
end

local ZONES = { [1] = "Redridge Mountains", [2] = "Duskwood" }
local ctx = {
  catalog = { rough, razor, solid },
  vendors = {
    vendor("Kimberly", "A", 10, 1, { rough, razor }),
    vendor("Avette", "A", 500, 2, { razor }),
    vendor("Uthok", "H", 5, 1, { razor, solid }),
    vendor("Thurman", "AH", 300, 2, { rough, solid }),
  },
  faction = "Alliance",
  level = 28,
  here = { world = 0, x = 0, y = 0 },
  locate = function(s)
    return { world = 0, x = s.x, y = s.y }
  end,
  zoneName = function(s)
    return ZONES[s.zone]
  end,
}

local function names(list)
  local out = {}
  for i, r in ipairs(list) do
    out[i] = r.vendor.name
  end
  return out
end

describe("View", function()
  it("shows the nearest friendly vendors for your best ammo", function()
    local list, label = View.Nearest(ctx, { kind = "arrow", best = true, text = "" })
    assert.are.equal("Razor Arrow", label)
    assert.are.same({ "Kimberly", "Avette" }, names(list))
  end)

  it("widens to any usable ammo, and to the other faction when asked", function()
    local list = View.Nearest(ctx, { kind = "arrow", best = false, other = true, text = "" })
    assert.are.same({ "Uthok", "Kimberly", "Thurman", "Avette" }, names(list))
    assert.is_true(list[1].hostile)
    assert.is_nil(list[2].hostile)
  end)

  it("looks for one chosen ammo", function()
    local list, label = View.Nearest(ctx, { kind = "arrow", best = true, item = 3033, text = "" })
    assert.are.equal("Solid Shot", label)
    assert.are.same({ "Thurman" }, names(list))
  end)

  it("filters by vendor, zone or ammo name", function()
    assert.are.same({ "Avette" }, names(View.Nearest(ctx, { kind = "arrow", best = true, text = "dusk" })))
    assert.are.same(
      { "Kimberly", "Thurman" },
      names(View.Nearest(ctx, { kind = "arrow", best = false, text = "rough" }))
    )
  end)

  it("lists ammo by level with friendly sellers and the nearest", function()
    local rows = View.Ammo(ctx, { text = "" })
    assert.are.equal("Rough Arrow", rows[1].ammo.name)
    local razorRow = rows[2].ammo == razor and rows[2] or rows[3]
    assert.are.equal(2, razorRow.sellers)
    assert.are.equal("Kimberly", razorRow.nearest.vendor.name)
    assert.are.equal(1, #View.Ammo(ctx, { text = "solid" }))
  end)

  it("lists every vendor of your kind by zone", function()
    assert.are.same({ "Avette", "Thurman", "Kimberly" }, names(View.All(ctx, { kind = "arrow", text = "" })))
  end)

  it("hides vendors whose title isn't an ammo trade until asked, unless confirmed", function()
    local armorer = vendor("Burkrum", "A", 1, 1, { razor })
    armorer.title = "Heavy Armor Merchant"
    table.insert(ctx.vendors, armorer)
    local hidden = names(View.Nearest(ctx, { kind = "arrow", best = true, text = "" }))
    local shown = names(View.Nearest(ctx, { kind = "arrow", best = true, showUnconfirmed = true, text = "" }))
    armorer.confirmed = true
    local confirmed = names(View.Nearest(ctx, { kind = "arrow", best = true, text = "" }))
    table.remove(ctx.vendors)
    assert.are.same({ "Kimberly", "Avette" }, hidden)
    assert.are.same({ "Burkrum", "Kimberly", "Avette" }, shown)
    assert.are.same({ "Burkrum", "Kimberly", "Avette" }, confirmed)
  end)

  it("lists what a vendor sells, lowest level first", function()
    local sells = View.Sells(ctx, ctx.vendors[1])
    assert.are.same({ "Rough Arrow", "Razor Arrow" }, { sells[1].name, sells[2].name })
  end)
end)
