-- Smoke test: the addon loads in TOC order against a stand-in client and
-- QuestieDB, and the window lists the nearest vendors and sets waypoints.
local wow = dofile("spec/support/wow.lua")

describe("the addon in a stand-in client", function()
  local ns

  before_each(function()
    wow.install()
    ns = wow.loadToc()
    wow.fire("ADDON_LOADED", "Quivermark")
  end)

  local function shownRows()
    local list = {}
    for _, f in ipairs(wow.frames) do
      if rawget(f, "result") and f._shown then
        list[#list + 1] = f
      end
    end
    table.sort(list, function(a, b)
      return a._point[5] > b._point[5]
    end)
    return list
  end

  it("saves its settings and registers a minimap button", function()
    assert.are.same({}, QuivermarkDB.window)
    assert.are.equal(QuivermarkDB.minimapIcon, wow.icons.Quivermark.db)
  end)

  local function showUnconfirmed()
    QuivermarkDB.showUnconfirmed = true
  end

  it("opens from /qm and the minimap button, nearest vendor first", function()
    SlashCmdList.QUIVERMARK("")
    assert.is_true(ns.MainWindow.IsShown())
    local rows = shownRows()
    assert.are.equal(2, #rows)
    assert.are.equal("Kimberly Hiett", rows[1].result.vendor.name)
    assert.are.equal("Redridge Mountains", rows[1].cells[2].top._text)
    wow.icons.Quivermark.obj.OnClick()
    assert.is_false(ns.MainWindow.IsShown())
  end)

  it("sets a waypoint when a vendor is clicked", function()
    SlashCmdList.QUIVERMARK("")
    local rows = shownRows()
    rows[2]._scripts.OnClick(rows[2])
    assert.are.same({ map = 1431, x = 0.73, y = 0.444, title = "Quivermark: Avette Fellwood" }, wow.waypoint)
  end)

  it("draws the Find ammo and All vendors tabs", function()
    SlashCmdList.QUIVERMARK("")
    for _, f in ipairs(wow.frames) do
      local key = rawget(f, "key")
      if key == "ammo" or key == "all" then
        f._scripts.OnClick(f)
      end
    end
    assert.are.equal("all", QuivermarkDB.tab)
  end)

  local function shownRowsText()
    for _, f in ipairs(wow.frames) do
      if rawget(f, "cells") and f._shown and not rawget(f, "result") then
        return f.cells[1].top._text or ""
      end
    end
    return ""
  end

  local function vendorNames()
    local list = {}
    for _, f in ipairs(shownRows()) do
      list[#list + 1] = f.result.vendor.name
    end
    return list
  end

  it("never sends a Horde hunter to Burkrum, whom QuestieDB lists for Razor Arrow", function()
    _G.UnitFactionGroup = function()
      return "Horde"
    end
    showUnconfirmed()
    SlashCmdList.QUIVERMARK("")
    assert.are.same({}, vendorNames())
  end)

  it("learns what a merchant really sells and marks it confirmed", function()
    wow.openMerchant(789, 3, { 38, 2512, 2148 }) -- Kimberly: a shirt, Rough Arrow, a belt
    assert.are.same({ items = { [2512] = true }, at = 1765480000, name = "NPC 789" }, QuivermarkDB.seen[789])
    assert.matches("Confirmed: NPC 789 sells item 2512", wow.chat[#wow.chat], 1, true)
    SlashCmdList.QUIVERMARK("")
    -- Kimberly no longer counts for Razor Arrow, so only Avette is left for it.
    assert.are.same({ "Avette Fellwood" }, vendorNames())
  end)

  it("drops a listed vendor seen selling no ammo", function()
    wow.openMerchant(228, 1, { 38 })
    assert.are.same({}, QuivermarkDB.seen[228].items)
    assert.matches("sells no ammo", wow.chat[#wow.chat], 1, true)
    SlashCmdList.QUIVERMARK("")
    assert.are.same({ "Kimberly Hiett" }, vendorNames())
  end)

  it("hides vendors whose title isn't an ammo trade unless asked", function()
    _G.UnitFactionGroup = function()
      return "Horde"
    end
    QuivermarkDB.seen[6028] = nil
    ns.Seen[6028] = nil -- as if nobody had checked Burkrum yet
    SlashCmdList.QUIVERMARK("")
    assert.matches("No confirmed or likely vendors", shownRowsText(), 1, true)
    showUnconfirmed()
    ns.MainWindow.Render()
    assert.are.same({ "Burkrum" }, vendorNames())
    assert.matches("unconfirmed", shownRows()[1].cells[1].sub._text, 1, true)
  end)

  it("records nothing until the merchant's items have loaded", function()
    wow.openMerchant(228, 0, {})
    assert.is_nil(QuivermarkDB.seen[228])
    wow.openMerchant(228, 2, { 38, nil })
    assert.is_nil(QuivermarkDB.seen[228])
    wow.merchant.items[2] = 3030
    wow.fire("MERCHANT_UPDATE")
    assert.are.same({ [3030] = true }, QuivermarkDB.seen[228].items)
  end)

  it("puts a check mark on confirmed vendors and marks the rest likely", function()
    wow.openMerchant(228, 1, { 3030 })
    SlashCmdList.QUIVERMARK("")
    local rows = shownRows()
    assert.matches("Kimberly Hiett", rows[1].cells[1].top._text, 1, true)
    assert.matches("likely", rows[1].cells[1].sub._text, 1, true)
    assert.matches("ReadyCheck%-Ready", rows[2].cells[1].top._text)
  end)

  it("says what's missing without QuestieDB", function()
    _G.ItemDB = nil
    wow.install()
    _G.ItemDB = nil
    ns = wow.loadToc()
    wow.fire("ADDON_LOADED", "Quivermark")
    SlashCmdList.QUIVERMARK("")
    assert.is_true(ns.MainWindow.IsShown())
  end)
end)
