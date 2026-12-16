-- MainWindow: the Quivermark window. Tabs along the top (Nearest, Find ammo,
-- All vendors) with a search box beside them, a row of filters, and the
-- tab's list below. Click a vendor to set a waypoint; click an ammo to see
-- its vendors. Distances refresh while the window is open.
local _, ns = ...
local MainWindow = {}
ns.MainWindow = MainWindow

local TAB_H, TAB_GAP, CHIP_H, COLS_H, ROW_H = 22, 4, 20, 18, 30
local TOP = ns.Window.HEADER_H + 4
local CHIPS_Y = TOP + TAB_H + 6
local LIST_Y = CHIPS_Y + CHIP_H + 6 + COLS_H
local REFRESH = 2 -- seconds between distance updates
local WHITE = "Interface\\Buttons\\WHITE8x8"
local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:12:12|t "
local LIKELY = "|cffe8d48alikely|r"
local UNCONFIRMED = "|cffffa040unconfirmed|r"

local TABS = {
  { key = ns.View.NEAREST, title = "Nearest" },
  { key = ns.View.AMMO, title = "Find ammo" },
  { key = ns.View.ALL, title = "All vendors" },
}
local COLUMNS = {
  [ns.View.NEAREST] = { "Vendor", "Where", "Sells", "Distance" },
  [ns.View.AMMO] = { "Ammo", "Level", "Nearest vendor", "Distance" },
  [ns.View.ALL] = { "Vendor", "Where", "Sells", "Distance" },
}
local SHARE = { 0.28, 0.26, 0.32, 0.14 }

local win, db, state, ctx
local tabs, chips, colHeads, rows = {}, {}, {}, {}
local searchBox, selectedId, sinceRefresh = nil, nil, 0

-- Tabs and chips take the scheme's accent (Dusk's purple), or its edge when it has none.
local function edge()
  local t = ns.Window.Current()
  return t.accent or t.edge
end

local function paintBox(b, on)
  local e = edge()
  if b.SetBackdropColor then
    b:SetBackdropColor(e[1], e[2], e[3], on and 0.22 or 0)
    b:SetBackdropBorderColor(e[1], e[2], e[3], on and 1 or 0.35)
  end
  if on then
    b.label:SetTextColor(0.9, 0.94, 1)
  else
    b.label:SetTextColor(0.56, 0.6, 0.65)
  end
end

local function box(parent, h, onClick)
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  b:SetHeight(h)
  b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.label:SetPoint("CENTER")
  if b.SetBackdrop then
    b:SetBackdrop({ edgeFile = WHITE, bgFile = WHITE, edgeSize = 1 })
  end
  b:SetScript("OnClick", onClick)
  b:SetFrameLevel((win.frame:GetFrameLevel() or 1) + 10)
  return b
end

local function fit(b, text, minW)
  b.label:SetText(text)
  b:SetWidth(math.max(minW or 40, (b.label:GetStringWidth() or 40) + 20))
end

-- The game's context for the View: who you are, where you are, and the data.
local function buildContext()
  local catalog, vendors = ns.App.Data()
  local shooter = ns.Game.Shooter()
  if shooter.kind and not state.kindChosen then
    state.kind = shooter.kind
  end
  ctx = {
    catalog = catalog or {},
    vendors = vendors or {},
    faction = shooter.faction,
    level = shooter.level,
    here = ns.Game.Here(),
    locate = ns.Game.Locate,
    zoneName = ns.Game.ZoneName,
  }
  return catalog ~= nil
end

local function distanceText(d)
  local text = ns.Format.Distance(d)
  if d and d < 1500 then
    return "|cff7ddc6f" .. text .. "|r"
  elseif d == nil or d == math.huge then
    return "|cff8f98a5" .. text .. "|r"
  end
  return text
end

local function sellsText(vendor)
  local best = ns.Ammo.Best(ctx.catalog, state.kind, ctx.level)
  local parts = {}
  for _, a in ipairs(ns.View.Sells(ctx, vendor)) do
    if best and a.id == best.id then
      parts[#parts + 1] = "|cffffd25a" .. a.name .. "|r"
    elseif a.level > ctx.level then
      parts[#parts + 1] = "|cff6a7280" .. a.name .. "|r"
    else
      parts[#parts + 1] = a.name
    end
  end
  return table.concat(parts, ", ")
end

local function where(r)
  return ns.Game.ZoneName(r.spawn), ns.Format.Coords(r.spawn)
end

local function setWaypoint(r)
  selectedId = r.vendor.id
  if not ns.Waypoints.Set(ns.Game.MapOf(r.spawn), r.spawn.x, r.spawn.y, r.vendor.name) then
    ns.Game.Print("Couldn't set a waypoint to " .. r.vendor.name .. ".")
  end
  MainWindow.Render()
end

local function vendorTooltip(owner, r)
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  local v = r.vendor
  if r.hostile then
    GameTooltip:AddLine(v.name, 1, 0.42, 0.37)
  else
    GameTooltip:AddLine(v.name, 0.73, 0.83, 0.96)
  end
  if v.title and v.title ~= "" then
    GameTooltip:AddLine(v.title, 0.79, 0.81, 0.84)
  end
  local zone, coords = where(r)
  GameTooltip:AddDoubleLine(zone, coords, 1, 1, 1, 1, 1, 1)
  GameTooltip:AddLine(" ")
  for _, a in ipairs(ns.View.Sells(ctx, v)) do
    local ok = a.level <= ctx.level
    GameTooltip:AddDoubleLine(
      a.name,
      "Level " .. a.level,
      1,
      1,
      1,
      ok and 0.6 or 1,
      ok and 0.6 or 0.4,
      ok and 0.6 or 0.4
    )
  end
  GameTooltip:AddLine(" ")
  local trust = ns.Vendors.Trust(v)
  if trust == ns.Vendors.CONFIRMED then
    GameTooltip:AddLine(CHECK .. "Seen selling this ammo in game", 0.49, 0.86, 0.44)
  elseif trust == ns.Vendors.LIKELY then
    GameTooltip:AddLine("Likely: an ammo trader nobody has checked yet.", 0.91, 0.83, 0.54)
    GameTooltip:AddLine("Open its merchant window to confirm it.", 0.91, 0.83, 0.54)
  else
    GameTooltip:AddLine("Unconfirmed: from QuestieDB, which lists some", 1, 0.63, 0.25)
    GameTooltip:AddLine("merchants who don't sell ammo on Forever.", 1, 0.63, 0.25)
  end
  GameTooltip:AddLine("Click to set a waypoint", 0.62, 0.82, 1)
  GameTooltip:Show()
end

local function row(i)
  local b = rows[i]
  if b then
    return b
  end
  b = CreateFrame("Button", nil, win.content)
  b:SetHeight(ROW_H)
  b.stripe = b:CreateTexture(nil, "BACKGROUND")
  b.stripe:SetAllPoints()
  b.mark = b:CreateTexture(nil, "ARTWORK")
  b.mark:SetPoint("TOPLEFT")
  b.mark:SetPoint("BOTTOMLEFT")
  b.mark:SetWidth(3)
  b.mark:SetColorTexture(1, 0.82, 0.35, 1)
  local hl = b:CreateTexture(nil, "HIGHLIGHT")
  hl:SetAllPoints()
  win:AddHighlight(hl)
  b.cells = {}
  for c = 1, 4 do
    local top = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    local sub = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    top:SetJustifyH(c == 4 and "RIGHT" or "LEFT")
    sub:SetJustifyH(c == 4 and "RIGHT" or "LEFT")
    if top.SetWordWrap then
      top:SetWordWrap(false)
      sub:SetWordWrap(false)
    end
    b.cells[c] = { top = top, sub = sub }
  end
  b:SetScript("OnEnter", function(self)
    if self.result then
      vendorTooltip(self, self.result)
    end
  end)
  b:SetScript("OnLeave", function()
    GameTooltip:Hide()
  end)
  b:SetScript("OnClick", function(self)
    if self.result then
      setWaypoint(self.result)
    elseif self.ammo then
      state.item, state.tab = self.ammo.id, ns.View.NEAREST
      state.kind, state.kindChosen = self.ammo.kind, true
      selectedId = nil
      MainWindow.Render()
    end
  end)
  win:ForwardDrag(b)
  rows[i] = b
  return b
end

local function layoutCells(b, width)
  local x = 6
  for c, share in ipairs(SHARE) do
    local w = math.floor((width - 12) * share)
    local cell = b.cells[c]
    for _, fs in ipairs({ cell.top, cell.sub }) do
      fs:ClearAllPoints()
      fs:SetWidth(w - 8)
    end
    cell.top:SetPoint("TOPLEFT", b, "TOPLEFT", x, -3)
    cell.sub:SetPoint("TOPLEFT", b, "TOPLEFT", x, -16)
    x = x + w
  end
end

local function fill(b, cells)
  for c = 1, 4 do
    b.cells[c].top:SetText(cells[c][1] or "")
    b.cells[c].sub:SetText(cells[c][2] or "")
  end
end

local function vendorCells(r)
  local zone, coords = where(r)
  local v = r.vendor
  local name = r.hostile and ("|cffff6b5e" .. v.name .. "|r") or v.name
  local title = v.title or ""
  local trust = ns.Vendors.Trust(v)
  if trust == ns.Vendors.CONFIRMED then
    name = CHECK .. name
  else
    local label = trust == ns.Vendors.LIKELY and LIKELY or UNCONFIRMED
    title = title ~= "" and (title .. ", " .. label) or label
  end
  return { { name, title }, { zone, coords }, { sellsText(v) }, { distanceText(r.distance) } }
end

local function ammoCells(a)
  local kind = a.ammo.kind == ns.Ammo.ARROW and "Arrow" or "Shot"
  local count = a.sellers == 1 and "1 vendor" or (a.sellers .. " vendors")
  local level = a.usable and tostring(a.ammo.level) or ("|cffff6b5e" .. a.ammo.level .. "|r")
  local near = a.nearest
  return {
    { a.ammo.name, kind .. ", " .. count },
    { level },
    { near and near.vendor.name or "|cff8f98a5none for you|r", near and ns.Game.ZoneName(near.spawn) },
    { near and distanceText(near.distance) or "" },
  }
end

local function renderChips()
  for _, c in ipairs(chips) do
    c:Hide()
  end
  local list = {}
  local function add(text, on, fn)
    list[#list + 1] = { text = text, on = on, fn = fn }
  end
  if state.tab ~= ns.View.AMMO then
    add("Arrows", state.kind == ns.Ammo.ARROW, function()
      state.kind, state.kindChosen, state.item = ns.Ammo.ARROW, true, nil
    end)
    add("Shots", state.kind == ns.Ammo.SHOT, function()
      state.kind, state.kindChosen, state.item = ns.Ammo.SHOT, true, nil
    end)
  end
  if state.tab == ns.View.NEAREST then
    if state.item then
      local _, label = ns.View.Wanted(ctx, state)
      add((label or "?") .. "  x", true, function()
        state.item = nil
      end)
    else
      local best = ns.Ammo.Best(ctx.catalog, state.kind, ctx.level)
      local text = best and ("Best for level " .. ctx.level .. ": " .. best.name) or "Best for my level"
      add(text, db.best, function()
        db.best = not db.best
      end)
    end
  end
  add("Show unconfirmed", db.showUnconfirmed, function()
    db.showUnconfirmed = not db.showUnconfirmed
  end)
  local other = ctx.faction == "Horde" and "Alliance" or "Horde"
  add("Show " .. other .. " vendors", db.other, function()
    db.other = not db.other
  end)
  local x = ns.Window.PAD
  for i, spec in ipairs(list) do
    local c = chips[i] or box(win.frame, CHIP_H)
    chips[i] = c
    fit(c, spec.text, 50)
    c:SetScript("OnClick", function()
      spec.fn()
      selectedId = nil
      MainWindow.Render()
    end)
    c:ClearAllPoints()
    c:SetPoint("TOPLEFT", win.frame, "TOPLEFT", x, -CHIPS_Y)
    paintBox(c, spec.on)
    c:Show()
    x = x + c:GetWidth() + 6
  end
end

local function renderColumns(width)
  local x = ns.Window.PAD + 6
  for c, title in ipairs(COLUMNS[state.tab]) do
    local fs = colHeads[c]
    if not fs then
      fs = win.frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
      colHeads[c] = fs
    end
    local w = math.floor((width - 12) * SHARE[c])
    fs:ClearAllPoints()
    fs:SetWidth(w - 8)
    fs:SetJustifyH(c == 4 and "RIGHT" or "LEFT")
    fs:SetPoint("TOPLEFT", win.frame, "TOPLEFT", x, -(LIST_Y - COLS_H + 2))
    fs:SetText(title)
    x = x + w
  end
end

local function emptyText(text)
  local b = row(1)
  b.result, b.ammo = nil, nil
  fill(b, { { text }, {}, {}, {} })
  b.cells[1].top:SetWidth(600)
  b.mark:Hide()
  b.stripe:SetColorTexture(0, 0, 0, 0)
  b:Show()
  return 1
end

function MainWindow.Render()
  if not (win and win.frame:IsShown()) then
    return
  end
  local hasData = buildContext()
  local typed = searchBox and searchBox:GetText()
  state.best, state.other, state.text = db.best, db.other, type(typed) == "string" and typed or ""
  state.showUnconfirmed = db.showUnconfirmed
  for _, t in ipairs(tabs) do
    paintBox(t, t.key == state.tab)
  end
  renderChips()
  local width = win:ContentWidth()
  renderColumns(width)
  local list, count, summary = {}, 0, ""
  if not hasData then
    count = emptyText("Quivermark needs QuestieDB for vendor data. It comes with Questie.")
  elseif state.tab == ns.View.AMMO then
    list = ns.View.Ammo(ctx, state)
    summary = #list .. " ammo"
  else
    local label
    if state.tab == ns.View.NEAREST then
      list, label = ns.View.Nearest(ctx, state)
    else
      list = ns.View.All(ctx, state)
    end
    summary = #list .. (#list == 1 and " vendor" or " vendors") .. (label and (" for " .. label) or "")
  end
  if hasData and #list == 0 then
    if not db.showUnconfirmed then
      count = emptyText("No confirmed or likely vendors match. Try another search, or show unconfirmed ones.")
    else
      count = emptyText("No vendors match. Try another search, or show the other faction's vendors.")
    end
  end
  for i, item in ipairs(list) do
    local b = row(i)
    b.result, b.ammo = nil, nil
    if state.tab == ns.View.AMMO then
      b.ammo = item.ammo
      fill(b, ammoCells(item))
      b.mark:Hide()
    else
      b.result = item
      fill(b, vendorCells(item))
      local on = selectedId == item.vendor.id or (not selectedId and state.tab == ns.View.NEAREST and i == 1)
      if on then
        b.mark:Show()
      else
        b.mark:Hide()
      end
    end
    local e = edge()
    b.stripe:SetColorTexture(e[1], e[2], e[3], i % 2 == 1 and 0.07 or 0)
    b:Show()
    count = i
  end
  for i, b in ipairs(rows) do
    if i > count then
      b:Hide()
    else
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", win.content, "TOPLEFT", 0, -(i - 1) * ROW_H)
      b:SetWidth(width)
      layoutCells(b, width)
    end
  end
  win.content:SetSize(width, math.max(1, count * ROW_H))
  win:SetRightText(summary)
  win:UpdateScrollBars()
end

local function buildTabs()
  local x = 0
  for i, spec in ipairs(TABS) do
    local t = box(win.frame, TAB_H, function()
      state.tab = spec.key
      if spec.key ~= ns.View.NEAREST then
        state.item = nil
      end
      db.tab = spec.key
      MainWindow.Render()
    end)
    t.key = spec.key
    fit(t, spec.title, 80)
    t:SetPoint("TOPLEFT", win.frame, "TOPLEFT", ns.Window.PAD + x, -TOP)
    x = x + t:GetWidth() + TAB_GAP
    tabs[i] = t
  end
  searchBox = CreateFrame("EditBox", "QuivermarkSearchBox", win.frame, "SearchBoxTemplate")
  searchBox:SetHeight(TAB_H)
  searchBox:SetAutoFocus(false)
  searchBox:SetFrameLevel((win.frame:GetFrameLevel() or 1) + 10)
  searchBox:SetPoint("TOPLEFT", tabs[#tabs], "TOPRIGHT", 14, 0)
  searchBox:SetPoint("TOPRIGHT", win.frame, "TOPRIGHT", -ns.Window.PAD, -TOP)
  local inherited = searchBox:GetScript("OnTextChanged") -- the template's clear button
  searchBox:SetScript("OnTextChanged", function(self, typed)
    if type(inherited) == "function" then
      inherited(self, typed)
    end
    selectedId = nil
    MainWindow.Render()
  end)
  searchBox:SetScript("OnEnterPressed", function(self)
    self:ClearFocus()
  end)
end

local function build()
  win = ns.Window.New({
    name = "QuivermarkWindow",
    title = "Quivermark",
    store = db.window,
    defaultSize = { 660, 440 },
    bounds = { 560, 260, 1100, 900 },
    onResize = MainWindow.Render,
  })
  -- The list starts below the tabs, filters and column titles.
  win.scroll:ClearAllPoints()
  win.scroll:SetPoint("TOPLEFT", ns.Window.PAD, -LIST_Y)
  win.scroll:SetPoint("BOTTOMRIGHT", -ns.Window.PAD, ns.Window.GRIP_PAD)
  win.vbar:SetPoint("TOPRIGHT", -2, -LIST_Y)
  local line = win.frame:CreateTexture(nil, "ARTWORK")
  line:SetHeight(1)
  line:SetPoint("TOPLEFT", ns.Window.PAD, -(LIST_Y - 1))
  line:SetPoint("TOPRIGHT", -ns.Window.PAD, -(LIST_Y - 1))
  local e = edge()
  line:SetColorTexture(e[1], e[2], e[3], 0.35)
  buildTabs()
  if UISpecialFrames then
    table.insert(UISpecialFrames, "QuivermarkWindow") -- Escape closes it
  end
  win.frame:SetScript("OnShow", function()
    sinceRefresh = 0
    MainWindow.Render()
  end)
  win.frame:SetScript("OnUpdate", function(_, elapsed)
    sinceRefresh = sinceRefresh + (elapsed or 0)
    if sinceRefresh >= REFRESH then
      sinceRefresh = 0
      MainWindow.Render()
    end
  end)
end

function MainWindow.Init(saved)
  db = saved
  if db.best == nil then
    db.best = true
  end
  state = { tab = db.tab or ns.View.NEAREST, kind = ns.Ammo.ARROW, text = "" }
end

function MainWindow.Show(text)
  if not win then
    build()
  end
  if text and searchBox then
    searchBox:SetText(text)
  end
  win.frame:Show()
  MainWindow.Render()
end

function MainWindow.Toggle()
  if win and win.frame:IsShown() then
    win.frame:Hide()
  else
    MainWindow.Show()
  end
end

function MainWindow.IsShown()
  return win ~= nil and win.frame:IsShown()
end
