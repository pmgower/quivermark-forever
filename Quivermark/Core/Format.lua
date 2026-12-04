-- Format: how results read in chat. Pure Lua.
local _, ns = ...
ns = ns or {}
local Format = {}
ns.Format = Format

function Format.Distance(d)
  if d == nil then
    return "distance unknown"
  elseif d == math.huge then
    return "another continent"
  end
  local yards = math.floor(d / 10 + 0.5) * 10
  local text = tostring(yards)
  while true do
    local n
    text, n = text:gsub("^(%d+)(%d%d%d)", "%1,%2")
    if n == 0 then
      break
    end
  end
  return text .. " yd"
end

function Format.Coords(spawn)
  return string.format("%.1f, %.1f", spawn.x, spawn.y)
end

-- "1. Kimberly Hiett (Fletcher), Redridge Mountains 22.0, 45.5: 100 yd"
function Format.Line(i, result, zoneName)
  local v = result.vendor
  local title = (v.title and v.title ~= "") and (" (" .. v.title .. ")") or ""
  return string.format(
    "%d. %s%s, %s %s: %s",
    i,
    v.name,
    title,
    zoneName or "?",
    Format.Coords(result.spawn),
    Format.Distance(result.distance)
  )
end
