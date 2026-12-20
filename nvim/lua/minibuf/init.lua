--- *minibuf.txt*  Emacs-style minibuffer for the default cmdline
--- *minibuf*
---
--- An Emacs-style minibuffer (vertico / ivy look) for Neovim's default cmdline.
---
--- Type `:` as usual; candidates appear as a vertical list under the prompt,
--- drawn by ui2 (`vim._core.ui2`) inside its own cmdline buffer/window (it grows
--- upward over the windows above, like a minibuffer). No floating windows of
--- its own and no replacement cmdline: the plugin wraps ui2's `cmdline_show` /
--- `cmdline_hide` handlers and appends rows after the prompt.
---
--- Features:
--- - Vertical candidate list for |cmdline-completion| (`:` and optionally
---   |input()| with completion).
--- - Fuzzy ranking with |matchfuzzypos()|, matched characters highlighted.
--- - Two looks: "vertico" (marker + count on the right) and "ivy" (count on
---   the left).
--- - Optional |vim.ui.select()| replacement, see |minibuf.select|.
---
--- # Requirements ~
---
--- - Neovim >= 0.12 with ui2 (`vim._core.ui2`).
---
--- # Setup ~
---
--- Do not lazy-load. Put the plugin on 'runtimepath' (e.g. with |vim.pack|) and
--- call |minibuf.setup()|: >lua
---
---   vim.pack.add({ 'https://github.com/offGustavo/minibuf.nvim' })
---
---   require('vim._core.ui2').enable({ msg = { targets = 'msg' } })
---   require('minibuf').setup({ style = 'vertico' }) -- or 'ivy'
--- <
---
--- # Notes ~
---
--- - ui2 is experimental and `vim._core.*` is private API. The plugin depends
---   on `ui2.bufs.cmd`, `ui2.wins.cmd`, `ui2.cmdheight`, `ui2.cmd.erow` and the
---   `cmdline_show` / `cmdline_hide` handlers. If ui2 changes, the plugin
---   disables itself and reports the error instead of breaking the cmdline.
--- - Don't combine with plugins that force native |wildtrigger()| popup menus
---   (e.g. mini.cmdline autocomplete).

--- Keys ~
---
--- Cmdline-mode mappings (configurable with `keys`, see |minibuf.config|):
---
--- | key                      | action                                       |
--- |--------------------------|----------------------------------------------|
--- | `<C-n>` `<Down>`         | next candidate                               |
--- | `<C-p>` `<Up>` `<S-Tab>` | previous candidate                           |
--- | `<Tab>`                  | insert the highlighted candidate             |
--- | `<CR>`                   | run what you typed; after moving the         |
--- |                          | selection, use the highlighted candidate and |
--- |                          | run it (a directory is entered instead)      |
--- | `<M-n>` `<M-p>`          | cmdline history (the old `<Down>`/`<Up>`)    |
---
--- With no candidates on screen, every key falls through to its normal
--- behavior.
---@tag minibuf-keys

--- Highlight groups ~
---
--- All are defined with `default = true` links, so override them freely:
---
--- - `MinibufSelected` (links to |hl-PmenuSel|) - the selected line.
--- - `MinibufMatch`    (links to `Special`)     - fuzzy-matched characters.
--- - `MinibufMarker`   (links to `Special`)     - the "» " selection marker.
--- - `MinibufCount`    (links to `Comment`)     - the "3/42" counter.
---@tag minibuf-highlights

local api, fn = vim.api, vim.fn

local M = {}

--- Default configuration ~
---
--- Options passed to |minibuf.setup()| are deep-merged with these defaults.
--- Choosing a `style` also sets the internal `marker` and `count` presets.
---
---@eval return MiniDoc.afterlines_to_code(MiniDoc.current.eval_section)
---@class minibuf.Config
---@tag minibuf.config
---@signature
local defaults = {
	--- "vertico": marker on the selected line, count on the right.
	--- "ivy":     no marker, count on the left, e.g. `(3/42) :edit`.
	style = "vertico",
	max_height = 10, -- candidate rows shown (like `vertico-count` / `ivy-height`)
	cycle = true, -- wrap around at the ends of the list
	fuzzy = true, -- rank candidates with matchfuzzypos() (orderless-ish)
	fuzzy_limit = 20000, -- skip fuzzy ranking above this many candidates (speed)
	--- Cmdline types to handle. ':' = Ex commands, '@' = input() with completion.
	types = { [":"] = true, ["@"] = false },
	--- <CR> behaviour once you moved the selection:
	---   "accept":  use the highlighted candidate, then run (ivy/vertico RET)
	---   "execute": always run exactly what is typed
	--- If you never moved the selection, <CR> always runs what you typed.
	enter = "accept",
	--- On <CR>, a highlighted directory is entered instead of executed.
	descend_dirs = true,
	--- Call require('vim._core.ui2').enable() for you if nobody did yet.
	enable_ui2 = true,
	--- Replace vim.ui.select with the minibuffer picker (see minibuf.select).
	ui_select = true,
	keys = { -- cmdline-mode mappings; set a list to {} to disable one
		next = { "<C-n>", "<Down>" },
		prev = { "<C-p>", "<Up>", "<S-Tab>" },
		complete = { "<Tab>" }, -- insert the highlighted candidate into the cmdline
		accept = { "<CR>" },
		history_next = { "<M-n>" }, -- old <Down>/<Up> behaviour
		history_prev = { "<M-p>" },
	},
}
--minidoc_afterlines_end

local presets = {
	vertico = { marker = "» ", count = "right" },
	ivy = { marker = "", count = "left" },
}

local ns = api.nvim_create_namespace("minibuf")

---@private
---@type minibuf.Config
local cfg

local S = {
	enabled = false,
	active = false, -- true while a candidate list is on screen
	text = "", -- cmdline text of the last render
	pos = 0, -- cursor byte offset in `text`
	start = 0, -- byte offset where the completed word begins
	ctype = "", -- result of getcmdcompltype() for the last render
	cands = {}, ---@type string[]
	hits = nil, ---@type integer[][]|nil fuzzy match positions per candidate
	sel = 1,
	top = 1,
	nav = false, -- user moved the selection since the text last changed
	broken = false,
	--- Custom candidate source (used by vim.ui.select): { filter = fun(text) -> cands, hits, idx, picked? }
	session = nil,
	idx = nil, ---@type integer[]|nil original index of each candidate (sessions only)
}

-- ui2 access ----------------------------------------------------------------

local function ui2()
	return require("vim._core.ui2")
end

local function ui2cmd()
	return require("vim._core.ui2.cmdline")
end

-- completion ----------------------------------------------------------------

local function is_filelike(ct)
	return ct == "file" or ct == "dir" or ct == "file_in_path" or ct == "dir_in_path"
end

---@private
--- Fallback when getcmdcomplpat() is unavailable: word after the last unescaped space.
local function guess_pattern(before)
	local i = #before
	while i > 0 do
		if before:sub(i, i) == " " and before:sub(i - 1, i - 1) ~= "\\" then
			break
		end
		i = i - 1
	end
	return before:sub(i + 1)
end

---@private
--- Candidates for the word before the cursor.
---@return string[] cands, integer[][]|nil hits, integer start, string ct
local function complete(text, pos, ctype)
	local before = text:sub(1, pos)
	local ct = fn.getcmdcompltype()
	if ctype == "@" and (ct == "" or ct:find("^custom")) then
		return {}, nil, pos, ct
	end

	local pat
	if fn.exists("*getcmdcomplpat") == 1 then
		pat = fn.getcmdcomplpat()
	end
	if type(pat) ~= "string" or (pat ~= "" and before:sub(#before - #pat + 1) ~= pat) then
		pat = guess_pattern(before)
	end
	local start = #before - #pat

	local function query(line)
		if ctype == "@" then
			return fn.getcompletion(line, ct)
		end
		return fn.getcompletion(line, "cmdline")
	end

	if not cfg.fuzzy or pat == "" then
		return query(before), nil, start, ct
	end

	-- Ask for everything in the current "directory", then rank it ourselves.
	-- Some types (e.g. help tags) only enumerate a subset for an empty pattern, so
	-- also merge in what Vim itself matches for the full pattern.
	local dir = is_filelike(ct) and pat:match("^(.*/)") or ""
	local all = query(before:sub(1, start) .. dir)
	local native = query(before)
	if #all <= cfg.fuzzy_limit then
		local seen = {}
		for _, c in ipairs(all) do
			seen[c] = true
		end
		for _, c in ipairs(native) do
			if not seen[c] then
				all[#all + 1] = c
			end
		end
		local r = fn.matchfuzzypos(all, pat)
		if #r[1] > 0 then
			return r[1], r[2], start, ct
		end
	end
	-- Nothing matched fuzzily (globs, ~, escapes...): use Vim's own result.
	return native, nil, start, ct
end

-- rendering -----------------------------------------------------------------

local function redraw()
	local u = ui2()
	pcall(api.nvim__redraw, { flush = true, cursor = true, win = u.wins.cmd })
end

---@private
--- Remove our rows from the cmd buffer.
local function clear_rows()
	local u, cmd = ui2(), ui2cmd()
	if api.nvim_buf_is_valid(u.bufs.cmd) then
		api.nvim_buf_clear_namespace(u.bufs.cmd, ns, 0, -1)
		api.nvim_buf_set_lines(u.bufs.cmd, cmd.erow + 1, -1, false, {})
	end
end

local function truncate(s, width)
	if fn.strdisplaywidth(s) <= width then
		return s
	end
	return fn.strcharpart(s, 0, math.max(width - 1, 1)) .. "…"
end

local function render()
	local u, cmd = ui2(), ui2cmd()
	local buf, win = u.bufs.cmd, u.wins.cmd
	if not (api.nvim_buf_is_valid(buf) and api.nvim_win_is_valid(win)) then
		return
	end
	api.nvim_buf_clear_namespace(buf, ns, 0, -1)

	local n = #S.cands
	-- Fixed candidate area: depends only on config and screen size, never on n.
	local prompt_rows = api.nvim_win_text_height(win, { end_row = cmd.erow }).all
	local room = math.max(vim.o.lines - 2 - prompt_rows, 1)
	local rows = math.min(cfg.max_height, room)
	local vis = math.min(rows, n) -- rows that actually hold a candidate

	if S.sel < S.top then
		S.top = S.sel
	elseif S.sel > S.top + vis - 1 then
		S.top = S.sel - vis + 1
	end
	S.top = math.max(1, math.min(S.top, n - vis + 1))

	local mk = cfg.marker
	local blank = (" "):rep(fn.strdisplaywidth(mk))
	local width = vim.o.columns - fn.strdisplaywidth(mk) - 1
	local lines = {}
	for i = 0, rows - 1 do
		local idx = S.top + i
		if i < vis then
			lines[#lines + 1] = (idx == S.sel and mk or blank) .. truncate(S.cands[idx], width)
		else
			lines[#lines + 1] = "" -- padding
		end
	end

	local row = cmd.erow + 1
	api.nvim_buf_set_lines(buf, row, -1, false, lines)

	for i = 0, vis - 1 do
		local idx = S.top + i
		local lnum = row + i
		if idx == S.sel then
			api.nvim_buf_set_extmark(buf, ns, lnum, 0, { line_hl_group = "MinibufSelected", priority = 90 })
			if #mk > 0 then
				api.nvim_buf_set_extmark(buf, ns, lnum, 0, { end_col = #mk, hl_group = "MinibufMarker", priority = 95 })
			end
		end
		local cand, hit = S.cands[idx], S.hits and S.hits[idx]
		if hit then
			for _, p in ipairs(hit) do
				local b = fn.byteidx(cand, p)
				if b >= 0 and b < #lines[i + 1] - #mk then
					local e = fn.byteidx(cand, p + 1)
					api.nvim_buf_set_extmark(buf, ns, lnum, #mk + b, {
						end_col = #mk + (e >= 0 and e or #cand),
						hl_group = "MinibufMatch",
						priority = 100,
					})
				end
			end
		end
	end

	-- "3/42" on the prompt row.
  local count = ("%d/%d"):format(n == 0 and 0 or S.sel, n)
	if cfg.count == "right" then
		api.nvim_buf_set_extmark(buf, ns, cmd.erow, 0, {
			virt_text = { { count .. " ", "MinibufCount" } },
			virt_text_pos = "right_align",
		})
	elseif cfg.count == "left" then
		api.nvim_buf_set_extmark(buf, ns, cmd.erow, 0, {
			virt_text = { { ("(%s) "):format(count), "MinibufCount" } },
			virt_text_pos = "inline",
		})
	end

	-- Grow the (floating) cmd window to fit; ui2 overlays the windows above it.
	local h = api.nvim_win_text_height(win, {}).all
	h = math.min(math.max(h, u.cmdheight, 1), vim.o.lines - 1)
	api.nvim_win_set_config(win, { height = h })
	pcall(u.msg.set_pos)
end

-- ui2 hooks -----------------------------------------------------------------

local function fail(err)
	S.broken = true
	vim.schedule(function()
		vim.notify("minibuf: disabled after error: " .. tostring(err), vim.log.levels.ERROR)
	end)
end

local function on_show(content, pos)
	local t = fn.getcmdtype()
	if not S.session and not cfg.types[t] then
		S.active = false
		S.cands = {}
		return
	end

	local text = {}
	for _, chunk in ipairs(content) do
		text[#text + 1] = chunk[2]
	end
	text = table.concat(text)

	if text ~= S.text or pos ~= S.pos or not S.active then
		local changed = text ~= S.text
		S.text, S.pos = text, pos
		if S.session then
			S.cands, S.hits, S.idx = S.session.filter(text)
			S.start, S.ctype = 0, ""
		else
			S.cands, S.hits, S.start, S.ctype = complete(text, pos, t)
			S.idx = nil
		end
		if changed or S.sel > #S.cands then
			S.sel, S.top, S.nav = 1, 1, false
		end
		S.active = #S.cands > 0
	end
	render()
end

local function on_hide()
	if S.active or #S.cands > 0 then
		clear_rows()
	end
	S.active, S.cands, S.hits, S.idx, S.text, S.pos = false, {}, nil, nil, "", 0
	S.sel, S.top, S.nav = 1, 1, false
end

local function attach()
	local cmdline = ui2cmd()
	if S.orig_show then
		return
	end
	S.orig_show, S.orig_hide = cmdline.cmdline_show, cmdline.cmdline_hide

	cmdline.cmdline_show = function(...)
		S.orig_show(...)
		if S.enabled and not S.broken then
			local ok, err = pcall(on_show, ...)
			if not ok then
				fail(err)
			end
		end
	end

	cmdline.cmdline_hide = function(...)
		if S.enabled and not S.broken then
			pcall(on_hide)
		end
		return S.orig_hide(...)
	end
end

local function detach()
	if not S.orig_show then
		return
	end
	local cmdline = ui2cmd()
	cmdline.cmdline_show, cmdline.cmdline_hide = S.orig_show, S.orig_hide
	S.orig_show, S.orig_hide = nil, nil
end

-- actions -------------------------------------------------------------------

local function feed(key)
	api.nvim_feedkeys(api.nvim_replace_termcodes(key, true, false, true), "nt", false)
end

local function escape(cand)
	if is_filelike(S.ctype) and not cand:find("\\", 1, true) then
		return fn.fnameescape(cand)
	end
	return cand
end

---@private
--- Replace the word being completed with the highlighted candidate.
local function insert_selected()
	local cand = S.cands[S.sel]
	if not cand then
		return
	end
	if S.session then -- vertico-insert: put the label into the input
		fn.setcmdline(cand, #cand + 1)
		return cand
	end
	local head = S.text:sub(1, S.start) .. escape(cand)
	fn.setcmdline(head .. S.text:sub(S.pos + 1), #head + 1)
	return cand
end

local function move(delta)
	local n = #S.cands
	local s = S.sel + delta
	if s < 1 then
		s = cfg.cycle and n or 1
	elseif s > n then
		s = cfg.cycle and 1 or n
	end
	S.sel, S.nav = s, true
	render()
	redraw()
end

local function accept()
	if S.session then
		S.session.picked = S.idx and S.idx[S.sel] or S.sel
		feed("<CR>")
		return
	end
	if cfg.enter == "accept" and S.nav then
		local cand = insert_selected()
		if cand and cfg.descend_dirs and is_filelike(S.ctype) and cand:sub(-1) == "/" then
			return -- keep browsing
		end
	end
	feed("<CR>")
end

local function map(lhs_list, active_fn, fallback)
	for _, lhs in ipairs(lhs_list or {}) do
		vim.keymap.set("c", lhs, function()
			if S.enabled and S.active and #S.cands > 0 and not S.broken then
				active_fn()
			else
				feed(fallback or lhs)
			end
		end, { desc = "minibuf: " .. lhs })
	end
end

local mapped = {}
local function set_keymaps()
	local k = cfg.keys
	map(k.next, function()
		move(1)
	end)
	map(k.prev, function()
		move(-1)
	end)
	map(k.complete, function()
		insert_selected()
	end)
	map(k.accept, accept)
	map(k.history_next, function()
		feed("<Down>")
	end, "<Down>")
	map(k.history_prev, function()
		feed("<Up>")
	end, "<Up>")
	for _, list in pairs(k) do
		for _, lhs in ipairs(list) do
			mapped[lhs] = true
		end
	end
end

local function del_keymaps()
	for lhs in pairs(mapped) do
		pcall(vim.keymap.del, "c", lhs)
	end
	mapped = {}
end

-- setup ---------------------------------------------------------------------

local function set_highlights()
	local function hl(name, link)
		api.nvim_set_hl(0, name, { link = link, default = true })
	end
	hl("MinibufSelected", "PmenuSel")
	hl("MinibufMatch", "Special")
	hl("MinibufMarker", "Special")
	hl("MinibufCount", "Comment")
end

local function start()
	local u = ui2()
	if not u.cmd then
		if cfg.enable_ui2 then
			u.enable({})
		end
	end
	if not u.cmd then
		-- No UI attached yet (headless / embedded GUI): ui2 enables on UIEnter.
		api.nvim_create_autocmd("UIEnter", {
			once = true,
			group = api.nvim_create_augroup("minibuf-late", { clear = true }),
			callback = function()
				local ui = ui2()
				if not ui.cmd and cfg.enable_ui2 then
					ui.enable({})
				end
				if ui.cmd and S.enabled then
					attach()
				end
			end,
		})
		return
	end
	attach()
end

--- Enable minibuf.
---
--- Merges {opts} with |minibuf.config|, attaches to ui2's cmdline, sets the
--- cmdline-mode mappings and highlight groups and, unless `ui_select = false`,
--- replaces |vim.ui.select()| (see |minibuf.select|). Calling it again
--- re-applies everything with the new options.
---
---@param opts? minibuf.Config See |minibuf.config|.
---
---@usage >lua
---   require('minibuf').setup({ style = 'ivy', max_height = 15 })
--- <
---@tag minibuf.setup()
---@signature minibuf.setup(opts)
function M.setup(opts)
	opts = opts or {}
	cfg = vim.tbl_deep_extend("force", defaults, presets[opts.style or defaults.style] or {}, opts)

	if vim.fn.has("nvim-0.12") == 0 then
		vim.notify("minibuf: needs Neovim >= 0.12 (ui2)", vim.log.levels.ERROR)
		return
	end
	if not pcall(require, "vim._core.ui2") then
		vim.notify("minibuf: vim._core.ui2 not found in this Neovim build", vim.log.levels.ERROR)
		return
	end

	M.disable()
	S.enabled, S.broken = true, false
	set_highlights()
	api.nvim_create_autocmd("ColorScheme", {
		group = api.nvim_create_augroup("minibuf-hl", { clear = true }),
		callback = set_highlights,
	})
	set_keymaps()
	start()
	if cfg.ui_select then
		require("minibuf.select").setup()
	end
end

--- Disable minibuf.
---
--- Restores ui2's cmdline handlers and the previous |vim.ui.select()|, and
--- removes the cmdline-mode mappings.
---@tag minibuf.disable()
---@signature minibuf.disable()
function M.disable()
	if S.enabled then
		pcall(on_hide)
	end
	local ok, sel = pcall(require, "minibuf.select")
	if ok then
		sel.restore()
	end
	S.enabled = false
	detach()
	del_keymaps()
end

--- Internal API for pickers (see minibuf.select).
---@private
function M._ready()
	return S.enabled and not S.broken and S.orig_show ~= nil and ui2().cmd ~= nil
end

---@private
function M._set_session(sess)
	S.session = sess
end

--- Alias for |minibuf.setup()|.
---
---@param opts? minibuf.Config See |minibuf.config|.
---@tag minibuf.enable()
---@signature minibuf.enable(opts)
function M.enable(opts)
	M.setup(opts)
end

return M
