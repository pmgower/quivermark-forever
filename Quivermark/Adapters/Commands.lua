-- Commands: /qm (or /quivermark) shows or hides the window. /qm <text> opens
-- it with that search, e.g. /qm heavy shot or /qm stormwind.
local _, ns = ...
local Commands = {}
ns.Commands = Commands

function Commands.Run(msg)
  local text = (msg or ""):match("^%s*(.-)%s*$")
  if text == "" then
    ns.MainWindow.Toggle()
  else
    ns.MainWindow.Show(text)
  end
end

SLASH_QUIVERMARK1, SLASH_QUIVERMARK2 = "/qm", "/quivermark"
SlashCmdList.QUIVERMARK = Commands.Run
