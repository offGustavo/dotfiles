-- TabTerm: named terminals shown one at a time in a bottom split or a float,
-- with a winbar listing them like tabs.

local float = require("offGustavo.util.float")

local M = {}

local config = {
  -- Winbar
  separator_right = "",
  separator_left = "",
  separator_first = "",
  center = true,
  default_highlight = "%#Normal#",
  tab_highlight = "%#TablineSel#",
  -- Windows
  height = 20, -- bottom split height
  float = { border = "rounded", height = 0.8, width = 0.8 }, ---@type FloatUI
  -- Keymaps (modes n, i, x, t); false disables them
  prefix = "<M-m>", -- <prefix><prefix> toggle, <prefix><M-f> float, <prefix><M-n> new, <prefix><M-k> close, <prefix><M-1..9> go
}

local terms = {} ---@type { buf: integer, name: string }[]
local idx = 1
local win = nil ---@type integer|nil
local use_float = false -- kind of the last opened window

local function index_of(buf)
  for i, t in ipairs(terms) do
    if t.buf == buf then
      return i
    end
  end
end

local function is_float(w)
  return vim.api.nvim_win_get_config(w).relative ~= ""
end

---Valid window (in the current tabpage) showing a TabTerm terminal.
local function term_win()
  if win and vim.api.nvim_win_is_valid(win) and index_of(vim.api.nvim_win_get_buf(win)) then
    return win
  end
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if index_of(vim.api.nvim_win_get_buf(w)) then
      win = w
      return w
    end
  end
  win = nil
end

local function hl_bg(name)
  local bg = vim.api.nvim_get_hl(0, { name = name, link = false }).bg
  return bg and string.format("#%06x", bg) or "NONE"
end

local function render(w)
  if not (w and vim.api.nvim_win_is_valid(w)) then
    return
  end
  local cur = index_of(vim.api.nvim_win_get_buf(w))
  if not cur then
    vim.wo[w].winbar = ""
    return
  end
  vim.api.nvim_set_hl(0, "TabTermSeparator", { fg = hl_bg("TablineSel"), bg = hl_bg("Normal") })

  local c = config
  local parts = { c.default_highlight, c.center and "%=" or "" }
  for i, t in ipairs(terms) do
    if i == cur then
      parts[#parts + 1] = string.format(
        "%%#TabTermSeparator#%s%s %d:%s %%#TabTermSeparator#%s%%*",
        i == 1 and c.separator_first or c.separator_left, c.tab_highlight, i, t.name, c.separator_right
      )
    else
      parts[#parts + 1] = string.format("  %d:%s  ", i, t.name)
    end
  end
  parts[#parts + 1] = c.center and "%=" or ""
  vim.wo[w].winbar = table.concat(parts)
end

---Opens a TabTerm window showing `buf` and focuses it.
local function open_win(buf, as_float)
  use_float = as_float
  if as_float then
    _, win = float.open({ ui = config.float, buf = buf })
  else
    vim.cmd("botright " .. config.height .. "split")
    win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(win, buf)
  end
  return win
end

local function hide(w)
  if not is_float(w) then
    config.height = vim.api.nvim_win_get_height(w)
  end
  if #vim.api.nvim_tabpage_list_wins(0) > 1 then
    vim.api.nvim_win_close(w, true)
  end
  win = nil
end

---Shows terminal `i` (default: the current one) and focuses it, reusing the
---TabTerm window when there is one, else opening a split or a float.
local function show(i, as_float)
  idx = i or idx
  local w = term_win()
  if w then
    vim.api.nvim_set_current_win(w)
    vim.api.nvim_win_set_buf(w, terms[idx].buf)
  else
    w = open_win(terms[idx].buf, as_float == nil and use_float or as_float)
  end
  render(w)
end

---Creates a new terminal; `name` defaults to "termN".
---@param name? string
---@param as_float? boolean open in a float when no TabTerm window is visible
function M.new(name, as_float)
  local buf = vim.api.nvim_create_buf(false, true)
  local w = term_win()
  if w then
    vim.api.nvim_set_current_win(w)
    vim.api.nvim_win_set_buf(w, buf)
  else
    w = open_win(buf, as_float == nil and use_float or as_float)
  end

  vim.fn.jobstart(vim.o.shell, { term = true })
  vim.bo[buf].buflisted = false
  terms[#terms + 1] = { buf = buf, name = name or ("term" .. (#terms + 1)) }
  idx = #terms

  -- Keep the list in sync when the buffer is wiped by other means (:bw, ...)
  vim.api.nvim_create_autocmd("BufWipeout", {
    buffer = buf,
    once = true,
    callback = function()
      local i = index_of(buf)
      if i then
        table.remove(terms, i)
        idx = math.max(1, math.min(idx, #terms))
      end
    end,
  })

  render(w)
  vim.cmd.startinsert()
end

---Closes terminal `i`, or the one in the current window.
---@param i? integer
function M.close(i)
  i = i or index_of(vim.api.nvim_get_current_buf())
  local t = i and terms[i]
  if not t then
    vim.notify(i and ("TabTerm: terminal " .. i .. " doesn't exist") or "TabTerm: not a terminal buffer")
    return
  end

  local w = term_win()
  table.remove(terms, i)
  idx = math.max(1, math.min(idx, #terms))
  if w then
    if #terms > 0 then
      vim.api.nvim_win_set_buf(w, terms[idx].buf)
      render(w)
    else
      hide(w)
    end
  end
  vim.api.nvim_buf_delete(t.buf, { force = true })
end

local function toggle(as_float)
  local w = term_win()
  if w and is_float(w) == as_float then
    if w == vim.api.nvim_get_current_win() then
      hide(w)
    else
      vim.api.nvim_set_current_win(w)
    end
    return
  end
  if w then
    hide(w) -- visible in the other kind of window: move it
  end
  if #terms > 0 then
    show(nil, as_float)
  else
    M.new(nil, as_float)
  end
end

---Toggles the bottom split.
function M.toggle()
  toggle(false)
end

---Toggles the floating terminal.
function M.toggle_float()
  toggle(true)
end

---Renames a terminal: "N:name" renames terminal N, "name" the current one,
---nothing prompts for the name of the current one.
---@param input? string
function M.rename(input)
  if not input or input == "" then
    if not index_of(vim.api.nvim_get_current_buf()) then
      vim.notify("TabTerm: not a terminal buffer")
      return
    end
    vim.ui.input({ prompt = "New Name: " }, function(name)
      if name and name ~= "" then
        M.rename(name)
      end
    end)
    return
  end

  local i, name = input:match("^(%d+):(.+)$")
  i = tonumber(i) or index_of(vim.api.nvim_get_current_buf())
  name = name or input
  if not (i and terms[i]) then
    vim.notify("TabTerm: no such terminal")
    return
  end
  terms[i].name = name
  render(term_win())
end

---Shows terminal `i`.
---@param i integer
function M.go(i)
  if not terms[i] then
    vim.notify("TabTerm: terminal " .. tostring(i) .. " doesn't exist")
    return
  end
  show(i)
end

---@param opts? table see `config` above
function M.setup(opts)
  config = vim.tbl_deep_extend("force", config, opts or {})

  local cmd = vim.api.nvim_create_user_command
  cmd("TabTermToggle", M.toggle, { desc = "Toggle the TabTerm split" })
  cmd("TabTermFloat", M.toggle_float, { desc = "Toggle the TabTerm float" })
  cmd("TabTermNew", function(o) M.new(o.args ~= "" and o.args or nil) end, { nargs = "?" })
  cmd("TabTermClose", function(o) M.close(tonumber(o.args)) end, { nargs = "?" })
  cmd("TabTermRename", function(o) M.rename(o.args) end, { nargs = "?" })
  cmd("TabTermGo", function(o) M.go(tonumber(o.args) or 1) end, { nargs = "?" })

  local p = config.prefix
  if p then
    local modes = { "n", "i", "x", "t" }
    local map = function(lhs, fn, desc) vim.keymap.set(modes, p .. lhs, fn, { desc = desc }) end
    map(p, M.toggle, "TabTerm Toggle")
    map("<M-f>", M.toggle_float, "TabTerm Float")
    map("<M-n>", function() M.new() end, "TabTerm New")
    map("<M-k>", function() M.close() end, "TabTerm Close")
    for i = 1, 9 do
      map("<M-" .. i .. ">", function() M.go(i) end, "TabTerm Go " .. i)
    end
  end
end

return M
