-- -- Comment
-- -- TODO:
-- -- FIX:
-- -- FIXME():
-- -- ISSUE(test):
-- -- PERF:
-- -- NOTE:
-- -- TASK:
-- -- TASK(20261108-1218):

local uv = vim.uv or vim.loop
local ns = vim.api.nvim_create_namespace("keyword_highlight")

---------------------------------------------------------------------------
-- Config
---------------------------------------------------------------------------
local config = {
  show_sign = true,
  throttle_ms = 40, -- at most one redraw per interval
  margin = 20, -- extra lines scanned above and below the window
  max_line_len = 1000, -- only the start of huge (minified) lines is scanned
  max_parse_bytes = 1024 * 1024, -- don't start a treesitter parse above this
  styles = {
    fix = { text_hl = "TodoFix", sign_hl = "TodoSignFix", ref = "DiagnosticError", icon = "" },
    hack = { text_hl = "TodoHack", sign_hl = "TodoSignHack", ref = "DiagnosticWarn", icon = "" },
    note = { text_hl = "TodoNote", sign_hl = "TodoSignNote", ref = "DiagnosticHint", icon = "" },
    perf = { text_hl = "TodoPerf", sign_hl = "TodoSignPerf", ref = "DiagnosticOk", icon = "" },
    todo = { text_hl = "TodoTodo", sign_hl = "TodoSignTodo", ref = "DiagnosticInfo", icon = "" },
    task = { text_hl = "TodoTask", sign_hl = "TodoSignTask", ref = "Boolean", icon = "" },
  },
  -- keywords must be uppercase letters only, at least 3 of them
  keywords = {
    FIX = "fix",
    BUG = "fix",
    ISSUE = "fix",
    HACK = "hack",
    NOTE = "note",
    WARN = "note",
    PERF = "perf",
    TASK = "task",
    TODO = "todo",
  },
}

-- Distinct keyword lengths, so a word needs only a few table lookups
local lengths = {}
do
  local seen = {}
  for word in pairs(config.keywords) do
    if not seen[#word] then
      seen[#word] = true
      lengths[#lengths + 1] = #word
    end
  end
  table.sort(lengths)
end

---------------------------------------------------------------------------
-- Highlight groups
---------------------------------------------------------------------------

local function set_style_hl(style)
  local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
  local signcol = vim.api.nvim_get_hl(0, { name = "SignColumn", link = false })
  local color = vim.api.nvim_get_hl(0, { name = style.ref, link = false }).fg

  -- keyword text: dark text on a colored badge
  vim.api.nvim_set_hl(0, style.text_hl, { fg = normal.bg, bg = color, bold = true })
  -- sign: colored icon on the sign column background
  vim.api.nvim_set_hl(0, style.sign_hl, { fg = color, bg = signcol.bg, bold = true })
end

local function define_groups()
  vim.api.nvim_set_hl(0, "Todo", { link = "Comment" })
  for _, style in pairs(config.styles) do
    set_style_hl(style)
  end
end

---------------------------------------------------------------------------
-- Comment detection
---------------------------------------------------------------------------

-- Returns the parser to use, or nil to fall back to :syntax
local function get_parser(buf)
  local highlighting = vim.treesitter.highlighter.active[buf] ~= nil
  local size = vim.api.nvim_buf_get_offset(buf, vim.api.nvim_buf_line_count(buf))
  if not highlighting and size > config.max_parse_bytes then
    return nil
  end
  local ok, parser = pcall(vim.treesitter.get_parser, buf)
  return ok and parser or nil
end

-- row/col are 0-indexed
local function in_comment(buf, row, col, use_ts)
  -- 1) Treesitter: walk up from the node under the position
  if use_ts then
    local ok, node = pcall(vim.treesitter.get_node, { bufnr = buf, pos = { row, col } })
    if ok and node then
      while node do
        if node:type():find("comment") then
          return true
        end
        node = node:parent()
      end
      return false
    end
  end

  -- 2) Fallback: classic :syntax groups (no parser available)
  for _, id in ipairs(vim.fn.synstack(row + 1, col + 1)) do
    if vim.fn.synIDattr(vim.fn.synIDtrans(id), "name") == "Comment" then
      return true
    end
  end
  return false
end

---------------------------------------------------------------------------
-- Matching
---------------------------------------------------------------------------

-- First keyword on `line` that sits inside a comment, e.g. "TODO:",
-- "FIXME():", "TASK(20261108-1218):". One pass over the line.
-- Returns start, finish (1-indexed, inclusive) and style, or nil.
local function find_keyword(buf, row, line, use_ts)
  if #line > config.max_line_len then
    line = line:sub(1, config.max_line_len)
  end
  -- every match needs a colon: cheap rejection for most lines
  if not line:find(":", 1, true) then
    return
  end

  local init = 1
  while true do
    local s, e = line:find("%f[%w]%u%u%u+", init)
    if not s then
      return
    end
    for _, len in ipairs(lengths) do
      local style_name = len <= e - s + 1 and config.keywords[line:sub(s, s + len - 1)]
      if style_name then
        local _, finish = line:find("^[^:%s]*:", s + len)
        if finish and in_comment(buf, row, s - 1, use_ts) then
          return s, finish, config.styles[style_name]
        end
      end
    end
    init = e + 1
  end
end

---------------------------------------------------------------------------
-- Rendering
---------------------------------------------------------------------------

-- Redraw the 0-indexed rows [first, last) of a window, skipping closed folds
local function render_range(win, buf, first, last, parser)
  -- parses only what changed; the range limits injected languages (0.10+)
  if parser then
    parser:parse({ first, last })
  end

  vim.api.nvim_buf_clear_namespace(buf, ns, first, last)
  local lines = vim.api.nvim_buf_get_lines(buf, first, last, false)

  vim.api.nvim_win_call(win, function()
    local i = 1
    while i <= #lines do
      local row = first + i - 1
      local fold_end = vim.fn.foldclosedend(row + 1)
      if fold_end ~= -1 and vim.fn.foldclosed(row + 1) ~= row + 1 then
        i = fold_end - first + 1 -- jump over the hidden lines
      else
        local s, finish, style = find_keyword(buf, row, lines[i], parser ~= nil)
        if s then
          vim.api.nvim_buf_set_extmark(buf, ns, row, s - 1, {
            end_col = finish,
            hl_group = style.text_hl,
            sign_text = config.show_sign and style.icon or nil,
            sign_hl_group = config.show_sign and style.sign_hl or nil,
            priority = 200,
          })
        end
        i = i + 1
      end
    end
  end)
end

local function update()
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.bo[buf].buftype == "" then
      local info = vim.fn.getwininfo(win)[1]
      local first = math.max(0, info.topline - 1 - config.margin)
      local last = math.min(vim.api.nvim_buf_line_count(buf), info.botline + config.margin)
      render_range(win, buf, first, last, get_parser(buf))
    end
  end
end

-- Throttle: bursts of events (typing, held j, mouse scroll) cause one redraw
local timer = uv.new_timer()
local pending = false

local function schedule_update()
  if pending then
    return
  end
  pending = true
  timer:start(
    config.throttle_ms,
    0,
    vim.schedule_wrap(function()
      pending = false
      update()
    end)
  )
end

---------------------------------------------------------------------------
-- Autocmds & initial run
---------------------------------------------------------------------------

local group = vim.api.nvim_create_augroup("KeywordHighlight", { clear = true })

vim.api.nvim_create_autocmd("ColorScheme", {
  group = group,
  desc = "Redefine custom Todo highlights",
  callback = function()
    define_groups()
    schedule_update()
  end,
})

vim.api.nvim_create_autocmd({
  "BufEnter",
  "BufWinEnter",
  "WinScrolled",
  "TextChanged",
  "TextChangedI",
  "TextChangedP",
}, {
  group = group,
  desc = "Refresh keyword highlights and signs",
  callback = schedule_update,
})

define_groups()
schedule_update()
