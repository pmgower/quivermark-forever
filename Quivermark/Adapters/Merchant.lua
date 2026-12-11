-- Merchant: reads what the open merchant really sells and records it as a
-- sighting, so the vendor list learns from the game. Only a complete read is
-- recorded: an item the client hasn't loaded yet means try again on the next
-- MERCHANT_UPDATE, and an empty list is never taken to mean "sells nothing".
local _, ns = ...
local Merchant = {}
ns.Merchant = Merchant

-- The NPC id of the merchant you're talking to, or nil (e.g. a player or object).
local function npcId()
  local guid = UnitGUID("npc")
  if type(guid) ~= "string" then
    return nil
  end
  local kind, _, _, _, _, id = strsplit("-", guid)
  if kind ~= "Creature" and kind ~= "Vehicle" then
    return nil
  end
  return tonumber(id)
end

-- The ammo item ids the open merchant sells, or nil if the list isn't fully loaded.
local function ammoWares()
  local count = GetMerchantNumItems()
  if not count or count == 0 then
    return nil
  end
  local wares = {}
  for i = 1, count do
    local id = GetMerchantItemID(i)
    if not id then
      return nil
    end
    local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(id)
    if classID == ns.Ammo.PROJECTILE_CLASS and ns.Ammo.KindOfProjectile(subClassID) then
      wares[#wares + 1] = id
    end
  end
  return wares
end

local function names(ids)
  local list = {}
  for _, id in ipairs(ids) do
    list[#list + 1] = C_Item.GetItemNameByID and C_Item.GetItemNameByID(id) or ("item " .. id)
  end
  return table.concat(list, ", ")
end

local function listed(id)
  local _, vendors = ns.App.QuestieVendors()
  for _, v in ipairs(vendors or {}) do
    if v.id == id then
      return v
    end
  end
end

-- Reads and records the open merchant. Returns true once recorded.
function Merchant.Read()
  local id = npcId()
  local wares = id and ammoWares()
  if not wares then
    return false
  end
  local before = ns.Sightings.Lookup(ns.Seen, ns.db.seen, id)
  local who = UnitName("npc") or ("NPC " .. id)
  ns.Sightings.Record(ns.db.seen, id, wares, time(), who)
  if #wares > 0 and not before then
    ns.Game.Print("Confirmed: " .. who .. " sells " .. names(wares) .. ".")
  elseif #wares == 0 and listed(id) and not before then
    ns.Game.Print(who .. " sells no ammo. Removed from your vendor list.")
  end
  ns.MainWindow.Render()
  return true
end

local done
local frame = CreateFrame("Frame")
frame:RegisterEvent("MERCHANT_SHOW")
frame:RegisterEvent("MERCHANT_UPDATE")
frame:RegisterEvent("MERCHANT_CLOSED")
frame:SetScript("OnEvent", function(_, event)
  if not ns.db then
    return
  elseif event == "MERCHANT_CLOSED" then
    done = false
  elseif event == "MERCHANT_SHOW" then
    done = Merchant.Read()
  elseif not done then
    done = Merchant.Read()
  end
end)
