-- vim: foldmethod=marker
---@diagnostic disable: undefined-global
---@diagnostic disable: lowercase-global
--
-- somewm config (https://github.com/trip-zip/somewm), written for somewm 2.x.
--
-- Built on somewm's own features rather than an AwesomeWM port:
--   * the carousel layout (niri-style scrolling columns) is the default;
--     a column can stack several windows, which replaces awesome's groups
--   * Clay-declared overview (overview.lua) that animates with the layout
--   * rounded corners, animations and theme keys native to somewm (theme.lua)
--   * input, outputs, lockscreen and wallpaper from somewm
--   * bar, quick settings and notifications from quickshell, like mango
--     (quickshell.lua feeds it; set use_quickshell = false for somewm's own)
--
-- Keybindings, window rules, input and outputs follow ~/.config/mango/config.conf.
--
-- Check this file: somewm --check ~/.config/somewm/rc.lua
-- Try it nested:   somewm-client test start -c ~/.config/somewm/rc.lua
-- Reload: Mod+Ctrl+R (hot reload: windows stay where they are)

local gears = require("gears")
local awful = require("awful")
require("awful.autofocus")
local wibox = require("wibox")
local beautiful = require("beautiful")
local dpi = beautiful.xresources.apply_dpi
local naughty = require("naughty")
local ruled = require("ruled")
local menubar = require("menubar")
local hotkeys_popup = require("awful.hotkeys_popup")

local unpack = unpack or table.unpack -- somewm runs LuaJIT (Lua 5.1)

-- quickshell (~/dotfiles/quickshell) draws the bar, the quick settings and the
-- notifications, as under mango. false: somewm's own wibar and notifications.
local use_quickshell = true

-- {{{ Error handling
naughty.connect_signal("request::display_error", function(message, startup)
	naughty.notification({
		urgency = "critical",
		title = "Oops, an error happened" .. (startup and " during startup!" or "!"),
		message = message,
	})
end)

-- Notify if the config pre-scan found X11-specific code
if awesome.x11_fallback_info then
	gears.timer.delayed_call(function()
		local info = awesome.x11_fallback_info
		naughty.notification({
			urgency = "critical",
			title = "Config contains X11 patterns",
			message = string.format(
				"%s:%d\n%s\n\nSuggestion: %s\n\nRun `somewm --check` for the full list.",
				info.config_path or "unknown",
				info.line_number or 0,
				info.line_content or "",
				info.suggestion or "See somewm migration guide"
			),
			timeout = 0,
		})
	end)
end
-- }}}

-- {{{ Restart state
-- A hot reload (Mod+Ctrl+R) keeps the windows and their tags, but every screen
-- comes back on its first tag. Save the selected tags and the focused screen,
-- and select them again once the tags exist.
local state_file = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/somewm-restart-state"

awesome.connect_signal("exit", function(reason_restart)
	if not reason_restart then
		return
	end
	local f = io.open(state_file, "w")
	if not f then
		return
	end
	f:write("focused " .. awful.screen.focused().index .. "\n")
	for s in screen do
		local t = s.selected_tag
		if t then
			f:write(string.format("tag %d %d\n", s.index, t.index))
		end
	end
	f:close()
end)

gears.timer.delayed_call(function()
	local f = io.open(state_file, "r")
	if not f then
		return
	end
	local focused
	for line in f:lines() do
		local kind, a, b = line:match("^(%a+) (%d+) ?(%d*)$")
		if kind == "focused" then
			focused = tonumber(a)
		elseif kind == "tag" then
			local s = screen[tonumber(a)]
			local t = s and s.tags[tonumber(b)]
			if t then
				t:view_only()
			end
		end
	end
	f:close()
	os.remove(state_file) -- so a fresh login doesn't restore stale state
	if focused and screen[focused] then
		awful.screen.focus(screen[focused])
	end
end)
-- }}}

-- {{{ Theme
-- Tokyo Night; night or day following the desktop color scheme
beautiful.init(gears.filesystem.get_configuration_dir() .. "theme.lua")

-- Lockscreen (must be after beautiful.init)
require("lockscreen").init()

local overview = require("overview")
local qs_bridge = require("quickshell") -- state and commands for the quickshell bar
local carousel = awful.layout.suit.carousel
-- }}}

-- {{{ Variables
terminal = "kitty"
launcher = "fuzzel"
editor_cmd = [[emacsclient -c -n -a ""]]
modkey = "Mod4"

local function toggle_dark_mode()
	-- theme.lua reads the color scheme the script flips
	awful.spawn.easy_async("toggle-dark-mode.sh", function()
		awesome.restart()
	end)
end
-- }}}

-- {{{ Input (mango: Input)
awful.input.xkb_layout = "us,br"
awful.input.xkb_variant = "intl,"
awful.input.xkb_options = "compose:menu"
awful.input.keyboard_repeat_rate = 25
awful.input.keyboard_repeat_delay = 600

awful.input.rules = {
	-- Touchpad: tap to click, natural scrolling
	{ rule = { type = "touchpad" }, properties = { tap_to_click = 1, natural_scrolling = 1 } },
	-- Mouse: flat acceleration, normal scrolling
	{ rule = { type = "pointer" }, properties = { accel_profile = "flat", natural_scrolling = 0 } },
}
-- }}}

-- {{{ Outputs (mango: Outputs)
output.connect_signal("added", function(o)
	if o.name == "DP-1" then
		o.scale = 1
		o.position = { x = 0, y = 0 }
	elseif o.name == "HDMI-A-1" then
		o.scale = 2
		o.position = { x = 1920, y = 0 }
	end
end)
-- }}}

-- {{{ Autostart (mango: autostart.sh)
-- somewm draws the wallpaper itself, so swaybg is not started.
awful.spawn.once("systemctl --user start gnome-keyring-daemon.service")
if use_quickshell then
	-- quickshell owns org.freedesktop.Notifications, so naughty must not take
	-- it (naughty still shows somewm's own errors). -n: a hot reload keeps the
	-- running quickshell, which reconnects by itself.
	naughty.dbus.enabled = false
	awful.spawn.with_shell("qs -n -d >/dev/null 2>&1")
end
awful.spawn.with_shell("pkill -x wayscriber; wayscriber -d")
-- }}}

-- {{{ Layouts
-- Like mango: scrolling by default, Mod+Shift+Space cycles the others
tag.connect_signal("request::default_layouts", function()
	awful.layout.append_default_layouts({
		carousel,
		awful.layout.suit.tile,
		awful.layout.suit.max,
	})
end)

-- Column widths Mod+Shift+W cycles through (mango: scroller_proportion_preset)
carousel.width_presets = { 0.25, 0.33333, 0.5, 0.66667, 0.75, 1.0 }

-- Three-finger swipe pans the carousel (niri / mango style)
carousel.make_gesture_binding()

-- The carousel scrolls to the focused column only when that column (or the
-- set of columns) changes. A tag that comes back to it from another layout
-- (the overview, Mod+Shift+Space) starts with the viewport at 0, so forget
-- the last column it scrolled to, which makes it scroll there again.
tag.connect_signal("property::layout", function(t)
	if t.layout == carousel and carousel._test then
		carousel._test.get_state(t).followed_ci = nil
	end
end)

local function in_carousel(s)
	s = s or awful.screen.focused()
	return s and awful.layout.get(s) == carousel
end

-- The focused window's carousel column (a table with `clients` and
-- `width_fraction`), and the carousel state; nil outside the carousel
local function focused_column()
	if not in_carousel() then
		return
	end
	local info = carousel.get()
	local ci = info and info.focus[1]
	if ci then
		return info.columns[ci], info
	end
end

-- Windows of the carousel in strip order: column by column, top to bottom
local function strip_clients()
	local list = {}
	local info = in_carousel() and carousel.get()
	for _, col in ipairs(info and info.columns or {}) do
		for _, c in ipairs(col.clients) do
			if c.valid then
				table.insert(list, c)
			end
		end
	end
	return list
end

-- Focus the next / previous window. In the carousel it walks the strip,
-- through stacked windows; elsewhere the client order.
local function focus_step(dir)
	local sel = client.focus
	local list = strip_clients()
	for i, c in ipairs(list) do
		if c == sel then
			list[(i - 1 + dir) % #list + 1]:activate({ raise = true, context = "key.focus" })
			return
		end
	end
	awful.client.focus.byidx(dir)
end

-- Move the focused window one step. In the carousel it walks into the next
-- column (stacking under its windows), and out of a stacked column into a
-- column of its own; elsewhere it swaps with the next window.
local function move_window(dir)
	if in_carousel() then
		carousel.push_window(dir)
	else
		awful.client.swap.byidx(dir)
	end
end

-- Move the focused window's whole column past the next one
local function move_column(dir)
	if in_carousel() then
		carousel.move_column(dir)
	else
		awful.client.swap.byidx(dir)
	end
end

-- Stack the next column's window under the focused one, or take the focused
-- window out of its stack
local function column_toggle()
	local col = focused_column()
	if not col then
		return
	end
	if #col.clients > 1 then
		carousel.expel_window()
	else
		carousel.consume_window(1)
	end
end

-- Stack every window of the tag in the focused column, or unstack the
-- focused column into one column per window
local function column_toggle_all()
	local col, info = focused_column()
	if not col then
		return
	end
	local c = client.focus
	if #col.clients > 1 then
		local members = gears.table.clone(col.clients, false)
		for i = #members, 1, -1 do
			local m = members[i]
			if m ~= c and m.valid then
				client.focus = m
				carousel.expel_window()
			end
		end
		client.focus = c
	else
		local total = #strip_clients()
		for _ = 1, total do
			carousel.consume_window(1)
		end
		for _ = 1, total do
			carousel.consume_window(-1)
		end
	end
	if info and c and c.valid then
		c:activate({ raise = true, context = "key.column" })
	end
end

-- Width of the focused column (carousel) or of the master area (tile)
local function grow_width(delta)
	if in_carousel() then
		carousel.adjust_column_width(delta)
	else
		awful.tag.incmwfact(delta)
	end
end

local mwfact_presets = carousel.width_presets

local function next_width_preset()
	if in_carousel() then
		carousel.cycle_column_width()
		return
	end
	local t = awful.screen.focused().selected_tag
	if not t then
		return
	end
	local nxt = mwfact_presets[1]
	for _, p in ipairs(mwfact_presets) do
		if p > t.master_width_factor + 0.01 then
			nxt = p
			break
		end
	end
	t.master_width_factor = nxt
end

local function full_width()
	if in_carousel() then
		carousel.maximize_column()
	else
		local t = awful.screen.focused().selected_tag
		if t then
			t.master_width_factor = 1.0
		end
	end
end

-- mango's zoom: the focused window goes first (master, or the first column)
local function zoom(c)
	local col, info = focused_column()
	if col then
		for _ = 2, info.focus[1] do
			carousel.move_column(-1)
		end
	else
		c:swap(awful.client.visible(c.screen)[1])
	end
end
-- }}}

-- {{{ Window shape
-- Rounded corners (mango: border_radius), square when the window fills the
-- screen (mango: monocle_no_radius)
local function update_shape(c)
	local full = c.fullscreen or c.maximized
	c.shape = (not full) and beautiful.client_corner_radius or nil
end
client.connect_signal("request::manage", update_shape)
client.connect_signal("property::fullscreen", update_shape)
client.connect_signal("property::maximized", update_shape)
-- }}}

-- {{{ Keybind wrapper (vim-style notation)
--
-- Spec syntax:  "<MOD-MOD-key>"
--   Modifiers (case-insensitive, any order):
--     C     = Control
--     S     = Shift
--     D     = modkey (Super/Mod4 here)
--     A | M = Alt (Mod1)
--   Key names:
--     single char ("j", "[", "#10" for a keycode), XF86*, F1..F12, or a vim name:
--     CR/Enter, Esc, Space, Tab, BS, Del, Up/Down/Left/Right, Home, End,
--     PageUp/PageDown, lt (<), Bar (|)
--   An uppercase letter implies Shift:  "<D-J>"  ==  "<D-S-j>"
--   Examples: "<D-j>"  "<D-S-q>"  "<D-C-space>"  "<D-CR>"  "<XF86AudioMute>"
--
-- Entry: { spec, action, description, group }
--   action = function (clients get `c`), or a string run through awful.spawn.
local MODS = {
	c = "Control",
	s = "Shift",
	d = modkey,
	a = "Mod1",
	m = "Mod1",
}

local KEYS = {
	cr = "Return",
	enter = "Return",
	esc = "Escape",
	space = "space",
	tab = "Tab",
	bs = "BackSpace",
	del = "Delete",
	up = "Up",
	down = "Down",
	left = "Left",
	right = "Right",
	home = "Home",
	["end"] = "End",
	pageup = "Prior",
	pagedown = "Next",
	lt = "less",
	bar = "bar",
}

local function parse_spec(spec)
	local inner = spec:match("^<(.+)>$") or spec
	local mods, seen = {}, {}

	local function add(m)
		if not seen[m] then
			seen[m] = true
			table.insert(mods, m)
		end
	end

	-- Peel off "X-" prefixes while X is a known modifier letter.
	while true do
		local letter, rest = inner:match("^(%a)%-(.+)$")
		if letter and MODS[letter:lower()] then
			add(MODS[letter:lower()])
			inner = rest
		else
			break
		end
	end

	local key = KEYS[inner:lower()] or inner
	-- Uppercase single letter implies Shift (vim-ish): <M-J> == <M-S-j>
	if key:match("^%u$") then
		add("Shift")
		key = key:lower()
	end

	return mods, key
end

local function make_action(action)
	if type(action) == "string" then
		return function()
			awful.spawn(action)
		end
	end
	return action
end

local function bind(list)
	local keys = {}
	for _, k in ipairs(list) do
		local key_spec, key_action, key_desc, key_group = unpack(k)
		local mods, key = parse_spec(key_spec)
		table.insert(
			keys,
			awful.key({
				modifiers = mods,
				key = key,
				on_press = make_action(key_action),
				description = key_desc,
				group = key_group,
			})
		)
	end
	return keys
end

local function shell(cmd)
	return function()
		awful.spawn.with_shell(cmd)
	end
end
-- }}}

-- {{{ Menu
local menu_items = {
	{
		"hotkeys",
		function()
			hotkeys_popup.show_help(nil, awful.screen.focused())
		end,
	},
	{ "edit config", editor_cmd .. " " .. awesome.conffile },
	{ "restart", awesome.restart },
	{
		"lock",
		function()
			awesome.lock()
		end,
	},
	{
		"quit",
		function()
			awesome.quit()
		end,
	},
}

mymainmenu = awful.menu({
	items = {
		{ "somewm", menu_items, beautiful.awesome_icon },
		{ "open terminal", terminal },
	},
})

mylauncher = awful.widget.launcher({ image = beautiful.awesome_icon, menu = mymainmenu })

menubar.utils.terminal = terminal
-- }}}

-- {{{ Wallpaper
-- Fill the screen without stretching (like swaybg --mode fill): crop the image
-- to the screen's aspect ratio around its center, then scale it to the screen.
-- request::wallpaper fires again when the screen geometry changes.
screen.connect_signal("request::wallpaper", function(s)
	local path = beautiful.wallpaper and gears.filesystem.file_readable(beautiful.wallpaper) and beautiful.wallpaper
	local image = path and gears.surface.load_uncached(path)
	if image then
		local g = s.geometry
		image = gears.surface.crop_surface({ surface = image, ratio = g.width / g.height })
	end
	awful.wallpaper({
		screen = s,
		bg = beautiful.wallpaper_bg,
		widget = image and {
			image = image,
			resize = true,
			horizontal_fit_policy = "fit",
			vertical_fit_policy = "fit",
			scaling_quality = "best",
			widget = wibox.widget.imagebox,
		} or nil,
	})
end)
-- }}}

-- {{{ Hot corner
-- Pushing the pointer into the top-left corner of a screen toggles the overview
-- (like GNOME's activities corner). A 1px transparent box sits in the corner,
-- above the bar; a short cooldown stops the pointer resting there from
-- toggling twice.
local hot_corner_cooldown = 0.5
local hot_corner_last = 0

local function hot_corner(s)
	local box = wibox({
		screen = s,
		x = s.geometry.x,
		y = s.geometry.y,
		width = 1,
		height = 1,
		bg = "#00000000",
		ontop = true,
		visible = true,
	})
	box:connect_signal("mouse::enter", function()
		local now = require("lgi").GLib.get_monotonic_time() / 1e6
		if now - hot_corner_last < hot_corner_cooldown then
			return
		end
		hot_corner_last = now
		overview.toggle(s)
	end)
	s:connect_signal("property::geometry", function()
		box:geometry({ x = s.geometry.x, y = s.geometry.y })
	end)
	return box
end
-- }}}

-- {{{ Wibar
mykeyboardlayout = awful.widget.keyboardlayout()

local mytextclock = wibox.widget({
	{
		{
			format = "%a %b %d  %H:%M",
			widget = wibox.widget.textclock,
		},
		left = dpi(8),
		right = dpi(8),
		widget = wibox.container.margin,
	},
	bg = beautiful.clock_bg,
	shape = function(cr, w, h)
		gears.shape.rounded_rect(cr, w, h, dpi(4))
	end,
	widget = wibox.container.background,
})

local taglist_buttons = {
	awful.button({}, 1, function(t)
		t:view_only()
	end),
	awful.button({ modkey }, 1, function(t)
		if client.focus then
			client.focus:move_to_tag(t)
		end
	end),
	awful.button({}, 3, awful.tag.viewtoggle),
	awful.button({ modkey }, 3, function(t)
		if client.focus then
			client.focus:toggle_tag(t)
		end
	end),
	awful.button({}, 4, function(t)
		awful.tag.viewprev(t.screen)
	end),
	awful.button({}, 5, function(t)
		awful.tag.viewnext(t.screen)
	end),
}

local tasklist_buttons = {
	awful.button({}, 1, function(c)
		c:activate({ context = "tasklist", action = "toggle_minimization" })
	end),
	awful.button({}, 3, function()
		awful.menu.client_list({ theme = { width = 250 } })
	end),
	awful.button({}, 4, function()
		focus_step(-1)
	end),
	awful.button({}, 5, function()
		focus_step(1)
	end),
}

-- Fires once per screen at startup AND on monitor hotplug. Restore saved tags
-- if this connector was previously seen; otherwise create the default set.
screen.connect_signal("request::desktop_decoration", function(s)
	local output_name = s.output and s.output.name
	local restore = output_name and awful.permissions.saved_tags[output_name]
	if restore then
		awful.permissions.saved_tags[output_name] = nil
		local client_tags = {}
		for _, td in ipairs(restore) do
			local t = awful.tag.add(td.name, {
				screen = s,
				layout = td.layout,
				master_width_factor = td.master_width_factor,
				master_count = td.master_count,
				gap = td.gap,
				selected = td.selected,
			})
			for _, c in ipairs(td.clients) do
				if c.valid then
					client_tags[c] = client_tags[c] or {}
					table.insert(client_tags[c], t)
				end
			end
		end
		for c, tags in pairs(client_tags) do
			c:move_to_screen(s)
			c:tags(tags)
		end
	else
		-- 10 tags, keys 1..9 and 0 (0 = tag 10)
		awful.tag({ "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" }, s, awful.layout.layouts[1])
	end

	s.hot_corner = hot_corner(s)

	-- quickshell draws the bar
	if use_quickshell then
		return
	end

	s.mypromptbox = awful.widget.prompt()
	s.mylayoutbox = awful.widget.layoutbox({
		screen = s,
		buttons = {
			awful.button({}, 1, function()
				awful.layout.inc(1)
			end),
			awful.button({}, 3, function()
				awful.layout.inc(-1)
			end),
			awful.button({}, 4, function()
				awful.layout.inc(1)
			end),
			awful.button({}, 5, function()
				awful.layout.inc(-1)
			end),
		},
	})
	s.mytaglist = awful.widget.taglist({
		screen = s,
		filter = awful.widget.taglist.filter.all,
		buttons = taglist_buttons,
	})
	s.mytasklist = awful.widget.tasklist({
		screen = s,
		filter = awful.widget.tasklist.filter.currenttags,
		buttons = tasklist_buttons,
		layout = {
			spacing = beautiful.tasklist_spacing,
			layout = wibox.layout.fixed.horizontal,
		},
		widget_template = {
			{
				{
					{ id = "icon_role", widget = awful.widget.clienticon },
					left = dpi(6),
					right = dpi(2),
					top = dpi(3),
					bottom = dpi(3),
					widget = wibox.container.margin,
				},
				{
					{ id = "text_role", widget = wibox.widget.textbox },
					right = dpi(6),
					widget = wibox.container.margin,
				},
				layout = wibox.layout.fixed.horizontal,
			},
			id = "background_role",
			widget = wibox.container.background,
		},
	})

	s.mywibox = awful.wibar({
		position = "top",
		screen = s,
		widget = {
			layout = wibox.layout.align.horizontal,
			{ -- Left widgets
				layout = wibox.layout.fixed.horizontal,
				spacing = dpi(5),
				mylauncher,
				s.mytaglist,
				s.mylayoutbox,
				s.mypromptbox,
			},
			s.mytasklist, -- Middle widget
			{ -- Right widgets
				layout = wibox.layout.fixed.horizontal,
				spacing = dpi(5),
				mykeyboardlayout,
				wibox.widget.systray(),
				{
					mytextclock,
					top = dpi(2),
					bottom = dpi(2),
					widget = wibox.container.margin,
				},
			},
		},
	})
end)
-- }}}

-- {{{ Mouse bindings
awful.mouse.append_global_mousebindings({
	awful.button({}, 3, function()
		mymainmenu:toggle()
	end),
	awful.button({}, 4, awful.tag.viewprev),
	awful.button({}, 5, awful.tag.viewnext),
})

client.connect_signal("request::default_mousebindings", function()
	awful.mouse.append_client_mousebindings({
		awful.button({}, 1, function(c)
			c:activate({ context = "mouse_click" })
		end),
		awful.button({ modkey }, 1, function(c)
			c:activate({ context = "mouse_click", action = "mouse_move" })
		end),
		awful.button({ modkey }, 3, function(c)
			c:activate({ context = "mouse_click", action = "mouse_resize" })
		end),
		-- mango: axisbind SUPER, UP/DOWN
		awful.button({ modkey }, 4, function()
			awful.tag.viewprev()
		end),
		awful.button({ modkey }, 5, function()
			awful.tag.viewnext()
		end),
	})
end)
-- }}}

-- {{{ Key bindings
-- Same layout as mango/config.conf, section by section
local global_binds = {
	-- somewm
	{ "<D-C-r>", awesome.restart, "reload somewm", "somewm" },
	{ "<D-S-q>", awesome.quit, "quit somewm", "somewm" },
	{
		"<D-s>",
		function()
			if use_quickshell then
				awful.spawn("qs ipc call panel toggle")
			else
				hotkeys_popup.show_help()
			end
		end,
		"quick settings (help without quickshell)",
		"somewm",
	},
	{ "<D-S-/>", hotkeys_popup.show_help, "show help", "somewm" },
	{
		"<D-S-i>",
		function()
			require("somewm.inspector").toggle()
		end,
		"toggle the Clay inspector",
		"somewm",
	},
	{
		"<D-x>",
		function()
			awful.prompt.run({
				prompt = "Run Lua code: ",
				textbox = awful.screen.focused().mypromptbox.widget,
				exe_callback = function(s)
					return assert((loadstring or load)(s))()
				end,
				history_path = gears.filesystem.get_cache_dir() .. "history_eval",
			})
		end,
		"lua execute prompt",
		"somewm",
	},

	-- Launchers
	{ "<D-S-CR>", terminal, "open a terminal", "launcher" },
	{ "<D-C-CR>", editor_cmd, "open GUI editor", "launcher" },
	{ "<D-e>", "edit-anywhere", "edit selection in neovim", "launcher" },
	{ "<D-r>", launcher, "app launcher", "launcher" },
	{ "<D-p>", launcher, "app launcher", "launcher" },
	{
		"<D-C-BS>",
		function()
			awesome.lock()
		end,
		"lock screen",
		"launcher",
	},

	-- Media keys
	{ "<XF86AudioRaiseVolume>", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.1+", "volume +10%", "audio" },
	{ "<XF86AudioLowerVolume>", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.1-", "volume -10%", "audio" },
	{ "<C-XF86AudioRaiseVolume>", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.05+", "volume +5%", "audio" },
	{ "<C-XF86AudioLowerVolume>", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.05-", "volume -5%", "audio" },
	{ "<S-XF86AudioRaiseVolume>", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.01+", "volume +1%", "audio" },
	{ "<S-XF86AudioLowerVolume>", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.01-", "volume -1%", "audio" },
	{ "<XF86AudioMute>", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", "toggle mute", "audio" },
	{ "<XF86AudioMicMute>", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", "toggle mic mute", "audio" },
	{ "<XF86AudioNext>", "playerctl next", "player next", "audio" },
	{ "<XF86AudioPrev>", "playerctl previous", "player previous", "audio" },
	{ "<XF86AudioPlay>", "playerctl play-pause", "player play-pause", "audio" },

	{ "<XF86MonBrightnessUp>", "brightnessctl set 10%+", "brightness +10%", "brightness" },
	{ "<XF86MonBrightnessDown>", "brightnessctl set 10%-", "brightness -10%", "brightness" },
	{ "<S-XF86MonBrightnessUp>", "brightnessctl set 1%+", "brightness +1%", "brightness" },
	{ "<S-XF86MonBrightnessDown>", "brightnessctl set 1%-", "brightness -1%", "brightness" },
	{ "<D-XF86MonBrightnessUp>", "ddc-brightness.sh +10", "monitor brightness +10", "brightness" },
	{ "<D-XF86MonBrightnessDown>", "ddc-brightness.sh -10", "monitor brightness -10", "brightness" },
	{ "<D-S-XF86MonBrightnessUp>", "ddc-brightness.sh +1", "monitor brightness +1", "brightness" },
	{ "<D-S-XF86MonBrightnessDown>", "ddc-brightness.sh -1", "monitor brightness -1", "brightness" },

	-- Overview and window switching
	{
		"<D-Esc>",
		function()
			overview.toggle()
		end,
		"toggle overview (windows of the tags shown)",
		"tag",
	},
	{
		"<D-S-Esc>",
		function()
			overview.toggle(nil, true)
		end,
		"toggle overview (windows of every tag)",
		"tag",
	},
	{
		"<A-Tab>",
		function()
			awful.client.focus.history.previous()
			if client.focus then
				client.focus:raise()
			end
		end,
		"go back",
		"client",
	},

	-- Focus: J/K walk every window (through stacked columns too),
	-- Ctrl+J/K go to the column on the right / left
	{
		"<D-j>",
		function()
			focus_step(1)
		end,
		"focus next window",
		"client",
	},
	{
		"<D-k>",
		function()
			focus_step(-1)
		end,
		"focus previous window",
		"client",
	},
	{
		"<D-C-j>",
		function()
			awful.client.focus.bydirection("right")
		end,
		"focus the window on the right",
		"client",
	},
	{
		"<D-C-k>",
		function()
			awful.client.focus.bydirection("left")
		end,
		"focus the window on the left",
		"client",
	},

	-- Move: Shift+J/K move the window (into / out of stacked columns),
	-- Ctrl+Shift+J/K move its whole column
	{
		"<D-S-j>",
		function()
			move_window(1)
		end,
		"move window right (into / out of columns)",
		"client",
	},
	{
		"<D-S-k>",
		function()
			move_window(-1)
		end,
		"move window left (into / out of columns)",
		"client",
	},
	{
		"<D-C-S-j>",
		function()
			move_column(1)
		end,
		"move column right",
		"column",
	},
	{
		"<D-C-S-k>",
		function()
			move_column(-1)
		end,
		"move column left",
		"column",
	},
	{
		"<D-Home>",
		function()
			carousel.focus_first_column()
		end,
		"focus the first column",
		"column",
	},
	{
		"<D-End>",
		function()
			carousel.focus_last_column()
		end,
		"focus the last column",
		"column",
	},
	{ "<D-u>", awful.client.urgent.jumpto, "jump to urgent client", "client" },
	{
		"<D-C-n>",
		function()
			local c = awful.client.restore()
			if c then
				c:activate({ raise = true, context = "key.unminimize" })
			end
		end,
		"restore minimized",
		"client",
	},

	-- Stacked columns (replace awesome's groups)
	{ "<D-y>", column_toggle, "stack the next window here / unstack this one", "column" },
	{ "<D-S-y>", column_toggle_all, "stack every window here / unstack the column", "column" },

	-- Size
	{ "<D-S-w>", next_width_preset, "next column width preset", "layout" },
	{ "<D-C-m>", full_width, "full-width column", "layout" },

	-- Master/stack
	{
		"<D-i>",
		function()
			awful.tag.incnmaster(1, nil, true)
		end,
		"increase master clients",
		"layout",
	},
	{
		"<D-d>",
		function()
			awful.tag.incnmaster(-1, nil, true)
		end,
		"decrease master clients",
		"layout",
	},
	{
		"<D-h>",
		function()
			grow_width(-0.05)
		end,
		"narrower column / master",
		"layout",
	},
	{
		"<D-l>",
		function()
			grow_width(0.05)
		end,
		"wider column / master",
		"layout",
	},

	-- Layouts and keyboard layout
	{
		"<D-space>",
		function()
			qs_bridge.next_keyboard_layout()
		end,
		"next keyboard layout",
		"layout",
	},
	{
		"<D-S-space>",
		function()
			awful.layout.inc(1)
		end,
		"next layout",
		"layout",
	},

	-- Tags
	{ "<D-Tab>", awful.tag.history.restore, "go back", "tag" },
	{ "<D-[>", awful.tag.viewprev, "view previous", "tag" },
	{ "<D-]>", awful.tag.viewnext, "view next", "tag" },

	-- Monitors
	{
		"<D-.>",
		function()
			awful.screen.focus_relative(1)
		end,
		"focus next screen",
		"screen",
	},
	{
		"<D-,>",
		function()
			awful.screen.focus_relative(-1)
		end,
		"focus previous screen",
		"screen",
	},

	-- Screenshots
	-- { "<D-S-S>", "flameshot gui", "screenshot (region)", "screenshot" },
	{
		"<D-C-S-s>",
		shell(
			[[f=~/Pictures/Screenshots/somewm_screenshot_$(date '+%Y-%m-%d %H-%M-%S').png; grim "$f" && wl-copy < "$f"]]
		),
		"screenshot (all screens)",
		"screenshot",
	},

	-- Scripts and tools
	{ "<D-C-b>", toggle_dark_mode, "toggle dark mode", "tools" },
	{ "<D-S-b>", shell("$HOME/.config/niri/scripts/toggle-sunset.sh"), "toggle night light", "tools" },
	{ "<D-C-v>", shell("$HOME/.config/rofi/scripts/output.sh"), "audio output", "tools" },
	{ "<D-C-i>", shell("$HOME/.config/rofi/scripts/input.sh"), "audio input", "tools" },
	{ "<D-C-p>", "hyprpicker -a", "color picker", "tools" },
	{ "<D-;>", "rofimoji -a copy", "emoji picker", "tools" },
	{ "<D-z>", "pkill -SIGUSR1 wayscriber", "draw on screen", "tools" },
	{ "<D-S-z>", "pkill -SIGUSR1 wayscriber --freeze", "draw on frozen screen", "tools" },

	-- Notifications: quickshell's, or somewm's own without it
	{
		"<D-S-n>",
		function()
			if use_quickshell then
				awful.spawn("qs ipc call notifications dismissPopups")
			else
				naughty.destroy_all_notifications()
			end
		end,
		"dismiss notifications",
		"notifications",
	},
	{
		"<D-S-d>",
		function()
			if use_quickshell then
				awful.spawn("qs ipc call notifications toggleDnd")
				return
			end
			naughty.suspended = not naughty.suspended
			naughty.notification({
				title = "Notifications",
				text = naughty.suspended and "Do Not Disturb" or "Resumed",
				timeout = 2,
				ignore_suspend = true,
			})
		end,
		"toggle do-not-disturb",
		"notifications",
	},
}

-- Tags 1-10 via keycodes (work on any layout): "#10".."#19" (key 0 = tag 10)
for i = 1, 10 do
	local code = "#" .. (i + 9)
	local label = (i == 10) and "0" or tostring(i)

	local function tag_of(c)
		local s = c and c.screen or awful.screen.focused()
		return s.tags[i]
	end

	table.insert(global_binds, {
		"<D-" .. code .. ">",
		function()
			local t = tag_of()
			if t then
				t:view_only()
			end
		end,
		"view tag " .. label,
		"tag",
	})
	table.insert(global_binds, {
		"<D-S-" .. code .. ">",
		function()
			if client.focus then
				local t = tag_of(client.focus)
				if t then
					client.focus:move_to_tag(t)
				end
			end
		end,
		"move focused client to tag " .. label,
		"tag",
	})
	table.insert(global_binds, {
		"<D-C-" .. code .. ">",
		function()
			local t = tag_of()
			if t then
				awful.tag.viewtoggle(t)
			end
		end,
		"toggle tag " .. label,
		"tag",
	})
	table.insert(global_binds, {
		"<D-C-S-" .. code .. ">",
		function()
			if client.focus then
				local t = tag_of(client.focus)
				if t then
					client.focus:toggle_tag(t)
				end
			end
		end,
		"toggle focused client on tag " .. label,
		"tag",
	})
end

-- Move the window to the tag on that side and follow it (mango: tagtoright/left)
local function move_to_tag_relative(c, dir)
	local tags = c.screen.tags
	local cur = c.first_tag or c.screen.selected_tag
	if not cur or #tags == 0 then
		return
	end
	local t = tags[(cur.index - 1 + dir) % #tags + 1]
	c:move_to_tag(t)
	t:view_only()
end

-- Move the window to the screen on that side (mango: tagmon)
local function move_to_screen_relative(c, dir)
	local n = screen.count()
	c:move_to_screen(screen[(c.screen.index - 1 + dir) % n + 1])
end

-- Resize (mango: resizewin): floating windows grow, tiled ones change the
-- column / master width, or their height in the tile layout
local function resize(c, dw, dh)
	if c.floating then
		c:relative_move(0, 0, dw, dh)
	elseif dw ~= 0 then
		grow_width(dw > 0 and 0.05 or -0.05)
	else
		awful.client.incwfact(dh > 0 and 0.05 or -0.05, c)
	end
end

-- Client keys: the action receives the focused client `c`
local client_binds = {
	{
		"<D-S-c>",
		function(c)
			c:kill()
		end,
		"close",
		"client",
	},

	-- Size
	{
		"<D-S-e>",
		function(c)
			resize(c, -50, 0)
		end,
		"narrower",
		"client",
	},
	{
		"<D-S-r>",
		function(c)
			resize(c, 50, 0)
		end,
		"wider",
		"client",
	},
	{
		"<D-S-=>",
		function(c)
			resize(c, 0, 50)
		end,
		"taller",
		"client",
	},
	{
		"<D-S-->",
		function(c)
			resize(c, 0, -50)
		end,
		"shorter",
		"client",
	},
	{ "<D-CR>", zoom, "move to master / first column", "client" },

	-- State
	{
		"<D-m>",
		function(c)
			c.maximized = not c.maximized
			c:raise()
		end,
		"(un)maximize",
		"client",
	},
	{
		"<D-S-f>",
		function(c)
			c.fullscreen = not c.fullscreen
			c:raise()
		end,
		"toggle fullscreen",
		"client",
	},
	{
		"<D-g>",
		function(c)
			c.floating = not c.floating
		end,
		"toggle floating",
		"client",
	},
	{
		"<D-C-c>",
		function(c)
			awful.placement.centered(c)
		end,
		"center",
		"client",
	},
	{
		"<D-S-p>",
		function(c)
			c.sticky = not c.sticky
		end,
		"toggle sticky (show on all tags)",
		"client",
	},
	{
		"<D-t>",
		function(c)
			c.ontop = not c.ontop
		end,
		"toggle keep on top",
		"client",
	},
	{
		"<D-n>",
		function(c)
			c.minimized = true
		end,
		"minimize",
		"client",
	},

	-- Tags
	{
		"<D-S-]>",
		function(c)
			move_to_tag_relative(c, 1)
		end,
		"move to next tag",
		"tag",
	},
	{
		"<D-S-[>",
		function(c)
			move_to_tag_relative(c, -1)
		end,
		"move to previous tag",
		"tag",
	},

	-- Monitors
	{
		"<D-S-.>",
		function(c)
			move_to_screen_relative(c, 1)
		end,
		"move to next screen",
		"screen",
	},
	{
		"<D-S-,>",
		function(c)
			move_to_screen_relative(c, -1)
		end,
		"move to previous screen",
		"screen",
	},
	{
		"<D-o>",
		function(c)
			c:move_to_screen()
		end,
		"move to screen",
		"screen",
	},
}

awful.keyboard.append_global_keybindings(bind(global_binds))

client.connect_signal("request::default_keybindings", function()
	awful.keyboard.append_client_keybindings(bind(client_binds))
end)
-- }}}

-- {{{ Rules (mango: Window rules)
ruled.client.connect_signal("request::rules", function()
	ruled.client.append_rule({
		id = "global",
		rule = {},
		properties = {
			focus = awful.client.focus.filter,
			raise = true,
			screen = awful.screen.preferred,
			placement = awful.placement.no_overlap + awful.placement.no_offscreen,
		},
	})

	-- Full-width columns (mango: scroller_proportion 1.0)
	ruled.client.append_rule({
		id = "full_width",
		rule_any = {
			class = { "org.wezfurlong.wezterm", "app.zen_browser.zen", "vivaldi-stable" },
		},
		properties = { carousel_column_width = 1.0 },
	})

	-- Open floating
	ruled.client.append_rule({
		id = "floating",
		rule_any = {
			instance = { "pinentry" },
			class = {
				"Blueman-manager",
				"Gpick",
				"com.ezratweaver.AdwBluetooth",
				"com.network.manager",
			},
			name = { "Picture-in-Picture", "float-term", "Little Zen" },
			role = { "pop-up" },
		},
		properties = { floating = true },
	})

	-- fzf menus (bin/fzf-menu) and edit-anywhere: small floating windows
	ruled.client.append_rule({
		rule = { class = "fzf-menu" },
		properties = { floating = true, ontop = true, width = 900, height = 520, placement = awful.placement.centered },
	})
	ruled.client.append_rule({
		rule = { class = "edit-anywhere" },
		properties = { floating = true, ontop = true, width = 1000, height = 600, placement = awful.placement.centered },
	})

	-- HACK: Fix for Emacs
	ruled.client.append_rule({
		rule = { class = "ibus-ui-gtk3" },
		properties = { floating = true, focus = false },
	})

	-- Titlebars only on windows that do not draw their own decorations:
	-- client_side_decorations (Wayland, from nixos/modules/desktop/somewm-csd.patch)
	-- and the motif hints (X11)
	ruled.client.append_rule({
		id = "titlebars",
		rule_any = { type = { "normal", "dialog" } },
		properties = {
			titlebars_enabled = function(c)
				return not (c.requests_no_titlebar or c.client_side_decorations)
			end,
		},
	})
end)
-- }}}

-- {{{ Titlebars
-- A window can switch between drawing its own decorations and not after it
-- is mapped: hide the titlebar, or show it (built on first use)
client.connect_signal("property::client_side_decorations", function(c)
	if c.requests_no_titlebar or not (c.type == "normal" or c.type == "dialog") then
		return
	end
	if c.client_side_decorations then
		awful.titlebar.hide(c)
	elseif c.has_titlebar then
		awful.titlebar.show(c)
	else
		c:emit_signal("request::titlebars", "client_side_decorations", {})
	end
end)

client.connect_signal("request::titlebars", function(c)
	c.has_titlebar = true
	local buttons = {
		awful.button({}, 1, function()
			c:activate({ context = "titlebar", action = "mouse_move" })
		end),
		awful.button({}, 3, function()
			c:activate({ context = "titlebar", action = "mouse_resize" })
		end),
	}

	local title_widget = awful.titlebar.widget
	awful.titlebar(c).widget = {
		{
			{
				title_widget.iconwidget(c),
				left = dpi(4),
				widget = wibox.container.margin,
			},
			buttons = buttons,
			layout = wibox.layout.fixed.horizontal,
		},
		{
			{
				halign = "center",
				widget = title_widget.titlewidget(c),
			},
			buttons = buttons,
			layout = wibox.layout.flex.horizontal,
		},
		{
			title_widget.floatingbutton(c),
			title_widget.stickybutton(c),
			title_widget.ontopbutton(c),
			title_widget.minimizebutton(c),
			title_widget.maximizedbutton(c),
			title_widget.closebutton(c),
			layout = wibox.layout.fixed.horizontal(),
		},
		layout = wibox.layout.align.horizontal,
	}
end)
-- }}}

-- {{{ Notifications
ruled.notification.connect_signal("request::rules", function()
	ruled.notification.append_rule({
		rule = {},
		properties = {
			screen = awful.screen.preferred,
			implicit_timeout = 5,
		},
	})
end)

naughty.connect_signal("request::display", function(n)
	naughty.layout.box({ notification = n })
end)
-- }}}

-- Focus doesn't follow the mouse (mango: sloppy_focus=0)
