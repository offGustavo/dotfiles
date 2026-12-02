local M = {}

---Check whether Neovim is running on Windows.
---@return boolean
function M.is_windows()
  return vim.fn.has("win32") == 1
end

---Check is (n)vim has some feature using `vim.fn.has(feature)
---@param real string
---@return boolean
---@usage lua
--[[
```lua
if is("nvim-0.13") then
  return "We are in 0.13"
end
```
--]]
function M.is(real)
  return vim.fn.has(real) == 1
end

---Verify if and program or a list of programs are in $PATH
---@param prg string|string[]
---@return boolean
function M.executable(prg)
  local ok
  -- if type(prg) == table then
  --   for _, p in ipairs(prg) do
  --     ok = vim.fn.executable(prg) == 1
  --   end
  ok = vim.fn.executable(prg) == 1
  return ok
end

--- TODO: add docs
function M.augroup(name, clear)
  if name == nil then
    name = "Fish.config"
  end
  return vim.api.nvim_create_augroup(name, { clear = clear and true or false })
end

-- --- Autocommand Wrapper
-- ---@param event string|table
-- ---@param callback function
-- ---@param pattern? string|table|function|nil
-- ---@param group? any
-- ---@param desc? string|nil
-- ---@usage
-- ---```lua
-- ---autocmd("User", function()
-- ---  print("User defined autocmd")
-- ---end, "Lazy", "UserGroup", "Print user autocmd")
-- ---```
-- function M.autocmd(event, callback, pattern, group, desc)
--   vim.api.nvim_create_autocmd(event, {
--     group = group or augroup(),
--     desc = desc or nil,
--     pattern = pattern or nil,
--     callback = callback or nil,
--   })
-- end

--- Define event-handlers (autocmds) ergonomically.
---
--- Examples:
--- ```lua
---   local nvim_on = require('vim._core.util').nvim_on
---   nvim_on('BufWritePost', group, function(ev) print(ev.file) end)
---   nvim_on({ 'BufRead', 'BufNew' }, group, { pattern = '*.lua' }, function(ev) end)
---   nvim_on('VimLeavePre', nil, function() end)
--- ```
---
--- @param events vim.api.keyset.events|vim.api.keyset.events[] Event(s) to watch. See |autocmd-events|.
--- @param group string|integer? Group name or id, or `nil`.
--- @param opts_or_fn vim.api.keyset.create_autocmd Options.
--- @param fn fun(ev: vim.api.keyset.create_autocmd.callback_args): boolean? Event handler.
--- @return integer # Autocmd id (see |nvim_create_autocmd()|).
--- @overload fun(events: vim.api.keyset.events|vim.api.keyset.events[], group: string|integer?, fn: fun(ev: vim.api.keyset.create_autocmd.callback_args): boolean?): integer
function M.nvim_on(events, group, opts_or_fn, fn)
  vim.validate("opts_or_fn", opts_or_fn, { "function", "table" })
  local opts --- @type vim.api.keyset.create_autocmd
  if type(opts_or_fn) == "function" then
    fn, opts = opts_or_fn, {}
  else
    opts = opts_or_fn
  end
  opts.group = group
  opts.callback = fn
  return vim.api.nvim_create_autocmd(events, opts)
end

function M.later(fn)
  -- TODO: i should use async here?
  -- vim.async.run(fn)
  vim.schedule(fn)
end

---Load one or more optional plugins with `:packadd`, in the order given.
---
---A plugin that can't be found is reported with `vim.notify` and skipped,
---so one bad name doesn't abort the rest of your config.
---@param names string|string[] plugin name, or a list of names
---@return boolean ok `true` if every plugin was loaded
---@usage lua
--- ```lua
--- packadd("nvim-treesitter")
--- packadd({ "plenary.nvim", "telescope.nvim" })
--- ```
function M.packadd(names)
  if type(names) == "string" then
    names = { names }
  end

  local ok_all = true
  for _, name in ipairs(names) do
    local ok, err = pcall(vim.cmd.packadd, name)
    if not ok then
      ok_all = false
      vim.notify(("packadd: failed to load %q: %s"):format(name, err), vim.log.levels.ERROR)
    end
  end
  return ok_all
end

--- Use vim.cmd.source("file") like require("module")
---@param name string
---@usage
---```lua
---source("options") -- Source vim/options.vim
---```
function M.source(name)
  -- Convert dots to path separators (e.g., "settings.keymaps" -> "settings/keymaps")
  local relative_path = name:gsub("%.", "/")

  -- Construct the full path pointing to your vim/ directory
  local config_path = vim.fn.stdpath("config")
  local base_path = string.format("%s/vim/%s", config_path, relative_path)

  -- Try extensions in order: .vim, or raw path if extension was included
  local target_file = nil
  for _, ext in ipairs({ ".vim", "" }) do
    local path = base_path .. ext
    if vim.fn.filereadable(path) == 1 then
      target_file = path
      break
    end
  end

  -- Source the file if found, otherwise throw a friendly error
  if target_file then
    vim.cmd.source(target_file)
  else
    vim.api.nvim_err_writeln(string.format("[source] File not found for: %s (checked vim/%s)", name, relative_path))
  end
end

Fish.colors = {
  dark = "tokyo",
  light = "tokyo-day",
}

-- Listen to background option changes instead of colorscheme events
vim.api.nvim_create_autocmd("OptionSet", {
  pattern = "background",
  callback = function()
    M.colorscheme()
  end,
})

---@param names? table Dictionary of colorschemes e.g. { dark = "tokyo", light = "tokyo-day" }
---@return boolean ok
function M.colorscheme(names)
  if names ~= nil then
    Fish.colors.dark = names.dark
    Fish.colors.light = names.light or names.dark
  end

  local ok, err = pcall(vim.cmd.colorscheme, Fish.colors[vim.o.background])

  if not ok then
    vim.notify(err, vim.log.levels.ERROR)
    vim.notify("Current colorschemes: " .. vim.inspect(Fish.colors), vim.log.levels.ERROR)
  end
  return ok
end

return M
