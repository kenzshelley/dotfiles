local M = {}

---Use native Ghostty/cmux splits only for a local session outside a multiplexer.
function M.uses_native_splits()
  return vim.env.TERM_PROGRAM == "ghostty"
    and vim.fn.has("macunix") == 1
    and not vim.env.TMUX
    and not vim.env.ZELLIJ
    and vim.env.HERDR_ENV ~= "1"
    -- herdr-core terminals may inherit TERM_PROGRAM=ghostty from their launcher.
    and not vim.env.HC_TERMINAL_ID
    and not vim.env.SSH_CONNECTION
end

---Use Rex panes only for a local session directly inside Rex.
function M.uses_rex()
  return vim.env.TERM_PROGRAM == "rex"
    and vim.env.REX_BLOCK ~= nil
    and not vim.env.TMUX
    and not vim.env.ZELLIJ
    and vim.env.HERDR_ENV ~= "1"
    and not vim.env.HC_TERMINAL_ID
    and not vim.env.SSH_CONNECTION
end

---Whether smart-splits, rather than a multiplexer's own plugin, handles navigation.
function M.uses_smart_splits()
  return M.uses_native_splits() or M.uses_rex()
end

return M
