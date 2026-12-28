-- Capitalize words the way Emacs does (`capitalize-word`, `capitalize-region`):
-- a word is a run of letters and digits (`_` and punctuation split words);
-- its first character goes upper case and the rest lower case. Unlike
-- title-case plugins, no word is skipped ("of", "the", ALL CAPS ...).
--
--   gz{motion}  capitalize the text a motion covers (dot-repeatable)
--   gzz         capitalize [count] lines
--   {Visual}gz  capitalize the selection (charwise, linewise or blockwise)
--
-- The cursor ends at the start of the text, like Vim's `gU`.

local M = {}

local api, fn = vim.api, vim.fn

M.WORD = "[%w\128-\255]" -- letters, digits, any multibyte character

--- Capitalize every word in `s`.
function M.capitalize(s)
  return (s:gsub(M.WORD .. "+", function(w)
    local n = vim.str_utf_end(w, 1) + 1 -- bytes of the first character
    return fn.toupper(w:sub(1, n)) .. fn.tolower(w:sub(n + 1))
  end))
end

--- Capitalize the region between positions `p1` and `p2` (as `getpos()`
--- returns them) of visual type `vtype` ("v", "V" or CTRL-V). A word cut by
--- the region's edge is capitalized from that edge, as in Emacs.
function M.capitalize_region(p1, p2, vtype)
  local ranges = fn.getregionpos(p1, p2, { type = vtype })
  for _, r in ipairs(ranges) do
    local row = r[1][2]
    local line = api.nvim_buf_get_lines(0, row - 1, row, true)[1]
    local sc, ec = r[1][3] - 1, math.min(r[2][3], #line) -- 0-based, end exclusive
    if sc < ec then
      local text = line:sub(sc + 1, ec)
      local new = M.capitalize(text)
      if new ~= text then
        api.nvim_buf_set_text(0, row - 1, sc, row - 1, ec, { new })
      end
    end
  end
  if ranges[1] then
    api.nvim_win_set_cursor(0, { ranges[1][1][2], ranges[1][1][3] - 1 })
  end
end

--- Capitalize the current Visual selection and leave Visual mode.
function M.visual()
  local p1, p2, vtype = fn.getpos("v"), fn.getpos("."), fn.mode()
  api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
  M.capitalize_region(p1, p2, vtype)
end

--- 'operatorfunc' for `gz`.
function M.operator(type)
  local vtype = ({ char = "v", line = "V", block = "\22" })[type]
  M.capitalize_region(fn.getpos("'["), fn.getpos("']"), vtype)
end

local function start_operator()
  vim.o.operatorfunc = "v:lua.require'offGustavo.capitalize'.operator"
  return "g@"
end

function M.setup(opts)
  local key = (opts or {}).key or "gz"
  vim.keymap.set("n", key, start_operator, { expr = true, desc = "Capitalize {motion}" })
  vim.keymap.set("n", key .. key:sub(-1), function()
    return start_operator() .. "_"
  end, { expr = true, desc = "Capitalize line" })
  vim.keymap.set("x", key, M.visual, { desc = "Capitalize selection" })
end

return M
