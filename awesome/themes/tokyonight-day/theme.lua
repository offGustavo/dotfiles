-- default theme: awesome-client 'return require("gears.filesystem").get_themes_dir()'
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
-- local T = dofile(themes_path .. "default/theme.lua")
local T = {}

-- Tokyo Night Day palette
local c = {
	bg = "#e1e2e7",
	bg_dark = "#d0d5e3",
	bg_highlight = "#c4c8da",
	terminal_black = "#a1a6c5",
	fg = "#3760bf",
	fg_dark = "#6172b0",
	comment = "#848cb5",
	blue = "#2e7de9",
	cyan = "#007197",
	purple = "#9854f1",
	red = "#f52a65",
	green = "#587539",
	yellow = "#8c6c3e",
	orange = "#b15c00",
}
T.font = "JetbrainsMono NL NF 8"
beautiful.icon_theme = "Adwaita"

-- Base colors
T.bg_normal = c.bg_dark
T.bg_focus = c.bg_highlight
T.bg_urgent = c.red
T.bg_minimize = c.bg
T.bg_systray = c.bg_dark

T.fg_normal = c.fg_dark
T.fg_focus = c.blue
T.fg_urgent = c.bg_dark
T.fg_minimize = c.comment

-- Borders and gaps
T.useless_gap = dpi(2)
T.border_width = dpi(1)
T.border_normal = c.bg_highlight
T.border_focus = c.blue
T.border_marked = c.purple

-- Titlebar
T.titlebar_bg_normal = c.bg_dark
T.titlebar_bg_focus = c.bg
T.titlebar_fg_normal = c.comment
T.titlebar_fg_focus = c.fg

-- Taglist
T.taglist_bg_focus = c.bg_highlight
T.taglist_fg_focus = c.blue
T.taglist_bg_urgent = c.red
T.taglist_fg_urgent = c.bg_dark
T.taglist_fg_occupied = c.fg
T.taglist_fg_empty = c.comment

-- Tasklist
T.tasklist_bg_focus = c.bg_highlight
T.tasklist_fg_focus = c.fg

-- Menu
T.menu_height = dpi(22)
T.menu_width = dpi(160)
T.menu_bg_normal = c.bg_dark
T.menu_bg_focus = c.bg_highlight
T.menu_fg_normal = c.fg_dark
T.menu_fg_focus = c.blue
T.menu_border_color = c.bg_highlight
T.menu_border_width = dpi(1)

-- Notifications (naughty)
T.notification_bg = c.bg
T.notification_fg = c.fg
T.notification_border_color = c.blue
T.notification_border_width = dpi(1)
T.notification_font = T.font

-- Hotkeys popup
T.hotkeys_bg = c.bg
T.hotkeys_fg = c.fg
T.hotkeys_border_color = c.blue
T.hotkeys_modifiers_fg = c.purple
T.hotkeys_label_bg = c.blue
T.hotkeys_label_fg = c.bg_dark
T.hotkeys_group_margin = dpi(20)
T.hotkeys_description_font = T.font
T.hotkeys_font = T.font

-- Define the image to load
T.titlebar_close_button_normal = themes_path.."default/titlebar/close_normal.png"
T.titlebar_close_button_focus  = themes_path.."default/titlebar/close_focus.png"

T.titlebar_minimize_button_normal = themes_path.."default/titlebar/minimize_normal.png"
T.titlebar_minimize_button_focus  = themes_path.."default/titlebar/minimize_focus.png"

T.titlebar_ontop_button_normal_inactive = themes_path.."default/titlebar/ontop_normal_inactive.png"
T.titlebar_ontop_button_focus_inactive  = themes_path.."default/titlebar/ontop_focus_inactive.png"
T.titlebar_ontop_button_normal_active = themes_path.."default/titlebar/ontop_normal_active.png"
T.titlebar_ontop_button_focus_active  = themes_path.."default/titlebar/ontop_focus_active.png"

T.titlebar_sticky_button_normal_inactive = themes_path.."default/titlebar/sticky_normal_inactive.png"
T.titlebar_sticky_button_focus_inactive  = themes_path.."default/titlebar/sticky_focus_inactive.png"
T.titlebar_sticky_button_normal_active = themes_path.."default/titlebar/sticky_normal_active.png"
T.titlebar_sticky_button_focus_active  = themes_path.."default/titlebar/sticky_focus_active.png"

T.titlebar_floating_button_normal_inactive = themes_path.."default/titlebar/floating_normal_inactive.png"
T.titlebar_floating_button_focus_inactive  = themes_path.."default/titlebar/floating_focus_inactive.png"
T.titlebar_floating_button_normal_active = themes_path.."default/titlebar/floating_normal_active.png"
T.titlebar_floating_button_focus_active  = themes_path.."default/titlebar/floating_focus_active.png"

T.titlebar_maximized_button_normal_inactive = themes_path.."default/titlebar/maximized_normal_inactive.png"
T.titlebar_maximized_button_focus_inactive  = themes_path.."default/titlebar/maximized_focus_inactive.png"
T.titlebar_maximized_button_normal_active = themes_path.."default/titlebar/maximized_normal_active.png"
T.titlebar_maximized_button_focus_active  = themes_path.."default/titlebar/maximized_focus_active.png"

-- Tag squares recolored to the palette
local sq = dpi(4)
T.taglist_squares_sel = theme_assets.taglist_squares_sel(sq, c.blue)
T.taglist_squares_unsel = theme_assets.taglist_squares_unsel(sq, c.comment)

-- Awesome icon (menu launcher)
T.awesome_icon = theme_assets.awesome_icon(T.menu_height, c.blue, c.bg_dark)
T.icon_theme = "Adwaita"

-- No wallpaper image: rc.lua paints a solid background color
T.wallpaper = "/home/gustavo/Pictures/walls/mountain/a_iceberg_in_the_water_with_mountains_in_the_background.jpg"
-- theme.wallpaper = nil

return T
