local M = {}

local function set_var(value)
  local v = value and ("=" .. vim.base64.encode(value)) or ""
  vim.api.nvim_ui_send("\027]1337;SetUserVar=NVIM_SERVER" .. v .. "\007")
end

-- Find where this window lives: OS window, tab and split
local function locate(tree, id)
  for _, os_win in ipairs(tree) do
    for _, tab in ipairs(os_win.tabs) do
      for _, group in ipairs(tab.groups or {}) do
        if vim.tbl_contains(group.windows, id) then
          return os_win.id, tab.id, group.windows
        end
      end
      for _, win in ipairs(tab.windows) do
        if win.id == id then
          return os_win.id, tab.id, {}
        end
      end
    end
  end
end

-- Priority: 1 split, 2 tab, 3 OS window, 4 anywhere in Kitty
local function find_target()
  local res = vim.system({ "kitten", "@", "ls" }, { text = true }):wait()
  if res.code ~= 0 then
    return
  end

  local tree = vim.json.decode(res.stdout)
  local self_id = tonumber(vim.env.KITTY_WINDOW_ID)
  local my_os, my_tab, my_split = locate(tree, self_id)
  local best

  for _, os_win in ipairs(tree) do
    for _, tab in ipairs(os_win.tabs) do
      -- Higher index in the history means used more recently
      local recency = {}
      for i, id in ipairs(tab.active_window_history or {}) do
        recency[id] = i
      end

      for _, win in ipairs(tab.windows) do
        local addr = win.user_vars and win.user_vars.NVIM_SERVER
        if addr and win.id ~= self_id then
          local rank = vim.tbl_contains(my_split or {}, win.id) and 1
            or tab.id == my_tab and 2
            or os_win.id == my_os and 3
            or 4
          -- On ties, prefer the active tab, then the last used window
          local score = (tab.is_active and 1000 or 0) + (recency[win.id] or 0)

          if not best or rank < best.rank or (rank == best.rank and score > best.score) then
            best = { id = win.id, addr = addr, rank = rank, score = score }
          end
        end
      end
    end
  end

  return best
end

-- Handles path, path:line, path:line:col and path(line,col)
local function parse()
  local word = vim.fn.expand("<cWORD>"):gsub("^[\"'`%(%[<]+", "")
  local path, lnum, col = word:match("^([^:%(\"']+)[:%(](%d+)[:,]?(%d*)")
  if not path then
    path = vim.fn.expand("<cfile>")
  end
  return vim.fn.fnamemodify(path, ":p"), tonumber(lnum), tonumber(col)
end

local open_code = [[
  local path, lnum, col = ...
  vim.cmd.drop(vim.fn.fnameescape(path))
  if lnum > 0 then
    pcall(vim.api.nvim_win_set_cursor, 0, { lnum, math.max(col - 1, 0) })
    vim.cmd("normal! zz")
  end
]]

function M.open()
  local path, lnum, col = parse()
  if not vim.uv.fs_stat(path) then
    return vim.notify("Not found: " .. path, vim.log.levels.WARN)
  end

  local target = find_target()
  if not target then
    return vim.notify("No other nvim found in Kitty", vim.log.levels.WARN)
  end

  local chan = vim.fn.sockconnect("pipe", target.addr, { rpc = true })
  vim.rpcrequest(chan, "nvim_exec_lua", open_code, { path, lnum or 0, col or 0 })
  vim.fn.chanclose(chan)

  vim.system({ "kitten", "@", "focus-window", "--match", "id:" .. target.id }):wait()
  if vim.env.SCROLL_MODE then
    vim.cmd("qa!")
  end
end

function M.setup()
  if not vim.env.KITTY_WINDOW_ID then
    return
  end

  if vim.env.SCROLL_MODE then
    vim.keymap.set("n", "gf", M.open, { desc = "Open in main nvim" })
    return
  end

  vim.api.nvim_create_autocmd({ "UIEnter", "VimResume" }, {
    callback = function()
      set_var(vim.v.servername)
    end,
  })
  vim.api.nvim_create_autocmd({ "VimLeavePre", "VimSuspend" }, {
    callback = function()
      set_var(nil)
    end,
  })
end

return M
