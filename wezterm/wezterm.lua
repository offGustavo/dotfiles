-- vim: foldmethod=marker
-- Kept in sync with kitty/kitty.conf + kitty/tab_bar.py and nvim/lua/config/windows.lua
local wezterm = require("wezterm")
local act = wezterm.action
local mux = wezterm.mux
local config = wezterm.config_builder()

-- {{{ Helpers
-- nvim sets the `in_editor` user var on enter and clears it on leave
-- (nvim/lua/config/autocmds.lua), same as the kitty `var:in_editor` condition.
local function in_editor(pane)
  local v = pane:get_user_vars().in_editor
  return v ~= nil and v ~= ""
end

-- Send the key to nvim when it is focused, otherwise run `action`.
local function editor_or(key, mods, action)
  return {
    key = key,
    mods = mods,
    action = wezterm.action_callback(function(window, pane)
      if in_editor(pane) then
        window:perform_action(act.SendKey({ key = key, mods = mods }), pane)
      else
        window:perform_action(action or act.SendKey({ key = key, mods = mods }), pane)
      end
    end),
  }
end
-- }}}

-- {{{ Navigator (nvim <-> wezterm)
-- alt+j/k focus, alt+shift+j/k move panes. When nvim is focused the keys go to
-- nvim, which hands off back to wezterm at its first/last split by setting the
-- `wez_action` user var to "<kitty action name>:<counter>".
local nav_actions = {
  next_window = act.ActivatePaneDirection("Next"),
  previous_window = act.ActivatePaneDirection("Prev"),
  -- wezterm has no "swap with neighbour"; rotating is the same with 2 panes
  move_window_forward = act.RotatePanes("Clockwise"),
  move_window_backward = act.RotatePanes("CounterClockwise"),
}

wezterm.on("user-var-changed", function(window, pane, name, value)
  if name ~= "wez_action" then
    return
  end
  local action = nav_actions[value:match("^[^:]+") or ""]
  if action then
    window:perform_action(action, pane)
  end
end)
-- }}}

-- {{{ Tab bar: tabs on the left, panes of the current tab on the right
-- Shown with 2+ tabs OR when the current tab has 2+ panes (like tab_bar.py).
local function truncate(text, width)
  if wezterm.column_width(text) <= width then
    return text
  end
  return wezterm.truncate_right(text, math.max(width - 1, 0)) .. "…"
end

wezterm.on("format-tab-title", function(tab, _, _, _, _, max_width)
  local title = tab.tab_title ~= "" and tab.tab_title or tab.active_pane.title
  return " " .. truncate(("%d:%s"):format(tab.tab_index + 1, title), max_width - 2) .. " "
end)

wezterm.GLOBAL.workspaces = wezterm.GLOBAL.workspaces or {}

wezterm.on("update-status", function(window, pane)
  -- remember the previous workspace for alt+shift+a
  local ws = window:active_workspace()
  local seen = wezterm.GLOBAL.workspaces
  if seen.current ~= ws then
    seen.previous, seen.current = seen.current, ws
    wezterm.GLOBAL.workspaces = seen
  end

  local tab = window:active_tab()
  local panes = tab and tab:panes_with_info() or {}

  -- toggle the bar when the pane count crosses 2
  local overrides = window:get_config_overrides() or {}
  local hide = #panes < 2
  if overrides.hide_tab_bar_if_only_one_tab ~= hide then
    overrides.hide_tab_bar_if_only_one_tab = hide
    window:set_config_overrides(overrides)
  end

  -- left: leader / copy mode indicator
  local left = ""
  if window:leader_is_active() then
    left = "  "
  elseif window:active_key_table() == "copy_mode" then
    left = "  "
  end
  window:set_left_status(left)

  if #panes < 2 then
    window:set_right_status("")
    return
  end

  local colors = window:effective_config().resolved_palette.tab_bar or {}
  local active = colors.active_tab or {}
  local inactive = colors.inactive_tab or {}
  local items = {}
  for i, p in ipairs(panes) do
    local c = p.is_active and active or inactive
    table.insert(items, { Foreground = { Color = c.fg_color } })
    table.insert(items, { Background = { Color = c.bg_color } })
    table.insert(items, { Attribute = { Intensity = p.is_active and "Bold" or "Normal" } })
    table.insert(items, { Text = " " .. truncate(("%d:%s"):format(i, p.pane:get_title()), 30) .. " " })
  end
  window:set_right_status(wezterm.format(items))
end)
-- }}}

-- {{{ Scrollback in nvim (kitty alt+:)
local function scrollback_in_nvim(window, pane)
  local rows = pane:get_dimensions().scrollback_rows
  local text = pane:get_lines_as_escapes(rows)
  local file = os.tmpname()
  local f = io.open(file, "w")
  if not f then
    return
  end
  f:write(text)
  f:close()
  window:mux_window():spawn_tab({
    args = { "bash", "-c", 'SCROLL_MODE=2 nvim < "$1"; rm -f "$1"', "bash", file },
    cwd = pane:get_current_working_dir() and pane:get_current_working_dir().file_path or nil,
  })
end
-- }}}

-- {{{ Sessions (workspaces)
local sessionizer = wezterm.plugin.require("https://github.com/mikkasendke/sessionizer.wezterm")

local find_sessions = {
  wezterm.plugin.require("https://github.com/mikkasendke/sessionizer-zoxide.git").Zoxide({}),
}

local current_sessions = {
  sessionizer.DefaultWorkspace({}),
  sessionizer.AllActiveWorkspaces({}),
}

local function previous_workspace(window, pane)
  local prev = wezterm.GLOBAL.workspaces.previous
  if prev and prev ~= window:active_workspace() then
    window:perform_action(act.SwitchToWorkspace({ name = prev }), pane)
  end
end

-- Close every pane of the current workspace, after moving to the previous one
local function close_workspace(window, pane)
  local ws = window:active_workspace()
  local target = wezterm.GLOBAL.workspaces.previous
  if not target or target == ws then
    target = "default"
  end
  if target == ws then
    return
  end
  local ids = {}
  for _, w in ipairs(mux.all_windows()) do
    if w:get_workspace() == ws then
      for _, t in ipairs(w:tabs()) do
        for _, p in ipairs(t:panes()) do
          table.insert(ids, tostring(p:pane_id()))
        end
      end
    end
  end
  window:perform_action(act.SwitchToWorkspace({ name = target }), pane)
  for _, id in ipairs(ids) do
    wezterm.background_child_process({ "wezterm", "cli", "kill-pane", "--pane-id", id })
  end
end
-- }}}

-- {{{ Options
config.font_size = 12
config.adjust_window_size_when_changing_font_size = false
config.window_frame = { font_size = 12.0 }
config.font = wezterm.font("JetBrainsMonoNL Nerd Font Propo")

config.scrollback_lines = 10000
config.audible_bell = "Disabled"
config.visual_bell = { fade_in_duration_ms = 0, fade_out_duration_ms = 0 }

-- No title bar
config.window_decorations = "NONE"
config.window_padding = { left = "4pt", right = "4pt", top = "4pt", bottom = "4pt" }

config.tab_bar_at_bottom = false
config.use_fancy_tab_bar = false
config.hide_tab_bar_if_only_one_tab = true
config.show_new_tab_button_in_tab_bar = false
config.tab_max_width = 32

config.enable_wayland = true
config.enable_kitty_keyboard = true

-- Same themes as kitty's {dark,light}-theme.auto.conf, following the system
local function scheme_for(appearance)
  if appearance:find("Dark") then
    return "Tokyo Night"
  end
  return "Tokyo Night Day"
end
config.color_scheme = scheme_for(wezterm.gui and wezterm.gui.get_appearance() or "Dark")
-- }}}

-- {{{ Keybinds
config.disable_default_key_bindings = false
config.leader = { key = "z", mods = "CTRL" }

config.keys = {
  { key = "r", mods = "LEADER|SHIFT", action = act.ReloadConfiguration },
  { key = "r", mods = "CTRL|SHIFT", action = act.ReloadConfiguration },

  -- Scrollback in nvim
  { key = ":", mods = "ALT", action = wezterm.action_callback(scrollback_in_nvim) },
  { key = ":", mods = "ALT|SHIFT", action = wezterm.action_callback(scrollback_in_nvim) },

  -- Sessions
  { key = "o", mods = "ALT|SHIFT", action = sessionizer.show(find_sessions) },
  { key = "o", mods = "LEADER|ALT", action = act.SendKey({ key = "o", mods = "ALT" }) },
  { key = "u", mods = "ALT|SHIFT", action = sessionizer.show(current_sessions) },
  { key = "u", mods = "LEADER|ALT", action = act.SendKey({ key = "u", mods = "ALT" }) },
  { key = "a", mods = "ALT|SHIFT", action = wezterm.action_callback(previous_workspace) },
  { key = "q", mods = "ALT|SHIFT", action = wezterm.action_callback(close_workspace) },

  -- Clipboard (passed through to nvim when it is focused)
  editor_or("c", "CTRL|SHIFT", act.CopyTo("Clipboard")),
  editor_or("v", "CTRL|SHIFT", act.PasteFrom("Clipboard")),
  editor_or("x", "CTRL|SHIFT", act.ActivateCopyMode),
  editor_or("Insert", "CTRL", act.CopyTo("Clipboard")),
  editor_or("Insert", "SHIFT", act.PasteFrom("Clipboard")),
  editor_or("Delete", "SHIFT"),
  editor_or("c", "SUPER", act.CopyTo("Clipboard")),
  editor_or("v", "SUPER", act.PasteFrom("Clipboard")),
  editor_or("x", "SUPER"),

  -- System windows
  { key = "n", mods = "CTRL|SHIFT", action = act.SpawnWindow },

  -- Panes (kitty windows)
  { key = "Enter", mods = "CTRL|SHIFT", action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
  {
    key = "w",
    mods = "ALT|SHIFT",
    action = wezterm.action_callback(function(_, pane)
      pane:move_to_new_window()
    end),
  },
  editor_or("j", "ALT", nav_actions.next_window),
  editor_or("k", "ALT", nav_actions.previous_window),
  editor_or("j", "ALT|SHIFT", nav_actions.move_window_forward),
  editor_or("k", "ALT|SHIFT", nav_actions.move_window_backward),
  { key = "o", mods = "LEADER", action = act.ActivatePaneDirection("Next") },
  { key = "o", mods = "LEADER|SHIFT", action = act.ActivatePaneDirection("Prev") },

  -- Tabs
  { key = "t", mods = "CTRL|SHIFT", action = act.SpawnTab("CurrentPaneDomain") },

    -- {{{ Disable Keymaps
    -- -- Move to window
    -- { key = "1", mods = "ALT",       action = act.ActivateTab(0) },
    -- { key = "2", mods = "ALT",       action = act.ActivateTab(1) },
    -- { key = "3", mods = "ALT",       action = act.ActivateTab(2) },
    -- { key = "4", mods = "ALT",       action = act.ActivateTab(3) },
    -- { key = "5", mods = "ALT",       action = act.ActivateTab(4) },
    -- { key = "6", mods = "ALT",       action = act.ActivateTab(5) },
    -- { key = "7", mods = "ALT",       action = act.ActivateTab(6) },
    -- { key = "8", mods = "ALT",       action = act.ActivateTab(7) },
    -- { key = "9", mods = "ALT",       action = act.ActivateTab(8) },
    -- { key = "0", mods = "ALT",       action = act.ActivateTab(9) },

    -- -- Move to window
    -- { key = "1", mods = "LEADER",    action = act.ActivateTab(0) },
    -- { key = "2", mods = "LEADER",    action = act.ActivateTab(1) },
    -- { key = "3", mods = "LEADER",    action = act.ActivateTab(2) },
    -- { key = "4", mods = "LEADER",    action = act.ActivateTab(3) },
    -- { key = "5", mods = "LEADER",    action = act.ActivateTab(4) },
    -- { key = "6", mods = "LEADER",    action = act.ActivateTab(5) },
    -- { key = "7", mods = "LEADER",    action = act.ActivateTab(6) },
    -- { key = "8", mods = "LEADER",    action = act.ActivateTab(7) },
    -- { key = "9", mods = "LEADER",    action = act.ActivateTab(8) },
    -- { key = "0", mods = "LEADER",    action = act.ActivateTab(9) },

    -- -- Manage Tabs
    -- { key = "n", mods = "ALT",       action = act.SpawnTab("CurrentPaneDomain") },
    -- { key = "x", mods = "ALT",       action = act.CloseCurrentPane({ confirm = false }) },
    -- { key = ".", mods = "ALT",       action = act.ActivateTabRelative(1) },
    -- { key = ",", mods = "ALT",       action = act.ActivateTabRelative(-1) },
    -- { key = "<", mods = "ALT|SHIFT", action = act.MoveTabRelative(-1) },
    -- { key = ">", mods = "ALT|SHIFT", action = act.MoveTabRelative(1) },

    -- Zoom
    -- { key = "z", mods = "ALT",       action = act.TogglePaneZoomState },
    -- Manage Windows
    -- { key = "s", mods = "ALT",       action = act.SplitVertical({ domain = "CurrentPaneDomain" }) },
    -- {
    --   key = "s",
    --   mods = "LEADER|ALT",
    --   action = wezterm.action.SendKey { key = 's', mods = 'ALT' },
    -- },
    -- { key = "v", mods = "ALT",          action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) },
    -- {
    --   key = "v",
    --   mods = "LEADER|ALT",
    --   action = wezterm.action.SendKey { key = 'v', mods = 'ALT' },
    -- },

    -- Move
    -- { key = "h", mods = "ALT",          action = act.ActivatePaneDirection("Left") },
    -- { key = "l", mods = "ALT",          action = act.ActivatePaneDirection("Right") },
    -- { key = "k", mods = "ALT",          action = act.ActivatePaneDirection("Up") },
    -- { key = "j", mods = "ALT",          action = act.ActivatePaneDirection("Down") },
    -- { key = "h", mods = "LEADER",       action = act.ActivatePaneDirection("Left") },
    -- { key = "l", mods = "LEADER",       action = act.ActivatePaneDirection("Right") },
    -- { key = "k", mods = "LEADER",       action = act.ActivatePaneDirection("Up") },
    -- { key = "j", mods = "LEADER",       action = act.ActivatePaneDirection("Down") },
    -- Resize
    -- { key = "h", mods = "ALT|SHIFT",    action = act.AdjustPaneSize({ "Left", 1 }) },
    -- { key = "l", mods = "ALT|SHIFT",    action = act.AdjustPaneSize({ "Right", 1 }) },
    -- { key = "k", mods = "ALT|SHIFT",    action = act.AdjustPaneSize({ "Up", 1 }) },
    -- { key = "j", mods = "ALT|SHIFT",    action = act.AdjustPaneSize({ "Down", 1 }) },
    -- { key = "h", mods = "LEADER|SHIFT", action = act.AdjustPaneSize({ "Left", 1 }) },
    -- { key = "l", mods = "LEADER|SHIFT", action = act.AdjustPaneSize({ "Right", 1 }) },
    -- { key = "k", mods = "LEADER|SHIFT", action = act.AdjustPaneSize({ "Up", 1 }) },
    -- { key = "j", mods = "LEADER|SHIFT", action = act.AdjustPaneSize({ "Down", 1 }) },
    -- {
    --   key = 'z',
    --   mods = 'ALT',
    --   action = wezterm.action.SendKey { key = 'z', mods = 'ALT' },
    -- },
    -- }}}
}
-- }}}

-- If running in windows use powershell as default shell
if wezterm.target_triple == "x86_64-pc-windows-msvc" then
  config.default_prog = { "pwsh.exe" }
end

wezterm.plugin.require("https://github.com/sei40kr/wez-tmux").apply_to_config(config, {
  -- Optional: Customize tab index base (0-based or 1-based)
  -- tab_and_split_indices_are_zero_based = true
})

return config
