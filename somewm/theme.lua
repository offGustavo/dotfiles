---@diagnostic disable: undefined-global
-- Tokyo Night theme for somewm.
--
-- The variant follows the desktop color scheme (org.gnome.desktop.interface
-- color-scheme, flipped by toggle-dark-mode.sh): "night" when it prefers dark,
-- "day" otherwise. Colors, gaps, borders and corner radius follow mango.
--
-- Besides the usual AwesomeWM keys it sets somewm's own: carousel_* for the
-- scrolling layout and animation_* for the compositor's animations.

local theme_assets = require("beautiful.theme_assets")
local dpi = require("beautiful.xresources").apply_dpi
local gears = require("gears")
local gfs = require("gears.filesystem")
local rnotification = require("ruled.notification")

local themes_path = gfs.get_themes_dir()
local icons_path = themes_path .. "../icons/lucide/"

-- {{{ Palette
local palettes = {
	night = {
		bg = "#1a1b26",
		bg_dark = "#16161e",
		bg_highlight = "#292e42",
		fg = "#c0caf5",
		fg_dark = "#a9b1d6",
		comment = "#565f89",
		blue = "#7aa2f7",
		purple = "#bb9af7",
		red = "#f7768e",
	},
	day = {
		bg = "#e1e2e7",
		bg_dark = "#d0d5e3",
		bg_highlight = "#c4c8da",
		fg = "#3760bf",
		fg_dark = "#6172b0",
		comment = "#848cb5",
		blue = "#2e7de9",
		purple = "#9854f1",
		red = "#f52a65",
	},
}

local function color_scheme()
	local p = io.popen("gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null")
	if not p then
		return nil
	end
	local out = p:read("*a") or ""
	p:close()
	return out
end

local variant = (color_scheme() or ""):find("prefer%-light") and "day" or "night"
local c = palettes[variant]
-- }}}

local theme = { variant = variant, palette = c }

theme.font = "JetbrainsMono NL NF 8"
theme.icon_theme = "Adwaita"

-- {{{ Base colors
theme.bg_normal = c.bg_dark
theme.bg_focus = c.bg_highlight
theme.bg_urgent = c.red
theme.bg_minimize = c.bg
theme.bg_systray = c.bg_dark

theme.fg_normal = c.fg_dark
theme.fg_focus = c.blue
theme.fg_urgent = c.bg_dark
theme.fg_minimize = c.comment
-- }}}

-- {{{ Windows (mango: gaps 6, border 2, radius 12, no border when unfocused)
theme.useless_gap = dpi(3)
theme.border_width = dpi(2)
theme.border_color_normal = "#00000000"
theme.border_color_active = c.blue
theme.border_color_urgent = c.red
theme.border_color_marked = c.purple
-- Not a beautiful key: rc.lua gives it to every window as `shape`
theme.client_corner_radius = dpi(12)
-- }}}

-- {{{ Carousel (mango's scroller)
theme.carousel_default_column_width = 0.5 -- scroller_default_proportion
theme.carousel_peek_width = dpi(20) -- scroller_structs
theme.carousel_center_mode = "edge" -- scroller_focus_center=0, prefer_center=0
-- }}}

-- {{{ Animations
theme.animation_duration = 0.2
theme.animation_easing = "ease_out"
theme.animation_layout_duration = 0.2 -- windows glide to their new place
theme.animation_appear = { "fade", "scale" } -- mango's "zoom"
theme.animation_disappear = { "fade", "scale" }
theme.animation_tag = "fade"
theme.animation_tag_duration = 0.15
theme.animation_focus_duration = 0.15 -- eases the border color
-- }}}

-- {{{ Wibar, taglist, tasklist
theme.wibar_height = dpi(22)
theme.wibar_bg = c.bg_dark

theme.clock_bg = c.bg_highlight

theme.taglist_bg_focus = c.bg_highlight
theme.taglist_fg_focus = c.blue
theme.taglist_bg_urgent = c.red
theme.taglist_fg_urgent = c.bg_dark
theme.taglist_fg_occupied = c.fg
theme.taglist_fg_empty = c.comment
theme.taglist_squares_sel = theme_assets.taglist_squares_sel(dpi(4), c.blue)
theme.taglist_squares_unsel = theme_assets.taglist_squares_unsel(dpi(4), c.comment)

theme.tasklist_bg_normal = c.bg_dark .. "00"
theme.tasklist_bg_focus = c.bg_highlight
theme.tasklist_fg_normal = c.fg_dark
theme.tasklist_fg_focus = c.fg
theme.tasklist_bg_minimize = c.bg_dark .. "00"
theme.tasklist_fg_minimize = c.comment
theme.tasklist_spacing = dpi(4)
theme.tasklist_shape = function(cr, w, h)
	gears.shape.rounded_rect(cr, w, h, dpi(4))
end
theme.tasklist_plain_task_name = true
-- }}}

-- {{{ Titlebars
theme.titlebar_bg_normal = c.bg_dark
theme.titlebar_bg_focus = c.bg
theme.titlebar_fg_normal = c.comment
theme.titlebar_fg_focus = c.fg

theme.titlebar_close_button_normal = icons_path .. "x.svg"
theme.titlebar_close_button_focus = icons_path .. "x.svg"
theme.titlebar_minimize_button_normal = icons_path .. "minus.svg"
theme.titlebar_minimize_button_focus = icons_path .. "minus.svg"
for _, state in ipairs({ "normal", "focus" }) do
	for _, active in ipairs({ "active", "inactive" }) do
		local pin = active == "active" and "pin.svg" or "pin-off.svg"
		theme["titlebar_ontop_button_" .. state .. "_" .. active] = icons_path .. pin
		theme["titlebar_sticky_button_" .. state .. "_" .. active] = icons_path .. pin
		theme["titlebar_floating_button_" .. state .. "_" .. active] = icons_path .. "move.svg"
		theme["titlebar_maximized_button_" .. state .. "_" .. active] = icons_path
			.. (active == "active" and "minimize-2.svg" or "maximize-2.svg")
	end
end
theme_assets.recolor_titlebar(theme, c.comment, "normal")
theme_assets.recolor_titlebar(theme, c.fg, "focus")
-- }}}

-- {{{ Layout icons
theme.layout_carousel = icons_path .. "columns-2.svg"
theme.layout_tile = icons_path .. "panel-left.svg"
theme.layout_max = icons_path .. "maximize.svg"
theme.layout_floating = icons_path .. "move.svg"
theme.layout_fullscreen = icons_path .. "scan.svg"
theme.layout_overview = icons_path .. "layout-grid.svg"
theme_assets.recolor_layout(theme, c.fg_dark)
-- recolor_layout only knows the stock AwesomeWM layouts
theme.layout_carousel = gears.color.recolor_image(theme.layout_carousel, c.fg_dark)
theme.layout_overview = gears.color.recolor_image(theme.layout_overview, c.fg_dark)
-- }}}

-- {{{ Menu, hotkeys, notifications
theme.menu_height = dpi(22)
theme.menu_width = dpi(160)
theme.menu_bg_normal = c.bg_dark
theme.menu_bg_focus = c.bg_highlight
theme.menu_fg_normal = c.fg_dark
theme.menu_fg_focus = c.blue
theme.menu_border_color = c.bg_highlight
theme.menu_border_width = dpi(1)
theme.menu_submenu_icon = icons_path .. "chevron-right.svg"

theme.hotkeys_bg = c.bg
theme.hotkeys_fg = c.fg
theme.hotkeys_border_color = c.blue
theme.hotkeys_modifiers_fg = c.purple
theme.hotkeys_label_bg = c.blue
theme.hotkeys_label_fg = c.bg_dark
theme.hotkeys_group_margin = dpi(20)
theme.hotkeys_description_font = theme.font
theme.hotkeys_font = theme.font

theme.notification_bg = c.bg
theme.notification_fg = c.fg
theme.notification_border_color = c.blue
theme.notification_border_width = dpi(1)
theme.notification_font = theme.font

rnotification.connect_signal("request::rules", function()
	rnotification.append_rule({
		rule = { urgency = "critical" },
		properties = { bg = c.red, fg = c.bg_dark },
	})
end)
-- }}}

-- {{{ Wallpaper and icon
theme.wallpaper = os.getenv("HOME")
	.. "/Pictures/walls/mountain/a_iceberg_in_the_water_with_mountains_in_the_background.jpg"
theme.wallpaper_bg = c.bg -- mango's root_color, around and instead of the image
theme.awesome_icon = theme_assets.awesome_icon(theme.menu_height, c.blue, c.bg_dark)
-- }}}

return theme
