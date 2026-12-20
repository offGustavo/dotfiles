--- *dired.txt*  Emacs Dired (with wdired) for Neovim
--- *dired.lua* *dired*
---
--- Pure Lua, no dependencies, Neovim >= 0.10.
---
--- Every line of a Dired buffer is plain text, laid out like `ls -l` in Emacs:
--- >text
---     /home/me/project:
---   * drwxr-xr-x me users    - 2026-12-19 10:00 lua
---   D -rw-r--r-- me users 1.2K 2026-12-19 10:00 old.txt
---     lrwxrwxrwx me users    5 2026-12-19 10:00 link -> a.txt
--- <
--- The first column is the mark: `*` marked, `D` flagged for deletion.
--- Directory buffers are named `dired:///path/to/dir/` and re-read every time
--- they are entered.
---
--- # Setup ~
--- >lua
---   require("dired").setup() -- see |dired.config| for the options
---   vim.keymap.set("n", "<C-x><C-j>", "<Cmd>DiredJump<CR>")
--- <
--- With `hijack_netrw` (the default) |dired.setup()| stops netrw and the
--- builtin `nvim.dir` listing, so `:edit some/dir` and `nvim some/dir` open
--- Dired.
---
--- # Commands ~
---
--- *:Dired*  [dir]  Open Dired on [dir] (default: current directory).
--- *:DiredJump*     Open the directory of the current file with the cursor
---                  on it (Emacs `dired-jump`).
---
--- # Contents ~
---
---@toc

--- Default keybinds follow Emacs dired. Keys that would shadow core Vim
--- motions (`h j k l w b n p v g G <Space> <C-o>`) are left to Vim: Emacs `g`
--- (revert) is `gr` and Emacs `w` (copy file name) is `gw`.
---
--- File operations (rename, copy, delete, chmod, shell, ...) act on the
--- `*`-marked files if there are any, else on the file under the cursor, or
--- on the Visual selection.
---
--- Every key is configurable through `keys` in |dired.config|, using the
--- action names of the last column. Actions without a default key show
--- `(none)`.
---
---@eval return require("dired")._help_section("keys")
---@tag dired-keybinds
---@toc_entry Keybinds

--- `C-x C-q` makes the whole buffer editable. When the changes are committed:
---
--- - a changed name renames the file; a name with `/` moves it, creating the
---   missing directories. Swaps and cycles (`a` <-> `b`) work.
--- - a changed permission string (`-rw-r--r--` -> `-rwxr-xr-x`, including
---   `s`, `S`, `t` and `T`) runs chmod.
--- - a changed symlink target (the text after ` -> `) relinks the symlink.
---
--- Everything is validated before the disk is touched. The number of lines
--- must not change, and the mark, owner, group, size and date columns are
--- ignored.
---
--- Keys, configurable through `wdired_keys` in |dired.config|:
---
---@eval return require("dired")._help_section("wdired_keys")
---@tag dired-wdired
---@toc_entry wdired

--- All groups are linked by default, so colorschemes can override them.
---
--- - `DiredHeader`  directory line (`Title`)
--- - `DiredDir`     directory names (`Directory`)
--- - `DiredSymlink` symlink names (`Keyword`)
--- - `DiredMeta`    permissions, owner, group, size and date (`Comment`)
--- - `DiredMark`    the mark column (`WarningMsg`)
--- - `DiredMarked`  names of `*`-marked files (`WarningMsg`)
--- - `DiredFlagged` mark and name of `D`-flagged files (`ErrorMsg`)
---@tag dired-highlights
---@toc_entry Highlight groups

local api, fn, fs = vim.api, vim.fn, vim.fs
local uv = vim.uv or vim.loop
local bit = require("bit")
local band, bor, bnot, lshift = bit.band, bit.bor, bit.bnot, bit.lshift
local unpack = table.unpack or unpack

local M = {}

---@signature dired.config
---@text
--- Options, merged into these defaults by |dired.setup()|.
---
--- `keys` and `wdired_keys` map a {lhs} to an action name from
--- |dired-keybinds| and |dired-wdired|. Set a {lhs} to `false` to disable it.
--- Example: >lua
---   require("dired").setup({
---     keys = {
---       gr = false,          -- disable a default
---       g = "revert",        -- remap
---       N = "create_file",   -- bind an action without a default key
---       gh = "toggle_hidden",
---     },
---     wdired_keys = { ZZ = "commit", ZQ = "abort" },
---   })
--- <
--- Default values:
---@eval return (MiniDoc.afterlines_to_code(MiniDoc.current.eval_section):gsub("\t", "  "))
---@tag dired.config
---@toc_entry Options
--minidoc_replace_start {
M.config = {
	--minidoc_replace_end
	show_hidden = true, -- list dotfiles
	group_dirs = true, -- directories first
	sort = "name", -- "name" | "time"
	details = true, -- show permissions/owner/group/size/date
	hijack_netrw = true, -- open directories in Dired, not netrw / nvim.dir
	-- lhs -> action name, see |dired-keybinds|
	keys = {
		["<CR>"] = "find_file",
		e = "find_file",
		f = "find_file",
		o = "find_file_other_window",
		["^"] = "up_directory",
		gr = "revert", -- Emacs: g
		s = "sort",
		["("] = "toggle_details",
		["<"] = "prev_dirline",
		[">"] = "next_dirline",
		m = "mark",
		u = "unmark",
		["<BS>"] = "unmark_backward",
		U = "unmark_all",
		["*!"] = "unmark_all",
		t = "toggle_marks",
		["*t"] = "toggle_marks",
		["**"] = "mark_executables",
		["*/"] = "mark_directories",
		["*@"] = "mark_symlinks",
		["%m"] = "mark_regex",
		["*%"] = "mark_regex",
		d = "flag",
		["%d"] = "flag_regex",
		["~"] = "flag_backups",
		["#"] = "flag_autosaves",
		x = "execute",
		D = "delete",
		R = "rename",
		C = "copy",
		S = "symlink",
		H = "hardlink",
		["%R"] = "rename_regex",
		["%C"] = "copy_regex",
		["+"] = "mkdir",
		M = "chmod",
		O = "chown",
		T = "touch",
		["!"] = "shell",
		X = "shell",
		["&"] = "async_shell",
		["="] = "diff",
		W = "open_external",
		gw = "copy_filename", -- Emacs: w
		q = "quit",
		["?"] = "help",
		["<C-x><C-q>"] = "wdired",
	},
	wdired_keys = {
		["<C-c><C-c>"] = "commit",
		["<C-x><C-s>"] = "commit",
		["<C-c><C-k>"] = "abort",
		["<C-c><Esc>"] = "abort",
	},
}
--minidoc_afterlines_end

local ns = api.nvim_create_namespace("dired")
local states = {} -- [bufnr] = { dir, entries, marks, sort, hidden, details, wdired, mapped }
local is_win = fn.has("win32") == 1
local case_insensitive = is_win or fn.has("mac") == 1
local L = vim.log.levels

-- helpers ===================================================================

local level_name = {}
for k, v in pairs(L) do
	level_name[v] = k
end

local function notify(msg, level)
	level = level or L.INFO
	vim.notify(("[%s] Dired: %s"):format(level_name[level], msg), level)
end

local function report(errs)
	if #errs > 0 then
		notify(table.concat(errs, "\n"), L.ERROR)
	end
end

local function join(a, b)
	return fs.normalize(fs.joinpath(a, b))
end

local function is_abs(p)
	return p:match("^/") ~= nil or p:match("^%a:[/\\]") ~= nil
end

local function resolve(dir, p)
	p = fs.normalize(p)
	return is_abs(p) and p or join(dir, p)
end

local function input(opts, cb)
	vim.ui.input(opts, function(s)
		if s and s ~= "" then
			cb(s)
		end
	end)
end

local function human(n)
	if n < 1024 then
		return tostring(n)
	end
	local units, i, v = { "K", "M", "G", "T" }, 0, n
	while v >= 1024 and i < #units do
		v, i = v / 1024, i + 1
	end
	return (v < 10 and "%.1f%s" or "%.0f%s"):format(v, units[i])
end

-- uid/gid -> name, read once from /etc/passwd and /etc/group
local id_cache = {}
local function id_name(kind, id)
	if not id then
		return "-"
	end
	if not id_cache[kind] then
		id_cache[kind] = {}
		local f = not is_win and io.open(kind == "user" and "/etc/passwd" or "/etc/group")
		if f then
			for l in f:lines() do
				local n, i = l:match("^([^:]*):[^:]*:(%d+):")
				if n then
					id_cache[kind][tonumber(i)] = n
				end
			end
			f:close()
		end
	end
	return id_cache[kind][id] or tostring(id)
end

-- permissions ===============================================================

-- special bits: { bit, position in "drwxrwxrwx", letter }
local SPECIAL = { { 2048, 4, "s" }, { 1024, 7, "s" }, { 512, 10, "t" } }

-- "drwsr-xr-t" style string for an entry.
local function modestr(e)
	local s = { e.type == "directory" and "d" or e.type == "link" and "l" or "-" }
	local rwx = "rwxrwxrwx"
	for i = 1, 9 do
		s[i + 1] = band(e.mode, lshift(1, 9 - i)) ~= 0 and rwx:sub(i, i) or "-"
	end
	for _, sp in ipairs(SPECIAL) do
		if band(e.mode, sp[1]) ~= 0 then
			s[sp[2]] = s[sp[2]] == "x" and sp[3] or sp[3]:upper()
		end
	end
	return table.concat(s)
end

-- Inverse of modestr: permission bits, or nil if `str` is not valid.
local function parse_perms(str)
	if not str:match("^.[-r][-w][-xsS][-r][-w][-xsS][-r][-w][-xtT]$") then
		return nil
	end
	local mode = 0
	for i = 2, 10 do
		if not str:sub(i, i):match("[-ST]") then
			mode = bor(mode, lshift(1, 10 - i))
		end
	end
	for _, sp in ipairs(SPECIAL) do
		if str:sub(sp[2], sp[2]):lower() == sp[3] then
			mode = bor(mode, sp[1])
		end
	end
	return mode
end

local CLASS = {
	u = { r = 256, w = 128, x = 64, special = 2048, all = 448 }, -- setuid
	g = { r = 32, w = 16, x = 8, special = 1024, all = 56 }, -- setgid
	o = { r = 4, w = 2, x = 1, special = 512, all = 7 }, -- sticky
}

-- Octal ("755") or symbolic ("+x", "u+x,g-w", "a=rX") chmod mode.
local function parse_mode(s, cur, is_dir)
	s = vim.trim(s)
	if s:match("^[0-7]+$") then
		return tonumber(s, 8)
	end
	local mode = cur
	for clause in s:gmatch("[^,]+") do
		local who, op, perms = clause:match("^([ugoa]*)([-+=])([rwxXst]*)$")
		if not op then
			return nil
		end
		if who == "" or who:find("a") then
			who = "ugo"
		end
		local bits, clear = 0, 0
		for c in who:gmatch(".") do
			local cl = CLASS[c]
			clear = bor(clear, cl.all, cl.special)
			for p in perms:gmatch(".") do
				if p == "r" or p == "w" or p == "x" or (p == "X" and (is_dir or band(cur, 73) ~= 0)) then
					bits = bor(bits, cl[p:lower()])
				elseif (p == "s" and c ~= "o") or (p == "t" and c == "o") then
					bits = bor(bits, cl.special)
				end
			end
		end
		if op == "+" then
			mode = bor(mode, bits)
		elseif op == "-" then
			mode = band(mode, bnot(bits))
		else
			mode = bor(band(mode, bnot(clear)), bits)
		end
	end
	return mode
end

-- file system ===============================================================

local function read_dir(st)
	local h, err = uv.fs_scandir(st.dir)
	if not h then
		return nil, err
	end
	local out = {}
	for name in
		function()
			return uv.fs_scandir_next(h)
		end
	do
		if st.hidden or name:sub(1, 1) ~= "." then
			local path = join(st.dir, name)
			local l = uv.fs_lstat(path) or {}
			local s = l.type == "link" and uv.fs_stat(path) or l
			out[#out + 1] = {
				name = name,
				type = l.type or "file",
				is_dir = s.type == "directory",
				target = l.type == "link" and uv.fs_readlink(path) or nil,
				size = l.size or 0,
				mtime = l.mtime and l.mtime.sec or 0,
				mode = band(l.mode or 0, 4095),
				exec = band(l.mode or 0, 73) ~= 0,
				uid = l.uid,
				gid = l.gid,
			}
		end
	end
	table.sort(out, function(a, b)
		if M.config.group_dirs and a.is_dir ~= b.is_dir then
			return a.is_dir
		end
		if st.sort == "time" and a.mtime ~= b.mtime then
			return a.mtime > b.mtime
		end
		local an, bn = a.name:lower(), b.name:lower()
		if an ~= bn then
			return an < bn
		end
		return a.name < b.name
	end)
	return out
end

-- Recursive copy (files, dirs, symlinks).
local function copy_rec(src, dst)
	local s = uv.fs_lstat(src)
	if not s then
		return false, "missing: " .. src
	end
	if s.type == "directory" then
		fn.mkdir(dst, "p")
		local h, err = uv.fs_scandir(src)
		if not h then
			return false, err
		end
		for n in
			function()
				return uv.fs_scandir_next(h)
			end
		do
			local ok, err = copy_rec(join(src, n), join(dst, n))
			if not ok then
				return false, err
			end
		end
		return true
	elseif s.type == "link" then
		return uv.fs_symlink(uv.fs_readlink(src), dst)
	end
	return uv.fs_copyfile(src, dst)
end

-- Keep open buffers pointing at renamed files.
local function retarget(old, new)
	for _, b in ipairs(api.nvim_list_bufs()) do
		if api.nvim_buf_is_loaded(b) and vim.bo[b].buftype == "" then
			local name = fs.normalize(api.nvim_buf_get_name(b))
			if name == old or vim.startswith(name, old .. "/") then
				pcall(api.nvim_buf_set_name, b, new .. name:sub(#old + 1))
			end
		end
	end
end

local function move(src, dst)
	fn.mkdir(fs.dirname(dst), "p")
	local ok, err = uv.fs_rename(src, dst)
	if ok then
		retarget(src, dst)
		return true
	end
	if err and err:find("EXDEV") then -- across filesystems: copy + delete
		ok, err = copy_rec(src, dst)
		if not ok then
			return false, err
		end
		if fn.delete(src, "rf") ~= 0 then
			return false, "copied, but could not remove " .. src
		end
		retarget(src, dst)
		return true
	end
	return false, err
end

-- rendering =================================================================

local function define_hl()
	for name, target in pairs({
		DiredHeader = "Title",
		DiredDir = "Directory",
		DiredSymlink = "Keyword",
		DiredMeta = "Comment",
		DiredMark = "WarningMsg",
		DiredMarked = "WarningMsg",
		DiredFlagged = "ErrorMsg",
	}) do
		api.nvim_set_hl(0, name, { link = target, default = true })
	end
end

-- Write the listing of st.entries into the buffer (no disk access).
local function draw(buf)
	local st = states[buf]
	local lines = { "  " .. st.dir .. ":" }
	local hls = { { 0, 0, #lines[1], "DiredHeader" } }

	local rows, w = {}, { 1, 1, 1 }
	if st.details then
		for i, e in ipairs(st.entries) do
			local r = {
				modestr(e),
				id_name("user", e.uid),
				id_name("group", e.gid),
				e.is_dir and "-" or human(e.size),
				os.date("%Y-%m-%d %H:%M", e.mtime),
			}
			for k = 1, 3 do
				w[k] = math.max(w[k], #r[k + 1])
			end
			rows[i] = r
		end
	end
	local fmt = ("%%s %%-%ds %%-%ds %%%ds %%s "):format(w[1], w[2], w[3])

	for i, e in ipairs(st.entries) do
		local mark = st.marks[e.name]
		local prefix = (mark or " ") .. " " .. (st.details and fmt:format(unpack(rows[i])) or "")
		lines[i + 1] = prefix .. e.name .. (e.target and (" -> " .. e.target) or "")
		e.col = #prefix
		if mark then
			hls[#hls + 1] = { i, 0, 1, mark == "D" and "DiredFlagged" or "DiredMark" }
		end
		if st.details then
			hls[#hls + 1] = { i, 2, e.col - 1, "DiredMeta" }
		end
		local name_hl = (mark == "D" and "DiredFlagged")
			or (mark and "DiredMarked")
			or (e.type == "link" and "DiredSymlink")
			or (e.is_dir and "DiredDir")
		if name_hl then
			hls[#hls + 1] = { i, e.col, e.col + #e.name, name_hl }
		end
	end

	local win = fn.bufwinid(buf)
	local cur = win ~= -1 and api.nvim_win_get_cursor(win)
	local bo = vim.bo[buf]
	local ul = bo.undolevels
	bo.modifiable, bo.undolevels = true, -1 -- the listing is not undoable
	api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	bo.modifiable, bo.undolevels, bo.modified = st.wdired, ul, false
	if cur then
		pcall(api.nvim_win_set_cursor, win, { math.min(cur[1], #lines), cur[2] })
	end

	api.nvim_buf_clear_namespace(buf, ns, 0, -1)
	for _, h in ipairs(hls) do
		api.nvim_buf_set_extmark(buf, ns, h[1], h[2], { end_col = h[3], hl_group = h[4] })
	end
end

-- Move the cursor to entry `i` (on its name).
local function cursor_to(buf, i)
	local win, e = fn.bufwinid(buf), states[buf].entries[i]
	if win ~= -1 and e then
		api.nvim_win_set_cursor(win, { i + 1, e.col })
	end
end

local function goto_name(buf, name)
	for i, e in ipairs(states[buf].entries) do
		if e.name == name then
			return cursor_to(buf, i)
		end
	end
end

-- Re-read the directory and redraw, keeping the cursor on the same file.
local function render(buf)
	local st = states[buf]
	if not st then
		return
	end
	local entries, err = read_dir(st)
	if not entries then
		notify("cannot read " .. st.dir .. ": " .. tostring(err), L.ERROR)
		entries = {}
	end
	local win = fn.bufwinid(buf)
	local keep = win ~= -1 and st.entries[api.nvim_win_get_cursor(win)[1] - 1]

	st.entries = entries
	local present = {}
	for _, e in ipairs(entries) do
		present[e.name] = true
	end
	for n in pairs(st.marks) do
		if not present[n] then
			st.marks[n] = nil
		end
	end
	draw(buf)
	if keep then
		goto_name(buf, keep.name)
	end
end

local function refresh_all()
	for b in pairs(states) do
		if api.nvim_buf_is_valid(b) then
			render(b)
		end
	end
end

-- selection helpers =========================================================

local function cur_entry(buf)
	return states[buf].entries[fn.line(".") - 1]
end

-- Line range of the current command: the visual selection, or the cursor line.
local function range()
	local mode = fn.mode()
	if mode == "v" or mode == "V" or mode == "\22" then
		local a, b = fn.line("v"), fn.line(".")
		vim.cmd("normal! \27")
		return math.min(a, b), math.max(a, b), true
	end
	local l = fn.line(".")
	return l, l, false
end

-- '*'-marked entries if any, otherwise the entries in range().
local function targets(buf)
	local st, list = states[buf], {}
	for _, e in ipairs(st.entries) do
		if st.marks[e.name] == "*" then
			list[#list + 1] = e
		end
	end
	if #list == 0 then
		local a, b = range()
		for l = a, b do
			list[#list + 1] = st.entries[l - 1]
		end
	end
	return list
end

-- Like dired-dwim-target: the directory of another visible Dired window.
local function default_dest(buf)
	for _, w in ipairs(api.nvim_tabpage_list_wins(0)) do
		local b = api.nvim_win_get_buf(w)
		if b ~= buf and states[b] then
			return states[b].dir .. "/"
		end
	end
	return states[buf].dir .. "/"
end

-- actions ===================================================================

local A, ORDER = {}, {}

-- Register an action. `visual` = also mapped in Visual mode (acts on the range).
local function action(name, desc, run, visual)
	A[name] = { desc = desc, run = run, visual = visual }
	ORDER[#ORDER + 1] = name
end

local function visit(buf, other)
	local e = cur_entry(buf)
	if not e then
		return
	end
	local path = join(states[buf].dir, e.name)
	if other then
		vim.cmd(#api.nvim_tabpage_list_wins(0) == 1 and "vsplit" or "wincmd w")
	end
	if e.is_dir then
		M.open(path)
	else
		vim.cmd("edit " .. fn.fnameescape(path))
	end
end

action("find_file", "Visit file or directory", function(buf)
	visit(buf, false)
end)
action("find_file_other_window", "Visit in other window", function(buf)
	visit(buf, true)
end)
action("up_directory", "Parent directory", function(buf)
	local dir = states[buf].dir
	M.open(fs.dirname(dir), fs.basename(dir))
end)
action("revert", "Re-read directory", render)
action("sort", "Toggle sort by name/date", function(buf)
	local st = states[buf]
	st.sort = st.sort == "name" and "time" or "name"
	notify("sorted by " .. st.sort)
	render(buf)
end)
action("toggle_details", "Show/hide details", function(buf)
	local st = states[buf]
	local e = cur_entry(buf)
	st.details = not st.details
	draw(buf)
	if e then
		goto_name(buf, e.name)
	end
end)
action("toggle_hidden", "Show/hide dotfiles", function(buf)
	states[buf].hidden = not states[buf].hidden
	render(buf)
end)

local function dirline(buf, step)
	local st = states[buf]
	local i = fn.line(".") - 1 + step
	while st.entries[i] do
		if st.entries[i].is_dir then
			return cursor_to(buf, i)
		end
		i = i + step
	end
end
action("prev_dirline", "Previous directory line", function(buf)
	dirline(buf, -1)
end)
action("next_dirline", "Next directory line", function(buf)
	dirline(buf, 1)
end)

-- marks --------------------------------------------------------------------

local function set_mark(buf, ch)
	local st = states[buf]
	local a, b, visual = range()
	for l = a, b do
		local e = st.entries[l - 1]
		if e then
			st.marks[e.name] = ch
		end
	end
	draw(buf)
	if not visual then
		cursor_to(buf, math.min(b, #st.entries))
	end
end

-- Mark every entry for which pred(entry) is true with `ch`.
local function mark_if(buf, ch, pred)
	local st, n = states[buf], 0
	for _, e in ipairs(st.entries) do
		if pred(e) then
			st.marks[e.name], n = ch, n + 1
		end
	end
	draw(buf)
	notify(("%d file(s) %s"):format(n, ch == "D" and "flagged" or ch and "marked" or "unmarked"))
end

local function mark_regex(buf, ch)
	input({ prompt = (ch == "D" and "Flag" or "Mark") .. " files (regexp): " }, function(re)
		local ok, rx = pcall(vim.regex, re)
		if not ok then
			return notify("bad regexp: " .. re, L.ERROR)
		end
		mark_if(buf, ch, function(e)
			return rx:match_str(e.name) ~= nil
		end)
	end)
end

action("mark", "Mark", function(buf)
	set_mark(buf, "*")
end, true)
action("unmark", "Unmark", function(buf)
	set_mark(buf, nil)
end, true)
action("unmark_backward", "Move up and unmark", function(buf)
	local i = fn.line(".") - 2
	if states[buf].entries[i] then
		states[buf].marks[states[buf].entries[i].name] = nil
		draw(buf)
		cursor_to(buf, i)
	end
end)
action("unmark_all", "Unmark all", function(buf)
	mark_if(buf, nil, function()
		return true
	end)
end)
action("toggle_marks", "Toggle marks", function(buf)
	local st = states[buf]
	for _, e in ipairs(st.entries) do
		local m = st.marks[e.name]
		if m ~= "D" then
			st.marks[e.name] = not m and "*" or nil
		end
	end
	draw(buf)
end)
action("mark_executables", "Mark executables", function(buf)
	mark_if(buf, "*", function(e)
		return e.exec and e.type == "file"
	end)
end)
action("mark_directories", "Mark directories", function(buf)
	mark_if(buf, "*", function(e)
		return e.is_dir
	end)
end)
action("mark_symlinks", "Mark symlinks", function(buf)
	mark_if(buf, "*", function(e)
		return e.type == "link"
	end)
end)
action("mark_regex", "Mark files matching regexp", function(buf)
	mark_regex(buf, "*")
end)
action("flag", "Flag for deletion", function(buf)
	set_mark(buf, "D")
end, true)
action("flag_regex", "Flag files matching regexp", function(buf)
	mark_regex(buf, "D")
end)
action("flag_backups", "Flag backup files (~)", function(buf)
	mark_if(buf, "D", function(e)
		return e.name:sub(-1) == "~"
	end)
end)
action("flag_autosaves", "Flag auto-save files (#...#)", function(buf)
	mark_if(buf, "D", function(e)
		return e.name:match("^#.+#$") ~= nil
	end)
end)

-- operations ---------------------------------------------------------------

local function delete_entries(buf, list)
	if #list == 0 then
		return
	end
	local st, names = states[buf], {}
	for i = 1, math.min(#list, 8) do
		names[i] = list[i].name
	end
	local more = #list > 8 and ("\n… and %d more"):format(#list - 8) or ""
	local msg = ("Delete %d item(s)?\n%s%s"):format(#list, table.concat(names, "\n"), more)
	if fn.confirm(msg, "&Yes\n&No", 2) ~= 1 then
		return
	end
	local errs = {}
	for _, e in ipairs(list) do
		if fn.delete(join(st.dir, e.name), "rf") ~= 0 then
			errs[#errs + 1] = e.name .. ": could not delete"
		end
		st.marks[e.name] = nil
	end
	refresh_all()
	report(errs)
end

action("execute", "Delete flagged files", function(buf)
	local st, list = states[buf], {}
	for _, e in ipairs(st.entries) do
		if st.marks[e.name] == "D" then
			list[#list + 1] = e
		end
	end
	if #list == 0 then
		return notify("no files flagged for deletion")
	end
	delete_entries(buf, list)
end)
action("delete", "Delete", function(buf)
	delete_entries(buf, targets(buf))
end, true)

-- Apply `op(src, dst)` to `list`; `dest` is a directory or (one file) a path.
local function transfer(buf, list, verb, op)
	if #list == 0 then
		return
	end
	local st = states[buf]
	input({
		prompt = ("%s %d item(s) to: "):format(verb, #list),
		default = default_dest(buf),
		completion = "file",
	}, function(dest)
		dest = resolve(st.dir, dest)
		local into_dir = fn.isdirectory(dest) == 1
		if #list > 1 and not into_dir then
			fn.mkdir(dest, "p")
			into_dir = true
		end
		local errs = {}
		for _, e in ipairs(list) do
			local src = join(st.dir, e.name)
			local dst = into_dir and join(dest, e.name) or dest
			if dst == src or vim.startswith(dst, src .. "/") then
				errs[#errs + 1] = e.name .. ": cannot " .. verb:lower() .. " onto/into itself"
			elseif uv.fs_lstat(dst) then
				errs[#errs + 1] = e.name .. ": target exists, skipped"
			else
				local ok, err = op(src, dst)
				if not ok then
					errs[#errs + 1] = e.name .. ": " .. tostring(err)
				end
			end
			st.marks[e.name] = nil
		end
		refresh_all()
		report(errs)
	end)
end

local OPS = {
	rename = { "Rename", move },
	copy = { "Copy", copy_rec },
	symlink = { "Symlink", uv.fs_symlink },
	hardlink = { "Hardlink", uv.fs_link },
}
for _, name in ipairs({ "rename", "copy", "symlink", "hardlink" }) do
	local verb, op = unpack(OPS[name])
	action(name, verb .. " (to directory or new name)", function(buf)
		transfer(buf, targets(buf), verb, op)
	end, true)
end

-- %R / %C: rename/copy marked files by Vim regexp substitution.
local function regex_op(buf, name)
	local st, verb, op = states[buf], unpack(OPS[name])
	local list = targets(buf)
	input({ prompt = verb .. " from (regexp): " }, function(re)
		input({ prompt = verb .. " " .. re .. " to: " }, function(rep)
			local errs = {}
			for _, e in ipairs(list) do
				local new = fn.substitute(e.name, re, rep, "")
				if new ~= e.name then
					local dst = resolve(st.dir, new)
					local ok, err = not uv.fs_lstat(dst) and op(join(st.dir, e.name), dst)
					if not ok then
						errs[#errs + 1] = e.name .. ": " .. tostring(err or "target exists")
					end
				end
				st.marks[e.name] = nil
			end
			refresh_all()
			report(errs)
		end)
	end)
end
action("rename_regex", "Rename marked files by regexp", function(buf)
	regex_op(buf, "rename")
end)
action("copy_regex", "Copy marked files by regexp", function(buf)
	regex_op(buf, "copy")
end)

action("mkdir", "Create directory", function(buf)
	local st = states[buf]
	input({ prompt = "Create directory: ", completion = "dir" }, function(name)
		fn.mkdir(resolve(st.dir, name), "p")
		refresh_all()
		goto_name(buf, name:match("^[^/\\]+"))
	end)
end)

action("create_file", "Create empty file", function(buf)
	local st = states[buf]
	input({ prompt = "Create file: ", completion = "file" }, function(name)
		local path = resolve(st.dir, name)
		fn.mkdir(fs.dirname(path), "p")
		local fd, err = uv.fs_open(path, "wx", 420) -- 0644, fail if it exists
		if not fd then
			return notify(tostring(err), L.ERROR)
		end
		uv.fs_close(fd)
		refresh_all()
		goto_name(buf, name:match("^[^/\\]+"))
	end)
end)

local function describe(list)
	return #list == 1 and list[1].name or (#list .. " files")
end

action("chmod", "Change mode (755, u+x,go-w, ...)", function(buf)
	local st, list = states[buf], targets(buf)
	if #list == 0 then
		return
	end
	local hint = #list == 1 and (" (%o)"):format(list[1].mode) or ""
	input({ prompt = ("Change mode of %s%s to: "):format(describe(list), hint) }, function(s)
		local errs = {}
		for _, e in ipairs(list) do
			local path = join(st.dir, e.name)
			local stat = uv.fs_stat(path)
			local mode = stat and parse_mode(s, band(stat.mode, 4095), stat.type == "directory")
			local ok, err = false, "invalid mode '" .. s .. "'"
			if mode then
				ok, err = uv.fs_chmod(path, mode)
			end
			if not ok then
				errs[#errs + 1] = e.name .. ": " .. tostring(err)
			end
		end
		refresh_all()
		report(errs)
	end)
end, true)

-- Run argv (with the target paths appended) synchronously; report failures.
local function run_on(buf, list, argv)
	for _, e in ipairs(list) do
		argv[#argv + 1] = join(states[buf].dir, e.name)
	end
	local res = vim.system(argv, { text = true }):wait()
	refresh_all()
	if res.code ~= 0 then
		notify(vim.trim(res.stderr or ""), L.ERROR)
	end
end

action("chown", "Change owner", function(buf)
	local list = targets(buf)
	if #list > 0 then
		input({ prompt = "Change owner of " .. describe(list) .. " to: " }, function(s)
			run_on(buf, list, { "chown", s })
		end)
	end
end, true)
action("chgrp", "Change group", function(buf)
	local list = targets(buf)
	if #list > 0 then
		input({ prompt = "Change group of " .. describe(list) .. " to: " }, function(s)
			run_on(buf, list, { "chgrp", s })
		end)
	end
end, true)
action("touch", "Set modification time to now", function(buf)
	local st, now, errs = states[buf], os.time(), {}
	for _, e in ipairs(targets(buf)) do
		local ok, err = uv.fs_utime(join(st.dir, e.name), now, now)
		if not ok then
			errs[#errs + 1] = e.name .. ": " .. tostring(err)
		end
	end
	refresh_all()
	report(errs)
end, true)

-- Emacs dired-do-shell-command rules: a lone `*` gets all files (one run);
-- else a lone `?` gets each file (one run per file); else each file is appended.
local function shell_cmds(cmd, list)
	local q = {}
	for i, e in ipairs(list) do
		q[i] = fn.shellescape(e.name)
	end
	local padded = " " .. cmd .. " "
	local function sub(ch, val)
		return vim.trim((padded:gsub("(%s)%" .. ch .. "(%s)", function(a, b)
			return a .. val .. b
		end)))
	end
	if padded:find("%s%*%s") then
		return { sub("*", table.concat(q, " ")) }
	end
	local out = {}
	for i, f in ipairs(q) do
		out[i] = padded:find("%s%?%s") and sub("?", f) or (cmd .. " " .. f)
	end
	return out
end

local function shell(buf, async)
	local st, list = states[buf], targets(buf)
	if #list == 0 then
		return
	end
	local prompt = ("%s on %s (* = all, ? = each): "):format(async and "&" or "!", describe(list))
	input({ prompt = prompt, completion = "shellcmd" }, function(cmd)
		for _, line in ipairs(shell_cmds(cmd, list)) do
			local argv = { vim.o.shell }
			vim.list_extend(argv, vim.split(vim.o.shellcmdflag, "%s+", { trimempty = true }))
			argv[#argv + 1] = line
			local function done(res)
				local out = vim.trim((res.stdout or "") .. (res.stderr or ""))
				if out ~= "" then
					notify(out, res.code ~= 0 and L.ERROR or nil)
				end
				refresh_all()
			end
			if async then
				vim.system(argv, { cwd = st.dir, text = true }, vim.schedule_wrap(done))
			else
				done(vim.system(argv, { cwd = st.dir, text = true }):wait())
			end
		end
	end)
end
action("shell", "Shell command on files", function(buf)
	shell(buf, false)
end, true)
action("async_shell", "Async shell command on files", function(buf)
	shell(buf, true)
end, true)

action("diff", "Diff file with another", function(buf)
	local st, e = states[buf], cur_entry(buf)
	if not e then
		return
	end
	input({ prompt = "Diff " .. e.name .. " with: ", default = default_dest(buf), completion = "file" }, function(o)
		vim.cmd("tabedit " .. fn.fnameescape(join(st.dir, e.name)))
		vim.cmd("vert diffsplit " .. fn.fnameescape(resolve(st.dir, o)))
	end)
end)

action("open_external", "Open with system app", function(buf)
	local e = cur_entry(buf)
	if e then
		vim.ui.open(join(states[buf].dir, e.name))
	end
end)

action("copy_filename", "Copy file name ([count]: absolute path)", function(buf)
	local e = cur_entry(buf)
	if not e then
		return
	end
	local text = vim.v.count > 0 and join(states[buf].dir, e.name) or e.name
	fn.setreg('"', text)
	pcall(fn.setreg, "+", text)
	notify(text)
end)

action("quit", "Quit", function(buf)
	pcall(api.nvim_buf_delete, buf, { force = true })
end)

action("help", "Show keybinds", function()
	vim.lsp.util.open_floating_preview(M.keymap_doc(), "", { border = "rounded", focus_id = "dired_help" })
end)

-- keymaps ===================================================================

local function map(buf, modes, lhs, desc, rhs)
	vim.keymap.set(modes, lhs, rhs, { buffer = buf, silent = true, nowait = #lhs == 1, desc = "Dired: " .. desc })
	table.insert(states[buf].mapped, { modes, lhs })
end

local function unmap_all(buf)
	for _, m in ipairs(states[buf].mapped) do
		pcall(vim.keymap.del, m[1], m[2], { buffer = buf })
	end
	states[buf].mapped = {}
end

local function map_normal(buf)
	for lhs, name in pairs(M.config.keys) do
		local a = name and A[name]
		if a then
			map(buf, a.visual and { "n", "x" } or "n", lhs, a.desc, function()
				a.run(buf)
			end)
		elseif name then
			notify(("unknown action %q for key %s"):format(name, lhs), L.WARN)
		end
	end
end

-- wdired: edit the buffer, apply names / permissions / link targets =========

local W = {} -- wdired actions

local function stop_wdired(buf)
	states[buf].wdired = false
	unmap_all(buf)
	map_normal(buf)
	render(buf)
end

-- Split one listing line into permissions (nil without details) and name.
local DATE = "%d%d%d%d%-%d%d%-%d%d %d%d:%d%d"
local function parse_line(st, line)
	local rest = line:match("^. (.*)$")
	if rest and st.details then
		return rest:match("^(%S+)%s+%S+%s+%S+%s+%S+%s+" .. DATE .. " (.*)$")
	end
	return nil, rest
end

local function commit(buf)
	local st = states[buf]
	local lines = api.nvim_buf_get_lines(buf, 1, -1, false)
	if #lines ~= #st.entries then
		return notify(("line count changed (%d → %d); fix it or abort"):format(#st.entries, #lines), L.ERROR)
	end

	local chmods, relinks, renames, sources = {}, {}, {}, {}
	for i, e in ipairs(st.entries) do
		local lnum = i + 1
		local perms, name = parse_line(st, lines[i])
		if not name then
			return notify(("line %d: cannot parse"):format(lnum), L.ERROR)
		end
		local target
		if e.target then
			name, target = name:match("^(.-) %-> (.*)$")
			if not name then
				return notify(("line %d: symlink must keep ' -> target'"):format(lnum), L.ERROR)
			end
		end
		if name == "" then
			return notify(("line %d: empty file name"):format(lnum), L.ERROR)
		end
		local from = join(st.dir, e.name)
		if perms and e.type ~= "link" then
			local mode = parse_perms(perms)
			if not mode then
				return notify(("line %d: invalid permissions '%s'"):format(lnum, perms), L.ERROR)
			end
			if mode ~= e.mode then
				chmods[#chmods + 1] = { path = from, mode = mode }
			end
		end
		if target and target ~= e.target then
			relinks[#relinks + 1] = { path = from, target = target }
		end
		if name ~= e.name then
			renames[#renames + 1] = { from = from, to = resolve(st.dir, name) }
			sources[from] = true
		end
	end
	if #chmods + #relinks + #renames == 0 then
		stop_wdired(buf)
		return notify("no changes")
	end

	-- validate renames before touching the disk
	local seen = {}
	for _, p in ipairs(renames) do
		if seen[p.to] then
			return notify("duplicate target: " .. p.to, L.ERROR)
		end
		seen[p.to] = true
		local same = case_insensitive and p.to:lower() == p.from:lower()
		if uv.fs_lstat(p.to) and not sources[p.to] and not same then
			return notify("target exists: " .. p.to, L.ERROR)
		end
	end

	local errs = {}
	local function try(what, ok, err)
		if not ok then
			errs[#errs + 1] = fs.basename(what) .. ": " .. tostring(err)
		end
		return ok
	end
	for _, c in ipairs(chmods) do
		try(c.path, uv.fs_chmod(c.path, c.mode))
	end
	for _, r in ipairs(relinks) do
		if try(r.path, uv.fs_unlink(r.path)) then
			try(r.path, uv.fs_symlink(r.target, r.path))
		end
	end
	-- renames, phase 1: move everything aside so swaps and cycles (a<->b) work
	for i, p in ipairs(renames) do
		p.tmp = ("%s.dired-tmp-%d-%d"):format(p.from, uv.os_getpid(), i)
		local ok, err = uv.fs_rename(p.from, p.tmp)
		if not ok then
			for j = 1, i - 1 do
				uv.fs_rename(renames[j].tmp, renames[j].from)
			end
			errs[#errs + 1] = "rename failed (rolled back): " .. tostring(err)
			renames = {}
			break
		end
	end
	-- phase 2: to the final names (creating parent dirs if the name had a "/")
	for _, p in ipairs(renames) do
		local ok, err = move(p.tmp, p.to)
		if ok then
			retarget(p.from, p.to)
		else
			uv.fs_rename(p.tmp, p.from)
			try(p.from, false, err)
		end
	end

	st.marks = {}
	stop_wdired(buf)
	refresh_all()
	report(errs)
end

W.commit = { desc = "Apply changes", run = commit }
W.abort = { desc = "Discard changes", run = stop_wdired }

action("wdired", "Edit names/permissions as text (wdired)", function(buf)
	local st = states[buf]
	if st.wdired then
		return
	end
	st.wdired = true
	unmap_all(buf)
	vim.bo[buf].modifiable = true
	for lhs, name in pairs(M.config.wdired_keys) do
		local w = name and W[name]
		if w then
			map(buf, "n", lhs, w.desc, function()
				w.run(buf)
			end)
		end
	end
	local e = cur_entry(buf)
	if e then
		api.nvim_win_set_cursor(0, { fn.line("."), e.col })
	end
	notify("wdired: edit names/permissions/link targets, :w or <C-c><C-c> applies, <C-c><C-k> aborts")
end)

-- public API ================================================================

-- Keybind rows { keys, desc, action } of `which` ("keys" | "wdired_keys") in the
-- current config, aligned into lines. Actions without a key get "(none)".
local function keybind_lines(which)
	local actions, order = A, ORDER
	if which == "wdired_keys" then
		actions, order = W, { "commit", "abort" }
	end
	local by = {}
	for lhs, name in pairs(M.config[which]) do
		if name and actions[name] then
			by[name] = by[name] or {}
			table.insert(by[name], lhs)
		end
	end
	local rows, w = {}, { 0, 0 }
	for _, name in ipairs(order) do
		local keys = by[name] or { "(none)" }
		table.sort(keys)
		rows[#rows + 1] = { table.concat(keys, " "), actions[name].desc, name }
	end
	if which == "wdired_keys" then
		rows[#rows + 1] = { ":w", W.commit.desc, "" }
	end
	for _, r in ipairs(rows) do
		w[1], w[2] = math.max(w[1], #r[1]), math.max(w[2], #r[2])
	end
	local fmt = ("  %%-%ds  %%-%ds  %%s"):format(w[1], w[2])
	return vim.tbl_map(function(r)
		return (fmt:format(unpack(r)):gsub("%s+$", ""))
	end, rows)
end

local function new_buffer(dir, name)
	local buf = api.nvim_create_buf(false, false)
	api.nvim_buf_set_name(buf, name)
	states[buf] = {
		dir = dir,
		entries = {},
		marks = {},
		mapped = {},
		sort = M.config.sort,
		hidden = M.config.show_hidden,
		details = M.config.details,
		wdired = false,
	}
	local bo = vim.bo[buf]
	bo.buftype = "acwrite"
	bo.swapfile = false
	bo.bufhidden = "hide"
	bo.filetype = "dired"
	bo.modifiable = false
	map_normal(buf)

	local g = api.nvim_create_augroup("dired_buf_" .. buf, { clear = true })
	api.nvim_create_autocmd("BufEnter", {
		group = g,
		buffer = buf,
		callback = function()
			if not states[buf].wdired then
				render(buf) -- auto-revert when re-entering
			end
			vim.opt_local.cursorline = true
			vim.opt_local.wrap = false
			vim.opt_local.foldenable = false
		end,
	})
	api.nvim_create_autocmd("BufWriteCmd", {
		group = g,
		buffer = buf,
		callback = function()
			if states[buf].wdired then
				commit(buf)
			else
				notify("not in wdired mode")
			end
		end,
	})
	api.nvim_create_autocmd("BufWipeout", {
		group = g,
		buffer = buf,
		callback = function()
			states[buf] = nil
			pcall(api.nvim_del_augroup_by_id, g)
		end,
	})
	return buf
end

-- TASK(20261116-220152): Move this to plugin/

---@signature dired.setup(opts)
---@text
--- Set up Dired: merge {opts} into |dired.config|, create |:Dired| and
--- |:DiredJump|, define |dired-highlights| and hijack directory buffers.
---
---@param opts table|nil Options, see |dired.config|.
---@tag dired.setup()
---@toc_entry Lua API
function M.setup(opts)
	M.config = vim.tbl_deep_extend("force", M.config, opts or {})
	local g = api.nvim_create_augroup("dired", { clear = true })

	define_hl()
	api.nvim_create_autocmd("ColorScheme", { group = g, callback = define_hl })

	api.nvim_create_user_command("Dired", function(o)
		M.open(o.args ~= "" and o.args or nil)
	end, { nargs = "?", complete = "dir", desc = "Open Dired" })
	api.nvim_create_user_command("DiredJump", M.jump, { desc = "Dired at current file" })

	if M.config.hijack_netrw then
		-- stop netrw and the builtin nvim.dir (plugin/dir.lua) from loading, or
		-- remove their autocmds if they already did
		vim.g.loaded_netrw, vim.g.loaded_netrwPlugin, vim.g.loaded_nvim_dir_plugin = 1, 1, true
		pcall(api.nvim_del_augroup_by_name, "nvim.dir")
		pcall(api.nvim_clear_autocmds, { group = "FileExplorer" })
		api.nvim_create_autocmd("BufEnter", {
			group = g,
			nested = true,
			callback = function(a)
				local name = api.nvim_buf_get_name(a.buf)
				if name == "" or states[a.buf] or fn.isdirectory(name) == 0 then
					return
				end
				if vim.bo[a.buf].buftype ~= "" and vim.b[a.buf].nvim_dir == nil then
					return
				end
				vim.schedule(function()
					if api.nvim_buf_is_valid(a.buf) and api.nvim_get_current_buf() == a.buf then
						M.open(name)
						pcall(api.nvim_buf_delete, a.buf, { force = true })
					end
				end)
			end,
		})
	end
end

---@signature dired.open(dir, name)
---@text
--- Open Dired in the current window.
---
---@param dir string|nil Directory to list. Default: current directory.
---@param name string|nil Entry to put the cursor on.
---@tag dired.open()
function M.open(dir, name)
	dir = fs.normalize(fn.fnamemodify(fn.expand(dir or "."), ":p"))
	if fn.isdirectory(dir) == 0 then
		return notify("not a directory: " .. dir, L.ERROR)
	end
	local existing
	for b, st in pairs(states) do
		if st.dir == dir then
			existing = b
		end
	end
	local buf = existing or new_buffer(dir, "dired://" .. dir .. "/")
	if api.nvim_get_current_buf() == buf then
		render(buf)
	else
		api.nvim_set_current_buf(buf) -- BufEnter renders
	end
	if name then
		goto_name(buf, name)
	elseif existing ~= buf then
		cursor_to(buf, 1)
	end
end

---@signature dired.jump()
---@text
--- Open the directory of the current file with the cursor on it, like Emacs
--- `dired-jump`. In a Dired buffer, go to the parent directory.
---
---@tag dired.jump()
function M.jump()
	local st = states[api.nvim_get_current_buf()]
	if st then
		return M.open(fs.dirname(st.dir), fs.basename(st.dir))
	end
	local file = api.nvim_buf_get_name(0)
	if file == "" then
		return M.open(fn.getcwd())
	end
	M.open(fs.dirname(file), fs.basename(file))
end

---@signature dired.keymap_doc()
---@text
--- Keybinds of the current config, as shown by `?` in a Dired buffer.
---
---@return string[] Lines of `keys  description  action`.
---@tag dired.keymap_doc()
function M.keymap_doc()
	local out = { "Dired:" }
	vim.list_extend(out, keybind_lines("keys"))
	out[#out + 1] = ""
	out[#out + 1] = "wdired:"
	vim.list_extend(out, keybind_lines("wdired_keys"))
	return out
end

-- Used by `@eval` in the help file (scripts/minidoc.lua).
---@private
function M._help_section(which)
	return ">text\n" .. table.concat(keybind_lines(which), "\n") .. "\n<"
end

return M
