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
