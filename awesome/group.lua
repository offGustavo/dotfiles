---@diagnostic disable: undefined-global
-- Window groups (tabbed containers, like i3's tabbed layout or Niri's tabbed
-- columns) that work inside any awesome layout.
--
-- A group holds one or more windows but takes one slot in the current layout:
-- only the active member is shown, the others are minimized behind it (so they
-- stay in the tasklist, marked with `group.icon`). Members are kept next to
-- each other in the client order, in tab order, so the tasklist mirrors the
-- layout and switching tabs never reorders it. The titlebar of the active
-- member shows one tab per member.
--
-- Workflow:
--   group.toggle(c)        turn a window into a group (of one), or take it out
--   group.ungroup(c)       split c's group: every member becomes a separate,
--                          visible window again
--   group.toggle_all(c)    split c's group, or, if c is not grouped, put every
--                          window shown on its screen into one group
--   group.move(dir)        move the focused window one step; it walks into a
--                          group, through its tabs, and out at its edge
--   group.move_block(dir)  move the focused window's whole group (or the
--                          window itself) past the next window or group
--   group.focus_byidx(i)   like awful.client.focus.byidx, but steps through
--                          the tabs; awful.client.focus.byidx itself treats a
--                          group as one window, so it jumps out of the group
--
-- A group lives on while it has a window, even just one.
-- Groups live in memory only: after awesome.restart every window is separate.

local awful = require("awful")
local gears = require("gears")
local wibox = require("wibox")

local capi = { client = client }

local group = {
	-- Marker shown before grouped windows in the tasklist (Pango markup)
	icon = "⧉ ",
}

-- client -> { members = { c, ... }, active = c, tags = { t, ... } }
-- `tags` are the tags of the group's slot (the active member's), kept so they
-- survive the active member being unmanaged
local of = setmetatable({}, { __mode = "k" })

-- Set while this module (un)minimizes members, so its own handler ignores it
local switching = false
-- Set while something else (the overview) shows every member at once: members
-- are not minimized or switched to then, see group.pause
local paused = false
-- Groups whose visible tab changed while paused, to tidy up on resume
local dirty = {}
-- Set while this module reorders clients, so its "swapped" handler ignores it
local reordering = false

-- Tasklists redraw on the client "list" signal (among others); nothing they
-- watch changes when a window joins or leaves a group, so poke them
local function refresh_tasklists()
	capi.client.emit_signal("list")
end

local function changed(g)
	for _, m in ipairs(g.members) do
		if m.valid then
			m:emit_signal("group::changed")
		end
	end
	refresh_tasklists()
end

local function index_of(list, x)
	for i, v in ipairs(list) do
		if v == x then
			return i
		end
	end
end

local function activate(c)
	if c and c.valid then
		c:emit_signal("request::activate", "group", { raise = true })
	end
end

--- {{{ Client order

-- Reorder the global client list to `target` (same clients, new order)
local function reorder(target)
	local list = capi.client.get()
	local pos = {}
	for i, c in ipairs(list) do
		pos[c] = i
	end
	reordering = true
	for i, want in ipairs(target) do
		local cur = list[i]
		if cur and cur ~= want and pos[want] then
			local k = pos[want]
			cur:swap(want)
			list[i], list[k] = want, cur
			pos[want], pos[cur] = i, k
		end
	end
	reordering = false
end

-- The client list cut into blocks: a lone window, or a whole group (members in
-- tab order, placed where its first member is found)
local function blocks()
	local out, seen = {}, {}
	for _, c in ipairs(capi.client.get()) do
		local g = of[c]
		if not g then
			table.insert(out, { clients = { c } })
		elseif not seen[g] then
			seen[g] = true
			local members = {}
			for _, m in ipairs(g.members) do
				if m.valid then
					table.insert(members, m)
				end
			end
			table.insert(out, { group = g, clients = members })
		end
	end
	return out
end

local function flatten(bl)
	local out = {}
	for _, b in ipairs(bl) do
		for _, c in ipairs(b.clients) do
			table.insert(out, c)
		end
	end
	return out
end

local function block_of(bl, c)
	for i, b in ipairs(bl) do
		if index_of(b.clients, c) then
			return i
		end
	end
end

-- Index of the next block in `dir` that is shown on screen `s`
local function neighbour(bl, i, dir, s)
	local j = i + dir
	while bl[j] do
		local b = bl[j]
		local rep = b.group and b.group.active or b.clients[1]
		if rep and rep.valid and rep.screen == s and rep:isvisible() and awful.client.focus.filter(rep) then
			return j
		end
		j = j + dir
	end
end

-- Put the members of `g` together, in tab order, where the active one is
local function pack(g)
	local anchor = g.active
	local member = {}
	for _, m in ipairs(g.members) do
		member[m] = true
	end
	local target = {}
	for _, c in ipairs(capi.client.get()) do
		if c == anchor then
			for _, m in ipairs(g.members) do
				if m.valid then
					table.insert(target, m)
				end
			end
		elseif not member[c] then
			table.insert(target, c)
		end
	end
	reorder(target)
end

-- }}}

--- {{{ Showing members

-- Show `new` in the group's slot (taking over the place of `from`, the window
-- that held it) and minimize every other member
local function show(g, new, from)
	from = from or g.active
	if from and from ~= new and from.valid then
		if new.screen ~= from.screen then
			new.screen = from.screen
		end
		-- A window being unmanaged was already untagged by awesome before the
		-- "unmanage" signal, so fall back to the tags the group last had
		local tags = from:tags()
		if #tags == 0 then
			tags = g.tags or {}
		end
		if #tags > 0 then
			new:tags(tags)
		end
		new.floating = from.floating
		if from.floating then
			new:geometry(from:geometry())
		end
	end
	g.active = new
	g.tags = new:tags()
	if paused then
		dirty[g] = true
		changed(g)
		return
	end
	switching = true
	new.minimized = false
	for _, m in ipairs(g.members) do
		if m ~= new and m.valid then
			m.minimized = true
		end
	end
	switching = false
	changed(g)
end

-- Take `c` out of `g`; the member next to it takes its place if it was shown
local function remove(g, c)
	local i = index_of(g.members, c)
	if not i then
		return
	end
	table.remove(g.members, i)
	of[c] = nil
	if g.active == c then
		g.active = nil
		local nxt = g.members[math.min(i, #g.members)]
		if nxt then
			show(g, nxt, c.valid and c or nil)
		end
	else
		changed(g)
	end
	if c.valid then
		switching = true
		c.minimized = false
		switching = false
		c:emit_signal("group::changed")
	end
	refresh_tasklists()
end

-- }}}

function group.get(c)
	return of[c]
end

--- Show `c` as its group's visible tab.
function group.select(c)
	local g = c and of[c]
	if g and g.active ~= c then
		show(g, c)
	end
end

--- Stop managing which member is visible, so something else (the overview)
--- can show every member at once. Hidden members are first moved to the
--- group's screen and tags, which is where they belong anyway.
function group.pause()
	paused = true
	for c, g in pairs(of) do
		local a = g.active
		if c ~= a and c.valid and a and a.valid then
			if c.screen ~= a.screen then
				c.screen = a.screen
			end
			c:tags(a:tags())
		end
	end
end

--- Undo group.pause. Members minimized again by whoever paused stay so; only
--- groups whose visible tab went away while paused are shown again.
function group.resume()
	paused = false
	for g in pairs(dirty) do
		dirty[g] = nil
		local a = g.active
		if a and a.valid and of[a] == g then
			show(g, a)
		end
	end
end

--- Turn `c` into a group of one, or take it out of its group.
function group.toggle(c)
	c = c or capi.client.focus
	if not c then
		return
	end
	if of[c] then
		group.leave(c)
	else
		local g = { members = { c }, active = c, tags = c:tags() }
		of[c] = g
		changed(g)
	end
end

--- Take `c` out of its group; it stays visible, next to the group.
function group.leave(c)
	local g = c and of[c]
	if not g then
		return
	end
	remove(g, c)
	reorder(flatten(blocks()))
end

--- Split `c`'s group (default: the focused window's): every member becomes a
--- separate window again, shown where the group was, in tab order.
function group.ungroup(c)
	c = c or capi.client.focus
	local g = c and of[c]
	if not g then
		return
	end
	local a = g.active
	local members = gears.table.clone(g.members, false)
	-- Hidden members still carry the tags they had when last shown
	if a and a.valid then
		for _, m in ipairs(members) do
			if m ~= a and m.valid then
				if m.screen ~= a.screen then
					m.screen = a.screen
				end
				m:tags(a:tags())
			end
		end
	end
	-- The visible member goes last, so it never hands its place to another
	for _, m in ipairs(members) do
		if m ~= a then
			remove(g, m)
		end
	end
	if a then
		remove(g, a)
	end
	reorder(flatten(blocks()))
end

--- Put every window shown on `c`'s screen (default: the focused window) into
--- one group, with `c` visible. Groups among them are merged in whole, hidden
--- tabs included. Dialogs (transient windows) are left out.
function group.group_all(c)
	c = c or capi.client.focus
	if not c then
		return
	end
	local list, seen = {}, {}
	local function add(m)
		if m.valid and not seen[m] then
			seen[m] = true
			table.insert(list, m)
		end
	end
	for _, v in ipairs(capi.client.get(c.screen)) do
		if v == c or (v:isvisible() and not v.transient_for and awful.client.focus.filter(v)) then
			local old = of[v]
			if old then
				for _, m in ipairs(old.members) do
					add(m)
				end
			else
				add(v)
			end
		end
	end
	if #list < 2 then
		return
	end
	local g = { members = list, active = c, tags = c:tags() }
	for _, m in ipairs(list) do
		of[m] = g
	end
	pack(g)
	show(g, c)
	activate(c)
end

--- Split `c`'s group if it is in one, else group every window shown on its
--- screen (see group.ungroup and group.group_all).
function group.toggle_all(c)
	c = c or capi.client.focus
	if not c then
		return
	end
	if of[c] then
		group.ungroup(c)
	else
		group.group_all(c)
	end
end

--- Move the focused window one step in the client order (`dir` = 1 or -1).
--- Inside a group it moves between tabs, and past the edge it leaves the
--- group. Next to a group (and not in one) it joins that group.
function group.move(dir)
	local c = capi.client.focus
	if not c then
		return
	end
	local g = of[c]

	if g and #g.members > 1 then
		local i = index_of(g.members, c)
		local j = i + dir
		if g.members[j] then
			g.members[i], g.members[j] = g.members[j], g.members[i]
			reorder(flatten(blocks()))
			changed(g)
		else
			-- At the edge: step out, on that side of the group. c stays where
			-- it is in the client order, which is already that side.
			remove(g, c)
			reorder(flatten(blocks()))
			activate(c)
		end
		return
	end

	local bl = blocks()
	local i = block_of(bl, c)
	local j = i and neighbour(bl, i, dir, c.screen)
	if not j then
		return
	end
	local target = bl[j].group
	if target and not g then
		-- Walk into the neighbouring group, at the edge facing c
		table.insert(target.members, dir > 0 and 1 or #target.members + 1, c)
		of[c] = target
		reorder(flatten(blocks()))
		show(target, c)
		activate(c)
	else
		bl[i], bl[j] = bl[j], bl[i]
		reorder(flatten(bl))
	end
end

--- Move the focused window's group (or the window, if not grouped) past the
--- next window or group in the client order.
function group.move_block(dir)
	local c = capi.client.focus
	if not c then
		return
	end
	local bl = blocks()
	local i = block_of(bl, c)
	local j = i and neighbour(bl, i, dir, c.screen)
	if j then
		bl[i], bl[j] = bl[j], bl[i]
		reorder(flatten(bl))
	end
end

--- Put `c` into `target`'s group (making `target` a group if needed), active.
function group.join(c, target)
	if not (c and target) or c == target or (of[c] and of[c] == of[target]) then
		return
	end
	if of[c] then
		remove(of[c], c)
	end
	local g = of[target]
	if not g then
		g = { members = { target }, active = target, tags = target:tags() }
		of[target] = g
	end
	table.insert(g.members, c)
	of[c] = g
	pack(g)
	show(g, c)
	activate(c)
end

local function nav_list(s)
	local list = {}
	for _, c in ipairs(capi.client.get(s)) do
		local g = of[c]
		if g then
			if c == g.active and c:isvisible() then
				for _, m in ipairs(g.members) do
					table.insert(list, m)
				end
			end
		elseif c:isvisible() and awful.client.focus.filter(c) then
			table.insert(list, c)
		end
	end
	return list
end

--- Focus the next (+1) / previous (-1) window, stepping through group tabs.
function group.focus_byidx(i)
	local sel = capi.client.focus
	local list = nav_list(sel and sel.screen or awful.screen.focused())
	local idx = sel and index_of(list, sel)
	if not idx then
		return awful.client.focus.byidx(i)
	end
	local target = list[(idx - 1 + i) % #list + 1]
	if target ~= sel then
		activate(target)
	end
end

--- Titlebar title that becomes a tab strip while the window is grouped.
function group.title_widget(c)
	local title = awful.titlebar.widget.titlewidget(c)
	title.align = "center"
	local box = wibox.layout.flex.horizontal()

	local function update()
		local g = c.valid and of[c]
		if not g then
			box:set_children({ title })
			return
		end
		local tabs = {}
		for _, m in ipairs(g.members) do
			local name = gears.string.xml_escape(m.name or m.class or "?")
			local tb = wibox.widget.textbox()
			tb.align = "center"
			tb.markup = (m == g.active) and ("<b>[ " .. name .. " ]</b>") or name
			table.insert(tabs, tb)
		end
		box:set_children(tabs)
	end

	c:connect_signal("group::changed", update)
	update()
	return box
end

--- Tasklist update_function: the stock one, with group.icon before grouped
--- windows. Use as `awful.widget.tasklist { update_function = group.tasklist_update, ... }`.
function group.tasklist_update(w, buttons, label, data, objects, args)
	local function grouped_label(c, tb)
		local text, bg, bg_image, icon, other = label(c, tb)
		if of[c] and text then
			text = group.icon .. text
		end
		return text, bg, bg_image, icon, other
	end
	awful.widget.common.list_update(w, buttons, grouped_label, data, objects, args)
end

-- Restoring a minimized member (tasklist click, rofi, urgent jump,
-- awful.client.restore, ...) switches to that tab. Whoever unminimized it
-- focuses it next (ewmh.activate does), so no focus call here.
capi.client.connect_signal("property::minimized", function(c)
	if switching or paused or c.minimized then
		return
	end
	local g = of[c]
	if g and g.active ~= c then
		show(g, c)
	end
end)

-- Swapping a member with another window outside this module (mouse drag,
-- awful.client.swap.byidx, ...) moves the whole group, keeping it together
local pending = {}
capi.client.connect_signal("swapped", function(c, other)
	if reordering then
		return
	end
	for _, x in ipairs({ c, other }) do
		local g = x and of[x]
		if g and not pending[g] then
			pending[g] = true
			gears.timer.delayed_call(function()
				pending[g] = nil
				if g.active and g.active.valid and of[g.active] == g then
					pack(g)
				end
			end)
		end
	end
end)

-- Closing the visible member reveals (and focuses) the next tab.
-- AwesomeWM 4.3 emits "unmanage", SomeWM "request::unmanage"; the handler is
-- a no-op the second time, so connecting both is safe.
local function on_unmanage(c)
	local g = of[c]
	if not g then
		return
	end
	local was_active = g.active == c
	remove(g, c)
	if was_active and g.active then
		gears.timer.delayed_call(activate, g.active)
	end
end
capi.client.connect_signal("unmanage", on_unmanage)
capi.client.connect_signal("request::unmanage", on_unmanage)

-- Remember the active member's tags when they change. Delayed, so the
-- one-by-one untagging awesome does while unmanaging a window never lands here
-- before the "unmanage" handler has used the last good copy.
local function track_tags(c)
	local g = of[c]
	if not g or g.active ~= c then
		return
	end
	gears.timer.delayed_call(function()
		if c.valid and of[c] == g and g.active == c then
			local tags = c:tags()
			if #tags > 0 then
				g.tags = tags
			end
		end
	end)
end
capi.client.connect_signal("tagged", track_tags)
capi.client.connect_signal("untagged", track_tags)

capi.client.connect_signal("property::name", function(c)
	local g = of[c]
	if g then
		changed(g)
	end
end)

return group
