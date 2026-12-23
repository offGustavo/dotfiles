---@diagnostic disable: undefined-global
-- Scrollable tiling layout (Niri / PaperWM style) for AwesomeWM 4.3.
--
-- Every tiled window is a full-height column, placed left to right in the
-- normal client order, on a strip that can be wider than the screen. The view
-- scrolls just enough to keep the focused window fully visible.
--
-- It behaves like any stock layout, so the usual bindings apply:
--   awful.client.focus.byidx / swap.byidx  walk / reorder the strip
--   awful.tag.incmwfact                    sets the column width
--                                          (master width factor = share of the
--                                          screen each window takes)

local beautiful = require("beautiful")

local capi = { client = client, screen = screen }

local scroll = {
	name = "scroll",
	-- Center the window when the tag holds only one.
	center_single = true,
}

-- Scroll offset (px) per tag
local offsets = setmetatable({}, { __mode = "k" })

local function intersects(a, b)
	return a.x < b.x + b.width and a.x + a.width > b.x and a.y < b.y + b.height and a.y + a.height > b.y
end

-- With several monitors, a window moved fully off its screen onto another one
-- would be reassigned to that screen by awesome. Keep a sliver on its own
-- screen in that case.
local function keep_on_screen(g, scr, margin)
	local sg = scr.geometry
	if capi.screen.count() < 2 or intersects(g, sg) then
		return g
	end
	for s in capi.screen do
		if s ~= scr and intersects(g, s.geometry) then
			if g.x >= sg.x + sg.width then
				g.x = sg.x + sg.width - margin
			else
				g.x = sg.x - g.width + margin
			end
			return g
		end
	end
	return g
end

function scroll.arrange(p)
	local scr = capi.screen[p.screen]
	local t = scr.selected_tag
	local cls = p.clients
	local n = #cls
	if not t or n == 0 then
		return
	end

	local wa = p.workarea
	local w = math.floor(wa.width * t.master_width_factor + 0.5)
	local total = w * n

	local active
	local fc = capi.client.focus
	for i, c in ipairs(cls) do
		if c == fc then
			active = i
			break
		end
	end

	local off = offsets[t] or 0
	if total <= wa.width then
		off = 0
		if n == 1 and scroll.center_single then
			off = -math.floor((wa.width - total) / 2)
		end
	else
		if active then
			local x = (active - 1) * w
			if x < off then
				off = x
			elseif x + w > off + wa.width then
				off = x + w - wa.width
			end
		end
		off = math.max(0, math.min(off, total - wa.width))
	end
	offsets[t] = off

	local margin = 2 * (p.useless_gap or 0) + 2 * (beautiful.border_width or 0) + 1
	for i, c in ipairs(cls) do
		p.geometries[c] = keep_on_screen({
			x = wa.x + (i - 1) * w - off,
			y = wa.y,
			width = w,
			height = wa.height,
		}, scr, margin)
	end
end

-- Layouts are not re-run on focus change unless they ask for it
capi.client.connect_signal("focus", function(c)
	local t = c.screen and c.screen.selected_tag
	if t and t.layout == scroll then
		require("awful.layout").arrange(c.screen)
	end
end)

-- Layoutbox icon: fall back to a stock icon if the theme has none
beautiful.layout_scroll = beautiful.layout_scroll or beautiful.layout_fairh

return scroll
