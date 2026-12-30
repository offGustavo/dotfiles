---@diagnostic disable: undefined-global
-- Bridge between somewm and the quickshell bar (~/dotfiles/quickshell).
--
-- The state of every screen (tags, layout) and window is sent as one JSON
-- event to the IPC subscribers whenever it changes, so quickshell only has to
-- run `somewm-client --subscribe` and read lines of the form
--
--   EVENT qs_state {"screens":[...],"clients":[...],"keyboard_layout":"us(intl)"}
--
-- Commands quickshell calls (somewm-client qs <command> [args]):
--   qs refresh                 send the state again (after subscribing)
--   qs focus <client id>       focus a window, viewing its tag if needed
--   qs close <client id>       close a window
--   qs view <output> <index>   view one tag of a screen
--   qs viewstep <1|-1>         next / previous tag that has windows
--   qs layout <step>           next / previous layout of the focused screen
--   qs kbnext                  next keyboard layout

local awful = require("awful")
local gears = require("gears")
local ipc = require("awful.ipc")
local keyboardlayout = require("awful.widget.keyboardlayout")

local capi = { client = client, screen = screen, tag = tag, awesome = awesome }

local M = {}

-- {{{ State

local function output_name(s)
	return s and s.valid and (s.output and s.output.name or tostring(s.index)) or ""
end

local function focused_screen()
	local c = capi.client.focus
	return (c and c.valid and c.screen) or awful.screen.focused()
end

-- xkb layouts as "file(section)", indexed by group (0-based, like xkb)
local function keyboard_layouts()
	local groups = keyboardlayout.get_groups_from_group_names(capi.awesome.xkb_get_group_names() or "") or {}
	if #groups == 1 then
		groups[1].group_idx = 1
	end
	local names = {}
	for _, g in ipairs(groups) do
		names[g.group_idx - 1] = g.file .. (g.section and ("(" .. g.section .. ")") or "")
	end
	return names
end

local function wanted(c)
	return c.valid and not c.skip_taskbar and c.type ~= "desktop" and c.type ~= "dock" and c.type ~= "splash"
end

local function client_data(c)
	local tags = {}
	for _, t in ipairs(c:tags()) do
		table.insert(tags, t.index)
	end
	return {
		id = c.id,
		title = c.name or "",
		appid = c.class or "",
		output = output_name(c.screen),
		tags = tags,
		is_focused = capi.client.focus == c,
		is_floating = c.floating or false,
		is_urgent = c.urgent or false,
		is_minimized = c.minimized or false,
		is_fullscreen = c.fullscreen or false,
		-- for sorting only, not sent
		_x = c.x,
		_y = c.y,
	}
end

local function state()
	local clients = {}
	for _, c in ipairs(capi.client.get()) do
		if wanted(c) then
			table.insert(clients, client_data(c))
		end
	end
	-- On-screen order: tiled left to right (top to bottom), then floating
	table.sort(clients, function(a, b)
		if a.is_floating ~= b.is_floating then
			return b.is_floating
		end
		if a._x ~= b._x then
			return a._x < b._x
		end
		if a._y ~= b._y then
			return a._y < b._y
		end
		return a.id < b.id
	end)

	local counts, urgent = {}, {}
	for _, c in ipairs(capi.client.get()) do
		if wanted(c) then
			for _, t in ipairs(c:tags()) do
				counts[t] = (counts[t] or 0) + 1
				urgent[t] = urgent[t] or c.urgent
			end
		end
	end
	for _, c in ipairs(clients) do
		c._x, c._y = nil, nil
	end

	local focused = focused_screen()
	local screens = {}
	for s in capi.screen do
		local tags = {}
		for _, t in ipairs(s.tags) do
			table.insert(tags, {
				index = t.index,
				name = t.name or tostring(t.index),
				is_active = t.selected,
				is_urgent = urgent[t] or false,
				client_count = counts[t] or 0,
			})
		end
		local layout = awful.layout.get(s)
		table.insert(screens, {
			name = output_name(s),
			is_focused = s == focused,
			layout = layout and layout.name or "",
			tags = tags,
		})
	end

	local kb = keyboard_layouts()
	return {
		screens = screens,
		clients = clients,
		keyboard_layout = kb[capi.awesome.xkb_get_layout_group() or 0] or "",
	}
end
-- }}}

-- {{{ Broadcasting
-- Changes are gathered and sent once per main loop iteration, and only when
-- the state differs from the last one sent: windows move all the time while
-- the carousel scrolls, but the bar only cares when their order changes.
local last_sent
local pending = false

local function flush()
	pending = false
	local ok, data = pcall(state)
	if not ok then
		return
	end
	local json = ipc.json_encode(data)
	if json ~= last_sent then
		last_sent = json
		ipc.broadcast("qs_state", data)
	end
end

function M.update()
	if not pending then
		pending = true
		gears.timer.delayed_call(flush)
	end
end

local client_signals = {
	"request::manage",
	"request::unmanage",
	"focus",
	"unfocus",
	"tagged",
	"untagged",
	"property::name",
	"property::class",
	"property::urgent",
	"property::floating",
	"property::minimized",
	"property::fullscreen",
	"property::skip_taskbar",
	"property::screen",
	"property::x",
	"property::y",
}
for _, sig in ipairs(client_signals) do
	capi.client.connect_signal(sig, M.update)
end
for _, sig in ipairs({ "property::selected", "property::layout", "property::name", "property::screen", "property::index" }) do
	capi.tag.connect_signal(sig, M.update)
end
for _, sig in ipairs({ "added", "removed", "list" }) do
	capi.screen.connect_signal(sig, M.update)
end
capi.awesome.connect_signal("xkb::group_changed", M.update)
capi.awesome.connect_signal("xkb::map_changed", M.update)
-- }}}

-- {{{ Commands
local function find_client(id)
	id = tonumber(id)
	for _, c in ipairs(capi.client.get()) do
		if c.id == id then
			return c
		end
	end
	error("no client with id " .. tostring(id))
end

local function find_screen(name)
	for s in capi.screen do
		if output_name(s) == name then
			return s
		end
	end
	error("no screen named " .. tostring(name))
end

function M.next_keyboard_layout()
	local n = 0
	for _ in pairs(keyboard_layouts()) do
		n = n + 1
	end
	if n > 1 then
		capi.awesome.xkb_set_layout_group(((capi.awesome.xkb_get_layout_group() or 0) + 1) % n)
	end
end

-- The next tag of the focused screen, in direction `step`, that has windows
-- (mango: viewtoright_have_client / viewtoleft_have_client)
local function view_step(step)
	local s = focused_screen()
	local t = s and s.selected_tag
	if not t then
		return
	end
	local tags = s.tags
	for i = 1, #tags - 1 do
		local next_tag = tags[(t.index - 1 + i * step) % #tags + 1]
		if #next_tag:clients() > 0 then
			next_tag:view_only()
			return
		end
	end
end

ipc.register("qs.refresh", function()
	last_sent = nil
	M.update()
end, "Send the quickshell state again")

ipc.register("qs.focus", function(id)
	find_client(id):jump_to()
end, "Focus a window by id")

ipc.register("qs.close", function(id)
	find_client(id):kill()
end, "Close a window by id")

ipc.register("qs.view", function(output, index)
	local t = find_screen(output).tags[tonumber(index)]
	if t then
		t:view_only()
	end
end, "View tag <index> of screen <output>")

ipc.register("qs.viewstep", function(step)
	view_step(tonumber(step) or 1)
end, "View the next (1) or previous (-1) tag that has windows")

ipc.register("qs.layout", function(step)
	awful.layout.inc(tonumber(step) or 1, focused_screen())
end, "Next (1) or previous (-1) layout of the focused screen")

ipc.register("qs.kbnext", M.next_keyboard_layout, "Next keyboard layout")
-- }}}

return M
