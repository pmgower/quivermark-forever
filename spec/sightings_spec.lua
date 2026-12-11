local ns = {}
for _, f in ipairs({ "Ammo", "Vendors", "Sightings" }) do
  loadfile("Quivermark/Core/" .. f .. ".lua")("Quivermark", ns)
end
local Vendors, Sightings = ns.Vendors, ns.Sightings

local ROUGH, SHARP, LIGHT, RAZOR = 2512, 2515, 2516, 3030

-- How QuestieDB lists Burkrum (NPC 6028): seven kinds of ammo. In game on
-- Forever (2026-12-11) he sells only armor and shields.
local function burkrum()
  local sells = {}
  for _, id in ipairs({ 2512, 2515, 2516, 2519, 3030, 3033, 11285 }) do
    sells[id] = true
  end
  return Vendors.New(
    6028,
    "Burkrum",
    "Heavy Armor Merchant",
    "H",
    { { zone = 331, x = 73.54, y = 60.31 } },
    sells
  )
end

local function kimberly()
  return Vendors.New(789, "Kimberly Hiett", "Fletcher", "A", { { zone = 44, x = 22, y = 45.5 } }, {
    [ROUGH] = true,
    [RAZOR] = true,
  })
end

local function byId(list)
  local out = {}
  for _, v in ipairs(list) do
    out[v.id] = v
  end
  return out
end

describe("Sightings", function()
  it("ships Burkrum as selling no ammo", function()
    local data = {}
    loadfile("Quivermark/Data/Seen.lua")("Quivermark", data)
    local s = Sightings.Lookup(data.Seen, {}, 6028)
    assert.is_not_nil(s)
    assert.is_false(Sightings.SellsAmmo(s))
  end)

  it("drops a vendor seen selling no ammo, whatever QuestieDB says", function()
    local data = {}
    loadfile("Quivermark/Data/Seen.lua")("Quivermark", data)
    local list = byId(Sightings.Apply({ burkrum(), kimberly() }, data.Seen, {}))
    assert.is_nil(list[6028])
    assert.is_not_nil(list[789])
  end)

  it("keeps vendors nobody has seen, marked unconfirmed", function()
    local list = Sightings.Apply({ kimberly() }, {}, {})
    assert.are.equal(1, #list)
    assert.is_nil(list[1].confirmed)
    assert.are.same({ [ROUGH] = true, [RAZOR] = true }, list[1].sells)
  end)

  it("sells exactly what was seen, and is confirmed", function()
    local mine = {}
    Sightings.Record(mine, 789, { ROUGH, SHARP }, 100)
    local v = Sightings.Apply({ kimberly() }, {}, mine)[1]
    assert.is_true(v.confirmed)
    assert.are.same({ [ROUGH] = true, [SHARP] = true }, v.sells)
  end)

  it("leaves QuestieDB's vendors untouched", function()
    local k = kimberly()
    local mine = {}
    Sightings.Record(mine, 789, { LIGHT }, 100)
    Sightings.Apply({ k }, {}, mine)
    assert.are.same({ [ROUGH] = true, [RAZOR] = true }, k.sells)
    assert.is_nil(k.confirmed)
  end)

  it("prefers your own newer sighting over the shipped one", function()
    local shipped = { [6028] = { items = {}, at = "2026-12-11" } }
    local mine = {}
    Sightings.Record(mine, 6028, { ROUGH }, 200)
    local v = Sightings.Apply({ burkrum() }, shipped, mine)[1]
    assert.are.same({ [ROUGH] = true }, v.sells)
  end)

  it("ignores broken saved entries instead of erroring", function()
    local mine = { [789] = "junk", [6028] = { at = 5 } }
    local list = byId(Sightings.Apply({ burkrum(), kimberly() }, {}, mine))
    assert.is_not_nil(list[789])
    assert.is_not_nil(list[6028])
  end)

  it("returns the sighting a new record replaces", function()
    local mine = {}
    assert.is_nil(Sightings.Record(mine, 789, { ROUGH }, 1))
    assert.are.same({ items = { [ROUGH] = true }, at = 1 }, Sightings.Record(mine, 789, {}, 2))
  end)
end)

describe("Vendors.Trust", function()
  local function titled(title, confirmed)
    local v = Vendors.New(1, "x", title, "A", {}, {})
    v.confirmed = confirmed
    return v
  end

  it("trusts what was seen over any title", function()
    assert.are.equal("confirmed", Vendors.Trust(titled("Heavy Armor Merchant", true)))
  end)

  -- Real titles of QuestieDB's ammo vendors on Forever, as listed on 2026-12-11.
  it("calls ammo traders likely", function()
    for _, t in ipairs({
      "Bowyer",
      "Gunsmith",
      "Fletcher",
      "Bow Merchant",
      "Gun Merchant",
      "Guns and Ammo Merchant",
      "Bowyer & Fletching Goods",
      "Ammunition Vendor",
      "Weaponsmith & Gunsmith",
      "General Goods",
      "General Goods Vendor",
      "General Supplies",
      "Engineering & General Goods Supplier",
    }) do
      assert.are.equal("likely", Vendors.Trust(titled(t)), t)
    end
  end)

  it("calls everyone else unconfirmed", function()
    for _, t in ipairs({
      "Heavy Armor Merchant",
      "Weapon Merchant",
      "Innkeeper",
      "Quartermaster",
      "Camp Trader",
    }) do
      assert.are.equal("unconfirmed", Vendors.Trust(titled(t)), t)
    end
    assert.are.equal("unconfirmed", Vendors.Trust(titled(nil)))
  end)
end)
