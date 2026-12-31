--- |vim.ui.select()| backed by the minibuffer list.
---
--- Opens an |input()| prompt whose text fuzzy-filters the items; the candidate
--- list is drawn by minibuf (ui2). `<CR>` picks the highlighted item, `<Esc>`
--- cancels and `<Tab>` inserts the highlighted label into the prompt.
---
--- Falls back to the previous |vim.ui.select()| when the minibuffer can't be
--- used (no UI, |cmdline-window|, already in cmdline mode, minibuf disabled).
---
--- Installed automatically by |minibuf.setup()| unless `ui_select = false`.
---@tag minibuf.select

local fn = vim.fn

local M = {}

local original ---@type function|nil
local CANCEL = "\1"

local function usable()
	local mb = package.loaded["minibuf"]
	return mb and mb._ready() and #vim.api.nvim_list_uis() > 0 and fn.getcmdwintype() == "" and fn.mode() ~= "c"
end

--- Prompt the user to pick one of {items}. Same contract as |vim.ui.select()|.
---
---@param items any[] Arbitrary items.
---@param opts? { prompt?: string, format_item?: fun(item: any): string, kind?: string }
---   - `prompt`: text shown before the input (default "Select one of:").
---   - `format_item`: turns an item into its label (default |tostring()|).
---   - `kind`: accepted for compatibility, unused.
---@param on_choice fun(item: any|nil, idx: integer|nil) Called with the picked
---   item and its index, or `nil, nil` when cancelled or {items} is empty.
---@tag minibuf.select.select()
---@signature minibuf.select.select(items, opts, on_choice)
function M.select(items, opts, on_choice)
	vim.validate("items", items, "table")
	vim.validate("on_choice", on_choice, "function")
	opts = opts or {}

	if not usable() then
		return (original or vim.ui.select)(items, opts, on_choice)
	end
	if #items == 0 then
		return on_choice(nil, nil)
	end

	local format = opts.format_item or tostring
	local entries = {}
	for i, item in ipairs(items) do
		local ok, label = pcall(format, item)
		label = tostring(ok and label or item):gsub("[\r\n]+", " ")
		entries[i] = { text = label, idx = i }
	end

	local session = {}
	function session.filter(text)
		local cands, hits, idx = {}, nil, {}
		if text == "" or text:match("^%s*$") then
			for i, e in ipairs(entries) do
				cands[i], idx[i] = e.text, e.idx
			end
			return cands, nil, idx
		end
		local r = fn.matchfuzzypos(entries, text, { key = "text" })
		for i, e in ipairs(r[1]) do
			cands[i], idx[i] = e.text, e.idx
		end
		hits = r[2]
		return cands, hits, idx
	end

	local prompt = opts.prompt or "Select one of:"
	if not prompt:find("%s$") then
		prompt = prompt .. " "
	end

	require("minibuf")._set_session(session)
	local ok = pcall(fn.input, { prompt = prompt, cancelreturn = CANCEL })
	require("minibuf")._set_session(nil)

	local picked = ok and session.picked or nil
	if picked then
		on_choice(items[picked], picked)
	else
		on_choice(nil, nil)
	end
end

--- Replace |vim.ui.select()| with |minibuf.select.select()|.
---@tag minibuf.select.setup()
---@signature minibuf.select.setup()
function M.setup()
	if vim.ui.select ~= M.select then
		original = vim.ui.select
		vim.ui.select = M.select
	end
end

--- Restore the |vim.ui.select()| that was active before |minibuf.select.setup()|.
---@tag minibuf.select.restore()
---@signature minibuf.select.restore()
function M.restore()
	if original and vim.ui.select == M.select then
		vim.ui.select = original
	end
	original = nil
end

return M
