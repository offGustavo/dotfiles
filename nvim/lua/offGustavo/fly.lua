-- fly.lua: a minimal vim-sneak clone for Neovim, with better f/t
-- s{c}{c} / S{c}{c}   jump forward / backward (z and Z after an operator)
-- s{c}<CR>            jump to a single character; s<CR> reuses the last search
-- f/F/t/T{c}          like Vim's, but they cross lines and highlight the targets
-- ; and ,             repeat / reverse the last fly or f/t
-- s/S, f/F, t/T       pressed again right after a jump: next / previous match
-- [count]             jumps to the count-th match; d3z{c}{c}, 2fx work too
-- .                   operators (dz{c}{c}, dfx, ct)...) are dot-repeatable
local M = {}
local modname = ... -- so the <Cmd> callback finds us whatever the module path

local config = {
  ignorecase = false, -- match case-insensitively
  smartcase = false, -- with ignorecase: an uppercase char makes it case-sensitive
  jumplist = true, -- add the starting point of a new fly to the jumplist
  multiline = true, -- let f/F/t/T search past the current line
}

local last -- { kind = "s"|"f"|"t", pat = string, back = boolean }
local active -- { win, buf, pos, match, kind }

local function t(keys)
  return vim.api.nvim_replace_termcodes(keys, true, true, true)
end

local ESC, CR = t("<Esc>"), t("<CR>")

local function is_operator()
  return vim.api.nvim_get_mode().mode:sub(1, 2) == "no"
end

local function literal(pat)
  local ignore = config.ignorecase and not (config.smartcase and pat:find("%u"))
  return (ignore and "\\c" or "\\C") .. "\\V" .. vim.fn.escape(pat, "\\")
end

-- Where the cursor lands: on the match for s/f, next to it for t/T
local function regex(kind, pat, back)
  if kind ~= "t" then
    return literal(pat)
  end
  if back then
    return literal(pat) .. "\\m\\zs\\_." -- the char after it
  end
  return "\\_.\\ze" .. literal(pat) -- the char before it
end

-- f/t stay on the current line unless multiline is set
local function stopline(kind)
  return (kind ~= "s" and not config.multiline) and vim.fn.line(".") or 0
end

local function clear()
  if not active then
    return
  end
  pcall(vim.fn.matchdelete, active.match, active.win)
  active = nil
end

-- True while the cursor is still where the last jump left it
local function flying()
  return active ~= nil
    and active.win == vim.api.nvim_get_current_win()
    and active.buf == vim.api.nvim_get_current_buf()
    and vim.deep_equal(active.pos, vim.api.nvim_win_get_cursor(0))
end

-- Silently read up to n characters, like native f/t. For fly (n > 1) <CR>
-- ends early (or reuses the last search). <Esc>, <C-c> or any special key
-- (<BS>, arrows...) cancels.
local function read_pattern(n)
  local chars = {} ---@type string[]?
  while #chars < n do
    local ok, char = pcall(vim.fn.getcharstr)
    if n > 1 and char == CR then
      if #chars == 0 then
        chars = (last and last.kind == "s") and { last.pat } or nil
      end
      break
    elseif not ok or char == ESC or char:byte() == 0x80 then
      chars = nil
      break
    else
      table.insert(chars, char)
    end
  end
  return chars and table.concat(chars)
end

local function search_flags(kind, back, first, new)
  local flags = back and "bW" or "W"
  -- A new t/T may "match" where the cursor already is, as in Vim: `ct)` right
  -- before a ")" changes nothing. Repeats skip ahead instead.
  if first and new and kind == "t" then
    flags = flags .. "c"
  end
  return flags
end

local function jump(kind, pat, back, count, new)
  clear()
  local operator = is_operator()
  local view = vim.fn.winsaveview()
  local re, stop = regex(kind, pat, back), stopline(kind)
  for i = 1, count do
    local flags = search_flags(kind, back, i == 1, new)
    -- "s" sets the ' mark, which adds a jumplist entry
    if i == 1 and new and kind == "s" and config.jumplist and not operator then
      flags = flags .. "s"
    end
    if vim.fn.search(re, flags, stop) == 0 then
      vim.fn.winrestview(view)
      return
    end
  end

  if not operator then
    vim.cmd("normal! zv") -- open folds
    local hl = literal(pat)
    if stop > 0 then
      hl = ("\\%%%dl"):format(stop) .. hl
    end
    active = {
      kind = kind,
      win = vim.api.nvim_get_current_win(),
      buf = vim.api.nvim_get_current_buf(),
      pos = vim.api.nvim_win_get_cursor(0),
      match = vim.fn.matchadd(kind == "s" and "Sneak" or "FlyChar", hl),
    }
  end
end

-- Called through <Cmd>; bytes avoid any quoting problems. Because the
-- pattern is baked into the command, "." replays it without prompting.
function M._jump(kind, back, count, new, ...)
  jump(kind, string.char(...), back, count, new)
end

local function command(kind, pat, back, count, new)
  local bytes = table.concat({ pat:byte(1, -1) }, ",")
  local call = ("lua require%q._jump(%q,%s,%d,%s,%s)"):format(
    modname, kind, tostring(back), count, tostring(new), bytes)
  local keys = t("<Cmd>") .. call .. CR
  -- <Cmd> motions are exclusive; forward f/t are inclusive in Vim
  if kind ~= "s" and not back and is_operator() then
    keys = "v" .. keys
  end
  return keys
end

local function repeat_keys(reverse)
  local back = last.back
  if reverse then
    back = not back
  end
  return command(last.kind, last.pat, back, vim.v.count1, false)
end

local function start(kind, back)
  return function()
    local operator = is_operator()
    -- "clever" keys: pressed again right after a jump, go to the next/previous match
    if not operator and flying() and last and last.kind == kind then
      return repeat_keys(back)
    end
    clear()
    local count = vim.v.count1
    local pat = read_pattern(kind == "s" and 2 or 1)
    if not pat or pat == "" then
      return operator and ESC or ""
    end
    last = { kind = kind, pat = pat, back = back }
    -- Don't let c/d/y run if there is nothing to move to
    if operator then
      local flags = search_flags(kind, back, true, true) .. "n"
      if vim.fn.search(regex(kind, pat, back), flags, stopline(kind)) == 0 then
          return ESC
      end
    end
    return command(kind, pat, back, count, true)
  end
end

function M.setup(opts)
  config = vim.tbl_extend("force", config, opts or {})

  local function map(modes, lhs, rhs, desc)
    vim.keymap.set(modes, lhs, rhs, { expr = true, replace_keycodes = false, silent = true, desc = desc })
  end

  map({ "n", "x" }, "s", start("s", false), "Fly forward")
  map("n", "S", start("s", true), "Fly backward")
  map("x", "Z", start("s", true), "Fly backward") -- leaves visual S for surround
  map("o", "z", start("s", false), "Fly forward")
  map("o", "Z", start("s", true), "Fly backward")

  local all = { "n", "x", "o" }
  map(all, "f", start("f", false), "Find char forward")
  map(all, "F", start("f", true), "Find char backward")
  map(all, "t", start("t", false), "Till char forward")
  map(all, "T", start("t", true), "Till char backward")

  for key, reverse in pairs({ [";"] = false, [","] = true }) do
    map(all, key, function()
      return last and repeat_keys(reverse) or key
    end, reverse and "Reverse last fly or f/t" or "Repeat last fly or f/t")
  end

  local group = vim.api.nvim_create_augroup("Fly", { clear = true })
  vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter", "WinLeave", "BufLeave" }, {
    group = group,
    callback = function(ev)
      if ev.event ~= "CursorMoved" or not flying() then
        clear()
      end
    end,
  })

  local function highlight()
    vim.api.nvim_set_hl(0, "Sneak", { default = true, link = "Search" })
    vim.api.nvim_set_hl(0, "FlyChar", { default = true, link = "Sneak" })
  end
  highlight()
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = highlight })
end

return M
