-- magit.lua: a small Magit-style git porcelain for Neovim 0.10+
local M = {}
local api = vim.api
local ns = api.nvim_create_namespace("magit")
local S = { root = nil, buf = nil, meta = {}, open = {} }

local function notify(msg, level)
  if msg and msg ~= "" then vim.notify(vim.trim(msg), level or vim.log.levels.INFO) end
end

local function cmd(args)
  return vim.list_extend({ "git", "-c", "core.quotePath=false", "-c", "diff.noprefix=false",
    "-c", "diff.mnemonicPrefix=false", "--literal-pathspecs" }, args)
end

-- synchronous, for fast local operations
local function git(args, stdin, quiet)
  local r = vim.system(cmd(args), { cwd = S.root, stdin = stdin, text = true }):wait()
  if r.code ~= 0 and not quiet then notify(r.stderr ~= "" and r.stderr or r.stdout, vim.log.levels.ERROR) end
  return r.stdout or "", r.code
end

-- asynchronous, for network operations and commits (hooks can be slow)
local function git_async(args, stdin, on_ok)
  notify("git " .. args[1] .. "…")
  vim.system(cmd(args), { cwd = S.root, stdin = stdin, text = true, env = { GIT_TERMINAL_PROMPT = "0" } },
    vim.schedule_wrap(function(r)
      notify((r.stdout or "") .. (r.stderr or ""), r.code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR)
      if r.code == 0 and on_ok then on_ok() end
      M.refresh()
    end))
end

local function lines_of(s)
  return vim.split((s:gsub("\n$", "")), "\n", { plain = true, trimempty = s == "" })
end

local function status()
  local out = git({ "status", "--porcelain=v1", "-z", "--untracked-files=all" })
  local items = vim.split(out, "\0", { plain = true, trimempty = true })
  local res, i = { untracked = {}, unstaged = {}, staged = {} }, 1
  local names = { M = "modified", A = "new file", D = "deleted", R = "renamed", C = "copied", T = "typechange" }
  while i <= #items do
    local x, y, path = items[i]:sub(1, 1), items[i]:sub(2, 2), items[i]:sub(4)
    local orig
    if x == "R" or x == "C" then i = i + 1; orig = items[i] end
    if x == "?" then
      table.insert(res.untracked, { path = path })
    elseif x == "U" or y == "U" or (x == y and (x == "A" or x == "D")) then
      table.insert(res.unstaged, { path = path, label = "unmerged" })
    else
      if x ~= " " then table.insert(res.staged, { path = path, orig = orig, label = names[x] }) end
      if y ~= " " then table.insert(res.unstaged, { path = path, label = names[y] }) end
    end
    i = i + 1
  end
  return res
end

local function diff(section, f)
  if section == "untracked" then
    local ok, content = pcall(vim.fn.readfile, S.root .. "/" .. f.path, "", 500)
    local body = ok and vim.tbl_map(function(l) return "+" .. l:gsub("\n", "\0") end, content) or {}
    return {}, { { head = "@@ new file @@", lines = body } }
  end
  local args = { "diff", "--no-color", "--no-ext-diff" }
  if section == "staged" then table.insert(args, "--cached") end
  vim.list_extend(args, { "--", f.path, f.orig })
  local header, hunks = {}, {}
  for _, l in ipairs(lines_of(git(args))) do
    if l:match("^@@") then table.insert(hunks, { head = l, lines = {} })
    elseif #hunks > 0 then table.insert(hunks[#hunks].lines, l)
    else table.insert(header, l) end
  end
  return header, hunks
end

local function render()
  local lines, meta, hls = {}, {}, {}
  local function add(text, m, hl)
    table.insert(lines, (text:gsub("[\r\n%z]", " ")))
    meta[#lines] = m or {}
    if hl then hls[#lines] = hl end
  end
  local head = vim.trim((git({ "branch", "--show-current" })))
  add("Head:     " .. (head ~= "" and head or "(detached)"), nil, "Title")
  local up, code = git({ "rev-parse", "--abbrev-ref", "@{upstream}" }, nil, true)
  if code == 0 then
    local n = vim.split(vim.trim((git({ "rev-list", "--left-right", "--count", "HEAD...@{upstream}" }))), "%s+")
    add(("Upstream: %s (ahead %s, behind %s)"):format(vim.trim(up), n[1], n[2] or "0"))
  end

  local st = status()
  for _, sec in ipairs({ { "untracked", "Untracked files" }, { "unstaged", "Unstaged changes" }, { "staged", "Staged changes" } }) do
    local key, files = sec[1], st[sec[1]]
    if #files > 0 then
      add("")
      add(("%s (%d)"):format(sec[2], #files), { kind = "section", section = key }, "Function")
      for _, f in ipairs(files) do
        local id = key .. ":" .. f.path
        local base = { section = key, file = f }
        local name = f.orig and (f.orig .. " -> " .. f.path) or f.path
        add((S.open[id] and "v " or "> ") .. (f.label and ("%-11s"):format(f.label) or "") .. name,
          vim.tbl_extend("force", base, { kind = "file", id = id }))
        if S.open[id] then
          local header, hunks = diff(key, f)
          for _, h in ipairs(hunks) do
            local hm = vim.tbl_extend("force", base, { id = id, header = header, hunk = h })
            add(h.head, vim.tbl_extend("force", hm, { kind = "hunk" }), "Statement")
            for i, l in ipairs(h.lines) do
              local c = l:sub(1, 1)
              add(l, vim.tbl_extend("force", hm, { kind = "diff", idx = i }),
                c == "+" and "DiffAdd" or c == "-" and "DiffDelete" or nil)
            end
          end
        end
      end
    end
  end

  local function list(title, kind, args)
    local out, rc = git(args, nil, true)
    if rc ~= 0 or out == "" then return end
    add("")
    add(title, { kind = "section" }, "Function")
    for _, l in ipairs(lines_of(out)) do add(l, { kind = kind, ref = l:match("^[^%s:]+") }) end
  end
  list("Stashes", "stash", { "stash", "list" })
  list("Recent commits", "commit", { "log", "-10", "--format=%h %s" })
  return lines, meta, hls
end

function M.refresh()
  if not (S.buf and api.nvim_buf_is_valid(S.buf)) then return end
  local win = vim.fn.bufwinid(S.buf)
  local row = win ~= -1 and api.nvim_win_get_cursor(win)[1] or 1
  local old = S.meta[row] or {}
  local lines, meta, hls = render()
  S.meta = meta
  vim.bo[S.buf].modifiable = true
  api.nvim_buf_set_lines(S.buf, 0, -1, false, lines)
  vim.bo[S.buf].modifiable = false
  api.nvim_buf_clear_namespace(S.buf, ns, 0, -1)
  for l, hl in pairs(hls) do
    api.nvim_buf_set_extmark(S.buf, ns, l - 1, 0, { line_hl_group = hl })
  end
  if win == -1 then return end
  local target = math.min(row, #lines)
  if old.id then -- stay on the same file if it moved
    for l, m in ipairs(meta) do
      if m.id == old.id and m.kind == "file" then
        if not (meta[row] and meta[row].id == old.id) then target = l end
        break
      end
    end
  end
  api.nvim_win_set_cursor(win, { target, 0 })
end

local function at_cursor() return S.meta[api.nvim_win_get_cursor(0)[1]] or {} end

-- Build a patch containing only the selected diff lines.
-- When applying in reverse, unselected "+" lines become context; forward, unselected "-" do.
local function patch(m, selected, reverse)
  local out = vim.list_extend({}, m.header)
  table.insert(out, m.hunk.head)
  local kept = true
  for i, l in ipairs(m.hunk.lines) do
    local c = l:sub(1, 1)
    if c == "\\" then
      if kept then table.insert(out, l) end
    else
      kept = true
      if (c == "+" or c == "-") and selected and not selected[i] then
        if c == (reverse and "+" or "-") then l = " " .. l:sub(2) else kept = false end
      end
      if kept then table.insert(out, l) end
    end
  end
  return table.concat(out, "\n") .. "\n"
end

-- action: "stage" | "unstage" | "discard"
local function act(action, m, selected)
  if not m.section then return end
  local need = { stage = { untracked = true, unstaged = true }, unstage = { staged = true },
    discard = { untracked = true, unstaged = true } }
  if not need[action][m.section] then
    if action == "discard" then notify("Unstage first, then discard", vim.log.levels.WARN) end
    return
  end
  if action == "discard" then
    if not m.file then return notify("Discard works on files, hunks and lines", vim.log.levels.WARN) end
    local what = selected and "selected lines" or m.hunk and "this hunk" or m.file.path
    if vim.fn.confirm("Discard " .. what .. "?", "&Yes\n&No", 2) ~= 1 then return end
  end

  if m.hunk and m.section ~= "untracked" then
    local reverse = action ~= "stage"
    local args = { "apply", "--recount", "--whitespace=nowarn" }
    if action ~= "discard" then table.insert(args, "--cached") end
    if reverse then table.insert(args, "--reverse") end
    table.insert(args, "-")
    git(args, patch(m, selected, reverse))
  else
    local paths = {}
    for _, f in ipairs(m.file and { m.file } or status()[m.section]) do
      table.insert(paths, f.path)
      if f.orig then table.insert(paths, f.orig) end
    end
    local args = action == "stage" and { "add", "-A", "--" }
      or action == "unstage" and { "reset", "-q", "--" }
      or m.section == "untracked" and { "clean", "-f", "--" }
      or { "checkout", "--" }
    git(vim.list_extend(args, paths))
  end
  M.refresh()
end

local function act_visual(action)
  local a, b = vim.fn.line("v"), vim.fn.line(".")
  if a > b then a, b = b, a end
  api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
  local first, selected = nil, {}
  for l = a, b do
    local m = S.meta[l]
    if m and m.kind == "diff" then
      first = first or m
      if m.hunk == first.hunk then selected[m.idx] = true end
    end
  end
  if first then act(action, first, selected) end
end

local function scratch(args, ft)
  local out = git(args)
  vim.cmd("botright new")
  local b = api.nvim_get_current_buf()
  api.nvim_buf_set_lines(b, 0, -1, false, lines_of(out))
  vim.bo[b].buftype, vim.bo[b].bufhidden, vim.bo[b].filetype = "nofile", "wipe", ft
  vim.bo[b].modifiable = false
  vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = b })
end

local function commit(extra, prefill)
  vim.cmd("botright new")
  local b = api.nvim_get_current_buf()
  api.nvim_buf_set_name(b, "magit://COMMIT_EDITMSG/" .. b)
  local text = prefill and lines_of(git({ "log", "-1", "--format=%B" })) or { "" }
  vim.list_extend(text, { "# <C-c><C-c> or :w to commit, <C-c><C-k> to abort" })
  for _, l in ipairs(lines_of(git({ "diff", "--cached", "--stat" }))) do table.insert(text, "# " .. l) end
  api.nvim_buf_set_lines(b, 0, -1, false, text)
  vim.bo[b].buftype, vim.bo[b].bufhidden, vim.bo[b].filetype = "acwrite", "wipe", "gitcommit"
  vim.bo[b].modified = false
  local function submit()
    local msg = table.concat(api.nvim_buf_get_lines(b, 0, -1, false), "\n")
    vim.bo[b].modified = false
    local args = vim.list_extend({ "commit", "--cleanup=strip", "-F", "-" }, extra)
    git_async(args, msg, function()
      if api.nvim_buf_is_valid(b) then api.nvim_buf_delete(b, { force = true }) end
    end)
  end
  api.nvim_create_autocmd("BufWriteCmd", { buffer = b, callback = submit })
  vim.keymap.set({ "n", "i" }, "<C-c><C-c>", function() vim.cmd.stopinsert(); submit() end, { buffer = b })
  vim.keymap.set({ "n", "i" }, "<C-c><C-k>", function()
    vim.cmd.stopinsert(); api.nvim_buf_delete(b, { force = true })
  end, { buffer = b })
end

-- transient-style menu: items = { { key, description, fn }, ... }
local function popup(title, items)
  local lines = {}
  for _, it in ipairs(items) do table.insert(lines, (" %s  %s "):format(it[1], it[2])) end
  local b = api.nvim_create_buf(false, true)
  api.nvim_buf_set_lines(b, 0, -1, false, lines)
  local w = api.nvim_open_win(b, false, { relative = "editor", row = vim.o.lines - #lines - 4, col = 0,
    width = vim.o.columns - 2, height = #lines, style = "minimal", border = "single", title = " " .. title .. " " })
  vim.cmd.redraw()
  local ok, key = pcall(vim.fn.getcharstr)
  api.nvim_win_close(w, true)
  api.nvim_buf_delete(b, { force = true })
  if not ok then return end
  for _, it in ipairs(items) do
    if it[1] == key then return it[3]() end
  end
end

local function prompt(label, fn)
  vim.ui.input({ prompt = label }, function(v)
    if v and v ~= "" then fn(v) end
  end)
end

local function net(...)
  local args = { ... }
  return function() git_async(args) end
end

local function stash(sub)
  return function()
    local m = at_cursor()
    git({ "stash", sub, m.kind == "stash" and m.ref or nil })
    M.refresh()
  end
end

local function visit()
  local m = at_cursor()
  if m.kind == "commit" then return scratch({ "show", "--stat", "-p", m.ref }, "git") end
  if m.kind == "stash" then return scratch({ "stash", "show", "-p", m.ref }, "diff") end
  if not m.file then return end
  local line
  if m.hunk then
    line = tonumber(m.hunk.head:match("%+(%d+)")) or 1
    for i = 1, (m.idx or 1) - 1 do
      if not m.hunk.lines[i]:match("^[-\\]") then line = line + 1 end
    end
  end
  vim.cmd("leftabove split " .. vim.fn.fnameescape(S.root .. "/" .. m.file.path))
  if line then pcall(api.nvim_win_set_cursor, 0, { line, 0 }) end
end

local function jump(dir)
  return function()
    local l = api.nvim_win_get_cursor(0)[1] + dir
    while S.meta[l] do
      local k = S.meta[l].kind
      if k == "section" or k == "file" or k == "hunk" then return api.nvim_win_set_cursor(0, { l, 0 }) end
      l = l + dir
    end
  end
end

local function keymaps(buf)
  local function map(lhs, fn, desc, mode)
    vim.keymap.set(mode or "n", lhs, fn, { buffer = buf, nowait = true, desc = desc })
  end
  map("<Tab>", function()
    local m = at_cursor()
    if not m.id then return end
    S.open[m.id] = not S.open[m.id]
    if m.kind ~= "file" then
      for l, x in ipairs(S.meta) do
        if x.id == m.id and x.kind == "file" then api.nvim_win_set_cursor(0, { l, 0 }); break end
      end
    end
    M.refresh()
  end, "Toggle diff")
  for key, action in pairs({ s = "stage", u = "unstage", x = "discard" }) do
    map(key, function() act(action, at_cursor()) end, action)
    map(key, function() act_visual(action) end, action .. " lines", "x")
  end
  map("S", function() git({ "add", "-u" }); M.refresh() end, "Stage all tracked")
  map("U", function() git({ "reset", "-q" }); M.refresh() end, "Unstage all")
  map("<CR>", visit, "Visit")
  map("n", jump(1), "Next item")
  map("p", jump(-1), "Previous item")
  map("gr", M.refresh, "Refresh")
  map("q", "<cmd>close<cr>", "Close")
  map("c", function()
    popup("Commit", {
      { "c", "commit", function() commit({}) end },
      { "a", "amend", function() commit({ "--amend" }, true) end },
      { "e", "extend (keep message)", function() git_async({ "commit", "--amend", "--no-edit" }) end },
    })
  end, "Commit")
  map("P", function()
    popup("Push", {
      { "p", "push", net("push") },
      { "u", "push and set upstream to origin", net("push", "-u", "origin", "HEAD") },
      { "f", "force with lease", net("push", "--force-with-lease") },
    })
  end, "Push")
  map("F", function()
    popup("Pull", { { "p", "pull (fast-forward only)", net("pull", "--ff-only") }, { "r", "pull --rebase", net("pull", "--rebase") } })
  end, "Pull")
  map("f", function() popup("Fetch", { { "a", "fetch all, prune", net("fetch", "--all", "--prune") } }) end, "Fetch")
  map("b", function()
    popup("Branch", {
      { "b", "checkout", function()
        local all = lines_of(git({ "branch", "--format=%(refname:short)" }))
        vim.ui.select(all, { prompt = "Checkout" }, function(c)
          if c then git({ "switch", c }); M.refresh() end
        end)
      end },
      { "c", "create and checkout", function()
        prompt("New branch: ", function(n) git({ "switch", "-c", n }); M.refresh() end)
      end },
    })
  end, "Branch")
  map("z", function()
    popup("Stash", {
      { "z", "stash (with untracked)", function() git({ "stash", "push", "-u" }); M.refresh() end },
      { "p", "pop", stash("pop") },
      { "a", "apply", stash("apply") },
      { "k", "drop", function()
        if vim.fn.confirm("Drop stash?", "&Yes\n&No", 2) == 1 then stash("drop")() end
      end },
    })
  end, "Stash")
  map("l", function()
    popup("Log", {
      { "l", "current branch", function() scratch({ "log", "--graph", "--oneline", "--decorate", "-200" }, "git") end },
      { "a", "all branches", function() scratch({ "log", "--graph", "--oneline", "--decorate", "--all", "-200" }, "git") end },
    })
  end, "Log")
end

function M.open()
  local dir = vim.bo.buftype == "" and vim.fn.expand("%:p:h") or ""
  if vim.fn.isdirectory(dir) == 0 then dir = vim.fn.getcwd() end
  local r = vim.system({ "git", "rev-parse", "--show-toplevel" }, { cwd = dir, text = true }):wait()
  if r.code ~= 0 then return notify("Not a git repository: " .. dir, vim.log.levels.ERROR) end
  local root = vim.trim(r.stdout)
  if root ~= S.root then S.root, S.open, S.meta = root, {}, {} end

  if not (S.buf and api.nvim_buf_is_valid(S.buf)) then
    S.buf = api.nvim_create_buf(false, true)
    api.nvim_buf_set_name(S.buf, "magit://status")
    vim.bo[S.buf].filetype = "magit"
    keymaps(S.buf)
    api.nvim_create_autocmd("BufEnter", { buffer = S.buf, callback = function() M.refresh() end })
  end
  local win = vim.fn.bufwinid(S.buf)
  if win ~= -1 then
    api.nvim_set_current_win(win)
  else
    vim.cmd("botright split")
    api.nvim_win_set_buf(0, S.buf)
  end
  vim.wo.number, vim.wo.relativenumber, vim.wo.wrap, vim.wo.cursorline = false, false, false, true
  M.refresh()
end

function M.setup(opts)
  opts = opts or {}
  api.nvim_create_user_command("Magit", M.open, {})
  if opts.key ~= false then
    vim.keymap.set("n", opts.key or "<leader>gg", M.open, { desc = "Magit status" })
  end
end

return M
