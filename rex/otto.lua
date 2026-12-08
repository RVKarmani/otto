-- Otto, the work orchestrator, in Rex's command palette: what needs you, the inbox, and every effort's tabs.
-- Loaded from ~/.config/rex/init.lua with require("otto"); ~/.config/rex/otto.lua links here.
-- `otto palette` builds the list and carries out the choice; this file only shows it and switches the app.

local HOME = os.getenv("HOME")
local OTTO = HOME .. "/.agents/skills/otto/bin/otto"
-- The server's own PATH may lack the rex CLI and Homebrew, both of which otto runs.
local PATH = table.concat({
  HOME .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS",
  "/opt/homebrew/bin", "/usr/local/bin", "/usr/bin", "/bin",
}, ":")

local function otto(args)
  local argv = { OTTO }
  for _, arg in ipairs(args) do argv[#argv + 1] = arg end
  local result, err = rex.exec(argv, { timeout = 20, env = { PATH = PATH } })
  if result == nil then error(err, 0) end
  if not result.ok then error(result.stderr ~= "" and result.stderr or "otto failed", 0) end
  return rex.json.decode(result.stdout)
end

rex.action{
  name        = "otto_go",
  title       = "Otto: Go to…",
  description = "Jump to a tab that needs you, open an inbox item's details, or go to any effort's tab.",
  category    = "Otto",
  keywords    = "otto orchestrator effort inbox needs tab lead",
  run         = function(ctx, args)
    local items = otto({ "palette", "items" })
    if #items == 0 then return end
    local choice = rex.ui.pick{ title = "Otto", placeholder = "Filter needs, inbox and tabs", items = items }
    if choice == nil then return end
    local step = otto({ "palette", "choose", choice })
    -- A choice can open a further list, such as the inbox; an inbox item opens its details in a floating pane.
    for _ = 1, 3 do
      if step.ask == nil then break end
      local answer = rex.ui.pick{ title = step.ask.title, placeholder = step.ask.placeholder, items = step.ask.items }
      if answer == nil then return end
      step = otto({ "palette", "choose", answer })
    end
    if step.select ~= nil then
      rex.client.queue("session.select", step.select)
    end
  end,
}

rex.bind("alt+cmd+o", "otto_go")

-- After a Rex server restart the master table and each overview pane start again, like the agents beside them.
-- Rex sees these panes' process as the otto script (Python runs it), so a detect rule matches its command line.
-- The orch_* rules match panes started under the names from before the rename (bin/orch, ~/.agents/orchestrator).
local OTTO_HOME = HOME .. "/.agents/otto"
rex.set("resume.trust.otto_master", {
  command = { OTTO, "--home", OTTO_HOME, "master" },
  detect  = true,
})
rex.set("resume.trust.otto_pane", {
  command = { OTTO, "--home", OTTO_HOME, "pane", rex.match.name, rex.match.name },
  detect  = true,
})
local ORCH = HOME .. "/.agents/skills/work-orchestrator/bin/orch"
local ORCH_HOME = HOME .. "/.agents/orchestrator"
rex.set("resume.trust.orch_master", {
  command = { ORCH, "--home", ORCH_HOME, "master" },
  detect  = true,
})
rex.set("resume.trust.orch_pane", {
  command = { ORCH, "--home", ORCH_HOME, "pane", rex.match.name, rex.match.name },
  detect  = true,
})
