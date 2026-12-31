-- Lazygit in a floating terminal, themed from the current colorscheme, whose
-- "edit" opens files in this Neovim.

local M = {}

local config = {
  commands = true, -- :Lazygit [log|stash|branch|status]
  key = "<leader>gg", -- false disables it
  theme = true, -- generate a lazygit theme from the colorscheme
  remote_edit = true, -- lazygit's "e" opens files in this Neovim
  ui = { border = "rounded", height = 0.9, width = 0.9 }, ---@type FloatUI
  keybindings = {}, -- terminal-mode keymaps in the lazygit buffer
  on_exit = function() vim.cmd.checktime() end, -- after a successful exit
}

local config_path = vim.fn.stdpath("cache") .. "/lazygit-nvim.yml"

local function color(groups, attr, fallback)
  for _, group in ipairs(groups) do
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group, link = false })
    if ok and hl[attr] then
      return string.format("#%06x", hl[attr])
    end
  end
  return fallback
end

local function gui_theme()
  local active = color({ "MatchParen", "Function", "Constant" }, "fg", "#89b4fa")
  local border = color({ "FloatBorder", "WinSeparator", "Comment" }, "fg", "#6c7086")
  local option_text = color({ "Function", "Identifier" }, "fg", "#89b4fa")
  local selected_bg = color({ "Visual", "CursorLine" }, "bg", "#313244")
  local unstaged = color({ "DiagnosticError", "ErrorMsg" }, "fg", "#f38ba8")
  local lines = { "gui:", "  theme:" }
  for _, kv in ipairs({
    { "activeBorderColor", active, true },
    { "inactiveBorderColor", border },
    { "optionsTextColor", option_text },
    { "selectedLineBgColor", selected_bg },
    { "selectedRangeBgColor", selected_bg },
    { "cherryPickedCommitBgColor", selected_bg },
    { "cherryPickedCommitFgColor", active },
    { "unstagedChangesColor", unstaged },
  }) do
    lines[#lines + 1] = ("    %s:\n      - '%s'"):format(kv[1], kv[2]) .. (kv[3] and "\n      - bold" or "")
  end
  return table.concat(lines, "\n")
end

-- Neovim exports $NVIM (its server address) into :terminal jobs, so these
-- hand files back to this Neovim instead of spawning a nested one.
local REMOTE_EDIT = vim.fn.has("win32") == 1
    and table.concat({
      "os:",
      "  edit: 'powershell -NoProfile -Command \"if ($env:NVIM) "
        .. "{ nvim --server $env:NVIM --remote-tab {{filename}} } else { nvim {{filename}} }\"'",
      "  editAtLine: 'powershell -NoProfile -Command \"if ($env:NVIM) "
        .. "{ nvim --server $env:NVIM --remote-tab {{filename}}; "
        .. "nvim --server $env:NVIM --remote-send '':{{line}}<CR>'' } else { nvim +{{line}} {{filename}} }\"'",
      "  editAtLineAndWait: 'nvim +{{line}} {{filename}}'",
      "  promptToReturnFromSubprocess: false",
    }, "\n")
  or table.concat({
    "os:",
    "  edit: 'nvim --server \"$NVIM\" --remote-tab {{filename}}'",
    "  editAtLine: 'nvim --server \"$NVIM\" --remote-tab {{filename}}; "
      .. "[ -z \"$NVIM\" ] || nvim --server \"$NVIM\" --remote-send \":{{line}}<CR>\"'",
    "  editAtLineAndWait: 'nvim +{{line}} {{filename}}'",
    "  promptToReturnFromSubprocess: false",
  }, "\n")

---Writes the generated config and returns the LG_CONFIG_FILE value, keeping
---the user's own lazygit config (if any) first so it still applies.
local function lg_config_file()
  if not (config.theme or config.remote_edit) then
    return nil
  end
  local sections = {}
  if config.remote_edit then
    sections[#sections + 1] = REMOTE_EDIT
  end
  if config.theme then
    sections[#sections + 1] = gui_theme()
  end
  vim.fn.writefile(vim.split(table.concat(sections, "\n"), "\n"), config_path)

  local home = os.getenv("XDG_CONFIG_HOME")
  home = (home and home ~= "") and home or (vim.env.HOME and vim.env.HOME .. "/.config")
  local user = home and home .. "/lazygit/config.yml"
  return (user and vim.uv.fs_stat(user)) and (user .. "," .. config_path) or config_path
end

---@param opts? { path?: string, subcmd?: string }
function M.open(opts)
  opts = opts or {}
  if vim.fn.executable("lazygit") ~= 1 then
    vim.notify("lazygit executable not found in PATH", vim.log.levels.ERROR)
    return
  end
  local cmd = { "lazygit" }
  if opts.subcmd and opts.subcmd ~= "" then
    cmd[2] = opts.subcmd
  end
  local file = lg_config_file()
  require("offGustavo.util.float").term(cmd, {
    ui = config.ui,
    filetype = "lazygit",
    keys = config.keybindings,
    cwd = (opts.path and opts.path ~= "") and vim.fn.expand(opts.path) or nil,
    env = file and { LG_CONFIG_FILE = file } or nil,
    on_exit = function(code)
      if code == 0 and config.on_exit then
        config.on_exit()
      end
    end,
  })
end

function M.setup(opts)
  config = vim.tbl_deep_extend("force", config, opts or {})
  if config.commands then
    vim.api.nvim_create_user_command("Lazygit", function(o) M.open({ subcmd = o.fargs[1] }) end, {
      nargs = "?",
      complete = function() return { "log", "stash", "branch", "status" } end,
    })
  end
  if config.key then
    vim.keymap.set("n", config.key, M.open, { desc = "Open lazygit" })
  end
end

return M
