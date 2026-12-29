-- vim: foldmethod=marker
---@diagnostic disable: undefined-global
---@diagnostic disable: lowercase-global

local state_file = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/awesome-restart-state"

-- If LuaRocks is installed, make sure that packages installed through it are
-- found (e.g. lgi). If LuaRocks is not installed, do nothing.
pcall(require, "luarocks.loader")

local gears = require("gears")
local awful = require("awful")
require("awful.autofocus")
local wibox = require("wibox")
local beautiful = require("beautiful")
local naughty = require("naughty")
local menubar = require("menubar")
local hotkeys_popup = require("awful.hotkeys_popup")
require("awful.hotkeys_popup.keys")

--- {{{ Functions
local function set_theme()
	local dark_theme = false
	local handle = io.popen("gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null")
	if handle then
		local out = handle:read("*l") or ""
		handle:close()
		dark_theme = out:find("dark", 1, true) ~= nil
	end

	local dir = gears.filesystem.get_configuration_dir() .. "themes/"
	if dark_theme then
		beautiful.init(dir .. "tokyonight/theme.lua")
	else
		-- beautiful.init(dir .. "tokyonight-day/theme.lua")
		beautiful.init(gears.filesystem.get_themes_dir() .. "zenburn/theme.lua")
	end
end

-- Save the selected tag of each screen, plus the focused screen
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

-- Restore after tags have been created
local function restore_state()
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
end

-- Put this at the END of rc.lua (after screens/tags are set up)
gears.timer.delayed_call(restore_state)

local function restart_awesome()
	awesome.restart()
end

local function toggle_dark_mode()
	awful.spawn.easy_async("toggle-dark-mode.sh", function()
		restart_awesome()
	end)
end
-- }}}

-- {{{ Error handling
if awesome.startup_errors then
	naughty.notify({
		preset = naughty.config.presets.critical,
		title = "Oops, there were errors during startup!",
		text = awesome.startup_errors,
	})
end

do
	local in_error = false
	awesome.connect_signal("debug::error", function(err)
		if in_error then
			return
		end
		in_error = true
		naughty.notify({
			preset = naughty.config.presets.critical,
			title = "Oops, an error happened!",
			text = tostring(err),
		})
		in_error = false
	end)
end
-- }}}

-- {{{ Variable definitions
set_theme()

-- HACK: Using KDE the theme cannot be set
local dir = gears.filesystem.get_configuration_dir() .. "themes/"
beautiful.init(dir .. "tokyonight/theme.lua")

local scroll = require("scroll") -- after set_theme: it reads the theme's layout icons
local group = require("group")
local overview = require("overview")

terminal = "kitty"
editor = "nvim"
-- editor_cmd = table.concat({ terminal, " -e ", editor })
editor_cmd = [[emacsclient -c -n -a ""]]

modkey = "Mod4"

awful.layout.layouts = {
	awful.layout.suit.max,
	awful.layout.suit.tile,
	scroll,
	awful.layout.suit.floating,
}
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
	--m = modkey,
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
		local key_spec, key_action, key_desc, key_group = table.unpack(k)
		local mods, key = parse_spec(key_spec)
		keys = gears.table.join(
			keys,
			awful.key(mods, key, make_action(key_action), { description = key_desc, group = key_group })
		)
	end
	return keys
end
-- }}}

-- {{{ Menu
myawesomemenu = {
	{
		"hotkeys",
		function()
			hotkeys_popup.show_help(nil, awful.screen.focused())
		end,
	},
	{ "manual", terminal .. " -e man awesome" },
	{ "edit config", editor_cmd .. " " .. awesome.conffile },
	{ "restart", restart_awesome },
	{
		"quit",
		function()
			awesome.quit()
		end,
	},
}

mymainmenu = awful.menu({
	items = {
		{ "awesome", myawesomemenu, beautiful.awesome_icon },
		{ "open terminal", terminal },
	},
})

mylauncher = awful.widget.launcher({ image = beautiful.awesome_icon, menu = mymainmenu })

menubar.utils.terminal = terminal
-- }}}

mykeyboardlayout = awful.widget.keyboardlayout()

-- {{{ Wibar
mytextclock = wibox.widget.textclock()

local taglist_buttons = gears.table.join(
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
		awful.tag.viewnext(t.screen)
	end),
	awful.button({}, 5, function(t)
		awful.tag.viewprev(t.screen)
	end)
)

local tasklist_buttons = gears.table.join(
	awful.button({}, 1, function(c)
		if c == client.focus then
			c.minimized = true
		else
			c:emit_signal("request::activate", "tasklist", { raise = true })
		end
	end),
	awful.button({}, 3, function()
		awful.menu.client_list({ theme = { width = 250 } })
	end),
	awful.button({}, 4, function()
		awful.client.focus.byidx(1)
	end),
	awful.button({}, 5, function()
		awful.client.focus.byidx(-1)
	end)
)

local function set_wallpaper(s)
	if beautiful.wallpaper then
		local wallpaper = beautiful.wallpaper
		if type(wallpaper) == "function" then
			wallpaper = wallpaper(s)
		end
		gears.wallpaper.maximized(wallpaper, s, true)
	end
end

screen.connect_signal("property::geometry", set_wallpaper)

awful.screen.connect_for_each_screen(function(s)
	set_wallpaper(s)

	awful.tag({ "1", "2", "3", "4", "5", "6", "7", "8", "9", "0" }, s, awful.layout.layouts[1])

	s.mypromptbox = awful.widget.prompt()
	s.mylayoutbox = awful.widget.layoutbox(s)
	s.mylayoutbox:buttons(gears.table.join(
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
		end)
	))
	s.mytaglist = awful.widget.taglist({
		screen = s,
		filter = awful.widget.taglist.filter.all,
		buttons = taglist_buttons,
	})

	s.mytasklist = awful.widget.tasklist({
		screen = s,
		filter = awful.widget.tasklist.filter.currenttags,
		buttons = tasklist_buttons,
		update_function = group.tasklist_update, -- marks grouped windows
	})

	s.mywibox = awful.wibar({ position = "top", screen = s })

	s.mywibox:setup({
		layout = wibox.layout.align.horizontal,
		{ -- Left widgets
			layout = wibox.layout.fixed.horizontal,
			spacing = 5, -- Adds 5px between launcher, taglist, and promptbox
			mylauncher,
			s.mytaglist,
			s.mylayoutbox,
			s.mypromptbox,
		},
		s.mytasklist, -- Middle widget
		{ -- Right widgets
			layout = wibox.layout.fixed.horizontal,
			spacing = 5, -- Adds 5px between launcher, taglist, and promptbox
			mykeyboardlayout,
			wibox.widget.systray(),
			mytextclock,
		},
	})
end)
-- }}}

-- {{{ Mouse bindings
root.buttons(gears.table.join(
	awful.button({}, 3, function()
		mymainmenu:toggle()
	end),
	awful.button({}, 4, awful.tag.viewnext),
	awful.button({}, 5, awful.tag.viewprev)
))
-- }}}

-- {{{ Key bindings
local global_binds = {
	-- awesome
	{ "<D-S-/>", hotkeys_popup.show_help, "show help", "awesome" },
	{ "<D-C-r>", awesome.restart, "reload awesome", "awesome" },
	{ "<D-S-q>", awesome.quit, "quit awesome", "awesome" },
	{
		"<D-S-r>",
		function()
			awful.prompt.run({
				prompt = "Run Lua code: ",
				textbox = awful.screen.focused().mypromptbox.widget,
				exe_callback = awful.util.eval,
				history_path = awful.util.get_cache_dir() .. "/history_eval",
			})
		end,
		"lua execute prompt",
		"awesome",
	},

	-- tags
	{ "<D-[>", awful.tag.viewprev, "view previous", "tag" },
	{ "<D-]>", awful.tag.viewnext, "view next", "tag" },
	{ "<D-grave>", awful.tag.history.restore, "go back", "tag" }, -- TODO: Improve this, add a real Alt-Tab
	{
		"<D-Tab>",
		function()
			overview.toggle()
		end,
		"toggle overview (windows of the tags shown)",
		"tag",
	},
	{
		"<D-S-Tab>",
		function()
			overview.toggle(nil, true)
		end,
		"toggle overview (windows of every tag)",
		"tag",
	},

	-- clients
	{
		"<D-j>",
		function()
			group.focus_byidx(1)
		end,
		"focus next by index",
		"client",
	},
	{
		"<D-k>",
		function()
			group.focus_byidx(-1)
		end,
		"focus previous by index",
		"client",
	},
	{
		"<D-C-j>",
		function()
			awful.client.focus.byidx(1)
		end,
		"focus next window outside the group",
		"group",
	},
	{
		"<D-C-k>",
		function()
			awful.client.focus.byidx(-1)
		end,
		"focus previous window outside the group",
		"group",
	},
	{
		"<D-S-j>",
		function()
			group.move(1)
		end,
		"move window down (into / through / out of groups)",
		"client",
	},
	{
		"<D-S-k>",
		function()
			group.move(-1)
		end,
		"move window up (into / through / out of groups)",
		"client",
	},
	{
		"<D-C-S-j>",
		function()
			group.move_block(1)
		end,
		"move group down",
		"group",
	},
	{
		"<D-C-S-k>",
		function()
			group.move_block(-1)
		end,
		"move group up",
		"group",
	},
	{ "<D-u>", awful.client.urgent.jumpto, "jump to urgent client", "client" },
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
	{
		"<D-C-n>",
		function()
			local c = awful.client.restore()
			if c then
				c:emit_signal("request::activate", "key.unminimize", { raise = true })
			end
		end,
		"restore minimized",
		"client",
	},

	-- screens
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

	-- layout
	{
		"<D-l>",
		function()
			awful.tag.incmwfact(0.05)
		end,
		"increase master width factor",
		"layout",
	},
	{
		"<D-h>",
		function()
			awful.tag.incmwfact(-0.05)
		end,
		"decrease master width factor",
		"layout",
	},
	{
		"<D-S-h>",
		function()
			awful.tag.incnmaster(1, nil, true)
		end,
		"increase master clients",
		"layout",
	},
	{
		"<D-S-l>",
		function()
			awful.tag.incnmaster(-1, nil, true)
		end,
		"decrease master clients",
		"layout",
	},
	{
		"<D-C-h>",
		function()
			awful.tag.incncol(1, nil, true)
		end,
		"increase columns",
		"layout",
	},
	{
		"<D-C-l>",
		function()
			awful.tag.incncol(-1, nil, true)
		end,
		"decrease columns",
		"layout",
	},
	-- TODO: Change this...
	-- {
	-- 	"<D-Space>",
	-- 	function()
	-- 		awful.layout.inc(1)
	-- 	end,
	-- 	"select next",
	-- 	"layout",
	-- },
	-- {
		"<D-S-Space>",
		function()
			awful.layout.inc(1)
		end,
		"select next",
		"layout",
	},

	-- Launcher
	{ "<D-CR>", terminal, "open a terminal", "launcher" },
	{ "<D-S-CR>", editor_cmd, "open GUI editor", "launcher" },
	{
		"<D-r>",
		function()
			awful.screen.focused().mypromptbox:run()
		end,
		"run prompt",
		"launcher",
	},
	-- Rofi
	{
		"<D-d>",
		"rofi -show drun",
		"rofi",
		"launcher",
	},
	{
		"<D-/>",
		"rofi -show drun",
		"rofi",
		"launcher",
	},
	{
		"<D-C-w>",
		"rofi -show window",
		"rofi",
		"launcher",
	},
	{
		"<D-p>",
		function()
			menubar.show()
		end,
		"show the menubar",
		"launcher",
	},

	{ "<D-;>", "rofimoji -a copy", "emoji picker", "launcher" },
	{ "<D-e>", "edit-anywhere", "edit selection in neovim", "launcher" },

	{ "<D-S-s>", "flameshot gui", "screenshot", "screenshot" },
	{ "<D-z>", "boomer", "zoom", "screenshot" },
	{ "<D-C-p>", "xcolor --selection", "color picker", "screenshot" },
	{ "<D-C-b>", toggle_dark_mode, "screenshot", "screenshot" },

	-- audio (PipeWire / wpctl)
	{ "<XF86AudioRaiseVolume>", "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+", "increase volume", "audio" },
	{ "<XF86AudioLowerVolume>", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", "decrease volume", "audio" },
	{ "<XF86AudioMute>", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", "toggle mute", "audio" },
	{ "<XF86AudioMicMute>", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", "toggle mic mute", "audio" },
	{ "<XF86AudioNext>", "playerctl next", "player next", "audio" },
	{ "<XF86AudioPrev>", "playerctl previous", "player previous", "audio" },
	{ "<XF86AudioPlay>", "playerctl play-pause", "player play-pause", "audio" },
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

-- Client keys: the action receives the focused client `c`
local client_binds = {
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
		"<D-S-c>",
		function(c)
			c:kill()
		end,
		"close",
		"client",
	},
	{ "<D-g>", awful.client.floating.toggle, "toggle floating", "client" },
	{
		"<D-y>",
		function(c)
			group.toggle(c)
		end,
		"toggle group mode",
		"group",
	},
	{
		"<D-S-y>",
		function(c)
			group.toggle_all(c)
		end,
		"group all windows shown, or ungroup the group",
		"group",
	},
	{
		"<D-C-CR>",
		function(c)
			c:swap(awful.client.getmaster())
		end,
		"move to master",
		"client",
	},
	{
		"<D-o>",
		function(c)
			c:move_to_screen()
		end,
		"move to screen",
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
		"<D-C-m>",
		function(c)
			c.maximized_vertical = not c.maximized_vertical
			c:raise()
		end,
		"(un)maximize vertically",
		"client",
	},
	{
		"<D-S-m>",
		function(c)
			c.maximized_horizontal = not c.maximized_horizontal
			c:raise()
		end,
		"(un)maximize horizontally",
		"client",
	},
}

globalkeys = bind(global_binds)
clientkeys = bind(client_binds)

clientbuttons = gears.table.join(
	awful.button({}, 1, function(c)
		c:emit_signal("request::activate", "mouse_click", { raise = true })
	end),
	awful.button({ modkey }, 1, function(c)
		c:emit_signal("request::activate", "mouse_click", { raise = true })
		awful.mouse.client.move(c)
	end),
	awful.button({ modkey }, 3, function(c)
		c:emit_signal("request::activate", "mouse_click", { raise = true })
		awful.mouse.client.resize(c)
	end)
)

root.keys(globalkeys)
-- }}}

-- {{{ Rules
awful.rules.rules = {
	{
		rule = {},
		properties = {
			border_width = beautiful.border_width,
			border_color = beautiful.border_normal,
			focus = awful.client.focus.filter,
			raise = true,
			keys = clientkeys,
			buttons = clientbuttons,
			screen = awful.screen.preferred,
			placement = awful.placement.no_overlap + awful.placement.no_offscreen,
		},
	},

	{
		rule_any = {
			instance = { "DTA", "copyq", "pinentry" },
			class = {
				"Arandr",
				"Blueman-manager",
				"Gpick",
				"Kruler",
				"MessageWin",
				"Sxiv",
				"Tor Browser",
				"Wpa_gui",
				"veromix",
				"xtightvncviewer",
			},
			name = { "Event Tester" },
			role = { "AlarmWindow", "ConfigManager", "pop-up" },
		},
		properties = { floating = true },
	},

	-- edit-anywhere (bin/edit-anywhere): neovim on the selected text
	{
		rule = { class = "edit-anywhere" },
		properties = {
			floating = true,
			ontop = true,
			width = 1000,
			height = 600,
			placement = awful.placement.centered,
		},
	},

	{
		rule_any = { type = { "normal", "dialog" } },
		properties = {
			titlebars_enabled = function(c)
				return not c.requests_no_titlebar
			end,
		},
	},
}
-- }}}

-- {{{ Signals
client.connect_signal("manage", function(c)
	if awesome.startup and not c.size_hints.user_position and not c.size_hints.program_position then
		awful.placement.no_offscreen(c)
	end
end)

client.connect_signal("request::titlebars", function(c)
	local buttons = gears.table.join(
		awful.button({}, 1, function()
			c:emit_signal("request::activate", "titlebar", { raise = true })
			awful.mouse.client.move(c)
		end),
		awful.button({}, 3, function()
			c:emit_signal("request::activate", "titlebar", { raise = true })
			awful.mouse.client.resize(c)
		end)
	)

	local title_widget = awful.titlebar.widget
	awful.titlebar(c):setup({
		{
			title_widget.iconwidget(c),
			buttons = buttons,
			layout = wibox.layout.fixed.horizontal,
		},
		{
			group.title_widget(c),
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
	})
end)

client.connect_signal("mouse::enter", function(c)
	c:emit_signal("request::activate", "mouse_enter", { raise = false })
end)

client.connect_signal("focus", function(c)
	c.border_color = beautiful.border_focus
end)
client.connect_signal("unfocus", function(c)
	c.border_color = beautiful.border_normal
end)
-- }}}
