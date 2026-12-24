local M = {}

local defaults = {
  header = [[
         ███     █████                       ███  ████ 
        ░███    ░░███                       ░░░  ░░███ 
        ░███  ███████   ██████  █████ █████ ████  ░███ 
        ░███ ███░░███  ███░░███░░███ ░░███ ░░███  ░███ 
        ░███░███ ░███ ░███████  ░███  ░███  ░███  ░███ 
        ░░░ ░███ ░███ ░███░░░   ░░███ ███   ░███  ░███ 
         ███░░████████░░██████   ░░█████    █████ █████
        ░░░  ░░░░░░░░  ░░░░░░     ░░░░░    ░░░░░ ░░░░░ 
        ]],
}

local config = vim.deepcopy(defaults)
local ns = vim.api.nvim_create_namespace("jdevil")
local buf

-- Split the header into lines, dropping blank edges and the common indent
local function header_lines(text)
  local lines = vim.split(text, "\n", { plain = true })
  for i, line in ipairs(lines) do
    lines[i] = line:gsub("%s+$", "")
  end
  while lines[1] == "" do
    table.remove(lines, 1)
  end
  while lines[#lines] == "" do
    table.remove(lines)
  end

  local indent
  for _, line in ipairs(lines) do
    if line ~= "" then
      local n = #line:match("^ *")
      indent = math.min(indent or n, n)
    end
  end
  for i, line in ipairs(lines) do
    lines[i] = line:sub((indent or 0) + 1)
  end
  return lines
end

-- nil when lazy.nvim is not in use or the time is not measured yet
local function lazy_footer()
  local lazy = package.loaded["lazy"]
  if not lazy then
    return
  end
  local stats = lazy.stats()
  if (stats.startuptime or 0) <= 0 then
    return
  end
  return ("⚡ lazy.nvim loaded %d/%d plugins in %.2f ms"):format(stats.loaded, stats.count, stats.startuptime)
end

local function render()
  if not (buf and vim.api.nvim_buf_is_valid(buf)) then
    return
  end
  local win = vim.fn.bufwinid(buf)
  if win == -1 then
    return
  end

  local width = vim.api.nvim_win_get_width(win)
  local height = vim.api.nvim_win_get_height(win)
  local header = header_lines(config.header)
  local footer = lazy_footer()

  local block = 0
  for _, line in ipairs(header) do
    block = math.max(block, vim.fn.strdisplaywidth(line))
  end

  local function pad(w)
    return (" "):rep(math.max(0, math.floor((width - w) / 2)))
  end

  -- Reserve the footer rows so the header doesn't jump when the time arrives
  local top = math.max(0, math.floor((height - #header - 2) / 2))
  local lines = {}
  for _ = 1, top do
    lines[#lines + 1] = ""
  end
  -- Same padding for every row, so the art keeps its shape
  for _, line in ipairs(header) do
    lines[#lines + 1] = pad(block) .. line
  end
  if footer then
    lines[#lines + 1] = ""
    lines[#lines + 1] = pad(vim.fn.strdisplaywidth(footer)) .. footer
  end

  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].modified = false

  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for i = top, top + #header - 1 do
    vim.api.nvim_buf_set_extmark(buf, ns, i, 0, { end_col = #lines[i + 1], hl_group = "JdevilHeader" })
  end
  if footer then
    vim.api.nvim_buf_set_extmark(buf, ns, #lines - 1, 0, { end_col = #lines[#lines], hl_group = "JdevilFooter" })
  end
end

-- Only take over a clean, empty startup
local function should_open()
  return vim.fn.argc() == 0
    and not M._stdin
    and vim.api.nvim_buf_get_name(0) == ""
    and vim.bo.buftype == ""
    and not vim.bo.modified
    and vim.api.nvim_buf_line_count(0) == 1
    and vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] == ""
end

function M.open()
  local previous = vim.api.nvim_get_current_buf()
  local win = vim.api.nvim_get_current_win()

  buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_win_set_buf(win, buf)
  vim.bo[buf].filetype = "dashboard"

  -- scope = "local" acts like :setlocal, so your files are unaffected
  for name, value in pairs({
    number = false,
    relativenumber = false,
    cursorline = false,
    cursorcolumn = false,
    signcolumn = "no",
    foldcolumn = "0",
    statuscolumn = "",
    colorcolumn = "",
    list = false,
    wrap = false,
  }) do
    vim.api.nvim_set_option_value(name, value, { scope = "local", win = win })
  end

  -- Remove the initial empty [No Name] buffer
  if
    vim.api.nvim_buf_is_valid(previous)
    and vim.api.nvim_buf_get_name(previous) == ""
    and not vim.bo[previous].modified
  then
    vim.api.nvim_buf_delete(previous, {})
  end

  vim.keymap.set("n", "i", "<cmd>enew | startinsert<cr>", { buffer = buf, silent = true })
  vim.keymap.set("n", "q", "<cmd>quit<cr>", { buffer = buf, silent = true })

  render()
end

function M.setup(opts)
  config = vim.tbl_deep_extend("force", vim.deepcopy(defaults), opts or {})

  local group = vim.api.nvim_create_augroup("jdevil", { clear = true })

  vim.api.nvim_set_hl(0, "JdevilHeader", { link = "Function", default = true })
  vim.api.nvim_set_hl(0, "JdevilFooter", { link = "Comment", default = true })

  vim.api.nvim_create_autocmd({ "VimResized", "WinResized" }, {
    group = group,
    callback = render,
  })
  -- lazy.nvim only knows its startup time once this fires
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "LazyVimStarted",
    callback = render,
  })
  vim.api.nvim_create_autocmd("StdinReadPre", {
    group = group,
    callback = function()
      M._stdin = true
    end,
  })

  local function start()
    if should_open() then
      M.open()
    end
  end

  if vim.v.vim_did_enter == 1 then
    start()
  else
    vim.api.nvim_create_autocmd("VimEnter", { group = group, once = true, callback = start })
  end
end

return M
