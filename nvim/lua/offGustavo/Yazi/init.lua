-- Yazi in a floating terminal; the files picked in it are opened on exit.

local M = {}

local SELECTED = vim.fn.stdpath("cache") .. "/forge_yazi_selected_files"

---@enum OPEN_MODE
M.OPEN_MODE = { vsplit = "vsplit", split = "split", tabedit = "tabedit" }

local config = {
  commands = true, -- :Yazi, :Sex, :Vex, :Tex
  keys = { "<leader>fY", "<M-S-y>" }, -- normal-mode maps for :Yazi
  replace_netrw = false, -- open yazi instead of netrw for directories
  ui = { border = "rounded", height = 0.9, width = 0.9 }, ---@type FloatUI
  keybindings = {}, -- terminal-mode keymaps in the yazi buffer
}

---Buffers whose files exist, to drop the ones yazi deletes.
local function file_buffers()
  local names = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.fn.bufname(buf)
    if vim.fn.buflisted(buf) == 1 and vim.fn.filereadable(name) == 1 then
      names[#names + 1] = name
    end
  end
  return names
end

---Opens yazi; files selected in it are opened with `open_mode` (default :edit).
---@param path? string file or directory to focus
---@param open_mode? OPEN_MODE
function M.open(path, open_mode)
  if vim.fn.executable("yazi") ~= 1 then
    vim.notify("yazi executable not found in PATH", vim.log.levels.ERROR)
    return
  end
  vim.fn.delete(SELECTED)
  local before = file_buffers()
  local cmd = { "yazi", "--chooser-file", SELECTED }
  if path and path ~= "" then
    cmd[#cmd + 1] = path
  end

  require("offGustavo.util.float").term(cmd, {
    ui = config.ui,
    filetype = "yazi",
    keys = config.keybindings,
    on_exit = function(code, buf)
      if code ~= 0 then
        return
      end
      local mode = vim.b[buf].yazi_next_open_mode or open_mode
      local edit = vim.cmd[M.OPEN_MODE[mode] or "edit"]
      local selected = vim.fn.filereadable(SELECTED) == 1 and vim.fn.readfile(SELECTED) or {}
      vim.fn.delete(SELECTED)

      local dir
      for _, p in ipairs(selected) do
        if vim.fn.isdirectory(p) == 1 then
          dir = dir or p
        else
          edit(vim.fn.fnameescape(p))
        end
      end
      for _, name in ipairs(before) do
        if vim.fn.filereadable(name) ~= 1 then
          pcall(vim.cmd.bdelete, vim.fn.fnameescape(name))
        end
      end
      if dir then -- reopen yazi in the first selected directory
        M.open(dir, mode)
      end
    end,
  })
end

---Sets how the next selection is opened (call it from the yazi buffer).
---@param open_mode? OPEN_MODE
function M.set_next_open_mode(open_mode)
  vim.b.yazi_next_open_mode = open_mode
end

local function replace_netrw()
  vim.g.loaded_netrw = 1
  vim.g.loaded_netrwPlugin = 1
  pcall(vim.api.nvim_clear_autocmds, { group = "FileExplorer" })

  local function on_dir(buf)
    local name = vim.api.nvim_buf_get_name(buf)
    if name ~= "" and vim.fn.isdirectory(name) == 1 then
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
      M.open(name)
    end
  end
  vim.api.nvim_create_autocmd("BufEnter", { callback = function(a) on_dir(a.buf) end })
  if vim.v.vim_did_enter == 1 then
    on_dir(vim.api.nvim_get_current_buf())
  end
end

function M.setup(opts)
  config = vim.tbl_deep_extend("force", config, opts or {})
  if config.replace_netrw then
    replace_netrw()
  end
  if config.commands then
    local cmd = vim.api.nvim_create_user_command
    cmd("Yazi", function(o) M.open(o.args) end, { nargs = "?", complete = "file" })
    cmd("Sex", function() M.open(nil, M.OPEN_MODE.split) end, {})
    cmd("Vex", function() M.open(nil, M.OPEN_MODE.vsplit) end, {})
    cmd("Tex", function() M.open(nil, M.OPEN_MODE.tabedit) end, {})
  end
  for _, lhs in ipairs(config.keys or {}) do
    vim.keymap.set("n", lhs, M.open, { desc = "Open Yazi" })
  end
end

return M
