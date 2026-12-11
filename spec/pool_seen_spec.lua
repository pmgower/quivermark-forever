-- scripts/pool-seen.lua merges players' SavedVariables into the shipped sightings.
local function write(path, text)
  local f = assert(io.open(path, "w"))
  f:write(text)
  f:close()
end

local function read(path)
  local f = assert(io.open(path))
  local text = f:read("*a")
  f:close()
  return text
end

describe("pool-seen", function()
  local seen, saved = os.tmpname(), os.tmpname()

  before_each(function()
    write(seen, read("Quivermark/Data/Seen.lua"))
    write(
      saved,
      [[
QuivermarkDB = { ["seen"] = {
  [789] = { ["items"] = { [2512] = true }, ["at"] = 1800000000, ["name"] = "Kimberly Hiett" },
  [6028] = { ["items"] = { [2512] = true }, ["at"] = 1700000000, ["name"] = "Burkrum" },
  [228] = "junk",
} }
]]
    )
  end)

  local function pool()
    assert(os.execute("QM_SEEN=" .. seen .. " lua5.1 scripts/pool-seen.lua " .. saved .. " >/dev/null") == 0)
    local ns = {}
    assert(loadfile(seen))("Quivermark", ns)
    return ns.Seen, read(seen)
  end

  it("adds new sightings and keeps newer shipped ones and their comments", function()
    local pooled, text = pool()
    assert.are.same({ items = { [2512] = true }, at = "2027-01-15", name = "Kimberly Hiett" }, pooled[789])
    assert.are.same({}, pooled[6028].items) -- the shipped 2026-12-11 sighting is newer than 2023
    assert.is_nil(pooled[228])
    assert.matches("he sells only armor", text, 1, true)
  end)

  it("changes nothing when run again", function()
    local _, first = pool()
    local _, second = pool()
    assert.are.equal(first, second)
  end)
end)
