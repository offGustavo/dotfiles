-- sneak.lua: a minimal vim-sneak clone for Neovim
-- s{c}{c} / S{c}{c}   jump forward / backward (z and Z after an operator)
-- ; and ,             repeat / reverse (s and S also work right after a jump)
local M = {}

local config = { ignorecase = false }
local last -- { pat = string, back = boolean }
local last_was_sneak = false
local active -- { win, buf, pos, match }

local function t(keys)
  return vim.api.nvim_replace_termcodes(keys, true, true, true)
end

local function regex(pat)
  local case = config.ignorecase and "\\c" or "\\C"
  return case .. "\\V" .. vim.fn.escape(pat, "\\")
end

local function clear()
  if not active then
    return
  end
  pcall(vim.fn.matchdelete, active.match, active.win)
  active = nil
end

-- True while the cursor is still where the last sneak left it
local function sneaking()
  return active ~= nil
    and active.win == vim.api.nvim_get_current_win()
    and active.buf == vim.api.nvim_get_current_buf()
    and vim.deep_equal(active.pos, vim.api.nvim_win_get_cursor(0))
end

-- Read up to 2 characters. <CR> ends early (or reuses the last search).
local function read_pattern()
  local pat = ""
  for _ = 1, 2 do
    vim.api.nvim_echo({ { "sneak> " .. pat } }, false, {})
    local ok, char = pcall(vim.fn.getcharstr)
    if not ok or char == t("<Esc>") then
      pat = nil
      break
    end
    if char == t("<CR>") then
      if pat == "" then
        pat = last and last.pat
      end
      break
    end
    pat = pat .. char
  end
  vim.api.nvim_echo({ { "" } }, false, {})
  return pat
end

local function jump(pat, back, count)
  clear()
  local view = vim.fn.winsaveview()
  local flags = back and "bW" or "W"
  for _ = 1, count do
    if vim.fn.search(regex(pat), flags) == 0 then
      vim.fn.winrestview(view)
      vim.api.nvim_echo({ { "sneak: not found: " .. pat, "WarningMsg" } }, false, {})
      return
    end
  end
  vim.cmd("normal! zv") -- open folds

  if vim.api.nvim_get_mode().mode:sub(1, 2) ~= "no" then
    active = {
      win = vim.api.nvim_get_current_win(),
      buf = vim.api.nvim_get_current_buf(),
      pos = vim.api.nvim_win_get_cursor(0),
      match = vim.fn.matchadd("Sneak", regex(pat)),
    }
  end
end

-- Called through <Cmd>; bytes avoid any quoting problems
function M._jump(back, count, ...)
  jump(string.char(...), back, count)
end

local function command(pat, back, count)
  local bytes = table.concat({ pat:byte(1, -1) }, ",")
  return t("<Cmd>") .. ("lua require'sneak'._jump(%s,%d,%s)"):format(tostring(back), count, bytes) .. t("<CR>")
end

local function repeat_keys(reverse)
  local back = last.back
  if reverse then
    back = not back
  end
  return command(last.pat, back, vim.v.count1)
end

local function start(back)
  return function()
    local operator = vim.api.nvim_get_mode().mode:sub(1, 2) == "no"
    -- "clever-s": s/S right after a jump moves to the next/previous match
    if not operator and sneaking() then
      return repeat_keys(back)
    end
    local count = vim.v.count1
    local pat = read_pattern()
    if not pat or pat == "" then
      return operator and t("<Esc>") or ""
    end
    last, last_was_sneak = { pat = pat, back = back }, true
    -- Don't let c/d/y run if there is nothing to move to
    if operator and vim.fn.search(regex(pat), back and "bnW" or "nW") == 0 then
      return t("<Esc>")
    end
    return command(pat, back, count)
  end
end

function M.setup(opts)
  config = vim.tbl_extend("force", config, opts or {})

  local function map(modes, lhs, rhs, desc)
    vim.keymap.set(modes, lhs, rhs, { expr = true, replace_keycodes = false, silent = true, desc = desc })
  end

  map({ "n", "x" }, "s", start(false), "Sneak forward")
  map("n", "S", start(true), "Sneak backward")
  map("x", "Z", start(true), "Sneak backward") -- leaves visual S for surround
  map("o", "z", start(false), "Sneak forward")
  map("o", "Z", start(true), "Sneak backward")

  -- ; and , follow whichever came last: sneak or f/F/t/T
  for key, reverse in pairs({ [";"] = false, [","] = true }) do
    map({ "n", "x", "o" }, key, function()
      if last_was_sneak and last then
        return repeat_keys(reverse)
      end
      return key
    end, "Repeat sneak or f/t")
  end
  for _, key in ipairs({ "f", "F", "t", "T" }) do
    map({ "n", "x", "o" }, key, function()
      last_was_sneak = false
      clear()
      return key
    end)
  end

  local group = vim.api.nvim_create_augroup("Sneak", { clear = true })
  vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter", "WinLeave", "BufLeave" }, {
    group = group,
    callback = function(ev)
      if ev.event ~= "CursorMoved" or not sneaking() then
        clear()
      end
    end,
  })

  local function highlight()
    vim.api.nvim_set_hl(0, "Sneak", { default = true, link = "Search" })
  end
  highlight()
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = highlight })
end

return M
