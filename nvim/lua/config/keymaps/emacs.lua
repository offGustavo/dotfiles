-- Emacs keybindings for insert mode, the command line and visual mode.
--
-- Terminology used below, borrowed from Emacs:
--   point  -- the position *between* two characters where text is inserted.
--             Represented as { row (1-based), col (0-based byte offset) }, so
--             `col` is the number of bytes before point on that line. This is
--             exactly how the cursor works in insert mode.
--   mark   -- the other end of the region. In visual mode the cursor is point
--             and the opposite end of the selection ("v") is the mark.
--   kill   -- delete text and save it on the kill ring. Consecutive kills
--             are merged into one entry, like in Emacs, so `C-k C-k` or
--             `M-d M-d` yank back as a single piece.
--
-- Words follow Emacs' definition: runs of letters and digits. Punctuation and
-- `_` are not part of a word (this matches `iskeyword` in config/options).

local M = {}

local api, fn = vim.api, vim.fn
local capitalize = require("offGustavo.capitalize")

local WORD = "[%w\128-\255]" -- letters, digits, any multibyte character
local NONWORD = "[^%w\128-\255]"

-- {{{ Buffer helpers

local function getline(row)
  return api.nvim_buf_get_lines(0, row - 1, row, true)[1]
end

local function last_row()
  return api.nvim_buf_line_count(0)
end

local function get_point()
  local pos = api.nvim_win_get_cursor(0)
  return pos[1], pos[2]
end

local function set_point(row, col)
  api.nvim_win_set_cursor(0, { row, col })
end

local function before(r1, c1, r2, c2)
  return r1 < r2 or (r1 == r2 and c1 < c2)
end

local function get_text(r1, c1, r2, c2)
  return table.concat(api.nvim_buf_get_text(0, r1 - 1, c1, r2 - 1, c2, {}), "\n")
end

--- Replace the text between two points; returns the point after the new text.
local function set_text(r1, c1, r2, c2, text)
  local lines = vim.split(text, "\n", { plain = true })
  api.nvim_buf_set_text(0, r1 - 1, c1, r2 - 1, c2, lines)
  if #lines == 1 then
    return r1, c1 + #lines[1]
  end
  return r1 + #lines - 1, #lines[#lines]
end

--- Byte length of the character that starts at `col` (0-based).
local function char_len(line, col)
  if col >= #line then
    return 0
  end
  return vim.str_utf_end(line, col + 1) + 1
end

--- Byte length of the character that ends right before `col` (0-based).
local function char_len_before(line, col)
  if col <= 0 then
    return 0
  end
  return 1 - vim.str_utf_start(line, col)
end

-- }}}

-- {{{ Word and character motions

--- End of the next word on `str` from byte offset `col`, or nil if none.
local function word_end_in(str, col)
  local s = str:find(WORD, col + 1)
  if not s then
    return nil
  end
  local e = str:find(NONWORD, s)
  return e and e - 1 or #str
end

--- Start of the previous word on `str` from byte offset `col`, or nil.
local function word_start_in(str, col)
  local head = str:sub(1, col)
  local last = head:find(WORD .. NONWORD .. "*$")
  if not last then
    return nil
  end
  return head:sub(1, last):find(WORD .. "+$") - 1
end

--- forward-word: point after the end of the next word, across lines.
local function forward_word(row, col)
  local last = last_row()
  while true do
    local line = getline(row)
    local e = word_end_in(line, col)
    if e then
      return row, e
    end
    if row == last then
      return row, #line
    end
    row, col = row + 1, 0
  end
end

--- backward-word: point at the start of the previous word, across lines.
local function backward_word(row, col)
  while true do
    local s = word_start_in(getline(row), col)
    if s then
      return row, s
    end
    if row == 1 then
      return 1, 0
    end
    row = row - 1
    col = #getline(row)
  end
end

local function forward_char(row, col)
  local line = getline(row)
  if col < #line then
    return row, col + char_len(line, col)
  elseif row < last_row() then
    return row + 1, 0
  end
  return row, col
end

local function backward_char(row, col)
  if col > 0 then
    return row, col - char_len_before(getline(row), col)
  elseif row > 1 then
    return row - 1, #getline(row - 1)
  end
  return row, col
end

-- }}}

-- {{{ Kill ring

local ring = {} ---@type string[] most recent first
local RING_MAX = 120
local last_kill ---@type { buf: integer, tick: integer, row: integer, col: integer }?
local last_yank ---@type { buf: integer, tick: integer, sr: integer, sc: integer, er: integer, ec: integer, idx: integer }?

local function push_ring(text)
  table.insert(ring, 1, text)
  ring[RING_MAX + 1] = nil
end

--- Everything copied or deleted in Vim lands in the unnamed register; make it
--- the newest kill so `C-y` behaves like Emacs' interprogram paste.
local function sync_ring()
  local lines = fn.getreg('"', 1, true) --[[@as string[] ]]
  if fn.getregtype('"') == "V" then
    lines[#lines + 1] = ""
  end
  local text = table.concat(lines, "\n")
  if text ~= "" and text ~= ring[1] then
    push_ring(text)
  end
end

--- Whether a kill starting now continues the previous one (nothing else
--- changed the buffer or moved point since), so the two should be merged.
local function continues_kill()
  local k = last_kill
  if not (k and ring[1]) then
    return false
  end
  local row, col = get_point()
  return k.buf == api.nvim_get_current_buf() and k.tick == vim.b.changedtick and k.row == row and k.col == col
end

--- Save `text` on the kill ring and in the unnamed register.
local function save_kill(text, backward, merge)
  if merge then
    ring[1] = backward and (text .. ring[1]) or (ring[1] .. text)
  else
    push_ring(text)
  end
  fn.setreg('"', ring[1], "c")
end

--- Kill the text between point and another position.
local function kill_to(row, col, backward)
  local pr, pc = get_point()
  local r1, c1, r2, c2 = pr, pc, row, col
  if before(r2, c2, r1, c1) then
    r1, c1, r2, c2 = r2, c2, r1, c1
  end
  if r1 == r2 and c1 == c2 then
    return
  end
  local merge = continues_kill()
  local text = get_text(r1, c1, r2, c2)
  set_text(r1, c1, r2, c2, "")
  set_point(r1, c1)
  save_kill(text, backward, merge)
  last_kill = { buf = api.nvim_get_current_buf(), tick = vim.b.changedtick, row = r1, col = c1 }
end

--- Insert `text` at point, leaving point after it, and remember it for M-y.
local function insert_yank(text, idx)
  local sr, sc = get_point()
  local er, ec = set_text(sr, sc, sr, sc, text)
  set_point(er, ec)
  last_yank = { buf = api.nvim_get_current_buf(), tick = vim.b.changedtick, sr = sr, sc = sc, er = er, ec = ec, idx = idx }
end

-- }}}

-- {{{ Insert-mode commands

function M.forward_char() set_point(forward_char(get_point())) end
function M.backward_char() set_point(backward_char(get_point())) end
function M.forward_word() set_point(forward_word(get_point())) end
function M.backward_word() set_point(backward_word(get_point())) end

function M.beginning_of_buffer()
  vim.cmd("normal! m'")
  set_point(1, 0)
end

function M.end_of_buffer()
  vim.cmd("normal! m'")
  local last = last_row()
  set_point(last, #getline(last))
end

--- C-k: kill to end of line; at end of line (or before only whitespace),
--- kill through the newline instead.
function M.kill_line()
  local row, col = get_point()
  local line = getline(row)
  if line:sub(col + 1):match("^%s*$") and row < last_row() then
    kill_to(row + 1, 0)
  else
    kill_to(row, #line)
  end
end

function M.kill_word() kill_to(forward_word(get_point())) end
function M.backward_kill_word()
  local row, col = backward_word(get_point())
  kill_to(row, col, true)
end

--- C-y: yank the most recent kill.
function M.yank()
  sync_ring()
  if ring[1] then
    insert_yank(ring[1], 1)
  end
end

--- M-y: right after a yank, replace it with the previous kill; otherwise pick
--- an entry from the kill ring (Emacs 28 `yank-from-kill-ring`).
function M.yank_pop()
  local y = last_yank
  local row, col = get_point()
  if y and y.buf == api.nvim_get_current_buf() and y.tick == vim.b.changedtick and y.er == row and y.ec == col then
    local idx = y.idx % #ring + 1
    set_text(y.sr, y.sc, y.er, y.ec, "")
    set_point(y.sr, y.sc)
    insert_yank(ring[idx], idx)
    return
  end
  sync_ring()
  if #ring == 0 then
    return
  end
  local win = api.nvim_get_current_win()
  vim.ui.select(ring, {
    prompt = "Yank from kill ring",
    format_item = function(s) return (s:gsub("\n", "⏎")) end,
  }, function(choice, idx)
    if not choice or not api.nvim_win_is_valid(win) then
      return
    end
    vim.schedule(function()
      api.nvim_set_current_win(win)
      set_point(row, col)
      insert_yank(choice, idx)
      local r, c = get_point()
      vim.cmd("startinsert")
      set_point(r, c)
    end)
  end)
end

--- C-t: swap the characters around point and move forward; at end of line
--- swap the two characters before point.
function M.transpose_chars()
  local row, col = get_point()
  local line = getline(row)
  if col == 0 or #line < 2 then
    return
  end
  if col >= #line then
    col = col - char_len_before(line, col)
  end
  local blen, alen = char_len_before(line, col), char_len(line, col)
  local b, a = line:sub(col - blen + 1, col), line:sub(col + 1, col + alen)
  set_text(row, col - blen, row, col + alen, a .. b)
  set_point(row, col + alen)
end

--- M-t: swap the word before point with the word after it.
function M.transpose_words()
  local s1r, s1c = backward_word(get_point())
  local e1r, e1c = forward_word(s1r, s1c)
  local e2r, e2c = forward_word(e1r, e1c)
  local s2r, s2c = backward_word(e2r, e2c)
  if before(s2r, s2c, e1r, e1c) then
    return -- no word after the first one
  end
  local w1 = get_text(s1r, s1c, e1r, e1c)
  local mid = get_text(e1r, e1c, s2r, s2c)
  local w2 = get_text(s2r, s2c, e2r, e2c)
  set_point(set_text(s1r, s1c, e2r, e2c, w2 .. mid .. w1))
end

--- M-u / M-l / M-c: change the case of the next word, moving past it.
local function case_word(transform)
  local sr, sc = get_point()
  local er, ec = forward_word(sr, sc)
  if not before(sr, sc, er, ec) then
    return
  end
  set_text(sr, sc, er, ec, transform(get_text(sr, sc, er, ec)))
  set_point(er, ec)
  return er, ec
end

function M.upcase_word() case_word(fn.toupper) end
function M.downcase_word() case_word(fn.tolower) end
function M.capitalize_word()
  local mode = fn.mode()
  if mode:match("^[vV\22]") then
    return capitalize.visual()
  end
  local row, col = case_word(capitalize.capitalize)
  -- In normal mode the cursor sits *on* a character, so point past a word at
  -- the end of a line would be clamped back onto its last letter, and the
  -- next M-c would capitalize that letter. Go to the next line instead.
  if mode == "n" and row and col >= #getline(row) and row < last_row() then
    set_point(row + 1, 0)
  end
end

-- }}}

-- {{{ Marking (M-@, M-h)

--- Select from `mark` to `point` (Emacs positions) in visual mode `vmode`,
--- leaving the cursor at point.
local function select_region(mr, mc, pr, pc, vmode)
  if fn.mode():match("^[vV\22]") then
    vim.cmd("normal! \27")
  end
  -- Emacs regions exclude the character at the far end; Vim's include it.
  if before(pr, pc, mr, mc) and vmode == "v" then
    mr, mc = backward_char(mr, mc)
  end
  set_point(mr, mc)
  vim.cmd("normal! " .. vmode)
  set_point(pr, pc)
end

--- Current region as Emacs positions: point, mark, and whether mark > point.
local function region()
  local v, cur = fn.getpos("v"), fn.getpos(".")
  local pr, pc, mr, mc = cur[2], cur[3] - 1, v[2], v[3] - 1
  local forward = not before(mr, mc, pr, pc)
  if forward and fn.mode() == "v" then
    mr, mc = mr, mc + char_len(getline(mr), mc) -- just past the selected char
  end
  return pr, pc, mr, mc, forward
end

--- M-@: mark from point to the end of the next word; repeating it extends
--- the region by one more word.
function M.mark_word()
  if fn.mode() == "v" then
    local pr, pc, mr, mc, forward = region()
    if forward then
      mr, mc = forward_word(mr, mc)
    else
      mr, mc = backward_word(mr, mc)
    end
    select_region(mr, mc, pr, pc, "v")
    return
  end
  local pr, pc = get_point()
  local mr, mc = forward_word(pr, pc)
  if before(pr, pc, mr, mc) then
    select_region(mr, mc, pr, pc, "v")
  end
end

--- Row Vim's `}` (forward = true) or `{` would move to from `row`.
local function paragraph_row(row, forward)
  local view = fn.winsaveview()
  set_point(row, 0)
  vim.cmd("keepjumps normal! " .. (forward and "}" or "{"))
  local target = get_point()
  fn.winrestview(view)
  return target
end

local function blank(row)
  return getline(row):match("^%s*$") ~= nil
end

--- M-h: mark the paragraph (with the blank line before it) linewise, point at
--- its start; repeating it extends the region by the next paragraph.
function M.mark_paragraph()
  local srow, erow
  if fn.mode() == "V" then
    local v, cur = fn.getpos("v")[2], fn.getpos(".")[2]
    srow, erow = math.min(v, cur), math.max(v, cur)
    if erow >= last_row() then
      return
    end
    erow = paragraph_row(erow + 1, true)
  else
    erow = paragraph_row(get_point(), true)
    srow = paragraph_row(erow, false)
  end
  if erow > srow and blank(erow) then
    erow = erow - 1
  end
  select_region(erow, 0, srow, 0, "V")
end

--- Not Emacs, but in the same spirit: select the current line linewise with
--- point at its start; repeating it moves the mark one more line away.
function M.mark_line()
  local pr, pc = get_point()
  if fn.mode() == "V" then
    local mr = fn.getpos("v")[2]
    if mr >= pr then
      mr = math.min(mr + 1, last_row())
    else
      mr = math.max(mr - 1, 1)
    end
    select_region(mr, 0, pr, pc, "V")
    return
  end
  select_region(pr, 0, pr, 0, "V")
end

-- }}}

-- {{{ Command-line commands

local function cmd_state()
  local line = fn.getcmdline()
  return line, fn.getcmdpos() - 1 -- 0-based col, like point
end

-- setcmdpos() is ignored from a mapping; setcmdline() with a position works.
function M.cmd_forward_word()
  local line, col = cmd_state()
  fn.setcmdline(line, (word_end_in(line, col) or #line) + 1)
end

function M.cmd_backward_word()
  local line, col = cmd_state()
  fn.setcmdline(line, (word_start_in(line, col) or 0) + 1)
end

local function cmd_kill(from, to, backward)
  local line = fn.getcmdline()
  if from == to then
    return
  end
  save_kill(line:sub(from + 1, to), backward, false)
  fn.setcmdline(line:sub(1, from) .. line:sub(to + 1), from + 1)
end

function M.cmd_kill_word()
  local line, col = cmd_state()
  cmd_kill(col, word_end_in(line, col) or #line)
end

function M.cmd_kill_line()
  local line, col = cmd_state()
  cmd_kill(col, #line)
end

function M.cmd_yank()
  sync_ring()
  if not ring[1] then
    return
  end
  local line, col = cmd_state()
  local text = ring[1]:gsub("\n", " ")
  fn.setcmdline(line:sub(1, col) .. text .. line:sub(col + 1), col + #text + 1)
end

-- }}}

-- {{{ Keymaps

local function map(mode, lhs, rhs, desc, opts)
  opts = vim.tbl_extend("force", { silent = true, desc = desc and ("Emacs: " .. desc) }, opts or {})
  for _, l in ipairs(type(lhs) == "table" and lhs or { lhs }) do
    vim.keymap.set(mode, l, rhs, opts)
  end
end

-- Motion
map("i", "<C-f>", M.forward_char, "forward-char")
map("i", "<C-b>", M.backward_char, "backward-char")
map("i", "<M-f>", M.forward_word, "forward-word")
map("i", "<M-b>", M.backward_word, "backward-word")
map("i", "<C-a>", "<Home>", "move-beginning-of-line")
map("i", "<C-e>", "<End>", "move-end-of-line")
map("i", "<C-p>", "<Up>", "previous-line")
map("i", "<C-n>", "<Down>", "next-line")
map("i", { "<M-{>", "<M-S-[>", "<C-Up>" }, "<C-o>{", "backward-paragraph")
map("i", { "<M-}>", "<M-S-]>", "<C-Down>" }, "<C-o>}", "forward-paragraph")
map("i", { "<M-lt>", "<M-S-,>" }, M.beginning_of_buffer, "beginning-of-buffer")
map("i", { "<M->>", "<M-S-.>" }, M.end_of_buffer, "end-of-buffer")
map({ "n", "x" }, { "<M-{>", "<M-S-[>", "<C-Up>" }, "{", "backward-paragraph")
map({ "n", "x" }, { "<M-}>", "<M-S-]>", "<C-Down>" }, "}", "forward-paragraph")
map({ "n", "x" }, { "<M-lt>", "<M-S-,>" }, "gg0", "beginning-of-buffer")
map({ "n", "x" }, { "<M->>", "<M-S-.>" }, "G$", "end-of-buffer")

-- Editing
map("i", "<C-d>", "<Del>", "delete-char")
map("i", "<C-k>", M.kill_line, "kill-line")
map("i", "<M-d>", M.kill_word, "kill-word")
map("i", { "<M-BS>", "<M-C-h>" }, M.backward_kill_word, "backward-kill-word")
map("i", "<C-y>", M.yank, "yank")
map("i", "<M-y>", M.yank_pop, "yank-pop")
map("i", "<C-t>", M.transpose_chars, "transpose-chars")
map("i", "<M-t>", M.transpose_words, "transpose-words")
map("i", "<M-u>", M.upcase_word, "upcase-word")
map("i", "<M-l>", M.downcase_word, "downcase-word")
map({ "n", "x", "i" }, "<M-c>", M.capitalize_word, "capitalize-word")
map("i", "<M-/>", "<C-p>", "dabbrev-expand") -- dabbrev searches backward first
map("i", "<C-/>", "<C-o>u")

-- Region (visual mode)
map("n", "<Plug>(emacs-mark-word)", M.mark_word)
map("x", "<Plug>(emacs-mark-word)", M.mark_word)
map("n", "<Plug>(emacs-mark-paragraph)", M.mark_paragraph)
map("x", "<Plug>(emacs-mark-paragraph)", M.mark_paragraph)
map({ "n", "x" }, { "<M-@>", "<M-S-2>" }, "<Plug>(emacs-mark-word)", "mark-word", { remap = true })
map({ "n", "x" }, "<M-S-h>", "<Plug>(emacs-mark-paragraph)", "mark-paragraph", { remap = true })
-- From insert mode select with <C-o>, so we land back in insert mode afterwards.
map("i", { "<M-@>", "<M-S-2>" }, "<C-o><Plug>(emacs-mark-word)", "mark-word", { remap = true })
map("i", "<M-S-h>", "<C-o><Plug>(emacs-mark-paragraph)", "mark-paragraph", { remap = true })
map("x", "<C-w>", "d", "kill-region")
map("x", "<M-w>", "y", "kill-ring-save")
map("x", "<C-g>", "<Esc>", "keyboard-quit")

-- Not Emacs: mark line(s), extending the region like M-@ and M-h.
map("n", "<Plug>(emacs-mark-line)", M.mark_line)
map("x", "<Plug>(emacs-mark-line)", M.mark_line)
map({ "n", "x" }, "<M-S-l>", "<Plug>(emacs-mark-line)", "mark line", { remap = true })
map("i", "<M-S-l>", "<C-o><Plug>(emacs-mark-line)", "mark line", { remap = true })

-- Command line (<M-BS> lives in config/keymaps/init.lua: it deletes path components)
map("c", "<C-a>", "<Home>", "move-beginning-of-line", { silent = false })
map("c", "<C-e>", "<End>", "move-end-of-line", { silent = false })
map("c", "<C-f>", "<Right>", "forward-char", { silent = false })
map("c", "<C-b>", "<Left>", "backward-char", { silent = false })
map("c", "<M-f>", M.cmd_forward_word, "forward-word")
map("c", "<M-b>", M.cmd_backward_word, "backward-word")
map("c", "<C-d>", "<Del>", "delete-char", { silent = false })
map("c", "<M-d>", M.cmd_kill_word, "kill-word")
map("c", "<C-k>", M.cmd_kill_line, "kill-line")
map("c", "<C-y>", M.cmd_yank, "yank")
map("c", "<C-g>", "<C-c>", "keyboard-quit")
map("c", "<C-o>", "<C-f>", "open command-line window")

-- Vim features displaced by the bindings above
map({ "i", "c" }, "<C-c><C-k>", "<C-k>", "insert digraph", { silent = false })
map("i", "<Tab>", "<C-t>", "indent")
map("i", "<S-Tab>", "<C-d>", "dedent")

-- }}}

require("offGustavo.cedit").setup({ key = "<M-x>" })
capitalize.setup({ key = "gz" })

return M
