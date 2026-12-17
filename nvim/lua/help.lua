-- lua/key_help.lua
local function key_to_notation(raw)
  return vim.fn.keytrans(raw)
end

local function inspect_key()
  -- Read 1 initial character; if it starts a multi-key or <...> sequence,
  -- read additional available keys briefly so sequences like <leader>ff or g? work.
  local ok, first = pcall(vim.fn.getcharstr)
  if not ok or first == "" or first == "\27" then
    print("Cancelled")
    return
  end

  local seq = first
  while true do
    local next_ch = vim.fn.getcharstr(50) -- 50ms timeout for follow-up keys
    if next_ch == nil or next_ch == "" then
      break
    end
    seq = seq .. next_ch
  end

  local notation = key_to_notation(seq)
  local mode = "n"

  -- 1. Check active normal-mode keymap (includes Lua callback & desc if set)
  local found_map = nil
  for _, m in ipairs(vim.api.nvim_get_keymap(mode)) do
    if m.lhs == seq or m.lhs == notation then
      found_map = m
      break
    end
  end

  local lines = {
    "Key inspected: " .. notation,
    "----------------------------------------",
  }

  if found_map then
    table.insert(lines, "Active mapping found:")
    table.insert(lines, "  lhs : " .. (found_map.lhs or ""))
    table.insert(lines, "  rhs : " .. (found_map.rhs or (found_map.callback and "<Lua function>" or "")))
    table.insert(lines, "  desc: " .. (found_map.desc or "<none>"))
    table.insert(lines, "  src : " .. (found_map.source or "<unknown>"))
  else
    table.insert(lines, "No custom/plugin normal mapping on " .. notation .. " (may be built-in or mode-specific).")
  end

  -- 2. Search user config directory for literal key or notation
  local config_dir = vim.fn.stdpath("config")
  table.insert(lines, "")
  table.insert(lines, "Config matches in " .. config_dir .. ":")

  local needles = { notation }
  -- Also check <leader> if notation starts with space or configured mapleader
  local leader = vim.g.mapleader
  if leader and leader ~= "" then
    local leader_not = vim.fn.keytrans(leader)
    if vim.startswith(notation, leader_not) then
      table.insert(
        lines,
        "  (Hint: matches mapleader -> " .. notation:gsub("^" .. vim.pesc(leader_not), "<leader>") .. ")"
      )
      table.insert(
        lines,
        "  (Hint: matches mapleader -> " .. notation:gsub("^" .. vim.pesc(leader_not), "<Leader>") .. ")"
      )
    end
  end

  local rg_matches = {}
  if vim.fn.executable("rg") == 1 then
    local cmd = { "rg", "-n", "--no-heading", "-F", notation, config_dir }
    local out = vim.fn.systemlist(cmd)
    if vim.v.shell_error == 0 then
      for _, l in ipairs(out) do
        table.insert(rg_matches, "  " .. l)
      end
    end
  end

  if #rg_matches > 0 then
    for _, m in ipairs(rg_matches) do
      table.insert(lines, m)
    end
  else
    table.insert(lines, "  No direct string match found via rg.")
  end

  -- 3. Show built-in help hint
  table.insert(lines, "")
  table.insert(lines, "Help lookup: try  :help " .. notation .. "  or  :helpgrep " .. notation)

  -- Open results in a scratch split
  vim.cmd("botright 14new")
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
end

vim.keymap.set("n", "<C-h>h", ":h ")
vim.keymap.set("n", "<C-h>k", inspect_key, {
  desc = "Emacs C-h k style key inspector (mapping, config search, help)",
})
