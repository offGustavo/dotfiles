---@diagnostic disable: undefined-global
-- Overview for somewm (GNOME / niri / mango style).
--
-- Shows the windows of the focused screen side by side in a grid: those of the
-- tags being shown, or those of every tag. It is a somewm layout: while open,
-- it replaces the layout of the first tag shown and declares the grid to Clay,
-- so the windows glide in and out with the layout animation
-- (beautiful.animation_layout_duration). Minimized, maximized and fullscreen
-- windows are shown normally while it is open; closing it puts all of that
-- back, the carousel's columns included (they live on the tag).
--
--   overview.toggle()           the tags shown on the focused screen
--   overview.toggle(nil, true)  every tag of the screen
--
-- While open:
--   h j k l / arrows    move the selection (focus) between windows
--   Return / Space      go to the selected window (and to its tag)
--   Escape              close, back to where you were
--   mouse               hover selects, left click goes to the window,
--                       a click outside every window or a right click closes

local awful = require("awful")
local beautiful = require("beautiful")
local dpi = beautiful.xresources.apply_dpi

local capi = { client = client, screen = screen, mousegrabber = mousegrabber }

local overview = {
	name = "overview",
	-- Space around the grid and between its cells, on top of useless_gap
	padding = dpi(32),
	gap = dpi(16),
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

local function wanted(c)
	return c.valid and (#c:tags() > 0 or c.sticky) and awful.client.focus.filter(c)
end

-- On one of the tags being shown (isvisible is false for minimized windows)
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

-- Windows shown in the grid: in tag order, then in client order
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
	return list
end

-- {{{ Layout

-- Layouts are declared to Clay; arrange only keeps the stock shape
function overview.arrange() end

function overview.skip_gap()
	return true
end

-- The grid: rows of equal cells, the last row centered. Floating windows are
-- in it too: a client the tree takes is placed by the tree.
function overview._clay(s)
	local cls = (state and state.screen == s) and grid_clients(s) or {}
	local n = #cls
	local cols = math.max(1, math.ceil(math.sqrt(n)))
	local rows = math.max(1, math.ceil(n / cols))
	local half = math.floor(overview.gap / 2)

	local row_nodes = {}
	for r = 1, rows do
		local cells = {}
		for i = (r - 1) * cols + 1, math.min(r * cols, n) do
			table.insert(cells, {
				name = "OVERVIEW_CELL",
				dir = "x",
				pad = { half, half, half, half },
				w = { percent = 1 / cols },
				h = { percent = 1 },
				wsrc = "theme",
				hsrc = "theme",
				children = {
					{ client = cls[i], w = { percent = 1 }, h = { percent = 1 }, wsrc = "theme", hsrc = "theme" },
				},
			})
		end
		table.insert(row_nodes, {
			name = "OVERVIEW_ROW",
			dir = "x",
			align = { x = "center" },
			w = { percent = 1 },
			h = { percent = 1 / rows },
			wsrc = "theme",
			hsrc = "theme",
			children = cells,
		})
	end

	local pad = overview.padding - half
	return {
		name = "WORKAREA",
		dir = "y",
		pad = { pad, pad, pad, pad },
		children = row_nodes,
	}
end

-- }}}

-- {{{ Opening and closing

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

	if st.grabber then
		st.grabber:stop()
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
			if c.floating then
				c:geometry(sv.geometry)
			end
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

	local target = (pick and pick.valid) and pick or st.focus
	if target and target.valid then
		if target == pick then
			target:jump_to()
		elseif target:isvisible() then
			target:activate({ context = "overview", raise = true })
		end
	end
end

local function on_key(_, _, key)
	if key == "Escape" then
		overview.close()
	elseif key == "Return" or key == "KP_Enter" or key == "space" then
		overview.close(capi.client.focus)
	elseif DIRECTIONS[key] then
		awful.client.focus.bydirection(DIRECTIONS[key])
	end
end

local function on_mouse(m)
	local st = state
	if not st then
		return false
	end
	local moved = st.mouse_x and (m.x ~= st.mouse_x or m.y ~= st.mouse_y)
	st.mouse_x, st.mouse_y = m.x, m.y

	local c = client_at(m.x, m.y)
	if moved and c and c ~= capi.client.focus then
		c:activate({ context = "overview", raise = false })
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

	local cls = {}
	for _, c in ipairs(capi.client.get(s)) do
		if wanted(c) and (all or on_shown_tag(c)) then
			table.insert(cls, c)
		end
	end
	if #cls == 0 then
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
	-- window's normal one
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
			first:activate({ context = "overview", raise = false })
		end
	end

	st.grabber = awful.keygrabber({
		autostart = true,
		keypressed_callback = on_key,
	})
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
