-- Compilation mode on top of the quickfix list
--
-- :Compile runs a command and streams its whole output into a quickfix list,
-- framed like Emacs' compilation buffer:
--
--   -*- mode: compilation; default-directory: "~/project/" -*-
--   Compilation started at Sat Dec 20 10:00:00
--
--   make -k
--   main.c:3:5: error: expected ';'          <- a real entry (:cnext, <CR>, ...)
--   make: *** [Makefile:2: all] Error 1      <- plain text
--
--   Compilation exited abnormally with code 2 at Sat Dec 20 10:00:01, duration 0.42 s
--
-- With `quickfix = true` it also takes over every quickfix and location list
-- window, the way quicker.nvim does: the windows stay native (so :copen,
-- :lopen, :cclose, :lwindow, :cnext, plugins, ... all keep working) but their
-- buffers are rendered as "file:line:col: text", highlighted and mapped.

local M = {}
local last = { cmd = "", cwd = nil } ---@type {cmd: string, cwd: string|nil}
local HEIGHT = 12
local QFTF = "v:lua.require'compile'.quickfixtextfunc"
local ns = vim.api.nvim_create_namespace("compilation")

local state = {
  job = nil, ---@type integer|nil
  killed = false,
  all_lists = false, -- render every list, not only compilations
  decorated = {}, ---@type table<integer, {id: integer, n: integer}>  per quickfix buffer
}

---------------------------------------------------------------------------
-- Highlight groups (all `default`, so your colorscheme/config can override)
---------------------------------------------------------------------------
local function define_highlights()
  local links = {
    CompilationError = "DiagnosticError",
    CompilationWarning = "DiagnosticWarn",
    CompilationInfo = "DiagnosticInfo",
    CompilationFile = "Directory",
    CompilationLine = "String",
    CompilationColumn = "Number",
    CompilationSuccess = "DiagnosticOk",
    CompilationFail = "DiagnosticError",
    CompilationHeader = "Comment",
    CompilationCommand = "Title",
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
local KIND_TYPE = { error = "E", warning = "W", note = "N", info = "I" }
local TYPE_GROUP = {
  E = "CompilationError",
  W = "CompilationWarning",
  N = "CompilationInfo",
  I = "CompilationInfo",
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

---Severity of a location; `previous` are the lines printed before it
local function location_kind(line, loc, previous)
  local kind = find_kind(line:sub(loc.stop))
  -- Rust prints the severity above the "--> file:line:col" line
  if not kind and line:match("^%s*%-%->") then
    for i = #previous, math.max(#previous - 2, 1), -1 do
      kind = find_kind(previous[i])
      if kind then
        break
      end
    end
  end
  return kind or "error"
end

---Output without colors, carriage returns and progress bar redraws
local function clean(line)
  line = line:gsub("\27%[[%d;?]*[%a]", ""):gsub("\27%][^\7]*\7", ""):gsub("\r$", "")
  return line:match("[^\r]*$")
end

---------------------------------------------------------------------------
-- Rendering of quickfix and location lists
---------------------------------------------------------------------------
---Line of a compilation output, kept as printed
local function output_line(item)
  local data = item.user_data
  return type(data) == "table" and type(data.compile_line) == "string" and data.compile_line or nil
end

---Render an item as "file:line:col: text"
---@return string line, table|nil span  byte ends of the file, line and col parts
local function format_item(item)
  local text = (item.text or ""):gsub("\n", " ")
  if item.valid ~= 1 then
    return text
  end
  text = text:gsub("^%s+", "")
  local name = item.module ~= nil and item.module ~= "" and item.module
    or item.bufnr > 0 and vim.fn.fnamemodify(vim.api.nvim_buf_get_name(item.bufnr), ":~:.")
    or ""
  if name == "" then
    return text
  end
  local pos = name
  local span = { file = #name }
  if item.lnum > 0 then
    pos = pos .. ":" .. item.lnum
    span.lnum = #pos
    if item.col > 0 then
      pos = pos .. ":" .. item.col
      span.col = #pos
    end
  end
  return pos .. ": " .. text, span
end

---Text of an item in a quickfix window
local function item_line(item)
  local line = output_line(item) or (format_item(item))
  -- an empty string makes Neovim fall back to its "|| " format
  return line == "" and " " or line
end

--- 'quickfixtextfunc' of compilations, and of every list with `quickfix = true`
function M.quickfixtextfunc(info)
  local what = { id = info.id, items = 0 }
  local list = info.quickfix == 1 and vim.fn.getqflist(what) or vim.fn.getloclist(info.winid, what)
  local lines = {}
  for i = info.start_idx, info.end_idx do
    lines[#lines + 1] = item_line(list.items[i])
  end
  return lines
end

---The list shown by a quickfix/location list window
---@return table|nil list, boolean loclist
local function list_of(win)
  local info = win ~= -1 and vim.fn.getwininfo(win)[1]
  if not info or info.quickfix ~= 1 then
    return nil, false
  end
  local what = { id = 0, items = 0, context = 0, title = 0 }
  if info.loclist == 1 then
    return vim.fn.getloclist(win, what), true
  end
  return vim.fn.getqflist(what), false
end

local function is_compilation(list)
  return list and type(list.context) == "table" and list.context.compile == true
end

---Should this module render the list?
local function ours(list)
  return list and (state.all_lists or is_compilation(list))
end

local STATUS_GROUP = {
  { "^Compilation finished", "CompilationSuccess" },
  { "^Compilation exited abnormally", "CompilationFail" },
  { "^Compilation killed", "CompilationFail" },
  { "^Compilation started", "CompilationHeader" },
  { "^%-%*%- mode: compilation", "CompilationHeader" },
}

---Highlight one row of a quickfix buffer
local function decorate_row(buf, row, item, line)
  local function hl(s, e, group, prio)
    if s < e then
      vim.api.nvim_buf_set_extmark(buf, ns, row, s, { end_col = e, hl_group = group, priority = prio or 4200 })
    end
  end

  local data = type(item.user_data) == "table" and item.user_data or {}
  if data.compile_status then
    for _, pair in ipairs(STATUS_GROUP) do
      if line:match(pair[1]) then
        hl(0, #line, pair[2])
        return
      end
    end
    if data.compile_status == "command" then
      hl(0, #line, "CompilationCommand")
    end
    return
  end

  -- a compilation output line: spans from the parser
  if output_line(item) then
    local loc = item.valid == 1 and parse(line)
    if loc then
      local group = TYPE_GROUP[item.type] or "CompilationError"
      hl(loc.file_span[1] - 1, loc.file_span[2] - 1, "Underlined", 4100)
      hl(loc.file_span[1] - 1, loc.file_span[2] - 1, group)
      hl(loc.lnum_span[1] - 1, loc.lnum_span[2] - 1, "CompilationLine")
      if loc.col_span then
        hl(loc.col_span[1] - 1, loc.col_span[2] - 1, "CompilationColumn")
      end
    end
    local offset = loc and loc.stop or 1
    local kind, s, e = find_kind(line:sub(offset))
    if kind then
      hl(offset + s - 2, offset + e - 1, KIND_GROUP[kind])
    end
    return
  end

  -- any other list: "file:line:col: text"
  local formatted, span = format_item(item)
  if not span or formatted ~= line then
    return -- rendered by its own 'quickfixtextfunc'
  end
  hl(0, span.file, "Underlined", 4100)
  hl(0, span.file, TYPE_GROUP[(item.type or ""):upper()] or "CompilationFile")
  if span.lnum then
    hl(span.file + 1, span.lnum, "CompilationLine")
  end
  if span.col then
    hl(span.lnum + 1, span.col, "CompilationColumn")
  end
end

---Highlight the lines of a quickfix/location list buffer, from where it was left
local function decorate(buf)
  local list = list_of(vim.fn.bufwinid(buf))
  if not ours(list) then
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    state.decorated[buf] = nil
    return
  end
  local done = state.decorated[buf]
  local from = 1
  -- the same list only grew: just the new lines (and the last one, again)
  if done and done.id == list.id and done.n <= #list.items then
    from = math.max(done.n, 1)
  end
  vim.api.nvim_buf_clear_namespace(buf, ns, from - 1, -1)
  local lines = vim.api.nvim_buf_get_lines(buf, from - 1, -1, false)
  for idx = from, #list.items do
    local line = lines[idx - from + 1]
    if line then
      decorate_row(buf, idx - 1, list.items[idx], line)
    end
  end
  state.decorated[buf] = { id = list.id, n = #list.items }
end

---------------------------------------------------------------------------
-- Quickfix window helpers
---------------------------------------------------------------------------
--- Move to the next (1) or previous (-1) location of the quickfix window
---@param step 1|-1
function M.jump(step)
  local list = list_of(vim.api.nvim_get_current_win())
  local items = list and list.items or {}
  local lnum = vim.api.nvim_win_get_cursor(0)[1]
  local i = lnum + step
  while i >= 1 and i <= #items do
    if items[i].valid == 1 then
      vim.api.nvim_win_set_cursor(0, { i, 0 })
      return
    end
    i = i + step
  end
  vim.notify("No more locations", vim.log.levels.INFO)
end

--- Go to an older (-1) or newer (1) list, from a quickfix/location list window
---@param step 1|-1
function M.history(step)
  local _, loclist = list_of(vim.api.nvim_get_current_win())
  local cmd = (loclist and "l" or "c") .. (step < 0 and "older" or "newer")
  local ok, err = pcall(vim.cmd, "silent " .. cmd)
  if not ok then
    vim.notify((err:gsub("^.-:E%d+: ", "")), vim.log.levels.INFO)
  end
end

---------------------------------------------------------------------------
-- Opening and closing, like quicker.nvim
---------------------------------------------------------------------------
---@class compile.OpenOpts
---@field loclist? boolean     the location list of the current window instead of the quickfix list
---@field focus? boolean       focus the window (default false)
---@field height? integer      default: number of entries, between 4 and 16

---@param loclist_win? integer check the location list of this window, else the quickfix list
function M.is_open(loclist_win)
  if loclist_win then
    return vim.fn.getloclist(loclist_win, { winid = 0 }).winid ~= 0
  end
  return vim.fn.getqflist({ winid = 0 }).winid ~= 0
end

---@param opts? compile.OpenOpts
function M.open(opts)
  opts = opts or {}
  local count = opts.loclist and #vim.fn.getloclist(0) or #vim.fn.getqflist()
  local height = opts.height or math.max(4, math.min(count, 16))
  local ok, err = pcall(vim.cmd, (opts.loclist and "lopen " or "botright copen ") .. height)
  if not ok then
    vim.notify((err:gsub("^.-:E%d+: ", "")), vim.log.levels.ERROR)
    return
  end
  if not opts.focus then
    vim.cmd.wincmd("p")
  end
end

---@param opts? {loclist?: boolean}
function M.close(opts)
  if opts and opts.loclist then
    vim.cmd.lclose()
  else
    vim.cmd.cclose()
  end
end

---@param opts? compile.OpenOpts
function M.toggle(opts)
  opts = opts or {}
  if M.is_open(opts.loclist and 0 or nil) then
    M.close(opts)
  else
    M.open(opts)
  end
end

---Keymaps and options of a quickfix/location list buffer
local function setup_qf_buf(buf)
  local function map(lhs, rhs, desc)
    vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = desc, nowait = true })
  end
  map("]e", function()
    M.jump(1)
  end, "Next location")
  map("[e", function()
    M.jump(-1)
  end, "Previous location")
  map("<", function()
    M.history(-1)
  end, "Older list")
  map(">", function()
    M.history(1)
  end, "Newer list")
  map("r", M.recompile, "Recompile")
  map("<C-c>", M.kill, "Kill running compilation")
  map("q", "<Cmd>close<CR>", "Close list")

  -- the lines aren't "file|lnum col|" anymore: drop the qf syntax
  vim.bo[buf].syntax = ""
  local win = vim.fn.bufwinid(buf)
  if win ~= -1 then
    vim.wo[win][0].number = false
    vim.wo[win][0].relativenumber = false
    vim.wo[win][0].wrap = false
    vim.wo[win][0].winfixheight = true
  end
end

local function on_qf_buf(buf)
  vim.schedule(function()
    if not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    local list = list_of(vim.fn.bufwinid(buf))
    if ours(list) and not vim.b[buf].compilation then
      vim.b[buf].compilation = true
      setup_qf_buf(buf)
    end
    decorate(buf)
  end)
end

local function watch_quickfix()
  local group = vim.api.nvim_create_augroup("compilation_quickfix", { clear = true })
  vim.api.nvim_create_autocmd("FileType", {
    group = group,
    pattern = "qf",
    callback = function(args)
      vim.b[args.buf].compilation = nil
      on_qf_buf(args.buf)
    end,
  })
  -- fired whenever a quickfix/location list window is (re)filled
  vim.api.nvim_create_autocmd("BufReadPost", {
    group = group,
    pattern = "quickfix",
    callback = function(args)
      on_qf_buf(args.buf)
    end,
  })
end

local function take_over_quickfix()
  state.all_lists = true
  vim.o.quickfixtextfunc = QFTF

  -- lists made before setup: fill them again with the new 'quickfixtextfunc'
  vim.schedule(function()
    local list = vim.fn.getqflist({ all = 0 })
    if not vim.tbl_isempty(list.items) then
      vim.fn.setqflist({}, "r", list)
    end
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      local llist = vim.fn.getloclist(win, { all = 0 })
      if not vim.tbl_isempty(llist.items) then
        vim.fn.setloclist(win, {}, "r", llist)
      end
    end
  end)
end

---------------------------------------------------------------------------
-- Compilation
---------------------------------------------------------------------------
local function now()
  return os.date("%a %b %e %H:%M:%S")
end

local function text_item(text, status)
  return { text = text, valid = 0, user_data = status and { compile_status = status } or nil }
end

---A fresh quickfix list for a run, reusing the current one if it was a run too
local function new_qflist(cmd, cwd)
  local what = {
    title = cmd,
    items = {
      text_item(('-*- mode: compilation; default-directory: "%s" -*-'):format(vim.fn.fnamemodify(cwd, ":~") .. "/"), "header"),
      text_item("Compilation started at " .. now(), "header"),
      text_item(""),
      text_item(cmd, "command"),
    },
    context = { compile = true, cmd = cmd, cwd = cwd },
    quickfixtextfunc = QFTF,
  }
  local cur = vim.fn.getqflist({ id = 0, context = 0 })
  if is_compilation(cur) then
    what.id = cur.id
    vim.fn.setqflist({}, "r", what)
    return cur.id
  end
  vim.fn.setqflist({}, " ", what)
  return vim.fn.getqflist({ id = 0 }).id
end

---Turns output lines into quickfix items
local function new_parser(cwd)
  local dirs = { cwd }
  local previous = {}
  return function(line)
    local dir = line:match("Entering directory [`'](.+)'")
    if dir then
      table.insert(dirs, dir)
    elseif line:match("Leaving directory") and #dirs > 1 then
      table.remove(dirs)
    end

    local item = text_item(line)
    item.user_data = { compile_line = line }
    local loc = parse(line)
    if loc then
      local path = loc.file
      if not path:match("^[/~]") then
        path = dirs[#dirs] .. "/" .. path
      end
      path = vim.fn.fnamemodify(path, ":p")
      if vim.fn.filereadable(path) == 1 then
        local text = vim.trim((line:sub(loc.stop):gsub("^[%s:,]+", "")))
        item.filename = path
        item.lnum = loc.lnum
        item.col = loc.col or 0
        item.type = KIND_TYPE[location_kind(line, loc, previous)]
        item.text = text ~= "" and text or vim.trim(line)
        item.valid = 1
      end
    end

    table.insert(previous, line)
    if #previous > 3 then
      table.remove(previous, 1)
    end
    return item
  end
end

---Append items to the list `id`, keeping its window at the end if it was there
local function append(id, items)
  if #items == 0 or vim.fn.getqflist({ id = id }).id ~= id then
    return
  end
  local info = vim.fn.getqflist({ id = 0, winid = 0, size = 0 })
  local win = info.id == id and info.winid ~= 0 and info.winid or nil
  local follow = win and vim.api.nvim_win_get_cursor(win)[1] >= info.size
  vim.fn.setqflist({}, "a", { id = id, items = items })
  -- appending doesn't fire BufReadPost like a full refill does
  if win then
    decorate(vim.api.nvim_win_get_buf(win))
  end
  if follow then
    pcall(vim.api.nvim_win_set_cursor, win, { vim.fn.getqflist({ id = id, size = 0 }).size, 0 })
  end
end

--- Kill the running compilation
function M.kill()
  if not state.job then
    vim.notify("No compilation running", vim.log.levels.INFO)
    return
  end
  state.killed = true
  vim.fn.jobstop(state.job)
end

---Get user Input
---@return string
local function get_user_cmd()
  return vim.fn.input({
    prompt = "$ ",
    default = last.cmd,
    completion = "shellcmdline",
  })
end

--- Run a command, streaming its output into a quickfix list
---@param cmd string|nil
---@param cwd string|nil  default: the current directory
function M.compile(cmd, cwd)
  if cmd == nil or cmd == "" then
    cmd = get_user_cmd()
  end
  if cmd == nil or cmd == "" then
    vim.notify("Empty input, provide an command to compile operation canceled", vim.log.levels.WARN)
    return
  end

  if state.job then
    state.killed = true
    vim.fn.jobstop(state.job)
  end
  state.job = nil -- the old job's callbacks are ignored from now on
  state.killed = false

  cwd = cwd or vim.fn.getcwd()
  local id = new_qflist(cmd, cwd)
  local parse_line = new_parser(cwd)
  local started = vim.uv.hrtime()
  local pending = {} ---@type table[]
  local partial = { stdout = "", stderr = "" }
  local flush_scheduled = false
  local job

  local function flush()
    flush_scheduled = false
    local items = pending
    pending = {}
    append(id, items)
  end

  local function on_output(_, data, stream)
    if state.job ~= job then
      return
    end
    -- data[1] continues the last line, data[#data] is a line not finished yet
    data[1] = partial[stream] .. data[1]
    partial[stream] = table.remove(data)
    for _, line in ipairs(data) do
      table.insert(pending, parse_line(clean(line)))
    end
    if not flush_scheduled and #pending > 0 then
      flush_scheduled = true
      vim.defer_fn(flush, 50)
    end
  end

  job = vim.fn.jobstart(cmd, {
    cwd = cwd,
    env = { TERM = "dumb" },
    on_stdout = on_output,
    on_stderr = on_output,
    on_exit = function(_, code)
      if state.job ~= job then
        return
      end
      local killed = state.killed
      state.job, state.killed = nil, false
      for _, stream in ipairs({ "stdout", "stderr" }) do
        if partial[stream] ~= "" then
          table.insert(pending, parse_line(clean(partial[stream])))
        end
      end
      local duration = ("%.2f s"):format((vim.uv.hrtime() - started) / 1e9)
      local status
      if killed then
        status = ("Compilation killed at %s, duration %s"):format(now(), duration)
      elseif code == 0 then
        status = ("Compilation finished at %s, duration %s"):format(now(), duration)
      else
        status = ("Compilation exited abnormally with code %d at %s, duration %s"):format(code, now(), duration)
      end
      table.insert(pending, text_item(""))
      table.insert(pending, text_item(status, "status"))
      flush()

      local entries = 0
      for _, item in ipairs(vim.fn.getqflist({ id = id, items = 0 }).items) do
        entries = entries + item.valid
      end
      vim.notify(status:gsub(" at .*", "") .. (entries > 0 and (" (%d %s)"):format(entries, entries == 1 and "location" or "locations") or ""))
    end,
  })

  if job <= 0 then
    vim.notify("Failed to start command", vim.log.levels.ERROR)
    return
  end
  state.job = job
  last = { cmd = cmd, cwd = cwd }

  if vim.fn.getqflist({ winid = 0 }).winid == 0 then
    M.open({ height = HEIGHT })
  end
end

--- Re run a compilation: the one of the quickfix window, or the last one
function M.recompile()
  local list = list_of(vim.api.nvim_get_current_win())
  if is_compilation(list) then
    M.compile(list.context.cmd, list.context.cwd)
  else
    M.compile(last.cmd, last.cwd)
  end
end

--- Run 'makeprg' as a compilation, like an asynchronous :make
---@param args string|nil
function M.make(args)
  args = args or ""
  local prg = vim.o.makeprg
  local cmd
  if prg:find("$*", 1, true) then
    cmd = prg:gsub("%$%*", function()
      return args
    end)
  else
    cmd = vim.trim(prg .. " " .. args)
  end
  M.compile(vim.fn.expandcmd(cmd))
end

---@param opts {commands: boolean, keymaps: boolean, quickfix: boolean}|nil
function M.setup(opts)
  opts = opts or {}
  local map, new_command = vim.keymap.set, vim.api.nvim_create_user_command

  define_highlights()
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = vim.api.nvim_create_augroup("compilation_highlights", { clear = true }),
    callback = define_highlights,
  })

  watch_quickfix()
  if opts.quickfix then
    take_over_quickfix()
  end

  if opts.commands then
    new_command("Compile", function(o)
      M.compile(o.args)
    end, { nargs = "*", complete = "shellcmd" })
    new_command("Recompile", function()
      M.recompile()
    end, { nargs = 0 })
    new_command("Make", function(o)
      M.make(o.args)
    end, { nargs = "*", complete = "file" })
  end

  if opts.keymaps then
    map("n", "<M-C>", "<Cmd>Compile<Cr>", { desc = "Compile" })
    map("n", "<M-CR>", "<Cmd>Recompile<Cr>", { desc = "Recompile" })
  end
end

return M
