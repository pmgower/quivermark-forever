local ns = {}
loadfile("Quivermark/Core/Ammo.lua")("Quivermark", ns)
local Ammo = ns.Ammo

local catalog = {
  Ammo.New(2512, "Rough Arrow", "arrow", 1),
  Ammo.New(2515, "Sharp Arrow", "arrow", 10),
  Ammo.New(3030, "Razor Arrow", "arrow", 25),
  Ammo.New(2516, "Light Shot", "shot", 1),
  Ammo.New(3033, "Solid Shot", "shot", 25),
}

describe("Ammo", function()
  it("knows bows and crossbows fire arrows and guns fire shots", function()
    assert.are.equal("arrow", Ammo.KindForWeapon(2))
    assert.are.equal("arrow", Ammo.KindForWeapon(18))
    assert.are.equal("shot", Ammo.KindForWeapon(3))
    assert.is_nil(Ammo.KindForWeapon(16)) -- thrown
  end)

  it("picks the best ammo of your kind you're high enough level for", function()
    assert.are.equal("Sharp Arrow", Ammo.Best(catalog, "arrow", 24).name)
    assert.are.equal("Razor Arrow", Ammo.Best(catalog, "arrow", 28).name)
    assert.are.equal("Light Shot", Ammo.Best(catalog, "shot", 5).name)
  end)

  it("finds ammo by part of its name, any case", function()
    local found = Ammo.Named(catalog, "SHOT")
    assert.are.same({ "Solid Shot", "Light Shot" }, { found[1].name, found[2].name })
  end)
end)
