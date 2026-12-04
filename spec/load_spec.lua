-- Smoke test: the addon loads in TOC order against a stand-in client and
-- QuestieDB, and /qm prints the nearest vendors and sets a waypoint.
local function loadToc()
  local ns = {}
  for line in io.lines("Quivermark/Quivermark.toc") do
    line = line:gsub("%s+$", "")
    if line ~= "" and not line:match("^#") and not line:match("^Libs\\") then
      assert(loadfile("Quivermark/" .. line:gsub("\\", "/")))("Quivermark", ns)
    end
  end
  return ns
end

describe("the addon in a stand-in client", function()
  local lines, waypoint

  before_each(function()
    lines, waypoint = {}, nil
    _G.SlashCmdList = {}
    _G.DEFAULT_CHAT_FRAME = {
      AddMessage = function(_, text)
        lines[#lines + 1] = text
      end,
    }
    _G.UnitFactionGroup = function()
      return "Alliance"
    end
    _G.UnitLevel = function()
      return 28
    end
    _G.GetInventoryItemID = function(_, slot)
      return slot == 18 and 2504 or nil
    end
    _G.C_Item = {
      GetItemInfoInstant = function()
        return 2504, "Weapon", "Bows", "INVTYPE_RANGED", 0, 2, 2
      end,
    }
    _G.C_Map = {
      GetMapInfo = function(map)
        return { name = map == 1433 and "Redridge Mountains" or "Elsewhere" }
      end,
    }
    _G.TomTom = {
      AddWaypoint = function(_, map, x, y, opts)
        waypoint = { map = map, x = x, y = y, title = opts.title }
        return 1
      end,
    }
    -- HereBeDragons, with zone percentages as yards on one continent.
    local hbd = {
      GetPlayerWorldPosition = function()
        return 26, 45, 0
      end,
      GetWorldCoordinatesFromZone = function(_, x, y)
        return x * 100, y * 100, 0
      end,
    }
    _G.LibStub = function()
      return hbd
    end
    local items = {
      [3030] = { name = "Razor Arrow", class = 6, sub = 2, level = 25, vendors = { 789, 228 } },
      [2512] = { name = "Rough Arrow", class = 6, sub = 2, level = 1, vendors = { 789 } },
      [25] = { name = "Worn Shortsword", class = 2, sub = 7, level = 1 },
    }
    _G.ItemDB = {
      GetAllIds = function()
        return { 25, 2512, 3030 }
      end,
      class = function(id)
        return items[id].class
      end,
      subClass = function(id)
        return items[id].sub
      end,
      vendors = function(id)
        return items[id].vendors
      end,
      name = function(id)
        return items[id].name
      end,
      requiredLevel = function(id)
        return items[id].level
      end,
    }
    local npcs = {
      [789] = { "Kimberly Hiett", "Fletcher", "A", { [44] = { { 22, 45.5 } } } },
      [228] = { "Avette Fellwood", "Bowyer", "A", { [10] = { { 73, 44.4 } }, [209] = { { -1, -1 } } } },
    }
    _G.NpcDB = {
      name = function(id)
        return npcs[id][1]
      end,
      subName = function(id)
        return npcs[id][2]
      end,
      friendlyToFaction = function(id)
        return npcs[id][3]
      end,
      spawns = function(id)
        return npcs[id][4]
      end,
    }
    loadToc()
  end)

  it("lists the nearest vendors for your best ammo and sets a waypoint to the closest", function()
    SlashCmdList.QUIVERMARK("")
    assert.truthy(lines[1]:find("Nearest vendors for Razor Arrow", 1, true), lines[1])
    assert.truthy(
      lines[2]:find("1. Kimberly Hiett (Fletcher), Redridge Mountains 22.0, 45.5: 0 yd", 1, true),
      lines[2]
    )
    assert.truthy(lines[3]:find("2. Avette Fellwood", 1, true), lines[3])
    assert.are.same({ map = 1433, x = 0.22, y = 0.455, title = "Quivermark: Kimberly Hiett" }, waypoint)
  end)

  it("sets a waypoint to another vendor by number", function()
    SlashCmdList.QUIVERMARK("")
    SlashCmdList.QUIVERMARK(" 2 ")
    assert.are.equal("Quivermark: Avette Fellwood", waypoint.title)
  end)

  it("explains what's missing without QuestieDB", function()
    _G.ItemDB = nil
    loadToc()
    SlashCmdList.QUIVERMARK("")
    assert.truthy(lines[#lines]:find("QuestieDB", 1, true))
  end)
end)
