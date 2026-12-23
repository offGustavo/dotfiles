---@diagnostic disable: undefined-global
-- Overview (GNOME / Niri / MangoWM style) for AwesomeWM 4.3.
--
-- Shows the windows of the screen side by side in a grid, whatever layout the
-- tags use: those of the tags being shown, or those of every tag. It uses the
-- real windows (like Mango's overview): while it is open a grid layout
-- replaces the layout of the first tag shown (every tag is selected, for the
-- all-tags overview), and minimized, maximized and fullscreen windows are
-- shown normally. Closing it puts all of that back.
--
--   overview.toggle()       open it for the tags shown on the focused screen,
--                           or close it
--   overview.toggle(nil, true)  same, for every tag of the screen
--
-- While open:
--   h j k l / arrows    move the selection (focus) between windows
--   Return / Space      go to the selected window (and to its tag)
--   Mod+Tab             same (the key that opened it closes it; with Shift too)
--   Escape              close, back to where you were
--   mouse               hover selects, left click goes to the window,
--                       a click outside every window or a right click closes
--
-- Grouped windows (group.lua) are all shown, each in its own cell, next to
-- each other in tab order; picking one makes it the group's visible tab.

local awful = require("awful")
local beautiful = require("beautiful")

local capi = { client = client, screen = screen, mousegrabber = mousegrabber }

local overview = {
	name = "overview",
	-- Space (px) around the grid and between its cells, on top of useless_gap
	padding = 32,
	gap = 16,
}

-- Everything needed to undo the overview; nil while it is closed
local state

-- Window states unset while the overview is open (and set back after)
local STATES = { "fullscreen", "maximized", "maximized_horizontal", "maximized_vertical" }

local DIRECTIONS = {
	h = "left",
	j = "down",
	k = "up",
	l = "right",
	Left = "left",
	Down = "down",
	Up = "up",
	Right = "right",
}

-- group.lua, if loaded: it must not switch tabs while hidden members are shown
local function group_module()
	local group = package.loaded["group"]
	return type(group) == "table" and group.pause and group or nil
end

local function wanted(c)
	return c.valid and (#c:tags() > 0 or c.sticky) and awful.client.focus.filter(c)
end

-- On one of the tags being shown (minimized windows count: isvisible does not)
local function on_shown_tag(c)
	if c.sticky then
		return true
	end
	for _, t in ipairs(c:tags()) do
		if t.selected then
			return true
		end
	end
	return false
end

-- Windows shown in the grid, in tag order, then in client order
local function grid_clients(s)
	local tag_index = {}
	for i, t in ipairs(s.tags) do
		tag_index[t] = i
	end
	local list, order = {}, {}
	for i, c in ipairs(capi.client.get(s)) do
		if wanted(c) and c:isvisible() then
			table.insert(list, c)
			order[c] = i
		end
	end
	table.sort(list, function(a, b)
		local ta = a.first_tag and tag_index[a.first_tag] or 0
		local tb = b.first_tag and tag_index[b.first_tag] or 0
		if ta ~= tb then
			return ta < tb
		end
		return order[a] < order[b]
	end)

	-- Keep the windows of a group together, in tab order, where its first
	-- one landed
	local group = package.loaded["group"]
	if type(group) ~= "table" or not group.get then
		return list
	end
	local shown, done, out = {}, {}, {}
	for _, c in ipairs(list) do
		shown[c] = true
	end
	for _, c in ipairs(list) do
		local g = group.get(c)
		if not g then
			table.insert(out, c)
		elseif not done[g] then
			done[g] = true
			for _, m in ipairs(g.members) do
				if shown[m] then
					table.insert(out, m)
				end
			end
		end
	end
	return out
end

--- {{{ Layout

-- The grid. It places every window it shows, floating ones too, since
-- awful.layout applies whatever ends up in p.geometries.
function overview.arrange(p)
	local s = capi.screen[p.screen]
	if not state or state.screen ~= s then
		return
	end
	local cls = grid_clients(s)
	local n = #cls
	if n == 0 then
		return
	end

	local wa = p.workarea
	local pad, gap = overview.padding, overview.gap
	local x0, y0 = wa.x + pad, wa.y + pad
	local width, height = wa.width - 2 * pad, wa.height - 2 * pad

	local cols = math.ceil(math.sqrt(n))
	local rows = math.ceil(n / cols)
	local cw = math.floor((width - (cols - 1) * gap) / cols)
	local ch = math.floor((height - (rows - 1) * gap) / rows)

	for i, c in ipairs(cls) do
		local row = math.floor((i - 1) / cols)
		local col = (i - 1) % cols
		-- Center the last row when it is not full
		local in_row = (row == rows - 1) and (n - row * cols) or cols
		local shift = math.floor((cols - in_row) * (cw + gap) / 2)
		p.geometries[c] = {
			x = x0 + shift + col * (cw + gap),
			y = y0 + row * (ch + gap),
			width = cw,
			height = ch,
		}
	end
end

-- Layoutbox icon: fall back to a stock icon if the theme has none
beautiful.layout_overview = beautiful.layout_overview or beautiful.layout_fairv

-- }}}

--- {{{ Opening and closing

local function client_at(x, y)
	if not state then
		return
	end
	for _, c in ipairs(grid_clients(state.screen)) do
		local g = c:geometry()
		local b = c.border_width
		if x >= g.x and x < g.x + g.width + 2 * b and y >= g.y and y < g.y + g.height + 2 * b then
			return c
		end
	end
end

--- Close the overview. With `pick`, go to that window (viewing its tag if it
--- is not on the tags that were shown before); without, go back to where the
--- overview was opened.
function overview.close(pick)
	local st = state
	if not st then
		return
	end
	state = nil

	if st.keygrabber then
		awful.keygrabber.stop(st.keygrabber)
	end
	if st.mousegrabber and capi.mousegrabber.isrunning() then
		capi.mousegrabber.stop()
	end

	if st.layout_tag.valid then
		st.layout_tag.layout = st.layout
	end
	for _, t in ipairs(st.screen.tags) do
		t.selected = st.selected[t] or false
	end

	for c, sv in pairs(st.saved) do
		if c.valid then
			c:geometry(sv.geometry)
			for _, prop in ipairs(STATES) do
				if sv[prop] then
					c[prop] = true
				end
			end
			if sv.minimized and c ~= pick then
				c.minimized = true
			end
		end
	end

	local group = group_module()
	if group then
		group.resume()
		if pick and pick.valid then
			group.select(pick)
		end
	end

	local target = (pick and pick.valid) and pick or st.focus
	if target and target.valid then
		if target == pick then
			target:jump_to()
		elseif target:isvisible() then
			target:emit_signal("request::activate", "overview", { raise = true })
		end
	end
end

local function on_key(mods, key, event)
	if event ~= "press" then
		return
	end
	local super = false
	for _, m in ipairs(mods) do
		if m == "Mod4" then
			super = true
		end
	end
	if key == "Escape" then
		overview.close()
	elseif key == "Return" or key == "KP_Enter" or key == "space" or ((key == "Tab" or key == "ISO_Left_Tab") and super) then
		overview.close(capi.client.focus)
	elseif DIRECTIONS[key] then
		awful.client.focus.bydirection(DIRECTIONS[key])
	end
end

local function on_mouse(m)
	if not state then
		return false
	end
	local st = state
	local moved = st.mouse_x and (m.x ~= st.mouse_x or m.y ~= st.mouse_y)
	st.mouse_x, st.mouse_y = m.x, m.y

	local c = client_at(m.x, m.y)
	if moved and c and c ~= capi.client.focus then
		capi.client.focus = c
	end

	local b1, b3 = m.buttons[1], m.buttons[3]
	if st.b1 and not b1 then
		-- Released after a press: go there, or close if outside every window
		overview.close(c)
		return false
	elseif st.b3 and not b3 then
		overview.close()
		return false
	end
	st.b1, st.b3 = b1, b3
	return true
end

--- Open the overview on screen `s` (default: the focused one), for the tags
--- shown there, or with `all` for every tag of the screen.
function overview.open(s, all)
	if state then
		return
	end
	s = s or awful.screen.focused()
	if not s then
		return
	end
	-- The grid replaces the layout of the first selected tag, which is the
	-- one awful.layout uses (the first tag of all, once all are selected)
	local layout_tag = all and s.tags[1] or s.selected_tag
	if not layout_tag then
		return
	end

	-- Before collecting windows: this puts hidden tabs on their group's tags
	local group = group_module()
	if group then
		group.pause()
	end

	local cls = {}
	for _, c in ipairs(capi.client.get(s)) do
		if wanted(c) and (all or on_shown_tag(c)) then
			table.insert(cls, c)
		end
	end
	if #cls == 0 then
		if group then
			group.resume()
		end
		return
	end

	local st = {
		screen = s,
		focus = capi.client.focus,
		layout_tag = layout_tag,
		layout = layout_tag.layout,
		selected = {},
		saved = setmetatable({}, { __mode = "k" }),
	}
	for _, t in ipairs(s.tags) do
		st.selected[t] = t.selected
	end

	-- Unset fullscreen / maximized first, so the geometry saved is the
	-- window's normal one (awesome puts it back when these are unset)
	for _, c in ipairs(cls) do
		local sv = { minimized = c.minimized }
		for _, prop in ipairs(STATES) do
			if c[prop] then
				sv[prop] = true
				c[prop] = false
			end
		end
		c.minimized = false
		sv.geometry = c:geometry()
		st.saved[c] = sv
	end

	state = st
	layout_tag.layout = overview
	-- Select every tag directly rather than through awful.tag.viewmore, so the
	-- tag history ("go back" and friends) does not record it
	if all then
		for _, t in ipairs(s.tags) do
			t.selected = true
		end
	end

	if not (capi.client.focus and capi.client.focus.screen == s) then
		local first = grid_clients(s)[1]
		if first then
			capi.client.focus = first
		end
	end

	st.keygrabber = awful.keygrabber.run(on_key)
	st.mousegrabber = pcall(capi.mousegrabber.run, on_mouse, "left_ptr")
end

function overview.toggle(s, all)
	if state then
		overview.close(capi.client.focus)
	else
		overview.open(s, all)
	end
end

function overview.is_open()
	return state ~= nil
end

-- }}}

return overview
