-- A permissive stand-in for the WoW API, enough to load every TOC file in
-- order and open the window. Any frame method returns a harmless default, so
-- the smoke test catches nil errors and load-order mistakes, not layout.
local W = {}

local function fakeObject(kind)
  local o = { _kind = kind, _scripts = {}, _events = {}, _shown = true, _w = 100, _h = 100 }
  return setmetatable(o, {
    __index = function(_, k)
      return function(self, ...)
        if k == "SetScript" then
          local name, fn = ...
          self._scripts[name] = fn
        elseif k == "RegisterEvent" or k == "RegisterUnitEvent" then
          self._events[...] = true
        elseif k == "UnregisterEvent" then
          self._events[...] = nil
        elseif k == "IsEventRegistered" then
          return self._events[...] == true
        elseif k == "Show" then
          self._shown = true
        elseif k == "Hide" then
          self._shown = false
        elseif k == "Disable" then
          self._disabled = true
        elseif k == "Enable" then
          self._disabled = false
        elseif k == "IsShown" then
          return self._shown
        elseif k == "GetWidth" then
          return self._w
        elseif k == "GetHeight" then
          return self._h
        elseif k == "SetWidth" then
          self._w = ...
        elseif k == "SetHeight" then
          self._h = ...
        elseif k == "SetSize" then
          self._w, self._h = ...
        elseif k == "SetText" then
          self._text = ...
        elseif k == "SetChecked" then
          self._checked = ...
        elseif k == "GetChecked" then
          return self._checked
        elseif k == "SetOwner" then
          self._lines = {}
        elseif k == "AddLine" then
          self._lines = self._lines or {}
          table.insert(self._lines, (...))
        elseif k == "AddDoubleLine" then
          local left, right = ...
          self._lines = self._lines or {}
          table.insert(self._lines, tostring(left) .. " " .. tostring(right))
        elseif k == "ClearLines" then
          self._lines = {}
        elseif k == "GetText" then
          return self._text
        elseif k == "GetStringWidth" then
          return 40
        elseif k == "GetPoint" then
          if self._point then
            return unpack(self._point)
          end
          return "CENTER", nil, "CENTER", 0, 0
        elseif k == "SetPoint" then
          self._point = { ... }
        elseif k == "SetScale" then
          self._scale = ...
        elseif k == "SetFrameLevel" then
          self._level = ...
        elseif k == "GetScale" then
          return self._scale or 1
        elseif k == "GetCenter" then
          return 600, 400
        elseif k:match("^Create") then
          local child = fakeObject(k)
          table.insert(W.frames, child)
          return child
        elseif k:match("^Get") then
          return 0
        end
        return nil
      end
    end,
  })
end

-- Installs the stand-in client: frames, chat, the player (a level 28 Alliance
-- hunter with a bow), HereBeDragons, TomTom and a small QuestieDB.
function W.install()
  W.frames, W.chat, W.waypoint, W.icons = {}, {}, nil, {}
  _G.CreateFrame = function(kind)
    local f = fakeObject(kind)
    table.insert(W.frames, f)
    return f
  end
  _G.UIParent = fakeObject("UIParent")
  _G.GameTooltip = fakeObject("GameTooltip")
  _G.UISpecialFrames = {}
  _G.SlashCmdList = {}
  _G.QuivermarkDB = nil
  _G.DEFAULT_CHAT_FRAME = {
    AddMessage = function(_, text)
      table.insert(W.chat, text)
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
  -- Item class and subclass by id: the bow, two arrows, a shirt and a belt.
  local kinds =
    { [2504] = { 2, 2 }, [2512] = { 6, 2 }, [3030] = { 6, 2 }, [38] = { 4, 0 }, [2148] = { 4, 3 } }
  _G.C_Item = {
    GetItemInfoInstant = function(id)
      local k = kinds[id] or { 15, 0 }
      return id, "", "", "", 0, k[1], k[2]
    end,
    GetItemNameByID = function(id)
      return "item " .. id
    end,
  }
  -- The open merchant: W.merchant = { npc = id, items = { item ids, nil for not loaded yet } }.
  W.merchant = nil
  _G.UnitGUID = function(unit)
    return unit == "npc" and W.merchant and ("Creature-0-1-0-1-" .. W.merchant.npc .. "-0000ABCD") or nil
  end
  _G.UnitName = function()
    return W.merchant and ("NPC " .. W.merchant.npc)
  end
  _G.GetMerchantNumItems = function()
    return W.merchant and W.merchant.count or 0
  end
  _G.GetMerchantItemID = function(i)
    return W.merchant.items[i]
  end
  _G.strsplit = function(sep, text)
    local parts = {}
    for part in (text .. sep):gmatch("(.-)" .. sep) do
      parts[#parts + 1] = part
    end
    return unpack(parts)
  end
  _G.time = function()
    return 1765480000
  end
  _G.C_Map = {
    GetMapInfo = function(map)
      return { name = map == 1433 and "Redridge Mountains" or "Duskwood" }
    end,
  }
  _G.TomTom = {
    AddWaypoint = function(_, map, x, y, opts)
      W.waypoint = { map = map, x = x, y = y, title = opts.title }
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
  local ldb = {
    NewDataObject = function(_, name, obj)
      W.icons[name] = { obj = obj }
      return obj
    end,
  }
  local dbicon = {
    Register = function(_, name, _, db)
      W.icons[name].db = db
    end,
  }
  _G.LibStub = function(major)
    return ({ ["HereBeDragons-2.0"] = hbd, ["LibDataBroker-1.1"] = ldb, ["LibDBIcon-1.0"] = dbicon })[major]
  end
  local items = {
    -- QuestieDB really lists Burkrum (6028) for Razor Arrow; on Forever he sells only armor.
    [3030] = { name = "Razor Arrow", class = 6, sub = 2, level = 25, vendors = { 789, 228, 6028 } },
    [2512] = { name = "Rough Arrow", class = 6, sub = 2, level = 1, vendors = { 789 } },
    [25] = { name = "Worn Shortsword", class = 2, sub = 7, level = 1 },
  }
  local function field(key)
    return function(id)
      return items[id][key]
    end
  end
  _G.ItemDB = {
    GetAllIds = function()
      return { 25, 2512, 3030 }
    end,
    class = field("class"),
    subClass = field("sub"),
    vendors = field("vendors"),
    name = field("name"),
    requiredLevel = field("level"),
  }
  local npcs = {
    [789] = { "Kimberly Hiett", "Fletcher", "A", { [44] = { { 22, 45.5 } } } },
    [228] = { "Avette Fellwood", "Bowyer", "A", { [10] = { { 73, 44.4 } }, [209] = { { -1, -1 } } } },
    [6028] = { "Burkrum", "Heavy Armor Merchant", "H", { [331] = { { 73.54, 60.31 } } } },
  }
  local function npc(i)
    return function(id)
      return npcs[id][i]
    end
  end
  _G.NpcDB = { name = npc(1), subName = npc(2), friendlyToFaction = npc(3), spawns = npc(4) }
end

-- Loads every file the TOC lists, in order, with one shared namespace. The
-- bundled libraries are pinned upstream code, so the stand-ins above replace them.
function W.loadToc()
  local ns = {}
  for line in io.lines("Quivermark/Quivermark.toc") do
    line = line:gsub("%s+$", "")
    if line ~= "" and not line:match("^#") and not line:match("^Libs\\") then
      assert(loadfile("Quivermark/" .. line:gsub("\\", "/")))("Quivermark", ns)
    end
  end
  return ns
end

-- Opens a merchant: npc id, how many items it shows, and their ids (nil = not loaded yet).
function W.openMerchant(npc, count, items)
  W.merchant = { npc = npc, count = count, items = items }
  W.fire("MERCHANT_SHOW")
end

-- Sends an event to every frame registered for it.
function W.fire(event, ...)
  for _, f in ipairs(W.frames) do
    if f._events[event] and f._scripts.OnEvent then
      f._scripts.OnEvent(f, event, ...)
    end
  end
end

return W
