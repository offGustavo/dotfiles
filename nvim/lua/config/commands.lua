local command = vim.api.nvim_create_user_command

-- Better Cd with Zoxide (window)
command("Z", function(opts)
  require("functions.zoxide").zoxide_commmand(opts.args, "cd")
end, {
  nargs = "?",
  complete = function(_, cmd_line)
    return require("functions.zoxide").zoxide_complete(cmd_line)
  end,
})

-- Better Cd with Zoxide (tab)
command("Zt", function(opts)
  require("functions.zoxide").zoxide_commmand(opts.args, "tcd")
end, {
  nargs = "?",
  complete = function(_, cmd_line)
    return require("functions.zoxide").zoxide_complete(cmd_line)
  end,
})

-- TODO: Change this to use mini.align
command("AlignRegexp", function(opts)
  require("functions.align").align_regexp(opts)
end, { range = true })

local function parse_location(s)
  -- matches "path:line:col:" anywhere in the args
  local file, lnum, col = s:match("(%S+):(%d+):(%d+):")
  if file then
    return file, tonumber(lnum), tonumber(col)
  end
end

local function rg(query, limit)
  local res = vim
    .system({
      "rg",
      "--vimgrep",
      "--smart-case",
      "--max-columns=200",
      "--",
      query,
    }, { text = true })
    :wait()
  if res.code > 1 then
    return {}
  end
  local lines = vim.split(res.stdout or "", "\n", { trimempty = true })
  return limit and vim.list_slice(lines, 1, limit) or lines
end

local function grep_all_to_qf(query)
  local lines = rg(query) -- no limit
  if #lines == 0 then
    return vim.notify("No matches for: " .. query, vim.log.levels.WARN)
  end
  vim.fn.setqflist({}, " ", {
    title = "LiveGrep " .. query,
    lines = lines,
    efm = "%f:%l:%c:%m",
  })
  vim.cmd.copen()
end

vim.keymap.set("c", "<C-q>", function()
  if vim.fn.getcmdtype() ~= ":" then
    return
  end
  local query = vim.fn.getcmdline():match("^%s*LiveGrep%s+(.*)$")
  if not query or query == "" then
    return
  end
  -- leave the cmdline first, then do the work (copen isn't allowed inside it)
  vim.api.nvim_feedkeys(vim.keycode("<C-c>"), "n", false)
  vim.schedule(function()
    grep_all_to_qf(query)
  end)
end, { desc = "LiveGrep: send all results to quickfix" })

vim.api.nvim_create_user_command("LiveGrep", function(opts)
  local file, lnum, col = parse_location(opts.args)
  if file then
    -- a completion entry was selected: jump to it
    vim.cmd.edit(vim.fn.fnameescape(file))
    vim.api.nvim_win_set_cursor(0, { lnum, col - 1 })
    vim.cmd("normal! zz")
    return
  end

  -- plain query: send everything to quickfix
  local lines = rg(opts.args)
  if #lines == 0 then
    return vim.notify("No matches for: " .. opts.args, vim.log.levels.WARN)
  end
  vim.fn.setqflist({}, " ", {
    title = "LiveGrep " .. opts.args,
    lines = lines,
    efm = "%f:%l:%c:%m",
  })
  vim.cmd.copen()
end, {
  nargs = "*",
  complete = function(_, cmdline)
    -- ArgLead is only the last word, so take the whole query from the cmdline
    local query = cmdline:match("^%S*LiveGrep%s+(.*)$") or ""
    if #query < 2 then
      return {}
    end
    return rg(query) -- list is used as-is, no filtering by Vim
  end,
})
