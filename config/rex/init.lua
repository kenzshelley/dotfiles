-- Prefix forwarding keeps Ctrl+X available to terminal programs.
rex.bind("ctrl+x>ctrl+x", "pane.send_key", { key = "ctrl+x" })

-- tmux bindings win shared keys, as requested.
rex.bind("ctrl+x>[", "pane.copy_mode.enter")
rex.bind("ctrl+x>shift+r", "client.config.reload")
rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+x>r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("ctrl+x>j", "pane.resize", { amount = 2, direction = "down" })
rex.bind("repeat/j", "pane.resize", { amount = 2, direction = "down" })
rex.bind("ctrl+x>k", "pane.resize", { amount = 2, direction = "up" })
rex.bind("repeat/k", "pane.resize", { amount = 2, direction = "up" })
rex.bind("ctrl+x>ctrl+h", "pane.resize", { amount = 2, direction = "left" })
rex.bind("repeat/ctrl+h", "pane.resize", { amount = 2, direction = "left" })
rex.bind("ctrl+x>l", "pane.resize", { amount = 2, direction = "right" })
rex.bind("repeat/l", "pane.resize", { amount = 2, direction = "right" })
rex.bind("ctrl+x>h", "pane.split", { direction = "right" })
rex.bind("ctrl+x>v", "pane.split", { direction = "down" })
rex.bind("ctrl+x>e", "pane.balance")
rex.bind("ctrl+x>left", "pane.focus", { direction = "left" })
rex.bind("ctrl+x>down", "pane.focus", { direction = "down" })
rex.bind("ctrl+x>up", "pane.focus", { direction = "up" })
rex.bind("ctrl+x>right", "pane.focus", { direction = "right" })
rex.bind("ctrl+x>o", "pane.focus_next")
rex.bind("ctrl+x>z", "pane.zoom")
rex.bind("ctrl+x>x", "pane.close")
rex.bind("ctrl+x>c", "client.tab.new")
rex.bind("ctrl+x>,", "client.tab.rename")
rex.bind("ctrl+x>p", "client.tab.previous")
rex.bind("ctrl+x>n", "client.tab.next")
rex.bind("ctrl+x>1", "client.tab.goto", { index = 1 })
rex.bind("ctrl+x>2", "client.tab.goto", { index = 2 })
rex.bind("ctrl+x>3", "client.tab.goto", { index = 3 })
rex.bind("ctrl+x>4", "client.tab.goto", { index = 4 })
rex.bind("ctrl+x>5", "client.tab.goto", { index = 5 })
rex.bind("ctrl+x>6", "client.tab.goto", { index = 6 })
rex.bind("ctrl+x>7", "client.tab.goto", { index = 7 })
rex.bind("ctrl+x>8", "client.tab.goto", { index = 8 })
rex.bind("ctrl+x>9", "client.tab.goto", { index = 9 })
rex.bind("ctrl+x>shift+7", "client.tab.close")
rex.bind("ctrl+x>s", "session.switch")
rex.bind("ctrl+x>w", "session.switch")
rex.bind("ctrl+x>shift+n", "session.next")
rex.bind("ctrl+x>shift+p", "session.previous")
rex.bind("ctrl+x>shift+s", "client.settings")
rex.bind("ctrl+x>.", "session.rename")

rex.action({
  name = "browser",
  title = "Open Browser Pane",
  run = function(ctx)
    local _, err = rex.session.new_split({
      anchor_id = ctx.block_id,
      direction = "horizontal",
      side = "after",
      focus = true,
      layout = rex.layout.block({
        flavor = "com.superlogical.terminal.shell",
        options = { command = { "/opt/homebrew/bin/terminal-browser" } },
      }),
    })
    if err then error(err, 0) end
  end,
})
rex.bind("ctrl+x>t", "browser")

-- Ctrl+h/j/k/l move between panes. Neovim gets the key when it is in front, and
-- smart-splits-backend-rex moves to the next Rex pane at a Neovim edge.
local function is_nvim(block_id)
  local res = rex.block.call("com.superlogical.terminal", "process", { block_id = block_id })
  local fg = res and res.foreground or {}
  for _, name in ipairs({ fg.name or "", fg.argv0 or "" }) do
    if name:match("[^/]*$"):match("^n?vim") then return true end
  end
  return false
end

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+" .. key, function(ctx)
    if is_nvim(ctx.block_id) then return false end
    rex.session.focus_direction({ direction = direction })
    return true
  end)
end

-- The worktree the Claude session in this pane last used, or nil. Claude's own
-- process stays in the directory it was started in.
local function claude_worktree(block_id)
  local res = rex.block.call("com.superlogical.terminal", "program_resume_records", { block_id = block_id })
  for _, record in ipairs(res and res.records or {}) do
    local id = record.program == "claude" and table.concat(record.command or {}, " "):match("%-%-resume (%x[%x-]+)")
    if id then
      local script = os.getenv("HOME") .. "/.config/rex/claude_worktree.py"
      local r = rex.exec({ "/usr/bin/python3", script, id }, { timeout = 3 })
      local path = r and r.ok and r.stdout:match("[^\n]+")
      if path then return path end
    end
  end
end

-- reviewr.nvim: Cmd+R shows or hides a review beside the focused pane.
-- Loaded from lazy.nvim's copy; guarded so a missing plugin can't break this file.
do
  local data_home = os.getenv("XDG_DATA_HOME") or os.getenv("HOME") .. "/.local/share"
  local ok, reviewr = pcall(dofile, data_home .. "/nvim/lazy/reviewr.nvim/rex/reviewr/init.lua")
  if ok then
    -- A new review starts in the agent's worktree when it has one.
    local toggle, command = reviewr.toggle, reviewr.config.command
    reviewr.toggle = function(ctx)
      local found, path = pcall(claude_worktree, ctx.block_id or rex.block_id)
      reviewr.config.command = found and path
        and "cd " .. path:gsub("([ |%%#\\])", "\\%1") .. " | " .. command
        or command
      return toggle(ctx)
    end
    reviewr.setup()
  end
end
