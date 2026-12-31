-- Shared floating window / terminal helpers for TabTerm, Lazygit and Yazi.

local M = {}

---@class FloatUI
---@field border? string  see ':h nvim_open_win'
---@field height? number  0 to 1 (fraction of the editor)
---@field width? number   0 to 1
---@field x? number       0 to 1 (left to right)
---@field y? number       0 to 1 (top to bottom)

---@type FloatUI
M.default_ui = { border = "rounded", height = 0.9, width = 0.9, x = 0.5, y = 0.5 }

---@param ui? FloatUI
function M.dimensions(ui)
  ui = vim.tbl_extend("force", M.default_ui, ui or {})
  local height = math.ceil(vim.o.lines * ui.height)
  local width = math.ceil(vim.o.columns * ui.width)
  return {
    height = height,
    width = width,
    row = math.max(0, math.ceil((vim.o.lines - height) * ui.y - 1)),
    col = math.ceil((vim.o.columns - width) * ui.x),
  }
end

---Opens a floating window that follows editor resizes.
---@param opts? { ui?: FloatUI, buf?: integer, filetype?: string, keys?: table<string, string> }
---@return integer buf, integer win
function M.open(opts)
  opts = opts or {}
  local ui = opts.ui or {}
  local buf = opts.buf or vim.api.nvim_create_buf(false, true)
  local win = vim.api.nvim_open_win(buf, true, vim.tbl_extend("force", {
    relative = "editor",
    style = "minimal",
    border = ui.border or M.default_ui.border,
  }, M.dimensions(ui)))

  vim.wo[win].winhl = "NormalFloat:Normal"
  if opts.filetype then
    vim.bo[buf].filetype = opts.filetype
  end
  for lhs, rhs in pairs(opts.keys or {}) do
    vim.keymap.set("t", lhs, rhs, { buffer = buf, silent = true })
  end

  vim.api.nvim_create_autocmd("VimResized", {
    callback = function()
      if not vim.api.nvim_win_is_valid(win) then
        return true -- window is gone: drop this autocmd
      end
      vim.api.nvim_win_set_config(win, M.dimensions(ui))
    end,
  })

  return buf, win
end

---Runs `cmd` in a floating terminal. The float is closed and the previous
---window focused when the process exits, then `opts.on_exit(code, buf)` runs.
---@param cmd string|string[]
---@param opts? { ui?: FloatUI, filetype?: string, keys?: table<string, string>, cwd?: string, env?: table, on_exit?: fun(code: integer, buf: integer) }
---@return integer buf, integer win
function M.term(cmd, opts)
  opts = opts or {}
  local prev = vim.api.nvim_get_current_win()
  local buf, win = M.open(opts)

  vim.fn.jobstart(cmd, {
    term = true,
    cwd = opts.cwd,
    env = opts.env,
    on_exit = function(_, code)
      vim.schedule(function()
        if vim.api.nvim_win_is_valid(win) then
          vim.api.nvim_win_close(win, true)
        end
        if vim.api.nvim_win_is_valid(prev) then
          vim.api.nvim_set_current_win(prev)
        end
        if opts.on_exit then
          opts.on_exit(code, buf)
        end
        if vim.api.nvim_buf_is_valid(buf) then
          pcall(vim.api.nvim_buf_delete, buf, { force = true })
        end
      end)
    end,
  })

  vim.cmd.startinsert()
  return buf, win
end

return M
