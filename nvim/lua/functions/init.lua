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
return M
