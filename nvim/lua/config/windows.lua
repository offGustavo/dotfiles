local map = require("functions.map")

-- Move between windows, saving and restoring the mode each window was left in.
-- Supports: normal (n), insert (i), terminal (t), visual treated as normal on re-entry.
--
-- Design:
--   Fish.windows._modes  table[winid -> mode_string]
--     Stores the mode string at the moment we LEAVE a window.
--
-- On cycle:
--   1. Record current mode for current win.
--   2. Leave to a neutral state (stop insert / stop terminal-job so wincmd works).
--   3. Execute wincmd w / W.
--   4. Restore the saved mode of the new window (if any).
Fish.windows = {}

---Saved modes keyed by window handle.
---@type table<integer, string>
Fish.windows._modes = {}

---Normalise nvim_get_mode().mode to one of: "n", "i", "t"
---Visual modes are collapsed to "n" because selections are buffer-local and
---meaningless once the cursor leaves the window.
---@param raw_mode string
---@return "n"|"i"|"t"
local function normalise_mode(raw_mode)
  if raw_mode == "i" or raw_mode == "ic" or raw_mode == "ix" then
    return "i"
  elseif raw_mode == "t" then
    return "t"
  else
    -- n, v, V, ^V, R, c, … → treat as normal on re-entry
    return "n"
  end
end

---Exit whatever mode we are in so that wincmd can fire safely.
---Returns the normalised mode we were in before bailing out.
---@return "n"|"i"|"t"
local function leave_current_mode()
  local raw = vim.api.nvim_get_mode().mode
  local mode = normalise_mode(raw)

  if mode == "i" then
    -- :stopinsert without moving the cursor
    vim.cmd("stopinsert")
  elseif mode == "t" then
    -- Send <C-\><C-n> to leave terminal-job mode → terminal-normal
    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<C-\\><C-n>", true, false, true), "n", false)
  end
  -- visual / normal: already safe for wincmd
  return mode
end

---Restore a previously saved mode in the *current* window.
---@param mode "n"|"i"|"t"
local function restore_mode(mode)
  if mode == "i" then
    vim.cmd("startinsert")
  elseif mode == "t" then
    -- Only meaningful if the current buffer is a terminal
    local buftype = vim.bo.buftype
    if buftype == "terminal" then
      vim.cmd("startinsert") -- re-enters terminal-job mode from terminal-normal
    end
  end
  -- "n" → nothing to do, already in normal mode after wincmd
end

---Normal (non-floating) windows of the current tab, in window-number order.
---@return integer[]
local function tab_windows()
  local wins = {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_get_config(win).relative == "" then
      wins[#wins + 1] = win
    end
  end
  return wins
end

---Neighbour of the current window, or nil when at the edge (no wrapping).
---@param forward boolean
---@return integer?
local function neighbour(forward)
  local wins = tab_windows()
  local cur = vim.api.nvim_get_current_win()
  for i, win in ipairs(wins) do
    if win == cur then
      return wins[i + (forward and 1 or -1)]
    end
  end
end

local wez_seq = 0

---Run a terminal action (kitty action names) on the focused kitty window /
---wezterm pane. Returns false outside kitty and wezterm.
---kitty: `kitten @ action` (needs allow_remote_control).
---wezterm: sets the `wez_action` user var, handled by `user-var-changed` in
---wezterm.lua; the counter makes repeated requests a change.
---@param action string
local function kitty(action)
  if vim.env.KITTY_WINDOW_ID then
    vim.system({ "kitten", "@", "action", action }, { text = true }, function(res)
      if res.code ~= 0 then
        vim.schedule(function()
          vim.notify("kitty " .. action .. ": " .. vim.trim(res.stderr or ""), vim.log.levels.WARN)
        end)
      end
    end)
    return true
  elseif vim.env.WEZTERM_PANE then
    wez_seq = wez_seq + 1
    local osc = ("\x1b]1337;SetUserVar=wez_action=%s\007"):format(vim.base64.encode(action .. ":" .. wez_seq))
    if vim.api.nvim_ui_send then
      vim.api.nvim_ui_send(osc)
    else
      io.stdout:write(osc)
    end
    return true
  end
  return false
end

---Kitty navigator: move to the next/prev nvim window, keeping the mode each
---window was left in. At the last/first window, focus the next/prev kitty window.
---@param forward boolean
local function navigate(forward)
  local from_win = vim.api.nvim_get_current_win()
  local to_win = neighbour(forward)

  if not to_win then
    if not kitty(forward and "next_window" or "previous_window") then
      vim.cmd.wincmd(forward and "w" or "W") -- outside kitty: just wrap around
    end
    return
  end

  Fish.windows._modes[from_win] = leave_current_mode()
  vim.api.nvim_set_current_win(to_win)

  local saved = Fish.windows._modes[to_win]
  if saved then
    -- Schedule so the window switch has fully settled before mode changes
    vim.schedule(function()
      restore_mode(saved)
    end)
  end
end

---Move the current window forward/backward by swapping its buffer and view
---with the neighbour (the cursor follows). At the edge, move the kitty window.
---@param forward boolean
local function move(forward)
  local from_win = vim.api.nvim_get_current_win()
  local to_win = neighbour(forward)

  if not to_win then
    kitty(forward and "move_window_forward" or "move_window_backward")
    return
  end

  local mode = leave_current_mode()
  local from_buf, to_buf = vim.api.nvim_win_get_buf(from_win), vim.api.nvim_win_get_buf(to_win)
  local from_view = vim.api.nvim_win_call(from_win, vim.fn.winsaveview)
  local to_view = vim.api.nvim_win_call(to_win, vim.fn.winsaveview)

  vim.api.nvim_win_set_buf(from_win, to_buf)
  vim.api.nvim_win_set_buf(to_win, from_buf)
  vim.api.nvim_win_call(from_win, function() vim.fn.winrestview(to_view) end)
  vim.api.nvim_win_call(to_win, function() vim.fn.winrestview(from_view) end)

  Fish.windows._modes[from_win], Fish.windows._modes[to_win] = Fish.windows._modes[to_win], nil
  vim.api.nvim_set_current_win(to_win)
  vim.schedule(function()
    restore_mode(mode)
  end)
end

-- -- Clean up stale entries when a window is closed (avoids phantom state)
-- vim.api.nvim_create_autocmd("WinClosed", {
--   group = vim.api.nvim_create_augroup("FishWindowMode", { clear = true }),
--   callback = function(ev)
--     -- ev.match is the window id as a string
--     local winid = tonumber(ev.match)
--     if winid then
--       Fish.windows._modes[winid] = nil
--     end
--   end,
-- })

map {
  {
    "<M-j>",
    function()
      navigate(true)
    end,
    mode = { "x", "n", "i", "t" },
    desc = "Next window (nvim, then kitty/wezterm)",
  },
  {
    "<M-k>",
    function()
      navigate(false)
    end,
    mode = { "x", "n", "i", "t" },
    desc = "Prev window (nvim, then kitty/wezterm)",
  },
  {
    "<M-S-j>",
    function()
      move(true)
    end,
    mode = { "x", "n", "i", "t" },
    desc = "Move window forward (nvim, then kitty/wezterm)",
  },
  {
    "<M-S-k>",
    function()
      move(false)
    end,
    mode = { "x", "n", "i", "t" },
    desc = "Move window backward (nvim, then kitty/wezterm)",
  },
  {
    "<M-S-s>",
    function()
      vim.cmd.wincmd("s")
    end,
    mode = { "x", "n", "i", "t" },
    desc = "Split Vertical",
  },
  {
    "<M-S-v>",
    function()
      vim.cmd.wincmd("v")
    end,
    mode = { "x", "n", "i", "t" },
    desc = "Split Horizontally",
  },
  {
    "<M-S-o>",
    function()
      vim.cmd.wincmd("o")
    end,
    mode = { "x", "n", "i", "t" },
    desc = "Make Only Window",
  },
  {
    "<M-=>",
    function()
      vim.cmd.wincmd("=")
    end,
    desc = "Windows",
  },
  {
    "<M-+>",
    function()
      vim.cmd.wincmd("+")
    end,
    desc = "Windows",
  },
  {
    "<M-->",
    function()
      vim.cmd.wincmd("-")
    end,
    desc = "Windows",
  },
  {
    "<M-,>",
    function()
      vim.cmd.wincmd("<")
    end,
    desc = "Windows",
  },
  {
    "<M-.>",
    function()
      vim.cmd.wincmd(">")
    end,
    desc = "Windows",
  },
}

-- Fish.windows = {
--   hydra_mode = {
--     _active = false,
--     keys = {
--       { "=", "=", "Equaly? window height" },
--       { "+", "+", "Increase window height" },
--       { "-", "-", "Decrease window height" },
--       { "<", "<", "Increase window height" },
--       { ">", ">", "Increase window height" },
--       { "s", "s", "Increase window height" },
--       { "v", "v", "Increase window height" },
--       { "o", "o", "Increase window height" },
--       { "w", "w", "Increase window height" },
--     },
--     exit = {
--       "<Esc>",
--       "<C-c>",
--       "<C-g>",
--     },
--   },
-- }
--
-- local function hydra_keymap()
--   if Fish.windows.hydra_mode._active then
--     -- TODO: better logs
-- vim.notify("active", vim.log.levels.WARN)
--     return
--   end
--
--   Fish.windows.hydra_mode._active = true
--   vim.notify("activate", vim.log.levels.WARN)
--
--   for i, key in pairs(Fish.windows.hydra_mode.keys) do
--     vim.keymap.set("n", key[1], function()
--       vim.cmd.wincmd(key[2])
--     end, { desc = key[3], nowait = true })
--   end
--   -- exit submode
--   vim.keymap.set("n", "<Esc>", function()
--     Fish.windows.hydra_win_mode = false
--     for i, key in pairs(Fish.windows.hydra_mode.keys) do
--       pcall(vim.keymap.del, "n", key[1])
--     end
--     for i, key in pairs(Fish.windows.hydra_mode.exit) do
--       pcall(vim.keymap.del, "n", key[1])
--     end
--     vim.notify("Exit window submode", vim.log.levels.INFO)
--   end)
-- end

-- vim.keymap.set("n", "<M-R>", hydra_keymap)
-- vim.keymap.set("n", "<leader>w.", hydra_keymap)
-- vim.keymap.set("n", "<C-w>m.", hydra_keymap)

-- local function move_to_window()
--   local count = vim.v.count
--   if count ~= 0 then
--     return count .. "<C-w>w"
--   end
--   return "<C-w>"
-- end
--
--
-- vim.keymap.set("n", "<C-w>", function()
--   move_to_window()
-- end, {
--   nowait = true,
--   expr = true,
--   silent = true,
-- })
--
-- vim.keymap.set("n", "<leader>w", function()
--   move_to_window()
-- end, {
--   nowait = true,
--   expr = true,
--   silent = true,
-- })
