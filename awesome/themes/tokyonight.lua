---------------------------------------------------------
-- Tokyo Night (night variant) theme for AwesomeWM
---------------------------------------------------------
local theme_assets = require("beautiful.theme_assets")
local xresources = require("beautiful.xresources")
local dpi = xresources.apply_dpi
local gfs = require("gears.filesystem")
local themes_path = gfs.get_themes_dir()
local beautiful = require("beautiful")

-- Start from the default theme (keeps icons/titlebar button images), then override.
local theme = dofile(themes_path .. "default/theme.lua")
-- local theme = {}

-- Tokyo Night palette
local c = {
	bg = "#1a1b26",
	bg_dark = "#16161e",
	bg_highlight = "#292e42",
	terminal_black = "#414868",
	fg = "#c0caf5",
	fg_dark = "#a9b1d6",
	comment = "#565f89",
	blue = "#7aa2f7",
	cyan = "#7dcfff",
	purple = "#bb9af7",
	red = "#f7768e",
	green = "#9ece6a",
	yellow = "#e0af68",
	orange = "#ff9e64",
}

theme.font = "JetbrainsMono NL NF 8"
beautiful.icon_theme = "Adwaita"

-- Base colors
theme.bg_normal = c.bg_dark
theme.bg_focus = c.bg_highlight
theme.bg_urgent = c.red
theme.bg_minimize = c.bg
theme.bg_systray = c.bg_dark

theme.fg_normal = c.fg_dark
theme.fg_focus = c.blue
theme.fg_urgent = c.bg_dark
theme.fg_minimize = c.comment

-- Borders and gaps
theme.useless_gap = dpi(2)
theme.border_width = dpi(1)
theme.border_normal = c.bg_highlight
theme.border_focus = c.blue
theme.border_marked = c.purple

-- Titlebar
theme.titlebar_bg_normal = c.bg_dark
theme.titlebar_bg_focus = c.bg
theme.titlebar_fg_normal = c.comment
theme.titlebar_fg_focus = c.fg

-- Taglist
theme.taglist_bg_focus = c.bg_highlight
theme.taglist_fg_focus = c.blue
theme.taglist_bg_urgent = c.red
theme.taglist_fg_urgent = c.bg_dark
theme.taglist_fg_occupied = c.fg
theme.taglist_fg_empty = c.comment

-- Tasklist
theme.tasklist_bg_focus = c.bg_highlight
theme.tasklist_fg_focus = c.fg

-- Menu
theme.menu_height = dpi(22)
theme.menu_width = dpi(160)
theme.menu_bg_normal = c.bg_dark
theme.menu_bg_focus = c.bg_highlight
theme.menu_fg_normal = c.fg_dark
theme.menu_fg_focus = c.blue
theme.menu_border_color = c.bg_highlight
theme.menu_border_width = dpi(1)

-- Notifications (naughty)
theme.notification_bg = c.bg
theme.notification_fg = c.fg
theme.notification_border_color = c.blue
theme.notification_border_width = dpi(2)
theme.notification_font = theme.font

-- Hotkeys popup
theme.hotkeys_bg = c.bg
theme.hotkeys_fg = c.fg
theme.hotkeys_border_color = c.blue
theme.hotkeys_modifiers_fg = c.purple
theme.hotkeys_label_bg = c.blue
theme.hotkeys_label_fg = c.bg_dark
theme.hotkeys_group_margin = dpi(20)
theme.hotkeys_description_font = theme.font
theme.hotkeys_font = theme.font

-- Tag squares recolored to the palette
local sq = dpi(4)
theme.taglist_squares_sel = theme_assets.taglist_squares_sel(sq, c.blue)
theme.taglist_squares_unsel = theme_assets.taglist_squares_unsel(sq, c.comment)

-- Awesome icon (menu launcher)
theme.awesome_icon = theme_assets.awesome_icon(theme.menu_height, c.blue, c.bg_dark)

-- No wallpaper image: rc.lua paints a solid background color
theme.wallpaper = "/home/gustavo/Pictures/walls/mountain/a_iceberg_in_the_water_with_mountains_in_the_background.jpg"
-- theme.wallpaper = nil

return theme
