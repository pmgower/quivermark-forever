-- Pools players' sightings into Quivermark/Data/Seen.lua, so every user starts
-- with what anyone has checked in game. Usage, from the repo root:
--   lua5.1 scripts/pool-seen.lua path/to/WTF/.../SavedVariables/Quivermark.lua [more files]
-- For each merchant the newest sighting wins (a tie goes to the player's file).
-- Rewrites Data/Seen.lua in place (formatted with StyLua); review the diff before committing.
local SEEN = os.getenv("QM_SEEN") or "Quivermark/Data/Seen.lua" -- QM_SEEN: for tests

local function day(at)
  if type(at) == "number" then
    return os.date("!%Y-%m-%d", at)
  end
  return type(at) == "string" and at or "0000-00-00"
end

-- A SavedVariables file is plain Lua assignments; run it with no globals to read them.
local function savedDB(path)
  local chunk = assert(loadfile(path))
  local env = {}
  setfenv(chunk, env)
  chunk()
  return type(env.QuivermarkDB) == "table"
      and type(env.QuivermarkDB.seen) == "table"
      and env.QuivermarkDB.seen
    or {}
end

local ns = {}
assert(loadfile(SEEN))("Quivermark", ns)
local pooled, header = {}, {}
for id, s in pairs(ns.Seen) do
  pooled[id] = s
end
-- Keep each entry's comment lines from the current file.
local current, pending, inBody = {}, {}, false
for line in io.lines(SEEN) do
  local id = line:match("^  %[(%d+)%] = {")
  if not inBody then
    header[#header + 1] = line
    inBody = line:match("^ns%.Seen = {") ~= nil
  elseif id then
    current[tonumber(id)] = pending
    pending = {}
  elseif line:match("^%s*%-%-") then
    pending[#pending + 1] = line
  end
end

local added, changed = 0, 0
for i = 1, #arg do
  for id, s in pairs(savedDB(arg[i])) do
    id = tonumber(id)
    if id and type(s) == "table" and type(s.items) == "table" then
      local entry = { items = s.items, at = day(s.at), name = s.name }
      local before = pooled[id]
      if not before then
        added = added + 1
        pooled[id] = entry
      elseif entry.at >= day(before.at) then
        changed = changed + 1
        entry.name = entry.name or before.name
        pooled[id] = entry
      end
    end
  end
end

local ids = {}
for id in pairs(pooled) do
  ids[#ids + 1] = id
end
table.sort(ids)
local out = {}
for _, line in ipairs(header) do
  out[#out + 1] = line
end
for _, id in ipairs(ids) do
  local s = pooled[id]
  for _, c in ipairs(current[id] or {}) do
    out[#out + 1] = c
  end
  local items = {}
  for item in pairs(s.items) do
    items[#items + 1] = tonumber(item)
  end
  table.sort(items)
  local parts = {}
  for _, item in ipairs(items) do
    parts[#parts + 1] = "[" .. item .. "] = true"
  end
  local set = #parts > 0 and ("{ " .. table.concat(parts, ", ") .. " }") or "{}"
  local name = s.name and string.format(", name = %q", s.name) or ""
  out[#out + 1] = string.format("  [%d] = { items = %s, at = %q%s },", id, set, day(s.at), name)
end
out[#out + 1] = "}"
local f = assert(io.open(SEEN, "w"))
f:write(table.concat(out, "\n"), "\n")
f:close()
-- Lay it out the way the gate expects (long item sets wrap over several lines).
assert(os.execute("stylua --config-path .stylua.toml " .. SEEN) == 0, "pool-seen: stylua failed on " .. SEEN)
print(string.format("pool-seen: %d merchants (%d new, %d updated)", #ids, added, changed))
