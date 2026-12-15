local restore_after = 2000 -- ms

local buf = vim.api.nvim_get_current_buf()
vim.b[buf].bigfile = true
local ft = vim.filetype.match({ buf = buf }) or ""

-- keep Fish highlighting off while the file loads
local _saved_highlight
if Fish._saved_highlight == nil then
  _saved_highlight = Fish.highlight_state
  Fish.highlight_state = false
  vim.schedule(function()
    Fish.highlight_state = _saved_highlight
    Fish._saved_highlight = nil
  end)
end

-- load the real filetype's ftplugins
for _, name in ipairs(vim.split(ft, ".", { plain = true, trimempty = true })) do
  vim.cmd.runtime({
    args = {
      ("ftplugin/%s.{vim,lua}"):format(name),
      ("ftplugin/%s_*.{vim,lua}"):format(name),
      ("ftplugin/%s/*.{vim,lua}"):format(name),
    },
    bang = true,
  })
end

local window_options = {
  foldmethod = "indent",
  foldtext = "foldtext()",
  statuscolumn = "%s%l %C ",
  conceallevel = 0,
}
local buffer_vars = { "completion", "minihipatterns_disable", "minianimate_disable" }
local saved = { win = {}, var = {} }

local function apply()
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end

  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    saved.win[win] = {}
    for option, value in pairs(window_options) do
      local opts = { scope = "local", win = win }
      saved.win[win][option] = vim.api.nvim_get_option_value(option, opts)
      vim.api.nvim_set_option_value(option, value, opts)
    end
  end

  for _, name in ipairs(buffer_vars) do
    saved.var[name] = vim.b[buf][name]
  end
  vim.b[buf].completion = false
  vim.b[buf].minihipatterns_disable = true
  vim.b[buf].minianimate_disable = true

  saved.synmaxcol = vim.bo[buf].synmaxcol
  vim.bo[buf].synmaxcol = 500

  pcall(vim.treesitter.stop, buf)
  vim.bo[buf].syntax = ft

  saved.matchparen = vim.g.loaded_matchparen ~= nil
  if saved.matchparen then
    vim.cmd("NoMatchParen")
  end
end

local function restore()
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end

  -- if the buffer is hidden, restore when it is shown again
  local wins = vim.fn.win_findbuf(buf)
  if #wins == 0 then
    vim.api.nvim_create_autocmd("BufWinEnter", {
      buffer = buf,
      once = true,
      callback = function()
        vim.schedule(restore)
      end,
    })
    return
  end

  local _, first = next(saved.win)
  for _, win in ipairs(wins) do
    for option, value in pairs(saved.win[win] or first or {}) do
      vim.api.nvim_set_option_value(option, value, { scope = "local", win = win })
    end
  end

  for _, name in ipairs(buffer_vars) do
    vim.b[buf][name] = saved.var[name]
  end
  vim.bo[buf].synmaxcol = saved.synmaxcol
  if saved.matchparen then
    vim.cmd("DoMatchParen")
  end

  vim.b[buf].bigfile = false
  vim.api.nvim_exec_autocmds("User", { pattern = "BigFileRestore", data = { buf = buf, ft = ft } })
end

vim.schedule(function()
  apply()
  vim.defer_fn(restore, restore_after)
end)
