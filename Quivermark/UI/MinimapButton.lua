-- MinimapButton: the LibDBIcon button. Click shows or hides the window.
-- Position lives in QuivermarkDB.minimapIcon, in LibDBIcon's own format.
local _, ns = ...
local MinimapButton = {}
ns.MinimapButton = MinimapButton

local NAME = "Quivermark"

function MinimapButton.TooltipLines()
  return {
    "Quivermark",
    "Find the nearest vendor for your arrows or shots.",
    "|cff9fd0ffClick:|r show or hide the window",
    "|cff9fd0ffDrag:|r move this button",
  }
end

function MinimapButton.Init(db)
  local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
  local icon = LibStub and LibStub("LibDBIcon-1.0", true)
  if not (ldb and icon) then
    return
  end
  local obj = ldb:NewDataObject(NAME, {
    type = "launcher",
    text = NAME,
    icon = "Interface\\AddOns\\Quivermark\\Media\\quivermark",
    OnClick = function()
      ns.MainWindow.Toggle()
    end,
    OnTooltipShow = function(tt)
      for i, line in ipairs(MinimapButton.TooltipLines()) do
        if i == 1 then
          tt:AddLine(line, 0.73, 0.83, 0.96)
        else
          tt:AddLine(line, 1, 1, 1, true)
        end
      end
    end,
  })
  icon:Register(NAME, obj, db.minimapIcon)
end
