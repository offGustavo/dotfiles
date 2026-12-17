-- Compilation mode on top of the builtin terminal

local M = {}
local last_cmd = ""
local BUF_NAME = "[compilation]"
local ns = vim.api.nvim_create_namespace("compilation")

local state = {
  job = nil, ---@type integer|nil
  buf = nil, ---@type integer|nil
  cwd = nil, ---@type string|nil
  killed = false,
}

---------------------------------------------------------------------------
-- Highlight groups (all `default`, so your colorscheme/config can override)
---------------------------------------------------------------------------
local function define_highlights()
  local links = {
    CompilationError = "DiagnosticError",
    CompilationWarning = "DiagnosticWarn",
    CompilationInfo = "DiagnosticInfo",
    CompilationLine = "String",
    CompilationColumn = "Number",
    CompilationSuccess = "DiagnosticOk",
    CompilationFail = "DiagnosticError",
    CompilationHeader = "Comment",
  }
  for group, link in pairs(links) do
    vim.api.nvim_set_hl(0, group, { link = link, default = true })
  end
end

---------------------------------------------------------------------------
-- Parsing
---------------------------------------------------------------------------
local KIND_GROUP = {
  error = "CompilationError",
  warning = "CompilationWarning",
  note = "CompilationInfo",
  info = "CompilationInfo",
}

---Find a severity word at the start of a text
---@return string|nil kind, integer|nil s, integer|nil e
local function find_kind(text)
  for _, word in ipairs({ "fatal error", "error", "warning", "note", "info" }) do
    local s, e = text:lower():find("^[%s:%-]*" .. word .. "%f[%A]")
    if s then
      return word == "fatal error" and "error" or word, e - #word + 1, e
    end
  end
end

-- Spans are { start, end } as returned by "()" captures: 1-based, end exclusive
local function location(file, fs, fe, lnum, ls, le, col, cs, ce)
  return {
    file = file,
    lnum = tonumber(lnum),
    col = tonumber(col),
    file_span = { fs, fe },
    lnum_span = { ls, le },
    col_span = col and { cs, ce } or nil,
    stop = ce or le,
  }
end

---Avoid matching timestamps, host:port and URLs
local function looks_like_file(name)
  if name:match("^//") or not name:match("%a") then
    return false
  end
  return name:match("[./]") ~= nil or name:match("[Mm]akefile$") ~= nil
end

---Extract the first file location of a line
---@param line string
---@return table|nil
local function parse(line)
  -- Python: File "x.py", line 3
  local fs, file, fe, ls, lnum, le = line:match('File "()([^"]+)()", line ()(%d+)()')
  if fs then
    return location(file, fs, fe, lnum, ls, le)
  end

  -- TypeScript / MSVC: x.ts(3,5): error
  local cs, col, ce
  fs, file, fe, ls, lnum, le, cs, col, ce = line:match("()([^%s:()\"']+)()%(()(%d+)(),()(%d+)()%)%s*:")
  if fs and looks_like_file(file) then
    return location(file, fs, fe, lnum, ls, le, col, cs, ce)
  end

  -- GNU style: x.c:3:5 (gcc, clang, go, rust, lua, node, grep -n)
  for s, name, e, s2, n, e2 in line:gmatch("()([^%s:()\"'%[%]<>=]+)():()(%d+)()") do
    if looks_like_file(name) then
      local c1, c, c2 = line:match("^:()(%d+)()", e2)
      return location(name, s, e, n, s2, e2, c, c1, c2)
    end
  end
end

---Severity of the location found on a row
local function location_kind(buf, row, line, loc)
  local kind = find_kind(line:sub(loc.stop))
  -- Rust prints the severity above the "--> file:line:col" line
  if not kind and line:match("^%s*%-%->") then
    local above = vim.api.nvim_buf_get_lines(buf, math.max(row - 3, 0), row, false)
    for i = #above, 1, -1 do
      kind = find_kind(above[i])
      if kind then
        break
      end
    end
  end
  return kind or "error"
end

---------------------------------------------------------------------------
-- Logical lines: the terminal hard-wraps long lines into several rows
---------------------------------------------------------------------------
local function width_of(buf)
  local win = vim.fn.win_findbuf(buf)[1]
  return win and vim.api.nvim_win_get_width(win) or vim.o.columns
end

---A row as wide as the window is assumed to continue on the next one
local function wraps(line, width)
  return vim.fn.strdisplaywidth(line) >= width
end

---Join the wrapped rows starting at `row` (0-based)
---@return string text, string[] parts
local function logical_line(buf, row, width)
  local parts = {}
  local total = vim.api.nvim_buf_line_count(buf)
  while row < total do
    local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
    table.insert(parts, line)
    if not wraps(line, width) then
      break
    end
    row = row + 1
  end
  return table.concat(parts), parts
end

---First row of the logical line that contains `row`
local function logical_start(buf, row, width)
  while row > 0 and wraps(vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1], width) do
    row = row - 1
  end
  return row
end

---------------------------------------------------------------------------
-- Highlighting
---------------------------------------------------------------------------
---Highlight the bytes [s, e) (1-based) of a logical line, across its rows
local function mark(buf, row, parts, s, e, group, priority)
  local offset = 0
  for i, part in ipairs(parts) do
    local from = math.max(s - 1 - offset, 0)
    local to = math.min(e - 1 - offset, #part)
    if from < to then
      vim.api.nvim_buf_set_extmark(buf, ns, row + i - 1, from, {
        end_col = to,
        hl_group = group,
        priority = priority or 4200,
      })
    end
    offset = offset + #part
  end
end

---Highlight from the row `first` (0-based) to the end of the buffer
local function highlight(buf, first)
  local width = width_of(buf)
  local total = vim.api.nvim_buf_line_count(buf)
  local row = logical_start(buf, math.min(first, total - 1), width)
  vim.api.nvim_buf_clear_namespace(buf, ns, row, -1)

  while row < total do
    local line, parts = logical_line(buf, row, width)
    local loc = parse(line)
    if loc then
      local group = KIND_GROUP[location_kind(buf, row, line, loc)]
      mark(buf, row, parts, loc.file_span[1], loc.file_span[2], "Underlined", 4100)
      mark(buf, row, parts, loc.file_span[1], loc.file_span[2], group)
      mark(buf, row, parts, loc.lnum_span[1], loc.lnum_span[2], "CompilationLine")
      if loc.col_span then
        mark(buf, row, parts, loc.col_span[1], loc.col_span[2], "CompilationColumn")
      end
    end

    local offset = loc and loc.stop or 1
    local kind, s, e = find_kind(line:sub(offset))
    if kind then
      mark(buf, row, parts, offset + s - 1, offset + e, KIND_GROUP[kind])
    end
    row = row + math.max(#parts, 1)
  end
end

---Re-highlight whenever the terminal writes to the buffer (batched)
local function watch(buf)
  local dirty ---@type integer|nil
  vim.api.nvim_buf_attach(buf, false, {
    on_lines = function(_, _, _, first)
      if dirty then
        dirty = math.min(dirty, first)
        return
      end
      dirty = first
      vim.defer_fn(function()
        local from = dirty
        dirty = nil
        if vim.api.nvim_buf_is_valid(buf) then
          highlight(buf, from)
        end
      end, 30)
    end,
  })
end

---------------------------------------------------------------------------
-- Navigation
---------------------------------------------------------------------------
---Directory that relative paths refer to on a row (follows `make -C`)
local function dir_at(buf, row)
  local stack = { state.cwd or vim.fn.getcwd() }
  for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, 0, row, false)) do
    local dir = line:match("Entering directory [`'](.+)'")
    if dir then
      table.insert(stack, dir)
    elseif line:match("Leaving directory") and #stack > 1 then
      table.remove(stack)
    end
  end
  return stack[#stack]
end

---A window that holds a normal file, so the compilation window stays put
local function target_win()
  local wins = { vim.fn.win_getid(vim.fn.winnr("#")) }
  vim.list_extend(wins, vim.api.nvim_tabpage_list_wins(0))
  for _, win in ipairs(wins) do
    if
      win ~= 0
      and vim.api.nvim_win_get_config(win).relative == ""
      and vim.bo[vim.api.nvim_win_get_buf(win)].buftype == ""
    then
      return win
    end
  end
  vim.cmd("aboveleft split")
  return vim.api.nvim_get_current_win()
end

--- Open the location under the cursor
function M.goto_location()
  local buf = vim.api.nvim_get_current_buf()
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local width = width_of(buf)
  row = logical_start(buf, row, width)
  local loc = parse((logical_line(buf, row, width)))
  if not loc then
    vim.notify("No location on this line", vim.log.levels.INFO)
    return
  end

  local path = loc.file
  if not path:match("^[/~]") then
    path = dir_at(buf, row) .. "/" .. path
  end
  path = vim.fn.fnamemodify(path, ":p")
  if vim.fn.filereadable(path) == 0 then
    vim.notify("File not found: " .. path, vim.log.levels.WARN)
    return
  end

  local win = target_win()
  local file_buf = vim.fn.bufadd(path)
  vim.bo[file_buf].buflisted = true
  vim.api.nvim_set_current_win(win)
  vim.cmd("normal! m'") -- so <C-o> goes back
  vim.api.nvim_win_set_buf(win, file_buf)

  local lnum = math.min(math.max(loc.lnum, 1), vim.api.nvim_buf_line_count(file_buf))
  vim.api.nvim_win_set_cursor(win, { lnum, math.max((loc.col or 1) - 1, 0) })
  vim.cmd("normal! zz")
end

--- Move to the next (1) or previous (-1) location in the compilation buffer
---@param step 1|-1
function M.jump(step)
  local buf = vim.api.nvim_get_current_buf()
  local width = width_of(buf)
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1 + step
  while row >= 0 and row < vim.api.nvim_buf_line_count(buf) do
    if logical_start(buf, row, width) == row and parse((logical_line(buf, row, width))) then
      vim.api.nvim_win_set_cursor(0, { row + 1, 0 })
      return
    end
    row = row + step
  end
  vim.notify("No more locations", vim.log.levels.INFO)
end

---------------------------------------------------------------------------
-- Compilation
---------------------------------------------------------------------------
---Get user Input
---@return string
local function get_user_cmd()
  return vim.fn.input({
    prompt = "$ ",
    default = last_cmd,
    completion = "shellcmdline",
  })
end

local function set_keymaps(buf)
  local function map(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = desc, nowait = true })
  end
  map("<CR>", M.goto_location, "Go to location")
  map("]e", function()
    M.jump(1)
  end, "Next location")
  map("[e", function()
    M.jump(-1)
  end, "Previous location")
  map("r", M.recompile, "Recompile")
  map("<C-c>", M.kill, "Kill running compilation")
  map("q", "<Cmd>close<CR>", "Close compilation window")
end

---A terminal buffer can't be reused, so each run gets a fresh one
---@return integer buf, integer win
local function new_buf()
  local old = state.buf
  local buf = vim.api.nvim_create_buf(false, true)
  local win = old and vim.api.nvim_buf_is_valid(old) and vim.fn.bufwinid(old) or -1
  if win == -1 then
    vim.cmd("botright 12split")
    win = vim.api.nvim_get_current_win()
  end
  vim.api.nvim_win_set_buf(win, buf)
  if old and vim.api.nvim_buf_is_valid(old) then
    vim.api.nvim_buf_delete(old, { force = true }) -- also stops its job
  end
  state.buf = buf
  return buf, win
end

---Show the result below the output, without writing into the terminal
local function show_status(buf, text, group)
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local last = #lines
  while last > 1 and lines[last] == "" do
    last = last - 1
  end
  local status_ns = vim.api.nvim_create_namespace("compilation_status")
  vim.api.nvim_buf_set_extmark(buf, status_ns, last - 1, 0, {
    virt_lines = { { { "" } }, { { text, group } } },
  })
  vim.notify(text)
end

--- Kill the running compilation
function M.kill()
  if not state.job then
    vim.notify("No compilation running", vim.log.levels.INFO)
    return
  end
  state.killed = true
  -- closing the PTY hangs up the whole process group
  vim.fn.jobstop(state.job)
end

--- Run user command in a terminal buffer
---@param cmd string|nil
function M.compile(cmd)
  if cmd == nil or cmd == "" then
    cmd = get_user_cmd()
  end

  if cmd == "" or cmd == nil then
    vim.notify("Empty input, provide an command to compile operation canceled", vim.log.levels.WARN)
    return
  end

  local previous = vim.api.nvim_get_current_win()
  state.job = nil -- the old job's on_exit is ignored from now on
  state.killed = false
  state.cwd = vim.fn.getcwd()
  local buf, win = new_buf()

  local job
  local opts = {
    cwd = state.cwd,
    on_exit = function(_, code)
      if state.job ~= job then
        return
      end
      local killed = state.killed
      state.job, state.killed = nil, false
      -- give the terminal a moment to draw the last output
      vim.defer_fn(function()
        if killed then
          show_status(buf, "Compilation killed", "CompilationFail")
        elseif code == 0 then
          show_status(buf, "Compilation finished", "CompilationSuccess")
        else
          show_status(buf, "Compilation exited abnormally with code " .. code, "CompilationFail")
        end
      end, 100)
    end,
  }

  -- the terminal attaches to the current buffer
  vim.api.nvim_win_call(win, function()
    if vim.fn.has("nvim-0.11") == 1 then
      opts.term = true
      job = vim.fn.jobstart(cmd, opts)
    else
      job = vim.fn.termopen(cmd, opts)
    end
  end)

  if job <= 0 then
    vim.notify("Failed to start command", vim.log.levels.ERROR)
    return
  end

  state.job = job
  last_cmd = cmd

  pcall(vim.api.nvim_buf_set_name, buf, BUF_NAME)
  vim.bo[buf].filetype = "compilation"
  vim.bo[buf].scrollback = 100000
  set_keymaps(buf)
  watch(buf)
  -- cursor on the last line makes the terminal follow the output
  vim.api.nvim_win_set_cursor(win, { vim.api.nvim_buf_line_count(buf), 0 })
  if vim.api.nvim_win_is_valid(previous) then
    vim.api.nvim_set_current_win(previous)
  end
end

--- Re run the last compilation
function M.recompile()
  M.compile(last_cmd)
end

function M.setup(opts)
  opts = opts or {}
  local map, new_command = vim.keymap.set, vim.api.nvim_create_user_command

  define_highlights()

  if opts.commands then
    new_command("Compile", function(o)
      M.compile(o.args)
    end, { nargs = "*", complete = "shellcmd" })
    new_command("Recompile", function()
      M.recompile()
    end, { nargs = 0 })
  end

  if opts.keymaps then
    map("n", "<M-C>", "<Cmd>Compile<Cr>", { desc = "Compile" })
    map("n", "<M-CR>", "<Cmd>Recompile<Cr>", { desc = "Recompile" })
  end
end

return M
